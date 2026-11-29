#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
app=$(realpath "$1")
out=$(realpath -m "$2")
variant=$3
port="${SCREENSHOT_PORT:-3394}"
temp=$(mktemp -d)
server=
cleanup() {
  if [[ -n "$server" ]]; then kill "$server" 2>/dev/null || true; wait "$server" 2>/dev/null || true; fi
  rm -rf -- "$temp"
}
trap cleanup EXIT
export DATABASE_URL="file:$temp/screenshots.sqlite" PAYLOAD_SECRET="$(openssl rand -hex 32)"
export NEXT_TELEMETRY_DISABLED=1 CI=1
cd "$app"
timeout -k 5s 80s npm run payload -- migrate </dev/null >"$temp/migrate.log" 2>&1
if [[ "${SCREENSHOT_REUSE_BUILD:-0}" != 1 ]]; then
  timeout -k 5s 160s npm run build </dev/null >"$temp/build.log" 2>&1
fi
test -f .next/BUILD_ID
timeout -k 5s 105s npm run start -- --hostname 127.0.0.1 --port "$port" </dev/null >"$temp/server.log" 2>&1 &
server=$!
base="http://127.0.0.1:$port"
for attempt in {1..15}; do
  if curl --noproxy 127.0.0.1 -fsS --max-time 3 -o /dev/null "$base"; then
    timeout -k 5s 80s node "$root/scripts/screenshots.mjs" "$app" "$base" "$out" "$variant"
    exit
  fi
  if ! kill -0 "$server" 2>/dev/null; then break; fi
  sleep 1
done
printf '%s production server never became ready\n' "$variant" >&2
exit 1
