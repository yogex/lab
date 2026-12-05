#!/usr/bin/env bash
# Every harness test in one run, for CI and local use. No network.
# Usage: tests/run-all.sh            shellcheck and archon validate are skipped when not installed,
#        CLAUDEX_STRICT=1 tests/run-all.sh   ...or fail when not installed (CI sets this on Linux).
set -uo pipefail
R="$(cd "$(dirname "$0")/.." && pwd)"; H="$R/harness"; rc=0
step() { echo; echo "== $1"; }
missing() { if [ "${CLAUDEX_STRICT:-}" = 1 ]; then echo "FAIL $1 not installed"; rc=1; else echo "skip $1 not installed"; fi; }

step "doctor (informational)"; "$H/scripts/doctor.sh" || true
step "selftest"; "$H/scripts/selftest.sh" | grep -v '^ok' || rc=1
[ "${PIPESTATUS[0]}" = 0 ] || rc=1
step "install test"; "$R/tests/install.sh" | grep -v '^ok' ; [ "${PIPESTATUS[0]}" = 0 ] || rc=1
step "extract test"
if command -v git-filter-repo >/dev/null; then "$R/tests/extract.sh" | grep -v '^ok'; [ "${PIPESTATUS[0]}" = 0 ] || rc=1
else missing git-filter-repo; fi
step "shellcheck"
if command -v shellcheck >/dev/null; then
  # Harness scripts only; vendor/ is third-party and kept as upstream ships it.
  shellcheck -S warning "$H"/*.sh "$H"/scripts/*.sh "$R"/tests/*.sh "$R"/extract.sh && echo "shellcheck: clean" || rc=1
else missing shellcheck; fi
step "archon validate (fixture config)"
if command -v archon >/dev/null; then
  t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
  (cd "$t" && git init -q . && "$H/install.sh" --no-speckit "$t" >/dev/null \
    && cp "$H/fixture/claudex.json" project/claudex.json && harness/scripts/render.sh >/dev/null \
    && ARCHON_TELEMETRY_DISABLED=1 archon validate workflows --workflow-source . > "$t/v.log" 2>&1) \
    && grep -q ", 0 with errors" "$t/v.log" && tail -1 "$t/v.log" || { cat "$t/v.log" 2>/dev/null; rc=1; }
else missing archon; fi
echo; [ "$rc" = 0 ] && echo "run-all: pass" || echo "run-all: FAIL"; exit $rc
