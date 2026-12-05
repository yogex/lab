#!/usr/bin/env bash
# Report which tools the harness needs and which are missing. Does not need a config.
# Usage: doctor.sh [--quiet]   exit 0 when every required tool is present, 1 otherwise.
# Required: the scripts fail without them. Optional: only the named features need them.
q="${1:-}"; miss=0
say() { [ "$q" = --quiet ] || echo "$@"; }
have() { command -v "$1" >/dev/null 2>&1; }
need() { # tool, why
  if have "$1"; then say "ok       $1"; else echo "MISSING  $1: $2" >&2; miss=1; fi
}
want() { if have "$1"; then say "ok       $1"; else say "optional $1 not found: $2"; fi; }

if [ "${BASH_VERSINFO[0]}" -ge 4 ]; then say "ok       bash $BASH_VERSION"
else echo "MISSING  bash 4+: this is $BASH_VERSION (on macOS: brew install bash, then put it first on PATH)" >&2; miss=1; fi
need git "every script"
need jq "reads the config"
need python3 "relpath, metrics, scorecard, judge packs"
need curl "lighthouse, nudge"
if have sha256sum || have shasum; then say "ok       sha256 (sha256sum or shasum)"
else echo "MISSING  sha256sum or shasum: threat-model and verify-gate digests" >&2; miss=1; fi
if have timeout || have gtimeout; then say "ok       timeout"
else echo "MISSING  timeout: run.sh and verify-base.sh (GNU coreutils; on macOS: brew install coreutils)" >&2; miss=1; fi
need gitleaks "the secrets check in checks.sh"
want archon "running the workflows (run.sh, render.sh validation)"
want specify "install.sh (Spec Kit skills); skip with install.sh --no-speckit"
want gh "forge.sh against GitHub (offline mode works without it)"
want codex "the build and verify steps"
want claude "the spec, plan and review steps"
want node "the fixture tests in selftest.sh"
want npx "lighthouse.sh"
want shellcheck "linting the harness scripts"
exit $miss
