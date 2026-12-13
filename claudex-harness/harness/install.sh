#!/usr/bin/env bash
# Copy this harness into a folder of another git repo and write the starter files there.
# Usage: install.sh [--no-speckit] <target-folder>
#   --no-speckit  skip `specify init` (the design workflow then lacks the speckit-* skills until you run it)
# Re-running upgrades harness/ and leaves every starter file that already exists alone. An upgrade is
# staged in harness.new and validated against the project's config (the workflows must render) before it
# replaces harness/; if that fails, the installed harness and its rendered workflows stay as they were.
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

# Stage the engine. Smoke-test leftovers in the fixture are not copied.
old="none"; [ -f "$dst/harness/VERSION" ] && old="$(cat "$dst/harness/VERSION")"
stage="$dst/harness.new"; check="$(mktemp -d)"
trap 'rm -rf "$stage" "$check"' EXIT
rm -rf "$stage"; cp -R "$src" "$stage"
rm -rf "$stage/fixture/specs" "$stage/fixture/state" "$stage/fixture/node_modules"
find "$stage" -name __pycache__ -type d -prune -exec rm -rf {} +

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
# Ignore rules, as a managed block: added to an existing .gitignore, refreshed in place on reinstall.
block="$(printf '%s\n' '# >>> claudex (managed by harness/install.sh; edits inside this block are replaced)' \
  '# Rendered by harness/scripts/render.sh from the config; not committed.' '/.archon/workflows/' \
  '# Local state that is not a checkpoint.' '/state/forge/' \
  '# Codex effort for loop nodes, written per run by harness/scripts/codex-effort.sh.' '/.codex/' '# <<< claudex')"
gi="$dst/.gitignore"
if [ -f "$gi" ] && grep -q '^# >>> claudex' "$gi"; then
  python3 -c 'import re,sys; p,b=sys.argv[1],sys.argv[2]; s=open(p).read()
s=re.sub(r"(?ms)^# >>> claudex.*?^# <<< claudex\n?", lambda m: b+"\n", s); open(p,"w").write(s)' "$gi" "$block"
else
  { [ -s "$gi" ] && [ -n "$(tail -c1 "$gi")" ] && echo; [ -s "$gi" ] && echo; echo "$block"; } >> "$gi"; echo "updated .gitignore"
fi

# Validate the staged engine against this project's config before it replaces anything.
if ! out="$(CLAUDEX_ROOT="$dst" CLAUDEX_RENDER_DIR="$check" "$stage/scripts/render.sh" 2>&1)"; then
  echo "$out" >&2
  echo "install.sh: harness $(cat "$src/VERSION") does not render with $dst/project/claudex.json; nothing replaced (installed: $old)" >&2
  exit 1
fi
# Promote: swap the engine, then re-render (render.sh replaces the workflows only when it succeeds).
rm -rf "$dst/harness.old"; [ -d "$dst/harness" ] && mv "$dst/harness" "$dst/harness.old"
mv "$stage" "$dst/harness" && rm -rf "$dst/harness.old"

# CI at the repo's top level: checks, guard and DAST workflows rendered from harness/templates/ and the
# config (only the missing ones; re-render with harness/scripts/ci-render.sh write --force).
CLAUDEX_ROOT="$dst" "$dst/harness/scripts/ci-render.sh" write

# Spec Kit skills and scripts (the design workflow uses speckit-specify and speckit-clarify).
[ "$speckit" = 0 ] || [ -d "$dst/.specify" ] || (cd "$dst" && specify init --here --force --integration claude --script sh --non-interactive --ignore-agent-tools) >/dev/null

"$dst/harness/scripts/render.sh" >/dev/null
echo "installed harness $(cat "$src/VERSION") into $dst (was: $old). Next: edit project/claudex.json and AGENTS.md, then run one feature (see harness/FIRST-FEATURE.md)."
