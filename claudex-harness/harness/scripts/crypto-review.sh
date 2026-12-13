#!/usr/bin/env bash
# Outside-review gate for crypto features (CONTRACTS.md, "Crypto, one-time codes and secrets").
# Usage: crypto-review.sh ci <pr> <base-sha> <head-sha>
# A PR needs an outside review when a feature state file it changes (state/*.json at the head) lists a data class in
# harden.crypto_review.classes (default: encryption, otp) under .risk.data_classes. Then it passes only when the PR has the
# label crypto-reviewed (an outside review was done) or crypto-review-deferred (the owner decided to defer; the scope goes in
# a PR comment), and GitHub's event log shows the owner (config `owner`) added it. Anyone else's label does not count; the engine
# never adds either. Fail closed: a PR, label or event list that can't be read fails the check.
# Exit: 0 pass (or not needed), 1 fail, 2 usage.
source "$(dirname "$0")/lib.sh"
[ "${1:-}" = ci ] || { echo "usage: crypto-review.sh ci <pr> <base-sha> <head-sha>" >&2; exit 2; }
pr="${2:?pr}"; base="${3:?base-sha}"; head="${4:?head-sha}"
top="$(git -C "$CLAUDEX_ROOT" rev-parse --show-toplevel)" || { echo "crypto-review: not a git repo" >&2; exit 1; }
prefix="$(git -C "$CLAUDEX_ROOT" rev-parse --show-prefix)"
mapfile -t classes < <(cfg '.harden.crypto_review.classes[]? // empty'); [ "${#classes[@]}" -gt 0 ] || classes=(encryption otp)
need=()
while IFS= read -r f; do [ -n "$f" ] || continue
  dc="$(git -C "$top" show "$head:$f" 2>/dev/null | jq -r '.risk.data_classes // [] | .[]' 2>/dev/null)" || continue
  for c in "${classes[@]}"; do grep -qx "$c" <<<"$dc" && { need+=("$f ($c)"); break; }; done
done < <(git -C "$top" diff --name-only "$base...$head" -- "${prefix}state/" 2>/dev/null | grep -E '\.json$' | grep -v '\.risk\.json$')
if [ "${#need[@]}" -eq 0 ]; then echo "crypto-review: not needed (no changed feature state lists ${classes[*]})"; exit 0; fi
printf 'crypto-review: needed for %s\n' "${need[*]}"
own="$(cfg '.owner // empty')"; [ -n "$own" ] || { echo "crypto-review: FAIL: config has no owner" >&2; exit 1; }
full="$(gh api 'repos/{owner}/{repo}' --jq .full_name 2>/dev/null)" && [ -n "$full" ] || { echo "crypto-review: FAIL: can't read the repository (fail closed)" >&2; exit 1; }
labels="$(gh api "repos/$full/issues/$pr/labels?per_page=100" --jq '.[].name' 2>/dev/null)" || { echo "crypto-review: FAIL: can't read the labels (fail closed)" >&2; exit 1; }
ev=""; for page in 1 2 3 4 5 6 7 8 9 10; do
  chunk="$(gh api "repos/$full/issues/$pr/events?per_page=100&page=$page" --jq '.[] | select(.event == "labeled") | [.label.name, .actor.login] | @tsv' 2>/dev/null)" || { echo "crypto-review: FAIL: can't read the label events (fail closed)" >&2; exit 1; }
  cnt="$(gh api "repos/$full/issues/$pr/events?per_page=100&page=$page" --jq 'length' 2>/dev/null)" || exit 1
  [ -n "$chunk" ] && ev="$ev$chunk"$'\n'
  [ "${cnt:-0}" -lt 100 ] && break
done
for l in crypto-reviewed crypto-review-deferred; do
  grep -qx "$l" <<<"$labels" || continue
  by="$(awk -F'\t' -v l="$l" '$1 == l { a = $2 } END { print a }' <<<"$ev")"
  if [ "$by" = "$own" ]; then echo "crypto-review: pass: $l added by $by"; exit 0; fi
  echo "crypto-review: $l was added by ${by:-unknown}, not the owner ($own): ignored" >&2
done
echo "crypto-review: FAIL: the owner has not added crypto-reviewed (after an outside review) or crypto-review-deferred (a recorded decision to defer)" >&2; exit 1
