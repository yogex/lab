#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
output=$1
chrome=$(command -v chromium || command -v google-chrome)
temp=$(mktemp -d)
server=
cleanup() {
  if [[ -n "$server" ]]; then kill "$server" 2>/dev/null || true; wait "$server" 2>/dev/null || true; fi
  rm -rf -- "$temp"
}
trap cleanup EXIT
export DATABASE_URL="file:$temp/lighthouse.sqlite" PAYLOAD_SECRET="$(openssl rand -hex 32)"
export NEXT_TELEMETRY_DISABLED=1
cd "$root/todo-cal"
timeout 30s npm run payload -- migrate </dev/null >"$temp/migrate.log" 2>&1
timeout -k 5s 115s npm run start -- --hostname 127.0.0.1 --port 3396 </dev/null >"$temp/server.log" 2>&1 &
server=$!
base=http://127.0.0.1:3396
for attempt in {1..12}; do
  if curl --noproxy 127.0.0.1 -fsS --max-time 3 -o /dev/null "$base"; then
    timeout -k 5s 75s npx --yes lighthouse@12.8.2 "$base/" --chrome-path="$chrome" \
      --chrome-flags='--headless --no-sandbox' --only-categories=performance,accessibility \
      --output=json --output-path="$temp/report.json" --quiet </dev/null >"$temp/lighthouse.log" 2>&1
    jq '{page:"/",form:"mobile",perf:.categories.performance.score,a11y:.categories.accessibility.score}' "$temp/report.json" >"$output"
    exit
  fi
  if ! kill -0 "$server" 2>/dev/null; then break; fi
  sleep 1
done
exit 1
