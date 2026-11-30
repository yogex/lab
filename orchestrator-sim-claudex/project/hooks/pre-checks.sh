#!/usr/bin/env bash
# Project hook: run before the checks, from the app folder.
# Generates a throwaway PAYLOAD_SECRET and a local SQLite path for this run. Never committed.
set -euo pipefail
if [ ! -f .env ]; then
  printf 'PAYLOAD_SECRET=%s\nDATABASE_URL=file:./data/dev.db\n' "$(openssl rand -hex 32)" > .env
fi
mkdir -p data
# Browsers for the pinned @playwright/test version (no-op when already installed).
pnpm exec playwright install chromium webkit >/dev/null
