#!/usr/bin/env bash
# Archon wrapper: always runs in the given checkout, in place, telemetry off.
# Usage: run.sh <workflow> <checkout-dir> <message-file> [extra archon args]
#        run.sh approve|reject|attention|resume|abandon <run-id> [text]
export ARCHON_TELEMETRY_DISABLED=1 USER="${USER:-root}"
case "${1:?}" in
  approve|reject|attention|resume|abandon|get) exec timeout -k 10s 7200s archon workflow "$@" ;;
esac
wf="$1"; dir="${2:?checkout}"; msg="${3:?message file}"; shift 3
cd "$dir" && exec timeout -k 10s 7200s archon workflow run "$wf" --folder --no-worktree --cwd "$dir" "$@" "$(cat "$msg")"
