#!/usr/bin/env bash
# Copy this harness into another repo folder and write starter files there.
# Usage: install.sh <target-folder>   (untested until PLAN.md Phase 5)
set -euo pipefail
src="$(cd "$(dirname "$0")" && pwd)"; dst="${1:?target folder}"
mkdir -p "$dst"; rm -rf "$dst/harness.new"; cp -r "$src" "$dst/harness.new"
rm -rf "$dst/harness.new/fixture/specs" && rm -rf "$dst/harness" && mv "$dst/harness.new" "$dst/harness"
mkdir -p "$dst/project/hooks" "$dst/.archon"
[ -f "$dst/project/claudex.json" ] || cp "$src/fixture/claudex.json" "$dst/project/claudex.json"
[ -e "$dst/.archon/workflows" ] || ln -s ../harness/archon/workflows "$dst/.archon/workflows"
(cd "$dst" && specify init --here --integration claude --script sh --non-interactive --ignore-agent-tools) >/dev/null
echo "installed harness $(cat "$src/VERSION") into $dst; edit project/claudex.json"
