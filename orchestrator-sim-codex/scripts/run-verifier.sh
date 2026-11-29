#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
lock=16ac6745a9da0d5d5ca89b21a146d1c1652d02d8
digest=073efdc81edc6bca733825c3512c0eefbc402bd212ae62446136c3addf8a85aa
prompt="$root/verification/VERIFIER_PROMPT.md"
git -C "$root" diff --exit-code "$lock" HEAD -- verification/VERIFIER_PROMPT.md
git -C "$root" diff --exit-code HEAD -- verification/VERIFIER_PROMPT.md
printf '%s  %s\n' "$digest" "$prompt" | sha256sum --check >&2
test -z "$(git -C "$root" status --porcelain)"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cd "$work"
command=$(command -v python3)
runner=$(python3 -c 'import json,sys; print(json.dumps(sys.argv[1]))' "$root/scripts/verifier-tools.py")
timeout -k 5s 420s codex exec --json --ephemeral --ignore-user-config \
  --disable shell_tool --disable unified_exec --disable multi_agent --disable multi_agent_v2 \
  --disable enable_mcp_apps --sandbox read-only --skip-git-repo-check \
  -c 'web_search="disabled"' -c "mcp_servers.verifier.command=\"$command\"" \
  -c "mcp_servers.verifier.args=[$runner]" - <"$prompt"
