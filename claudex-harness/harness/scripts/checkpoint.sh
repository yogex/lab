#!/usr/bin/env bash
# Record a feature's state after a gate and commit it on the current branch.
# Usage: checkpoint.sh <feature> <state> <next-step>
# Updates state/<feature>.json in place: fields it doesn't set (such as harden) are kept.
# State "built" also records postbuild (the commit the build ended on): ship lists test edits
# made after it. Exits 1 if the state can't be read, written or committed, so the calling node fails:
# success means state/<feature>.json in HEAD says <state>. Recording a transition that HEAD already
# already holds (HEAD is its checkpoint commit) changes nothing and succeeds.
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
# Already recorded: HEAD is this transition's checkpoint commit, and the record matches apart from the
# time and the heads (which point at the commit before it). Keep the file; nothing to commit.
same=false
if [ "$old" != '{}' ] && [ "$(git log -1 --format=%s 2>/dev/null)" = "checkpoint: $feat $st" ] \
   && [ "$(jq -r .head <<<"$old")" = "$(git rev-parse -q --verify HEAD^ 2>/dev/null)" ] \
   && jq -e --argjson old "$old" '($old | del(.at, .head, .postbuild)) == del(.at, .head, .postbuild)' "$s/$feat.json.tmp" >/dev/null; then
  same=true
fi
if [ "$same" = true ]; then
  rm -f "$s/$feat.json.tmp"
else
  mv "$s/$feat.json.tmp" "$s/$feat.json" || die "could not replace state/$feat.json"
fi
jq -e --arg st "$st" '.state == $st' "$s/$feat.json" >/dev/null || die "state/$feat.json does not say $st after the write"
git -C "$s" add -- . >/dev/null || die "git add failed for state/"
if ! git -C "$s" diff --cached --quiet -- .; then
  git -C "$s" commit -q -m "checkpoint: $feat $st" -- . || die "commit of state/$feat.json failed"
fi
# The record must be in HEAD, not only staged: a fresh checkout reads HEAD.
[ "$(git -C "$s" rev-parse -q --verify "HEAD:./$feat.json" 2>/dev/null)" = "$(git -C "$s" hash-object "$feat.json")" ] \
  || die "state/$feat.json in HEAD differs from the file just written"
cat "$s/$feat.json"
