#!/usr/bin/env bash
# Build the reviewer's only input: issue, spec, decisions, plan, diff, checks, test edits.
# Usage: review-pack.sh <out-dir> <issue-file> <checks.json> [fix-base-sha]
# Exits 1 (and the ship node fails) if the base or fix-base comparison can't be made or the
# diff is empty: the reviewer must never approve a pack it couldn't see.
source "$(dirname "$0")/lib.sh"
out="${1:?out}"; issue="${2:?issue}"; checks="${3:?checks}"; fixbase="${4:-}"
feat="$(awk 'NR==1{print $2}' "$issue")"; spec="$CLAUDEX_ROOT/$("$(dirname "$0")/spec.sh" get "$feat")" || exit 1
rm -rf "$out"; mkdir -p "$out"
cp "$issue" "$out/issue.md"; cp "$checks" "$out/checks.json"
for f in spec.md plan.md decisions.md; do [ -f "$spec/$f" ] && cp "$spec/$f" "$out/$f"; done
excl=(); while IFS= read -r l; do excl+=(":(exclude,top)$l"); done < <(cfg ".lockfiles[]" | sed "s#^#$(git rev-parse --show-prefix)#")
excl+=(":(exclude)state")  # harness bookkeeping, not part of the change
die() { echo "review-pack: $*" >&2; exit 1; }
git rev-parse -q --verify "origin/$BASE_BRANCH^{commit}" >/dev/null || die "base ref origin/$BASE_BRANCH not found"
head="$(git rev-parse HEAD)" || die "no git HEAD"
git diff "origin/$BASE_BRANCH...HEAD" -- . "${excl[@]}" > "$out/diff.patch" || die "git diff against origin/$BASE_BRANCH failed"
[ -s "$out/diff.patch" ] || die "empty diff against origin/$BASE_BRANCH"
# Test files and test config (config test_config[], paths from the project folder) changed by
# fix or address rounds: the reviewer must rule on each.
if [ -n "$fixbase" ]; then
  pat='(^|/)(tests?|__tests__)/|\.(test|spec)\.'
  while IFS= read -r p; do [ -n "$p" ] && pat="$pat|(^|/)$(sed 's/[.[\*^$()+?{|]/\\&/g' <<<"$p")\$"; done < <(cfg '.test_config[]? // empty')
  git rev-parse -q --verify "$fixbase^{commit}" >/dev/null || die "fix base $fixbase not found"
  git merge-base --is-ancestor "$fixbase" HEAD || die "fix base $fixbase is not in this branch's history"
  changed="$(git diff --name-only "$fixbase..HEAD" -- .)" || die "git diff from fix base failed"
  grep -E "$pat" <<<"$changed" > "$out/fix-test-edits.txt" || true
else : > "$out/fix-test-edits.txt"; fi
printf 'Reviewed head: %s\nTest edits listed since: %s\n' "$head" "${fixbase:-n/a}" > "$out/head.txt"
jq -n --arg dir "$out" --arg head "$head" --arg fixbase "$fixbase" --argjson lines "$(( $(wc -l < "$out/diff.patch") ))" --argjson edits "$(( $(wc -l < "$out/fix-test-edits.txt") ))" '{dir:$dir,head:$head,fixbase:$fixbase,diff_lines:$lines,fix_test_edits:$edits}'
