#!/usr/bin/env bash
# HARDEN evidence pack for the PR body (CONTRACTS.md, "Evidence pack"). Markdown on stdout, built only from
# files the run already wrote; a missing source is said so, never left out.
# Usage: evidence-pack.sh <artifacts-dir> <feature> [blob-base-url]
#   blob-base-url: e.g. https://github.com/<owner>/<repo>/blob/<head-sha>; the threat model is linked under it.
# Reads in <artifacts-dir>: checks/latest/checks.json, probe-results.json, probe-verdict.json, sec-filter.json,
#   sec/kept.json, mutation.json, handoff-edits.txt, handoff-review.json, handoff-gates.json.
# Config: harden.scanner_checks[] names the checks that count as scanners (default: names containing
#   semgrep, gitleaks, audit, secret, scan or guard).
source "$(dirname "$0")/lib.sh"
A="${1:?artifacts dir}"; feat="${2:?feature}"; base="${3:-}"
sd="$("$(dirname "$0")/spec.sh" get "$feat" 2>/dev/null)" || sd=""
have() { [ -s "$A/$1" ] && jq -e . "$A/$1" >/dev/null 2>&1; }
echo "## HARDEN evidence pack"; echo
echo "### Threat model"
if [ -n "$sd" ] && [ -s "$CLAUDEX_ROOT/$sd/threat-model.md" ]; then
  tm="$CLAUDEX_ROOT/$sd/threat-model.md"; n="$(grep -cE '^\|[[:space:]]*A[0-9]+[[:space:]]*\|' "$tm")"
  if [ -n "$base" ]; then echo "- [\`$sd/threat-model.md\`]($base/$sd/threat-model.md): $n abuse case(s), sha256 \`$(sha256 "$tm")\`"
  else echo "- \`$sd/threat-model.md\`: $n abuse case(s), sha256 \`$(sha256 "$tm")\`"; fi
else echo "- not available: no threat model file for $feat"; fi
echo; echo "### Risk rating"
rj=""; [ -n "$sd" ] && [ -s "$CLAUDEX_ROOT/$sd/risk.json" ] && rj="$CLAUDEX_ROOT/$sd/risk.json"; [ -n "$rj" ] || { [ -s "$CLAUDEX_ROOT/state/$feat.risk.json" ] && rj="$CLAUDEX_ROOT/state/$feat.risk.json"; }
if [ -n "$rj" ] && jq -e . "$rj" >/dev/null 2>&1; then
  jq -r '"- Severity \(.severity) (likelihood \(.likelihood_level), impact \(.impact_level)); outcome TIER \(.tier)\(if .harden then ", HARDEN" else "" end)",
         (.rule_fired[]? | "- rule: " + .), (if .disagreement then "- **Disagreement:** " + .disagreement else empty end)' "$rj"
else echo "- not available: no risk.json for $feat"; fi
echo; echo "### Checks (matrix results)"
if have checks/latest/checks.json; then
  jq -r '"- \(.checks|length) check(s) run, \([.checks[]|select(.status!="pass")]|length) failed" + (if (.checks|map(select(.status!="pass"))|length)>0 then ": " + ([.checks[]|select(.status!="pass")|.check]|join(", ")) else "" end)' "$A/checks/latest/checks.json"
else echo "- not available: checks.json missing"; fi
echo; echo "### Probes (red team, exit codes collected by the harness)"
if have probe-results.json; then
  echo "| Abuse case | Probe | Result |"; echo "|---|---|---|"
  jq -r '.[] | "| \(.case) | \(.probe // "none written") | \(if .outcome=="succeeded" then "**ATTACK SUCCEEDED**" elif .outcome=="failed" then "attack failed" elif .outcome=="error" then "probe error (exit \(.exit))" else "missing" end) |"' "$A/probe-results.json"
else echo "- not available: probe results missing"; fi
echo; echo "### Scanners"
if have checks/latest/checks.json; then
  pat="$(cfg '[.harden.scanner_checks[]?] | join("|")')"; [ -n "$pat" ] || pat='semgrep|gitleaks|audit|secret|scan|guard'
  jq -r --arg p "$pat" '[.checks[] | select(.check|test($p;"i"))] as $s | if ($s|length)==0 then "- none of the checks is a scanner (harden.scanner_checks)" else ($s[]|"- \(.check): \(.status)") end' "$A/checks/latest/checks.json"
else echo "- not available: checks.json missing"; fi
have sec-filter.json && jq -r '"- security review: \(.kept) finding(s) kept, \(.dropped) dropped for missing file, line or reference"' "$A/sec-filter.json"
echo; echo "### Mutation score"
if have mutation.json; then
  jq -r 'if .enforced then "- \(.score)% over \(.mutants) mutants; floor \(.floor // "none (recorded only)")\(if .ok then "" else " (BELOW THE FLOOR)" end)" else "- not configured (harden.mutation)" end' "$A/mutation.json"
else echo "- not available: mutation result missing"; fi
echo; echo "### Test edits since the post-build commit"
if [ -s "$A/handoff-edits.txt" ]; then sed 's/^/- `/; s/$/`/' "$A/handoff-edits.txt"; else echo "- none"; fi
echo; echo "### Open items"
have handoff-gates.json && jq -r '.reasons[]? | "- " + .' "$A/handoff-gates.json"
if have sec/kept.json; then jq -r '.[] | "- \(.severity) `\(.file):\(.line)` (\(.ref)): \(.issue)"' "$A/sec/kept.json"; fi
if have probe-verdict.json; then jq -r '.disagree[]? | "- the red team summary disagreed with the exit code for `\(.probe)`; the exit code decides"' "$A/probe-verdict.json"; fi
[ -s "$A/handoff-edits.txt" ] && echo "- test edits above need the owner's check"
echo; echo "### Cannot verify"
if have handoff-review.json && [ "$(jq '.cannot_verify|length' "$A/handoff-review.json" 2>/dev/null || echo 0)" -gt 0 ]; then jq -r '.cannot_verify[] | "- " + .' "$A/handoff-review.json"; else echo "- none listed by the review"; fi
