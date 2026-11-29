#!/usr/bin/env bash
# Plain checks that gate work before review. Same script runs locally (Archon) and in CI.
# Usage: scripts/checks.sh [out-dir]
# Writes <out-dir>/checks.json and one log per check; prints a summary; exit 1 if any check fails.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$ROOT/.checks}"
BASE="${CHECKS_BASE:-origin/master}"
mkdir -p "$OUT"
cd "$ROOT/todo-cal"

if [ ! -f .env ] && [ -z "${PAYLOAD_SECRET:-}" ]; then
  # Local secret, never committed (.env is gitignored).
  printf 'PAYLOAD_SECRET=%s\nDATABASE_URL=file:./data/dev.db\n' "$(openssl rand -hex 32)" > .env
fi
set -a; [ -f .env ] && . ./.env; set +a
mkdir -p data

results=()
fail=0
run() {
  local name="$1"; shift
  local start end status
  start=$(date +%s)
  if "$@" > "$OUT/$name.log" 2>&1; then status=pass; else status=fail; fail=1; fi
  end=$(date +%s)
  results+=("{\"check\":\"$name\",\"status\":\"$status\",\"seconds\":$((end-start))}")
  printf '%-10s %s (%ss)\n' "$name" "$status" "$((end-start))"
}

secret_scan() {
  cd "$ROOT"
  # 1. no env files tracked
  if git ls-files | grep -E '(^|/)\.env(\..+)?$' | grep -v '\.env\.example$'; then
    echo "tracked .env file found"; return 1
  fi
  # 2. gitleaks over commits on this branch plus the working tree of the app
  local range="$BASE..HEAD"
  git rev-parse -q --verify "$BASE" >/dev/null || range="HEAD"
  # The simulation now lives in a subfolder of a larger repo: scan commits from the repo top level.
  (cd "$(git rev-parse --show-toplevel)" && gitleaks git --no-banner --redact --log-opts="$range" .) || return 1
  gitleaks dir --no-banner --redact "$ROOT/todo-cal/src" || return 1
}

run install    pnpm install --frozen-lockfile
run typecheck  pnpm typecheck
run lint       pnpm lint
run unit       pnpm test:unit
run e2e        pnpm test:e2e
run secrets    secret_scan

# In CI the per-check logs are only in the artifact; print failing logs so the job log is enough.
if [ "${CI:-}" = "true" ]; then
  for r in "${results[@]}"; do
    case "$r" in *'"status":"fail"'*)
      n=$(echo "$r" | sed 's/.*"check":"\([^"]*\)".*/\1/')
      echo "::group::$n log (last 150 lines)"; tail -n 150 "$OUT/$n.log"; echo "::endgroup::";;
    esac
  done
fi

(IFS=,; echo "{\"ok\":$([ $fail = 0 ] && echo true || echo false),\"checks\":[${results[*]}]}") > "$OUT/checks.json"
cat "$OUT/checks.json"
exit $fail
