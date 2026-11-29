#!/usr/bin/env bash
set -uo pipefail
umask 077
root=$(cd "$(dirname "$0")/.." && pwd)
repo=$(git -C "$root" rev-parse --show-toplevel)
out=$(realpath -m "${1:-$root/.checks}")
mkdir -p "$out"
db=$(mktemp -d)
trap 'rm -rf -- "$db"' EXIT
export PAYLOAD_SECRET="$(openssl rand -hex 32)"
export NEXT_TELEMETRY_DISABLED=1
export CI=1
cd "$root/todo-cal"

failed=0
results=()
record() {
  results+=("$(jq -nc --arg name "$1" --arg status "$2" --argjson seconds "$3" '{name:$name,status:$status,seconds:$seconds}')")
  printf '%s %s (%ss)\n' "$1" "$2" "$3"
}
run() {
  local name=$1 start end code
  shift
  start=$(date +%s)
  timeout -k 5s 230s "$@" </dev/null >"$out/$name.log" 2>&1
  code=$?
  end=$(date +%s)
  if (( code == 0 )); then
    record "$name" pass "$((end-start))"
  else
    record "$name" fail "$((end-start))"
    failed=1
  fi
  return "$code"
}

unit() {
  export DATABASE_URL="file:$db/unit.sqlite"
  npm run payload -- migrate && npm run test:unit
}
e2e() {
  export DATABASE_URL="file:$db/e2e.sqlite"
  npm run payload -- migrate && npm run build && npm run test:e2e -- --repeat-each=2 --reporter=line,json
}
secrets() {
  cd "$repo" || return
  if git ls-files -- orchestrator-sim-codex | rg '(^|/)(\.env($|\.)|.*\.(db|sqlite)([-.]|$))' -q; then
    echo 'A prohibited tracked environment or database file was found.'
    return 1
  fi
  local base="${CHECKS_BASE:-origin/master}" scan
  git rev-parse --verify "$base^{commit}" >/dev/null || return
  gitleaks git --no-banner --redact=100 --log-opts="$base..HEAD -- orchestrator-sim-codex .github/workflows/orchestrator-sim-codex.yml" . || return
  scan="$db/tracked"
  mkdir -p "$scan"
  git ls-files -c -o --exclude-standard -z -- orchestrator-sim-codex .github/workflows/orchestrator-sim-codex.yml |
    tar -c --null -T - | tar -x -C "$scan" || return
  gitleaks dir --no-banner --redact=100 "$scan"
}
export -f unit e2e secrets
export db repo
export PLAYWRIGHT_JSON_OUTPUT_FILE="$out/playwright.json"
if run install npm ci --no-audit --no-fund; then
  run typecheck npm run typecheck
  run lint npm run lint
  run unit bash -e -c unit
  run e2e bash -e -c e2e
else
  for name in typecheck lint unit e2e; do record "$name" blocked 0; done
fi
run secrets bash -eo pipefail -c secrets
for item in "${results[@]}"; do
  name=$(jq -r .name <<<"$item")
  if [[ "$(jq -r .status <<<"$item")" == fail ]]; then
    printf '\n--- %s ---\n' "$name"
    tail -60 "$out/$name.log"
  fi
done
printf '%s\n' "${results[@]}" |
  jq -s --argjson ok "$([[ $failed == 0 ]] && echo true || echo false)" '{ok:$ok,checks:.}' >"$out/checks.json"
exit "$failed"
