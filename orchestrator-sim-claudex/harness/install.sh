#!/usr/bin/env bash
# Copy this harness into a folder of another git repo and write the starter files there.
# Usage: install.sh [--no-speckit] <target-folder>
#   --no-speckit  skip `specify init` (the design workflow then lacks the speckit-* skills until you run it)
# Re-running upgrades harness/ and leaves every starter file that already exists alone.
set -euo pipefail
speckit=1; [ "${1:-}" = --no-speckit ] && { speckit=0; shift; }
src="$(cd "$(dirname "$0")" && pwd)"; dst="${1:?usage: install.sh [--no-speckit] <target-folder>}"
die() { echo "install.sh: $*" >&2; exit 2; }

# Preflight: fail before touching the target.
[ "${BASH_VERSINFO[0]}" -ge 4 ] || die "needs bash 4 or newer (this is $BASH_VERSION); run $src/scripts/doctor.sh"
for t in git jq python3; do command -v "$t" >/dev/null || die "needs $t; run $src/scripts/doctor.sh"; done
mkdir -p "$dst"; dst="$(cd "$dst" && pwd)"
git -C "$dst" rev-parse --show-toplevel >/dev/null 2>&1 || die "$dst is not inside a git repo"
case "$dst/" in "$src/"*) die "target $dst is inside the harness source $src" ;; esac
if [ "$speckit" = 1 ] && [ ! -d "$dst/.specify" ] && ! command -v specify >/dev/null; then
  die "needs Spec Kit's specify (see bootstrap.sh), or pass --no-speckit"
fi

# The engine. Smoke-test leftovers in the fixture are not copied.
rm -rf "$dst/harness.new"; cp -r "$src" "$dst/harness.new"
rm -rf "$dst/harness.new/fixture/specs" "$dst/harness.new/fixture/state" "$dst/harness.new/fixture/node_modules"
rm -rf "$dst/harness" && mv "$dst/harness.new" "$dst/harness"

# Starter files, written only when missing.
put() { [ -e "$2" ] || { mkdir -p "$(dirname "$2")"; cp "$1" "$2"; echo "wrote ${2#$dst/}"; }; }
# The starter config gets this project's name and the repo's default branch; checks[] stays empty, so
# checks.sh fails until the project sets its own.
if [ ! -e "$dst/project/claudex.json" ]; then
  base="$(git -C "$dst" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null)" && base="${base#origin/}" \
    || base="$(git -C "$dst" symbolic-ref -q --short HEAD 2>/dev/null)" || base=main
  mkdir -p "$dst/project"
  jq --arg p "$(basename "$dst")" --arg b "$base" '.project = $p | .base_branch = $b' "$src/templates/claudex.json" > "$dst/project/claudex.json"
  echo "wrote project/claudex.json (project $(basename "$dst"), base_branch $base)"
fi
put "$src/templates/ISSUE_TEMPLATE.md" "$dst/project/ISSUE_TEMPLATE.md"
put "$src/templates/AGENTS.md" "$dst/AGENTS.md"
[ -e "$dst/CLAUDE.md" ] || { echo "@AGENTS.md" > "$dst/CLAUDE.md"; echo "wrote CLAUDE.md"; }
mkdir -p "$dst/project/hooks" "$dst/.archon/workflows"
[ -e "$dst/.archon/config.yaml" ] || { printf '# Archon project config. Workflows are rendered by harness/scripts/render.sh.\nworktree:\n  initSubmodules: false\n' > "$dst/.archon/config.yaml"; echo "wrote .archon/config.yaml"; }
[ -e "$dst/.gitignore" ] || { printf '# Rendered by harness/scripts/render.sh from the config; not committed.\n/.archon/workflows/\n# Local state that is not a checkpoint.\n/state/forge/\n' > "$dst/.gitignore"; echo "wrote .gitignore"; }

# CI at the repo's top level: checks, guard and DAST workflows rendered from harness/templates/ and the
# config (only the missing ones; re-render with harness/scripts/ci-render.sh write --force).
CLAUDEX_ROOT="$dst" "$dst/harness/scripts/ci-render.sh" write

# Spec Kit skills and scripts (the design workflow uses speckit-specify and speckit-clarify).
[ "$speckit" = 0 ] || [ -d "$dst/.specify" ] || (cd "$dst" && specify init --here --force --integration claude --script sh --non-interactive --ignore-agent-tools) >/dev/null

"$dst/harness/scripts/render.sh" >/dev/null
echo "installed harness $(cat "$src/VERSION") into $dst. Next: edit project/claudex.json and AGENTS.md, then run F0 (see harness/README.md)."
