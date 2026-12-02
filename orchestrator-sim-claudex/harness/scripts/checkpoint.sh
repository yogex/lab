#!/usr/bin/env bash
# Record a feature's state after a gate and commit it on the current branch.
# Usage: checkpoint.sh <feature> <state> <next-step>
# Updates state/<feature>.json in place: fields it doesn't set (such as harden) are kept.
# State "built" also records postbuild (the commit the build ended on): ship lists test edits
# made after it. Exits 1 if the state can't be read or written, so the calling node fails.
source "$(dirname "$0")/lib.sh"
feat="${1:?feature}"; st="${2:?state}"; next="${3:?next}"
s="$CLAUDEX_ROOT/state"; mkdir -p "$s"
gaps_mid=$(grep -c '"id"' "$s/gaps.jsonl" 2>/dev/null || echo 0)
die() { echo "checkpoint: $*" >&2; exit 1; }
if [ -e "$s/$feat.json" ]; then old="$(jq -c . "$s/$feat.json")" || die "state/$feat.json is not valid JSON"
else old='{}'; fi
sha="$(git rev-parse HEAD)" || die "no git HEAD"
extra='{}'; [ "$st" = built ] && extra="$(jq -nc --arg sha "$sha" '{postbuild:$sha}')"
jq -n --argjson old "$old" --argjson extra "$extra" --arg f "$feat" --arg st "$st" --arg next "$next" --arg sha "$sha" --arg br "$(git rev-parse --abbrev-ref HEAD)" --argjson gm "$gaps_mid" \
  '$old + $extra + {feature:$f,state:$st,next:$next,branch:$br,head:$sha,gaps_mid_build:$gm,at:(now|todate)}' > "$s/$feat.json.tmp" \
  || die "could not write state/$feat.json.tmp"
mv "$s/$feat.json.tmp" "$s/$feat.json" || die "could not replace state/$feat.json"
jq -e --arg st "$st" '.state == $st' "$s/$feat.json" >/dev/null || die "state/$feat.json does not say $st after the write"
git add "$s" >/dev/null 2>&1; git commit -q -m "checkpoint: $feat $st" -- "$s" 2>/dev/null || true
cat "$s/$feat.json"
