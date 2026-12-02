#!/usr/bin/env bash
# Build the reviewer's only input: issue, spec, decisions, plan, diff, checks, test edits.
# Usage: review-pack.sh <out-dir> <issue-file> <checks.json> [fix-base-sha]
source "$(dirname "$0")/lib.sh"
out="${1:?out}"; issue="${2:?issue}"; checks="${3:?checks}"; fixbase="${4:-}"
rm -rf "$out"; mkdir -p "$out"; spec="$(latest_spec)"
cp "$issue" "$out/issue.md"; cp "$checks" "$out/checks.json"
for f in spec.md plan.md decisions.md; do [ -f "$spec/$f" ] && cp "$spec/$f" "$out/$f"; done
excl=(); while IFS= read -r l; do excl+=(":(exclude,top)$l"); done < <(cfg ".lockfiles[]" | sed "s#^#$(git rev-parse --show-prefix)#")
excl+=(":(exclude)state")  # harness bookkeeping, not part of the change
git diff "origin/$BASE_BRANCH...HEAD" -- . "${excl[@]}" > "$out/diff.patch"
# Test files and test config (config test_config[], paths from the project folder) changed by
# fix or address rounds: the reviewer must rule on each.
if [ -n "$fixbase" ]; then
  pat='(^|/)(tests?|__tests__)/|\.(test|spec)\.'
  while IFS= read -r p; do [ -n "$p" ] && pat="$pat|(^|/)$(sed 's/[.[\*^$()+?{|]/\\&/g' <<<"$p")\$"; done < <(cfg '.test_config[]? // empty')
  git diff --name-only "$fixbase..HEAD" -- . | grep -E "$pat" > "$out/fix-test-edits.txt" || true
else : > "$out/fix-test-edits.txt"; fi
jq -n --arg dir "$out" --argjson lines "$(wc -l < "$out/diff.patch")" --argjson edits "$(wc -l < "$out/fix-test-edits.txt")" '{dir:$dir,diff_lines:$lines,fix_test_edits:$edits}'
