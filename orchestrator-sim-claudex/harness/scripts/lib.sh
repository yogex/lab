#!/usr/bin/env bash
# Shared helpers. Source from any harness script.
#   CLAUDEX_ROOT   folder that holds harness/ and the project (default: parent of harness/)
#   CLAUDEX_CONFIG config file, relative to CLAUDEX_ROOT or absolute (default: project/claudex.json)
set -uo pipefail
HARNESS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLAUDEX_ROOT="${CLAUDEX_ROOT:-$(cd "$HARNESS_DIR/.." && pwd)}"
CLAUDEX_CONFIG="${CLAUDEX_CONFIG:-project/claudex.json}"
case "$CLAUDEX_CONFIG" in /*) CFG="$CLAUDEX_CONFIG" ;; *) CFG="$CLAUDEX_ROOT/$CLAUDEX_CONFIG" ;; esac
[ -f "$CFG" ] || { echo "claudex: config not found: $CFG" >&2; exit 2; }
cfg() { jq -r "$1" "$CFG"; }
cfg_json() { jq -c "$1" "$CFG"; }
APP_DIR="$CLAUDEX_ROOT/$(cfg .app_dir)"
SPEC_DIR="$CLAUDEX_ROOT/$(cfg .spec_dir)"
BASE_BRANCH="$(cfg .base_branch)"
# Newest feature spec folder (Spec Kit numbers them).
latest_spec() { ls -d "$SPEC_DIR"/*/ 2>/dev/null | sort | tail -1 | sed 's#/$##'; }
