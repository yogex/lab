#!/usr/bin/env bash
# Project hook: CI toolchain, run from the project folder before a job's checks.
# CLAUDEX_CI_JOB is "app", "dast", or an own-job check name (project/claudex.json ci.own_jobs).
set -euo pipefail
npm install -g pnpm@10.28.0 >/dev/null
case "${CLAUDEX_CI_JOB:-}" in
  semgrep) pipx install semgrep==1.188.0 ;;
  app) cd todo-cal && pnpm install --frozen-lockfile && sudo env "PATH=$PATH" pnpm exec playwright install-deps chromium webkit ;;
  dast) cd todo-cal && pnpm install --frozen-lockfile ;;
esac
