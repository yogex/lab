#!/usr/bin/env bash
# Project hook: production build of the app, started in the background for the DAST scan (CI only).
# The secret is a throwaway, generated here and masked before anything else runs.
set -euo pipefail
cd todo-cal
printf 'PAYLOAD_SECRET=%s\nDATABASE_URL=file:./data/zap.db\n' "$(openssl rand -hex 32)" > .env
mkdir -p data
set -a; . ./.env; set +a
echo "::add-mask::$PAYLOAD_SECRET"
pnpm migrate
pnpm build
nohup pnpm start -p 3000 > "${RUNNER_TEMP:-/tmp}/app.log" 2>&1 &
