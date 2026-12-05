#!/usr/bin/env bash
# Layer 1 verifier: check the reviewer's claims against the repo, with no model.
# Usage: verify-claims.sh <review-dir> <review.json> <reviewed-head-sha>
#   review-dir   the pack the reviewer saw (fix-test-edits.txt)
#   review.json  the reviewer's output (verdict contract: ac[], test_edit_rulings[])
# Prints {ok, contradicted, unverified, claims: [{kind, claim, status, reason}]}.
# ok is false when any claim is contradicted. Exits 1 (and the gate fails closed) when an
# input is missing or unreadable.
#
# Checks:
#   ac, status met   the evidence cites a file path; every cited path exists at the reviewed
#                    head; every "double-quoted" name is found in a cited test file.
#   test edits       every file in fix-test-edits.txt has a ruling; every ruling names a
#                    listed file. Paths match when one ends with the other.
# Statuses: verified, unverified (nothing to check against), contradicted (the repo says
# otherwise). Partial and missing criteria are the reviewer's own findings and are skipped.
source "$(dirname "$0")/lib.sh"
dir="${1:?review-dir}"; rev="${2:?review.json}"; head="${3:?reviewed head}"
die() { echo "verify-claims: $*" >&2; exit 1; }
[ -f "$dir/fix-test-edits.txt" ] || die "missing $dir/fix-test-edits.txt"
jq -e 'type == "object" and (.ac|type) == "array"' "$rev" >/dev/null 2>&1 || die "unreadable review output: $rev"
top="$(git rev-parse --show-toplevel)" || die "not in a git repo"
git rev-parse -q --verify "$head^{commit}" >/dev/null || die "unknown head $head"
# Prefixes a cited path may be relative to: repo root, harness root, app folder.
pre_root="$(realpath --relative-to="$top" "$CLAUDEX_ROOT")"; pre_app="$(realpath --relative-to="$top" "$APP_DIR")"
resolve() { # print the repo-root path of a cited path at the reviewed head, or nothing
  local p="${1#./}" c
  for c in "$p" "$pre_root/$p" "$pre_app/$p"; do
    c="${c#./}"; git -C "$top" cat-file -e "$head:$c" 2>/dev/null && { echo "$c"; return; }
  done
}
is_test() { grep -qE '(^|/)(tests?|__tests__)/|\.(test|spec)\.' <<<"$1"; }
row() { jq -nc --arg k "$1" --arg c "$2" --arg s "$3" --arg r "$4" '{kind:$k,claim:$c,status:$s,reason:$r}'; }

rows=()
while IFS= read -r a; do
  crit="$(jq -r '.ac' <<<"$a")"; ev="$(jq -r '.evidence // ""' <<<"$a")"
  mapfile -t paths < <(grep -oE '[A-Za-z0-9_@.-]+(/[A-Za-z0-9_@.-]+)*\.[A-Za-z][A-Za-z0-9]*' <<<"$ev" | grep -E '/|\.(test|spec)\.' | sort -u)
  if [ "${#paths[@]}" = 0 ]; then rows+=("$(row ac "$crit" unverified "evidence cites no file path")"); continue; fi
  missing=(); tests=()
  for p in "${paths[@]}"; do r="$(resolve "$p")"; if [ -z "$r" ]; then missing+=("$p"); elif is_test "$r"; then tests+=("$r"); fi; done
  if [ "${#missing[@]}" -gt 0 ]; then rows+=("$(row ac "$crit" contradicted "cited file not at reviewed head: ${missing[*]}")"); continue; fi
  mapfile -t names < <(grep -oE '"[^"]{3,}"' <<<"$ev" | sed 's/^"//; s/"$//')
  if [ "${#names[@]}" -gt 0 ] && [ "${#tests[@]}" = 0 ]; then
    rows+=("$(row ac "$crit" unverified "names a test but cites no test file")"); continue; fi
  lost=()
  for n in "${names[@]}"; do
    found=; for t in "${tests[@]}"; do git -C "$top" show "$head:$t" | grep -qF -- "$n" && { found=1; break; }; done
    [ -n "$found" ] || lost+=("\"$n\"")
  done
  if [ "${#lost[@]}" -gt 0 ]; then rows+=("$(row ac "$crit" contradicted "test name not in cited test file: ${lost[*]}")")
  elif [ "${#tests[@]}" = 0 ]; then rows+=("$(row ac "$crit" unverified "cites files but no test file")")
  else rows+=("$(row ac "$crit" verified "cited files exist${names:+; test names found}")"); fi
done < <(jq -c '.ac[] | select(.status == "met")' "$rev")

# Test-edit rulings. Suffix match, because the pack lists repo-root paths and the reviewer may
# shorten them.
same() { [ "$1" = "$2" ] || [[ "$1" == */"$2" ]] || [[ "$2" == */"$1" ]]; }
mapfile -t edits < <(grep -v '^$' "$dir/fix-test-edits.txt")
mapfile -t ruled < <(jq -r '.test_edit_rulings[]? | .file' "$rev")
for e in "${edits[@]}"; do
  hit=; for f in "${ruled[@]}"; do same "$e" "$f" && { hit=1; break; }; done
  if [ -n "$hit" ]; then rows+=("$(row test_edit "$e" verified "ruled on")")
  else rows+=("$(row test_edit "$e" contradicted "test edit has no ruling")"); fi
done
for f in "${ruled[@]}"; do
  hit=; for e in "${edits[@]}"; do same "$e" "$f" && { hit=1; break; }; done
  [ -n "$hit" ] || rows+=("$(row test_edit "$f" unverified "ruling names a file not in fix-test-edits.txt")")
done

printf '%s\n' "${rows[@]}" | jq -sc '{ok: (map(select(.status == "contradicted")) | length == 0),
  contradicted: (map(select(.status == "contradicted")) | length),
  unverified: (map(select(.status == "unverified")) | length), claims: .}'
