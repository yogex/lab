#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
test "${SIM_STATE:-}" != ''
export SIM_STATE=$(realpath -m "$SIM_STATE")
export ARCHON_TELEMETRY_DISABLED=1
export GH_PROMPT_DISABLED=1
export CODEX_BIN_PATH="${CODEX_BIN_PATH:-$(command -v codex)}"
cd "$root"
case "$1" in
  run)
    workflow=$2
    shift 2
    workspace=(--folder --no-worktree)
    for flag in "$@"; do
      if [[ "$flag" == --dry-run ]]; then workspace=(--workflow-source "$root"); fi
    done
    timeout -k 10s 1200s archon workflow run "$workflow" "${workspace[@]}" --cwd "$root" "$@"
    ;;
  approve|reject|resume|attention|get)
    timeout -k 10s 1200s archon workflow "$@"
    ;;
  *)
    echo 'Usage: SIM_STATE=path scripts/archon.sh run workflow | approve run-id | reject run-id | resume run-id' >&2
    exit 2
    ;;
esac
