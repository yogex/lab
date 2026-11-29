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
# F4 AC3/AC6: one pre-F4-style todo with no owner (written to data/e2e-ownerless.json).
rm -f data/e2e-ownerless.json
NODE_ENV=production pnpm payload run scripts/seed-ownerless.ts >/dev/null
if [ "${E2E_SKIP_BUILD:-0}" != "1" ]; then pnpm build >/dev/null; fi
exec env PORT="$PORT" pnpm start
