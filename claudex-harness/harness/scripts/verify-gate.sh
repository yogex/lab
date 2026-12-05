#!/usr/bin/env bash
# The verify gate: the only step that sets the ship handoff after the review. It can only
# lower it (ready -> draft, or -> stop), never raise it.
# Usage: verify-gate.sh <artifacts-dir> <verdict-handoff> <judge-state>
#   judge-state  completed | skipped | failed | none (the verify-judge node's state)
# Reads from <artifacts-dir>:
#   verify.json        Layer 1 (verify-claims.sh, or an {"error"} record if it couldn't run)
#   verify-base.json   2a (missing when Layer 1 already contradicted the review)
#   judge-pack.md      2b input; judge.json 2b output {"claims": [{"id","verdict","quote","why"}]}
#   tree-before.txt    HEAD and a hash of `git status --porcelain`, taken just before 2b
# Prints {"handoff","draft_reason","ok","contradicted","unverified","reasons":[],"error"?}
# and writes verify-report.md (the PR body section). Always exits 0: a broken input is a
# reason to lower the handoff, not to crash the run.
#
#   draft  when Layer 1 contradicted or couldn't run; 2a couldn't run; 2b was needed and
#          didn't complete or gave unreadable output; 2b called a claim contradicted with a
#          quote found in the pack. A 2b verdict whose quote isn't in the pack counts as
#          unverified.
#   stop   when HEAD or the working tree changed while 2b ran: Codex nodes run with full
#          access in Archon and ignore allowed_tools, so this is the guard. Nudges the owner.
source "$(dirname "$0")/lib.sh" 2>/dev/null
A="${1:?artifacts-dir}"; ho="${2:?handoff}"; js="${3:-none}"
why=""; [ "$ho" = draft ] && why=review
reasons=(); tamper=""
l1="$A/verify.json"; b="$A/verify-base.json"; pack="$A/judge-pack.md"; jj="$A/judge.json"
valid() { jq -e "$2" "$1" >/dev/null 2>&1; }

# Layer 1
if ! valid "$l1" '.ok|type == "boolean"'; then reasons+=("layer 1 output unreadable")
elif [ "$(jq -r '.error // empty' "$l1")" != "" ]; then reasons+=("layer 1: $(jq -r .error "$l1")")
elif [ "$(jq -r .ok "$l1")" != true ]; then reasons+=("layer 1: $(jq -r .contradicted "$l1") claim(s) contradicted"); fi

# 2a and 2b, only when Layer 1 passed
judged='[]'
if [ "${#reasons[@]}" = 0 ]; then
  if ! valid "$b" '(.claims|type) == "array"'; then reasons+=("2a could not run")
  elif [ "$(jq -r .needs_judge "$b")" = yes ]; then
    if [ "$js" != completed ] || ! valid "$jj" '(.claims|type) == "array"' || [ ! -s "$pack" ]; then
      reasons+=("2b could not run (state $js)")
    else
      # Keep a verdict only if its quote is in the pack; otherwise it is unverified.
      judged="$(python3 - "$pack" "$jj" <<'PY'
import json, sys
pack = open(sys.argv[1], encoding="utf-8", errors="replace").read()
out = []
for c in json.load(open(sys.argv[2]))["claims"]:
    q = (c.get("quote") or "").strip()
    v = c.get("verdict", "unverified")
    ok = len(q) >= 8 and q in pack
    out.append({"id": c.get("id", ""), "verdict": v if ok else "unverified",
                "quote": q, "why": c.get("why", ""),
                "note": "" if ok else "quote not found in the pack"})
print(json.dumps(out))
PY
)" || { judged='[]'; reasons+=("2b output could not be checked"); }
      n="$(jq '[.[] | select(.verdict == "contradicted")] | length' <<<"$judged")"
      [ "$n" = 0 ] || reasons+=("2b: $n claim(s) contradicted")
    fi
  fi
fi

# Tree check around 2b
if [ -f "$A/tree-before.txt" ]; then
  now="$(git rev-parse HEAD 2>/dev/null) $(git status --porcelain 2>/dev/null | sha256sum | cut -c1-16)"
  [ "$now" = "$(cat "$A/tree-before.txt")" ] || tamper=1
fi

ok=true; [ "${#reasons[@]}" = 0 ] || ok=false
if [ -n "$tamper" ]; then
  ho=stop; why=verifier; reasons+=("HEAD or working tree changed while the 2b judge ran")
  br="$(git rev-parse --abbrev-ref HEAD 2>/dev/null)"
  "$(dirname "$0")/nudge.sh" "$br" "claudex: verifier stopped a run" "The 2b judge changed the checkout on $br. Nothing was pushed. Check the run before re-shipping." >/dev/null 2>&1 || true
elif [ "$ok" != true ] && [ "$ho" = ready ]; then ho=draft; why=verifier; fi

# PR body section: every claim with each layer's result.
python3 - "$l1" "$b" "$judged" > "$A/verify-report.md" <<'PY'
import json, sys
def load(p):
    try: return json.load(open(p))
    except Exception: return None
l1, b, judged = load(sys.argv[1]), load(sys.argv[2]), json.loads(sys.argv[3])
rows, open_ids = [], {}
base = {c["ac"]: c for c in (b or {}).get("claims", [])}
i = 0
for c in (b or {}).get("claims", []):
    if c["status"] == "open": i += 1; open_ids[c["ac"]] = "C%d" % i
jv = {j["id"]: j for j in judged}
def cell(t): return str(t).replace("|", "\\|").replace("\n", " ")
for c in (l1 or {}).get("claims", []):
    if c["kind"] == "ac":
        a = c["claim"]; two_a = base.get(a); j = jv.get(open_ids.get(a, ""), None)
        rows.append("| %s | %s | %s | %s |" % (cell(a), cell(c["status"]),
            cell(two_a["status"] + " (" + two_a["reason"] + ")") if two_a else "-",
            cell(j["verdict"] + ": \"" + j["quote"][:120] + "\"" + (" (" + j["note"] + ")" if j["note"] else "")) if j else "-"))
    elif c["status"] != "verified":
        rows.append("| test edit `%s` | %s: %s | - | - |" % (cell(c["claim"]), c["status"], cell(c["reason"])))
if rows or (l1 or {}).get("error"):
    print("### Verifier\n")
    if (l1 or {}).get("error"): print("- **error** " + l1["error"] + "\n")
    print("| Claim | Layer 1 | 2a (test on base code) | 2b (judge) |\n|---|---|---|---|")
    print("\n".join(rows))
PY

c1="$(jq -r '.contradicted // 0' "$l1" 2>/dev/null)"; [[ "$c1" =~ ^[0-9]+$ ]] || c1=0
u1="$(jq -r '.unverified // 0' "$l1" 2>/dev/null)"; [[ "$u1" =~ ^[0-9]+$ ]] || u1=0
printf '%s\n' "${reasons[@]}" | jq -R . | jq -sc --arg ho "$ho" --arg why "$why" --argjson ok "$ok" \
  --argjson j "$judged" --argjson c1 "$c1" --argjson u1 "$u1" '
  map(select(. != "")) as $r
  | {handoff:$ho, draft_reason:$why, ok:$ok,
     contradicted: ($c1 + ($j | map(select(.verdict == "contradicted")) | length)),
     unverified: ($u1 + ($j | map(select(.verdict == "unverified")) | length)),
     reasons:$r}' | tee "$A/verify-gate.json"
exit 0
