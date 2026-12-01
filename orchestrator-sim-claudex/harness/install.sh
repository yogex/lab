#!/usr/bin/env bash
# Copy this harness into a folder of another git repo and write the starter files there.
# Usage: install.sh <target-folder>
# Re-running upgrades harness/ and leaves every starter file that already exists alone.
set -euo pipefail
src="$(cd "$(dirname "$0")" && pwd)"; dst="${1:?target folder}"
mkdir -p "$dst"; dst="$(cd "$dst" && pwd)"
top="$(git -C "$dst" rev-parse --show-toplevel 2>/dev/null)" || { echo "install.sh: $dst is not inside a git repo" >&2; exit 2; }
prefix="$(git -C "$dst" rev-parse --show-prefix)"; prefix="${prefix%/}"

# The engine. Smoke-test leftovers in the fixture are not copied.
rm -rf "$dst/harness.new"; cp -r "$src" "$dst/harness.new"
rm -rf "$dst/harness.new/fixture/specs" "$dst/harness.new/fixture/state"
rm -rf "$dst/harness" && mv "$dst/harness.new" "$dst/harness"

# Starter files, written only when missing.
put() { [ -e "$2" ] || { mkdir -p "$(dirname "$2")"; cp "$1" "$2"; echo "wrote ${2#$dst/}"; }; }
put "$src/templates/claudex.json" "$dst/project/claudex.json"
put "$src/templates/ISSUE_TEMPLATE.md" "$dst/project/ISSUE_TEMPLATE.md"
put "$src/templates/AGENTS.md" "$dst/AGENTS.md"
[ -e "$dst/CLAUDE.md" ] || { echo "@AGENTS.md" > "$dst/CLAUDE.md"; echo "wrote CLAUDE.md"; }
mkdir -p "$dst/project/hooks" "$dst/.archon/workflows"
[ -e "$dst/.archon/config.yaml" ] || { printf '# Archon project config. Workflows are rendered by harness/scripts/render.sh.\nworktree:\n  initSubmodules: false\n' > "$dst/.archon/config.yaml"; echo "wrote .archon/config.yaml"; }
[ -e "$dst/.gitignore" ] || { printf '# Rendered by harness/scripts/render.sh from the config; not committed.\n/.archon/workflows/\n# Local state that is not a checkpoint.\n/state/forge/\n' > "$dst/.gitignore"; echo "wrote .gitignore"; }

# CI: the same checks script as local runs, at the repo's top level.
name="claudex${prefix:+-$(tr '/' '-' <<<"$prefix")}"; ci="$top/.github/workflows/$name.yml"
if [ ! -e "$ci" ]; then
  mkdir -p "$(dirname "$ci")"
  sed -e "s#{{NAME}}#$name#g" -e "s#{{DIR}}#${prefix:-.}#g" -e "s#{{PATHS}}#${prefix:+$prefix/}**#g" \
    "$src/templates/ci.yml" > "$ci"; echo "wrote ${ci#$top/}"
fi

# Spec Kit skills and scripts (the design workflow uses speckit-specify and speckit-clarify).
[ -d "$dst/.specify" ] || (cd "$dst" && specify init --here --force --integration claude --script sh --non-interactive --ignore-agent-tools) >/dev/null

"$dst/harness/scripts/render.sh" >/dev/null
echo "installed harness $(cat "$src/VERSION") into $dst. Next: edit project/claudex.json and AGENTS.md, then run F0 (see harness/README.md)."
