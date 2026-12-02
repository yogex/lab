#!/usr/bin/env bash
# Record a feature's state after a gate and commit it on the current branch.
# Usage: checkpoint.sh <feature> <state> <next-step>
# Updates state/<feature>.json in place: fields it doesn't set (such as harden) are kept.
source "$(dirname "$0")/lib.sh"
feat="${1:?feature}"; st="${2:?state}"; next="${3:?next}"
s="$CLAUDEX_ROOT/state"; mkdir -p "$s"
gaps_mid=$(grep -c '"id"' "$s/gaps.jsonl" 2>/dev/null || echo 0)
old="$(jq -c . "$s/$feat.json" 2>/dev/null || echo '{}')"
jq -n --argjson old "$old" --arg f "$feat" --arg st "$st" --arg next "$next" --arg sha "$(git rev-parse HEAD)" --arg br "$(git rev-parse --abbrev-ref HEAD)" --argjson gm "$gaps_mid" \
  '$old + {feature:$f,state:$st,next:$next,branch:$br,head:$sha,gaps_mid_build:$gm,at:(now|todate)}' > "$s/$feat.json.tmp" \
  && mv "$s/$feat.json.tmp" "$s/$feat.json"
git add "$s" >/dev/null 2>&1; git commit -q -m "checkpoint: $feat $st" -- "$s" 2>/dev/null || true
cat "$s/$feat.json"
