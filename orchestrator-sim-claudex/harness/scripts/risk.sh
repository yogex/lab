#!/usr/bin/env bash
# OWASP Risk Rating arithmetic and the HARDEN decision rule (CONTRACTS.md, "Risk rating"). Models only score the
# 16 factors; this script computes everything else. See harness/risk/OWASP-RRM.md.
# Usage: risk.sh rate <rater-a.json> <rater-b.json> [--prior <risk.json>] [--keywords "w1,w2"] [--out <file>]
#   Rater file: {"factors":{"skill":{"score":0-9,"reason":str},... 16 keys},"data_classes":[str]}
#   Factor keys: skill motive opportunity size discovery exploit awareness detection (likelihood);
#                confidentiality integrity availability accountability (technical impact);
#                financial reputation noncompliance privacy (business impact).
#   Per factor the higher of the two scores is used. Likelihood = mean of the 8 likelihood factors; technical
#   and business impact = mean of their 4 factors; impact = the higher of the two (a deliberate change from
#   OWASP, see DESIGN.md). Level: <3 LOW, <6 MEDIUM, else HIGH. Severity from the OWASP matrix.
#   Decision rule: config `risk` (harden_if_any, tier_high_if). --prior: a re-rating can only raise the outcome:
#   a prior HARDEN or TIER high stays on (rule "prior"). --keywords: harden.keywords words found in the brief; if
#   any are given and the result is not HARDEN, "disagreement" records it (keywords are an alarm, not a switch).
#   Prints the result JSON (also written to --out) and exits 0; an invalid rater file prints {"error"} and exits 1.
source "$(dirname "$0")/lib.sh"
[ "${1:-}" = rate ] || { echo "usage: risk.sh rate <a.json> <b.json> [--prior f] [--keywords w] [--out f]" >&2; exit 2; }
a="${2:?rater a}"; b="${3:?rater b}"; shift 3; prior=""; kw=""; out=""
while [ $# -gt 0 ]; do case "$1" in --prior) prior="$2"; shift 2 ;; --keywords) kw="$2"; shift 2 ;; --out) out="$2"; shift 2 ;; *) echo "risk: unknown option $1" >&2; exit 2 ;; esac; done
die() { jq -nc --arg e "$1" '{error:$e}'; exit 1; }
rule="$(cfg_json '.risk // empty')"; [ -n "$rule" ] || die "config has no risk section"
keys='["skill","motive","opportunity","size","discovery","exploit","awareness","detection","confidentiality","integrity","availability","accountability","financial","reputation","noncompliance","privacy"]'
for f in "$a" "$b"; do
  jq -e --argjson k "$keys" '.factors as $f | ($f|type)=="object" and ($k | all(. as $x | ($f[$x].score|type)=="number" and $f[$x].score>=0 and $f[$x].score<=9 and ($f[$x].score|floor)==$f[$x].score)) and ((.data_classes // [])|type)=="array"' "$f" >/dev/null 2>&1 \
    || die "rater file invalid (need 16 integer scores 0 to 9 under .factors, and data_classes as a list): $f"
done
prior_json='null'; [ -n "$prior" ] && { [ -f "$prior" ] && prior_json="$(jq -c . "$prior" 2>/dev/null)" || die "prior risk file unreadable: $prior"; }
res="$(jq -nc --slurpfile a "$a" --slurpfile b "$b" --argjson k "$keys" --argjson rule "$rule" --argjson prior "$prior_json" --arg kw "$kw" '
  def mean(xs): (xs|add) / (xs|length);
  def lvl(x): if x < 3 then "LOW" elif x < 6 then "MEDIUM" else "HIGH" end;
  def sev(l; i): ({"LOW":{"LOW":"Note","MEDIUM":"Low","HIGH":"Medium"},"MEDIUM":{"LOW":"Low","MEDIUM":"Medium","HIGH":"High"},"HIGH":{"LOW":"Medium","MEDIUM":"High","HIGH":"Critical"}} | .[i][l]);
  $a[0].factors as $fa | $b[0].factors as $fb
  | ([$k[] | {key: ., value: ([$fa[.].score, $fb[.].score] | max)}] | from_entries) as $u
  | ([$a[0].data_classes[]?, $b[0].data_classes[]?] | unique) as $dc
  | mean([$u.skill,$u.motive,$u.opportunity,$u.size,$u.discovery,$u.exploit,$u.awareness,$u.detection]) as $lik
  | mean([$u.confidentiality,$u.integrity,$u.availability,$u.accountability]) as $tech
  | mean([$u.financial,$u.reputation,$u.noncompliance,$u.privacy]) as $biz
  | ([$tech,$biz]|max) as $imp
  | sev(lvl($lik); lvl($imp)) as $severity
  | ($rule.harden_if_any // {}) as $h
  | ( [ (if ($h.severity // []) | index($severity) then "severity \($severity)" else empty end),
        (if ($h.impact_level // "") == lvl($imp) then "impact \(lvl($imp))" else empty end),
        ($h.factor_at_least // {} | to_entries[] | select($u[.key] >= .value) | "\(.key) \($u[.key]) >= \(.value)"),
        ($dc[] | select(. as $c | ($h.data_classes // []) | index($c)) | "data class \(.)") ] ) as $why
  | (($why|length) > 0) as $harden0
  | (($rule.tier_high_if.severity // []) | index($severity) != null) as $tierhigh0
  | ($prior != null and ($prior.harden == true)) as $ph | ($prior != null and ($prior.tier == "high")) as $pt
  | ($harden0 or $ph) as $harden
  | ($harden or $tierhigh0 or $pt) as $high
  | (if $kw == "" then [] else ($kw|split(",")|map(select(. != ""))) end) as $kws
  | {likelihood: ($lik*1000|round/1000), likelihood_level: lvl($lik), technical: ($tech*1000|round/1000), business: ($biz*1000|round/1000),
     impact: ($imp*1000|round/1000), impact_level: lvl($imp), severity: $severity,
     tier: (if $high then "high" else "normal" end), harden: $harden,
     rule_fired: ($why + (if $ph and ($harden0|not) then ["prior HARDEN kept"] else [] end)
                  + (if ($tierhigh0 or $pt) and ($harden|not) then ["TIER high (severity \($severity)\(if $pt and ($tierhigh0|not) then ", prior kept" else "" end))"] else [] end)),
     raised: ($prior != null and (($harden and ($prior.harden != true)) or ($high and ($prior.tier != "high")))),
     held_by_prior: ($prior != null and ((($ph and ($harden0|not))) or ($pt and (($tierhigh0 or $harden0)|not)))),
     data_classes: $dc,
     factors: [$k[] | {factor: ., a: $fa[.].score, b: $fb[.].score, used: $u[.], differ: ($fa[.].score != $fb[.].score), reason_a: $fa[.].reason, reason_b: $fb[.].reason}],
     keywords_found: $kws}
  | . + (if ($kws|length) > 0 and ($harden|not) then {disagreement: "keyword(s) \($kws|join(", ")) found but the rating is not HARDEN"} else {} end)')" || die "could not compute the rating"
[ -n "$out" ] && { printf '%s\n' "$res" > "$out" || die "can't write $out"; }
printf '%s\n' "$res"
