#!/usr/bin/env bash
# Shared helpers. Source from any harness script.
#   CLAUDEX_ROOT   folder that holds harness/ and the project (default: parent of harness/)
#   CLAUDEX_CONFIG config file, relative to CLAUDEX_ROOT or absolute (default: project/claudex.json)
set -uo pipefail
# mapfile, ${x,,} and associative arrays need bash 4+. macOS ships bash 3.2: install a newer bash first.
[ "${BASH_VERSINFO[0]}" -ge 4 ] || { echo "claudex: needs bash 4 or newer (this is $BASH_VERSION); on macOS: brew install bash" >&2; exit 2; }
HARNESS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLAUDEX_ROOT="${CLAUDEX_ROOT:-$(cd "$HARNESS_DIR/.." && pwd)}"
CLAUDEX_CONFIG="${CLAUDEX_CONFIG:-project/claudex.json}"
case "$CLAUDEX_CONFIG" in /*) CFG="$CLAUDEX_CONFIG" ;; *) CFG="$CLAUDEX_ROOT/$CLAUDEX_CONFIG" ;; esac
[ -f "$CFG" ] || { echo "claudex: config not found: $CFG" >&2; exit 2; }
cfg() { jq -r "$1" "$CFG"; }
cfg_json() { jq -c "$1" "$CFG"; }
# Used by the scripts that source this file.
# shellcheck disable=SC2034
APP_DIR="$CLAUDEX_ROOT/$(cfg .app_dir)"
# shellcheck disable=SC2034
SPEC_DIR="$CLAUDEX_ROOT/$(cfg .spec_dir)"
# shellcheck disable=SC2034
BASE_BRANCH="$(cfg .base_branch)"
# A feature's spec folder comes from its state file (scripts/spec.sh), never from folder order.

# Who may merge a tests-first PR: the config's owner plus harden.tests_first.approvers[], one per line.
# Empty when neither is set; callers then refuse (fail closed).
tf_approvers() { cfg '[.owner // empty] + (.harden.tests_first.approvers // []) | map(select(. != "")) | .[]'; }
# Portable stand-ins for GNU-only tools (macOS has BSD userland).
# relpath <path> <base>: <path> relative to <base>; neither has to exist (GNU realpath -m --relative-to; symlinks resolved like git does).
relpath() { python3 -c 'import os,sys; print(os.path.relpath(os.path.realpath(sys.argv[1]), os.path.realpath(sys.argv[2])))' "$1" "$2"; }
# sha256 [file]: hex digest of a file or stdin.
sha256() { if command -v sha256sum >/dev/null; then sha256sum "$@"; else shasum -a 256 "$@"; fi | cut -d' ' -f1; }
# timeout: GNU coreutils; Homebrew installs it as gtimeout.
if ! command -v timeout >/dev/null; then
  if command -v gtimeout >/dev/null; then timeout() { gtimeout "$@"; }
  else timeout() { echo "claudex: needs timeout (GNU coreutils; on macOS: brew install coreutils)" >&2; return 127; }; fi
fi
