#!/usr/bin/env bash
# Extraction test: run extract.sh and check refs, trees and history.
# Usage: tests/extract.sh                     against a small fixture repo shaped like lab (no network)
#        tests/extract.sh <lab-repo> [branch]  against the real lab repo (path or URL), e.g. before a release
# Checks:
#   1. the result holds refs/heads/<branch> and no other ref (no lab tags or branches)
#   2. its HEAD tree is exactly the source's claudex-harness/ tree
#   3. the last harness before the move (orchestrator-sim-claudex/harness/) is a harness/ tree in the history
#   4. the source's first harness commit is in the history (same subject and harness/ tree)
set -uo pipefail
R="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
pass=0; fail=0
ok()  { pass=$((pass+1)); echo "ok   $1"; }
bad() { fail=$((fail+1)); echo "FAIL $1"; }
command -v git-filter-repo >/dev/null || { echo "extract test: git-filter-repo not installed" >&2; exit 3; }
g() { git -c user.email=t@t -c user.name=t "$@"; }

if [ $# -ge 1 ]; then src="$1"; br="${2:-master}"; fixture=""
else
  # A lab-shaped repo: harness in orchestrator-sim-claudex/, a lab-only commit with a lab tag, a second
  # branch, then the move to claudex-harness/ with an installed copy left in the old place.
  src="$tmp/lab"; br=master; fixture=1
  mkdir -p "$src" && cd "$src" && git init -q -b master . || exit 1
  mkdir -p orchestrator-sim-claudex/harness/scripts && echo 0.1.0 > orchestrator-sim-claudex/harness/VERSION
  echo 'echo hi' > orchestrator-sim-claudex/harness/scripts/a.sh; echo app > orchestrator-sim-claudex/app.txt
  g add -A && g commit -qm "harness: first (#37)"
  echo lab > lab.txt && g add -A && g commit -qm "lab only" && g tag lab-only-tag
  g branch other
  echo 0.2.0 > orchestrator-sim-claudex/harness/VERSION && g commit -qam "harness 0.2.0 (#71)"
  mkdir claudex-harness && g mv orchestrator-sim-claudex/harness claudex-harness/harness && echo "# claudex-harness" > claudex-harness/README.md
  g add -A && g commit -qm "move harness to claudex-harness/"
  cp -R claudex-harness/harness orchestrator-sim-claudex/harness && g add -A && g commit -qm "lab: pinned install"
  echo 0.3.0 > claudex-harness/harness/VERSION && cp claudex-harness/harness/VERSION orchestrator-sim-claudex/harness/VERSION
  g commit -qam "harness 0.3.0" && g tag v-lab-release
  cd - >/dev/null || exit 1
fi

out="$tmp/out"
log="$("$R/extract.sh" "$src" "$out" "$br" 2>&1)" || { echo "$log"; bad "extract.sh exits 0"; echo "extract test: $pass passed, $fail failed"; exit 1; }
ok "extract.sh exits 0 ($(grep "^extracted" <<<"$log"))"
s="$tmp/src"; git clone -q --no-local --single-branch --no-tags --branch "$br" "$src" "$s" || exit 1

refs="$(git -C "$out" for-each-ref --format='%(refname)')"
[ "$refs" = "refs/heads/$br" ] && ok "only refs/heads/$br (no tags, no other branches)" || bad "refs: $(tr '\n' ' ' <<<"$refs")"

want="$(git -C "$s" rev-parse "HEAD:claudex-harness")"; got="$(git -C "$out" rev-parse 'HEAD^{tree}')"
[ "$want" = "$got" ] && ok "HEAD tree equals the source's claudex-harness/ ($got)" || bad "HEAD tree $got, want $want"

# Every harness/ tree in the result, one "<tree> <subject>" per commit.
trees="$(git -C "$out" rev-list HEAD | while read -r c; do
  t="$(git -C "$out" rev-parse -q --verify "$c:harness" 2>/dev/null)" && echo "$t $(git -C "$out" log -1 --format=%s "$c")"; done)"
pre=""; while read -r c; do
  git -C "$s" cat-file -e "$c:claudex-harness/harness/VERSION" 2>/dev/null || { pre="$c"; break; }
done < <(git -C "$s" rev-list HEAD -- orchestrator-sim-claudex/harness)
if [ -z "$pre" ]; then bad "source has a harness commit before the move"
else
  t="$(git -C "$s" rev-parse "$pre:orchestrator-sim-claudex/harness")"
  if grep -q "^$t " <<<"$trees"; then ok "last pre-move harness (${pre:0:12}) is in the history"; else bad "last pre-move harness tree $t not found"; fi
fi

first="$(git -C "$s" rev-list --reverse --full-history HEAD -- orchestrator-sim-claudex/harness | sed -n 1p)"
fs="$(git -C "$s" log -1 --format=%s "$first")"
grep -qxF "$(git -C "$s" rev-parse "$first:orchestrator-sim-claudex/harness") $fs" <<<"$trees" \
  && ok "history reaches the first harness commit ($fs)" || bad "first harness commit (${first:0:12} $fs) not in the history"

if [ -n "$fixture" ]; then
  n="$(git -C "$out" rev-list --count HEAD)"
  [ "$n" = 4 ] && ok "fixture: lab-only and install-only commits pruned (4 kept)" || bad "fixture: $n commits kept, want 4"
  [ ! -e "$out/orchestrator-sim-claudex" ] && ok "fixture: no lab paths" || bad "fixture: lab paths left"
fi
echo "extract test: $pass passed, $fail failed"; [ "$fail" = 0 ]
