#!/usr/bin/env bash
# Archon wrapper: always runs in the given checkout, in place, telemetry off.
# Usage: run.sh <workflow> <checkout-dir> <message-file> [extra archon args]
#        run.sh approve|reject|attention|resume|abandon <run-id> [text]
export ARCHON_TELEMETRY_DISABLED=1 USER="${USER:-root}"
to="$(command -v timeout || command -v gtimeout)" || { echo "run.sh: needs timeout (GNU coreutils; on macOS: brew install coreutils)" >&2; exit 127; }
case "${1:?}" in
  approve|reject|attention|resume|abandon|get) exec "$to" -k 10s 7200s archon workflow "$@" ;;
esac
wf="$1"; dir="${2:?checkout}"; msg="${3:?message file}"; shift 3
# Workflows are rendered from harness/archon/templates with this checkout's config.
"$dir/harness/scripts/render.sh" >/dev/null || exit 1
cd "$dir" && { archon project add --folder "$dir" >/dev/null 2>&1 || true; } && exec "$to" -k 10s 7200s archon workflow run "$wf" --folder --no-worktree --cwd "$dir" "$@" "$(cat "$msg")"
