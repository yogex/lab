#!/usr/bin/env bash
# Build and start the app against a throwaway SQLite database for e2e tests.
set -euo pipefail
PORT="${1:-3100}"
cd "$(dirname "$0")/.."
mkdir -p data
export DATABASE_URL="file:./data/e2e.db"
rm -f data/e2e.db
export PAYLOAD_SECRET="${PAYLOAD_SECRET:-$(openssl rand -hex 32)}"
# The e2e server is plain http://localhost, so the session cookie must not be `Secure` (F4 research.md R2).
export COOKIE_SECURE=0
pnpm payload migrate >/dev/null
if [ "${E2E_SKIP_BUILD:-0}" != "1" ]; then pnpm build >/dev/null; fi
exec env PORT="$PORT" pnpm start
