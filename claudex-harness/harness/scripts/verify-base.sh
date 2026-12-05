#!/usr/bin/env bash
# Layer 2a verifier: run each cited test against the code before the change. No model.
# A test for new behaviour must fail there; one that passes may not test the change.
# Usage: verify-base.sh <review.json> <verify-claims.json> <reviewed-head> <out-dir>
#   review.json          the reviewer's output (ac[] with evidence)
#   verify-claims.json   Layer 1 output; only criteria it marked verified are run
# Writes <out-dir>/verify-base.json and prints it:
#   {"ok": bool, "open": int, "needs_judge": "yes"|"no", "claims": [{"ac","status","reason","runs"}]}
#   status verified: a cited test failed on base twice. status open, reason passes_on_base,
#   mixed_on_base, flaky_on_base or not_runnable: left for the judge (2b).
# Exits 1 only when an input is unreadable. Test failures and setup errors are results, not
# script errors.
#
# How: a scratch worktree detached at the merge base of origin/<base> and the reviewed head,
# with every changed test file and test_config file copied in from the head (app code stays
# at base). Runs hooks.pre_checks, then verify.base_setup, then for each cited test the
# verify.runners[] command whose glob matches, reading per-test results from JUnit XML.
# Placeholders in a runner: {file} (path from the app folder), {name} (regex-escaped cited
# test name; the runner's {name} argument is dropped when there is none), {junit} (output
# path). Test names come from model output, so values never enter the command text: each
# placeholder becomes a quoted variable reference ("$VB_FILE", "$VB_NAME", "$VB_JUNIT") and
# the values are passed in the environment.
source "$(dirname "$0")/lib.sh"
rev="${1:?review.json}"; l1="${2:?verify-claims.json}"; head="${3:?reviewed head}"; out="${4:?out-dir}"
die() { echo "verify-base: $*" >&2; exit 1; }
jq -e '(.ac|type) == "array"' "$rev" >/dev/null 2>&1 || die "unreadable review output: $rev"
jq -e '(.claims|type) == "array"' "$l1" >/dev/null 2>&1 || die "unreadable layer 1 output: $l1"
top="$(git rev-parse --show-toplevel)" || die "not in a git repo"
git rev-parse -q --verify "$head^{commit}" >/dev/null || die "unknown head $head"
mkdir -p "$out/runs"; out="$(cd "$out" && pwd)"
pre_root="$(relpath "$CLAUDEX_ROOT" "$top")"; pre_app="$(relpath "$APP_DIR" "$top")"
budget=$(( $(cfg '.verify.budget_minutes // 15') * 60 )); start=$(date +%s)
left() { echo $(( budget - ($(date +%s) - start) )); }

# Claims to run: met in the review and verified by Layer 1.
mapfile -t claims < <(jq -c --slurpfile l1 "$l1" '
  ($l1[0].claims | map(select(.kind == "ac" and .status == "verified") | .claim)) as $ok
  | .ac[] | select(.status == "met" and (.ac as $a | $ok | index($a)))' "$rev")
emit() { printf '%s\n' "$@" | jq -sc '{ok: true, open: (map(select(.status == "open")) | length),
  needs_judge: (if any(.status == "open") then "yes" else "no" end), claims: .}' | tee "$out/verify-base.json"; }
[ "${#claims[@]}" -gt 0 ] || { emit; exit 0; }

# Scratch worktree at the merge base, outside the repo; removed on exit.
git -C "$top" rev-parse -q --verify "origin/$BASE_BRANCH" >/dev/null || die "base ref origin/$BASE_BRANCH not found"
mb="$(git -C "$top" merge-base "origin/$BASE_BRANCH" "$head")" || die "no merge base"
wt="$(mktemp -d)/base"
cleanup() { git -C "$top" worktree remove --force "$wt" >/dev/null 2>&1; rm -rf "$(dirname "$wt")"; git -C "$top" worktree prune >/dev/null 2>&1; }
trap cleanup EXIT
git -C "$top" worktree add -q --detach "$wt" "$mb" || die "could not create worktree at $mb"
app="$wt/$pre_app"
# Changed test files and test config, from the head. Deleted at the head: deleted here too.
pat='(^|/)(tests?|__tests__)/|\.(test|spec)\.'
while IFS= read -r p; do [ -n "$p" ] && pat="$pat|(^|/)$(sed 's/[.[\*^$()+?{|]/\\&/g' <<<"$p")\$"; done < <(cfg '.test_config[]? // empty')
while IFS= read -r f; do
  [ -n "$f" ] || continue
  if git -C "$top" cat-file -e "$head:$f" 2>/dev/null; then mkdir -p "$wt/$(dirname "$f")"; git -C "$top" show "$head:$f" > "$wt/$f"
  else rm -f "$wt/$f"; fi
done < <(git -C "$top" diff --name-only "$mb" "$head" | grep -E "$pat")

# Setup: the project hook, then base_setup. A failure makes every claim not_runnable.
setup_err=""
hook="$(cfg '.hooks.pre_checks // empty')"
if [ -n "$hook" ] && ! (cd "$app" && timeout "$(left)" bash "$wt/$pre_root/$hook") > "$out/runs/setup-hook.log" 2>&1; then setup_err="pre_checks hook failed"; fi
if [ -z "$setup_err" ]; then
  n=0; while IFS= read -r c; do n=$((n+1))
    [ "$(left)" -gt 0 ] || { setup_err="budget used up in setup"; break; }
    (cd "$app" && timeout "$(left)" bash -c "$c") > "$out/runs/setup-$n.log" 2>&1 || { setup_err="base_setup step $n failed"; break; }
  done < <(cfg '.verify.base_setup[]? // empty')
fi

# One run: sets RES to fail, pass, mixed, none (no matching test ran), budget or error, and
# LOG to its log. Not called in a subshell, so the run counter k advances.
runner_for() { # print the run template whose glob matches the app-relative path
  local f="$1" g r
  # shellcheck disable=SC2053  # $g is a glob on purpose.
  while IFS=$'\t' read -r g r; do [[ "$f" == $g ]] && { printf '%s' "$r"; return; }; done < <(jq -r '.verify.runners[]? | [.glob, .run] | @tsv' "$CFG")
}
rx() { sed 's/[][\.^$*+?(){}|/]/\\&/g' <<<"$1"; }   # regex-escape a test name
k=0
run_one() { # file (app-relative), name
  local f="$1" name="$2" tpl cmd junit
  RES=error; LOG=""; tpl="$(runner_for "$f")"; [ -n "$tpl" ] || return
  k=$((k+1)); junit="$out/runs/$k.xml"; LOG="$out/runs/$k.log"; rm -f "$junit"
  cmd="$tpl"
  [ -n "$name" ] || cmd="$(sed -E 's/ (-t|-g|--grep|--testNamePattern) \{name\}//g; s/ [^ ]*\{name\}[^ ]*//g' <<<"$cmd")"
  cmd="$(sed 's/{file}/"$VB_FILE"/g; s/{name}/"$VB_NAME"/g; s/{junit}/"$VB_JUNIT"/g' <<<"$cmd")"
  [ "$(left)" -gt 0 ] || { RES=budget; return; }
  printf '$ %s\n# VB_FILE=%s\n# VB_NAME=%s\n' "$cmd" "$f" "$(rx "$name")" > "$LOG"
  (cd "$app" && VB_FILE="$f" VB_NAME="$(rx "$name")" VB_JUNIT="$junit" timeout "$(left)" bash -c "$cmd") >> "$LOG" 2>&1
  [ -s "$junit" ] || { RES=none; return; }
  RES="$(python3 - "$junit" "$name" <<'PY'
import sys, xml.etree.ElementTree as ET
path, name = sys.argv[1], sys.argv[2]
try: cases = list(ET.parse(path).getroot().iter("testcase"))
except ET.ParseError: print("none"); sys.exit()
hit = [c for c in cases if not name or name in (c.get("name") or "")]
ran = [c for c in hit if c.find("skipped") is None]
if not ran: print("none"); sys.exit()
bad = [c for c in ran if c.find("failure") is not None or c.find("error") is not None]
print("fail" if len(bad) == len(ran) else "pass" if not bad else "mixed")
PY
)"
}

rows=()
for a in "${claims[@]}"; do
  crit="$(jq -r .ac <<<"$a")"; ev="$(jq -r '.evidence // ""' <<<"$a")"
  if [ -n "$setup_err" ]; then rows+=("$(jq -nc --arg a "$crit" --arg r "$setup_err" '{ac:$a,status:"open",reason:"not_runnable",detail:$r,runs:[]}')"); continue; fi
  # Cited test files (app-relative) and quoted names; pair each name with the files holding it.
  mapfile -t files < <(grep -oE '[A-Za-z0-9_@.-]+(/[A-Za-z0-9_@.-]+)*\.[A-Za-z][A-Za-z0-9]*' <<<"$ev" | grep -E '/|\.(test|spec)\.' | sort -u \
    | while read -r p; do for c in "$p" "$pre_app/$p" "$pre_root/$p"; do c="${c#./}"; c="${c#$pre_app/}"
        [ -f "$app/$c" ] && grep -qE "$pat" <<<"$c" && { echo "$c"; break; }; done; done | sort -u)
  mapfile -t names < <(grep -oE '"[^"]{3,}"' <<<"$ev" | sed 's/^"//; s/"$//')
  pairs=()
  for f in "${files[@]}"; do
    used=; for nm in "${names[@]}"; do grep -qF -- "$nm" "$app/$f" && { pairs+=("$f"$'\t'"$nm"); used=1; }; done
    [ -n "$used" ] || pairs+=("$f"$'\t')
  done
  runs=(); status=open; reason=not_runnable; seen_pass=; seen_mixed=; seen_flaky=
  for p in "${pairs[@]}"; do
    f="${p%%$'\t'*}"; nm="${p#*$'\t'}"
    run_one "$f" "$nm"; r1="$RES"; r2=""; log="$LOG"
    if [ "$r1" = fail ]; then run_one "$f" "$nm"; r2="$RES"; log="$LOG"; fi
    runs+=("$(jq -nc --arg f "$f" --arg n "$nm" --arg r1 "$r1" --arg r2 "$r2" --arg log "$log" '{file:$f,name:$n,first:$r1,second:$r2,log:$log}')")
    if [ "$r1" = fail ] && [ "$r2" = fail ]; then status=verified; reason=fails_on_base; break; fi
    [ "$r1" = fail ] && seen_flaky=1; [ "$r1" = pass ] && seen_pass=1; [ "$r1" = mixed ] && seen_mixed=1
  done
  if [ "$status" = open ]; then
    if [ -n "$seen_pass" ]; then reason=passes_on_base; elif [ -n "$seen_mixed" ]; then reason=mixed_on_base
    elif [ -n "$seen_flaky" ]; then reason=flaky_on_base; fi
  fi
  rows+=("$(printf '%s\n' "${runs[@]}" | jq -sc --arg a "$crit" --arg s "$status" --arg r "$reason" '{ac:$a,status:$s,reason:$r,runs:map(select(. != null))}')")
done
emit "${rows[@]}"
