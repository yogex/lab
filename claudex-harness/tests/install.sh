#!/usr/bin/env bash
# Install test: install the harness into scratch git repos and check what lands there.
# No network. Usage: tests/install.sh
set -uo pipefail
R="$(cd "$(dirname "$0")/.." && pwd)"; H="$R/harness"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
pass=0; fail=0
ok()  { pass=$((pass+1)); echo "ok   $1"; }
bad() { fail=$((fail+1)); echo "FAIL $1"; }
g() { git -c user.email=t@t -c user.name=t "$@"; }
repo() { mkdir -p "$1" && (cd "$1" && git init -q -b "$2" . && g commit -q --allow-empty -m init); }

# 1. Fresh install into a subfolder of a repo whose branch is "trunk".
repo "$tmp/r" trunk
out="$("$H/install.sh" --no-speckit "$tmp/r/app" 2>&1)"; rc=$?
[ "$rc" = 0 ] && ok "install: exits 0 (--no-speckit)" || bad "install: exits 0 (rc=$rc $out)"
d="$tmp/r/app"
for f in harness/VERSION project/claudex.json project/ISSUE_TEMPLATE.md AGENTS.md CLAUDE.md .archon/config.yaml .gitignore; do
  [ -e "$d/$f" ] || { bad "install: wrote $f"; continue; }; ok "install: wrote $f"
done
cmp -s "$H/VERSION" "$d/harness/VERSION" && ok "install: VERSION matches the source" || bad "install: VERSION matches the source"
jq -e '.project=="app" and .base_branch=="trunk" and .checks==[] and .app_dir=="."' "$d/project/claudex.json" >/dev/null \
  && ok "install: starter config has this project's name and branch, no checks" || bad "install: starter config ($(jq -c '{project,base_branch,checks,app_dir}' "$d/project/claudex.json"))"
! grep -rqE 'simulation/claudex|claudex-fixture|harness/fixture' "$d/project/claudex.json" \
  && ok "install: starter config has no fixture values" || bad "install: starter config has no fixture values"
ls "$d/.archon/workflows"/claudex-*.yaml >/dev/null 2>&1 && ! grep -rqE '(model|effort): *null|\{\{' "$d/.archon/workflows" \
  && ok "install: workflows rendered with no unset values" || bad "install: workflows rendered"
ls "$tmp/r/.github/workflows/"*.yml >/dev/null 2>&1 && grep -q "trunk" "$tmp/r/.github/workflows/"*.yml \
  && ok "install: CI workflows at the repo top level, on the base branch" || bad "install: CI workflows at the repo top level"
[ ! -e "$d/harness/fixture/node_modules" ] && [ ! -e "$d/harness/fixture/state" ] && ok "install: no fixture leftovers copied" || bad "install: no fixture leftovers copied"
(cd "$d" && CLAUDEX_ROOT="$d" "$d/harness/scripts/ci-render.sh" check >/dev/null 2>&1) && ok "install: ci-render check passes right after install" || bad "install: ci-render check passes right after install"

# 2. The starter config does not pass checks: the project must set its own.
out="$(CLAUDEX_ROOT="$d" "$d/harness/scripts/checks.sh" "$tmp/out" 2>&1)"; rc=$?
{ [ "$rc" = 2 ] && grep -q "no checks" <<<"$out"; } && ok "install: checks fail closed until checks[] is set" || bad "install: checks fail closed (rc=$rc $out)"

# 3. Re-run: harness/ is replaced, starter files are kept.
jq '.label="mine"' "$d/project/claudex.json" > "$tmp/c" && mv "$tmp/c" "$d/project/claudex.json"
echo "# local note" >> "$d/AGENTS.md"; echo junk > "$d/harness/stray"
"$H/install.sh" --no-speckit "$d" >/dev/null 2>&1; rc=$?
{ [ "$rc" = 0 ] && jq -e '.label=="mine"' "$d/project/claudex.json" >/dev/null && grep -q "local note" "$d/AGENTS.md"; } \
  && ok "re-install: keeps the project's files" || bad "re-install: keeps the project's files (rc=$rc)"
[ ! -e "$d/harness/stray" ] && ok "re-install: replaces harness/" || bad "re-install: replaces harness/"

# 4. The installed copy passes its own self-test away from the source.
out="$("$d/harness/scripts/selftest.sh" 2>&1)"; rc=$?
[ "$rc" = 0 ] && ok "installed: selftest passes ($(tail -1 <<<"$out"))" || bad "installed: selftest ($(grep FAIL <<<"$out" | head -5))"

# 5. Install at the repo root, where origin/HEAD names the default branch.
repo "$tmp/up" main; git clone -q "$tmp/up" "$tmp/cl" 2>/dev/null; (cd "$tmp/cl" && git checkout -q -b feature)
"$H/install.sh" --no-speckit "$tmp/cl" >/dev/null 2>&1; rc=$?
{ [ "$rc" = 0 ] && jq -e '.base_branch=="main" and .project=="cl"' "$tmp/cl/project/claudex.json" >/dev/null; } \
  && ok "install: base_branch from origin/HEAD, not the current branch" || bad "install: base_branch from origin/HEAD (rc=$rc)"

# 6. Preflight refusals leave nothing behind.
mkdir -p "$tmp/plain"; out="$("$H/install.sh" --no-speckit "$tmp/plain/x" 2>&1)"; rc=$?
{ [ "$rc" = 2 ] && grep -q "not inside a git repo" <<<"$out" && [ ! -e "$tmp/plain/x/harness" ]; } \
  && ok "install: refuses a folder outside git" || bad "install: refuses a folder outside git (rc=$rc $out)"
mkdir -p "$tmp/bin"; for t in bash env git jq python3 dirname mkdir basename; do ln -s "$(command -v "$t")" "$tmp/bin/$t"; done
repo "$tmp/ns" main
out="$(PATH="$tmp/bin" "$H/install.sh" "$tmp/ns/app" 2>&1)"; rc=$?
{ [ "$rc" = 2 ] && grep -q "specify" <<<"$out" && [ ! -e "$tmp/ns/app/harness" ]; } \
  && ok "install: without Spec Kit, refuses before copying unless --no-speckit" || bad "install: without Spec Kit (rc=$rc $out)"

# 7. .gitignore: the managed block is added to an existing file once, and ignores the generated paths.
repo "$tmp/gi" main; mkdir -p "$tmp/gi/app"; printf 'node_modules/\n' > "$tmp/gi/app/.gitignore"
"$H/install.sh" --no-speckit "$tmp/gi/app" >/dev/null 2>&1; "$H/install.sh" --no-speckit "$tmp/gi/app" >/dev/null 2>&1; rc=$?
{ [ "$rc" = 0 ] && grep -q '^node_modules/$' "$tmp/gi/app/.gitignore" && [ "$(grep -c '^# >>> claudex' "$tmp/gi/app/.gitignore")" = 1 ] \
  && git -C "$tmp/gi" check-ignore -q app/.archon/workflows/claudex-x.yaml && git -C "$tmp/gi" check-ignore -q app/state/forge/x.json \
  && ! git -C "$tmp/gi" check-ignore -q app/state/F1.json; } \
  && ok "install: .gitignore block added once, ignores rendered workflows and forge state" || bad "install: .gitignore block ($(cat "$tmp/gi/app/.gitignore"))"

# 8. An upgrade that doesn't render with the project's config replaces nothing.
cp -R "$H" "$tmp/newh"; rm -rf "$tmp/newh/fixture/node_modules" "$tmp/newh/fixture/state"; echo 9.9.9 > "$tmp/newh/VERSION"
jq 'del(.models.verify)' "$d/project/claudex.json" > "$tmp/c" && mv "$tmp/c" "$d/project/claudex.json"
v0="$(cat "$d/harness/VERSION")"; w0="$(cd "$d/.archon/workflows" && ls claudex-*.yaml | sha256sum 2>/dev/null || ls claudex-*.yaml | shasum -a 256)"
out="$("$tmp/newh/install.sh" --no-speckit "$d" 2>&1)"; rc=$?
w1="$(cd "$d/.archon/workflows" && ls claudex-*.yaml | sha256sum 2>/dev/null || ls claudex-*.yaml | shasum -a 256)"
{ [ "$rc" = 1 ] && grep -q "nothing replaced" <<<"$out" && [ "$(cat "$d/harness/VERSION")" = "$v0" ] && [ "$w0" = "$w1" ] \
  && [ ! -e "$d/harness.new" ] && [ ! -e "$d/harness.old" ] && cmp -s "$H/scripts/render.sh" "$d/harness/scripts/render.sh"; } \
  && ok "upgrade: a version that doesn't render keeps the installed version and workflows" || bad "upgrade: failed upgrade (rc=$rc $out)"

echo "install test: $pass passed, $fail failed"; [ "$fail" = 0 ]
