#!/usr/bin/env bash
# Deterministic HARDEN verdict (CONTRACTS.md, "Deterministic verdict"). A model's approval is one input
# among several: the PR is a normal (non-draft) PR only when every gate passes. A missing or unreadable
# input fails its gate (fail closed).
# Usage: verdict.sh <review.json> <checks.json> <sec-filter.json> <probe-verdict.json> <guard.json> <mutation.json>
# Gates: review (verdict approve and no rejected test edit), checks (checks.json ok), security (no kept
# critical or important finding), probes (none succeeded, errored or missing), guard (ok), mutation
# (ok; a gate that is not enforced passes and says so).
# Prints {"pass","gates":{name:bool},"reasons":[...]} and exits 0 on pass, 1 otherwise.
f=("$@"); [ "${#f[@]}" -eq 6 ] || { echo "usage: verdict.sh <review> <checks> <sec-filter> <probe-verdict> <guard> <mutation>" >&2; exit 2; }
j() { jq -c "$2" "$1" 2>/dev/null || echo null; }
rev="$(j "${f[0]}" '{ok: (.verdict=="approve" and ([.test_edit_rulings[]? | select(.ruling=="reject")] | length)==0), v:(.verdict // "none")}')"
chk="$(j "${f[1]}" '{ok: (.ok==true)}')"
sec="$(j "${f[2]}" '{ok: (.blocking==0), n:.blocking}')"
prb="$(j "${f[3]}" '{ok: (.blocked==false), n:(.succeeded+.errors+.missing)}')"
grd="$(j "${f[4]}" '{ok: (.ok==true)}')"
mut="$(j "${f[5]}" '{ok: (.ok==true), enforced:(.enforced==true), score:.score, floor:.floor}')"
out="$(jq -nc --argjson rev "${rev:-null}" --argjson chk "${chk:-null}" --argjson sec "${sec:-null}" --argjson prb "${prb:-null}" --argjson grd "${grd:-null}" --argjson mut "${mut:-null}" '
  def ok($x): ($x != null and $x.ok == true);
  {gates:{review:ok($rev), checks:ok($chk), security:ok($sec), probes:ok($prb), guard:ok($grd), mutation:ok($mut)}} as $g
  | $g + {pass: ($g.gates | all(.[]; .)),
      reasons: ([ (if ok($rev) then empty else "review did not approve" + (if $rev then " (" + $rev.v + ")" else " (no review)" end) end),
                  (if ok($chk) then empty else "checks not all green" end),
                  (if ok($sec) then empty else "security findings: " + (if $sec then ($sec.n|tostring) else "no result" end) end),
                  (if ok($prb) then empty else "probes blocked: " + (if $prb then ($prb.n|tostring) else "no result" end) end),
                  (if ok($grd) then empty else "protected paths changed" end),
                  (if ok($mut) then empty else "mutation score below the floor" + (if $mut and $mut.score then " (" + ($mut.score|tostring) + " < " + ($mut.floor|tostring) + ")" else "" end) end) ])}')"
echo "$out"; jq -e .pass >/dev/null <<<"$out"
