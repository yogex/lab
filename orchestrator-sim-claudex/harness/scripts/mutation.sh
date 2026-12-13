#!/usr/bin/env bash
# Mutation score gate for HARDEN (CONTRACTS.md, "Deterministic verdict").
# Usage:
#   mutation.sh score <report.json> <glob>...   score of the Stryker JSON report over files matching any glob
#   mutation.sh run <out.json>                  run harden.mutation.run, score its report, compare with the floor
# Score = (Killed + Timeout) / (Killed + Timeout + Survived + NoCoverage); other statuses are not counted.
# Config harden.mutation: .run (command, from the folder holding harness/), .report (path of the JSON
# report it writes), .paths[] (globs matched against the report's file names; "*" matches across folders),
# .floor (a number 0 to 100, or null to only record the score). Without .run the gate is not enforced.
# `run` prints {"enforced","ok","score","floor","mutants","record_only"?,"error"?} and exits 0 unless the
# command or the report fails (ok false, exit 1).
source "$(dirname "$0")/lib.sh"
score() { # report, globs...
  local rep="$1"; shift
  python3 -I -c 'import json,sys,fnmatch
rep=json.load(open(sys.argv[1])); globs=sys.argv[2:]; c={}
for name,f in rep.get("files",{}).items():
    if globs and not any(fnmatch.fnmatch(name,g) or fnmatch.fnmatch(name.lstrip("./"),g) for g in globs): continue
    for m in f.get("mutants",[]): c[m.get("status")]=c.get(m.get("status"),0)+1
k=c.get("Killed",0)+c.get("Timeout",0); d=k+c.get("Survived",0)+c.get("NoCoverage",0)
print(json.dumps({"score":round(100*k/d,2) if d else None,"mutants":d,"killed":k}))' "$rep" "$@"; }
case "${1:-}" in
  score) rep="${2:?report}"; shift 2; score "$rep" "$@" ;;
  run)
    out="${2:?out.json}"; cmd="$(cfg '.harden.mutation.run // empty')"
    if [ -z "$cmd" ]; then jq -nc '{enforced:false,ok:true,score:null,floor:null,mutants:0}' | tee "$out"; exit 0; fi
    rep="$CLAUDEX_ROOT/$(cfg '.harden.mutation.report // "reports/mutation/mutation.json"')"; floor="$(cfg '.harden.mutation.floor')"
    mapfile -t globs < <(cfg '.harden.mutation.paths[]? // empty'); rm -f "$rep"
    fail() { jq -nc --arg e "$1" --argjson fl "$floor" '{enforced:true,ok:false,score:null,floor:$fl,mutants:0,error:$e}' | tee "$out"; exit 1; }
    (cd "$CLAUDEX_ROOT" && bash -c "$cmd") > "$out.log" 2>&1 || fail "mutation run failed: $(tail -c 300 "$out.log" | tr '\n' ' ')"
    [ -s "$rep" ] || fail "no mutation report at $rep"
    r="$(score "$rep" ${globs[@]+"${globs[@]}"})" || fail "can't read the mutation report"
    jq -e '.score != null' >/dev/null <<<"$r" || fail "no mutants in the files matching harden.mutation.paths"
    jq -nc --argjson r "$r" --argjson fl "$floor" '$r + {enforced:true,floor:$fl,record_only:($fl==null),ok:($fl==null or $r.score >= $fl)}' | tee "$out"
    jq -e .ok "$out" >/dev/null ;;
  *) echo "usage: mutation.sh score <report> <glob>... | run <out.json>" >&2; exit 2 ;;
esac
