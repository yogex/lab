#!/usr/bin/env bash
# Record a feature's state after a gate and commit it on the current branch.
# Usage: checkpoint.sh <feature> <state> <next-step>
source "$(dirname "$0")/lib.sh"
feat="${1:?feature}"; st="${2:?state}"; next="${3:?next}"
s="$CLAUDEX_ROOT/state"; mkdir -p "$s"
gaps_mid=$(grep -c '"id"' "$s/gaps.jsonl" 2>/dev/null || echo 0)
# Keep the spec folder recorded at design time (scripts/spec.sh).
spec_dir="$(jq -r '.spec_dir // empty' "$s/$feat.json" 2>/dev/null)"
jq -n --arg f "$feat" --arg st "$st" --arg next "$next" --arg sha "$(git rev-parse HEAD)" --arg br "$(git rev-parse --abbrev-ref HEAD)" --argjson gm "$gaps_mid" --arg sd "$spec_dir" \
  '{feature:$f,state:$st,next:$next,branch:$br,head:$sha,gaps_mid_build:$gm,at:(now|todate)} + (if $sd != "" then {spec_dir:$sd} else {} end)' > "$s/$feat.json"
git add "$s" >/dev/null 2>&1; git commit -q -m "checkpoint: $feat $st" -- "$s" 2>/dev/null || true
cat "$s/$feat.json"
