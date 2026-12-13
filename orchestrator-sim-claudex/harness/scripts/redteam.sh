#!/usr/bin/env bash
# HARDEN adversarial review, the deterministic parts (see CONTRACTS.md, "Adversarial review").
# The models write findings and probe scripts; this script decides what counts.
# Usage:
#   redteam.sh pack <threat-model.md> <out-file>
#       Inputs for the security review: the threat model, the hardening checklist (and the project's
#       extra items), and the tail of every scanner log named in harden.redteam.scanner_logs[]
#       (paths relative to harness/ 's folder, globs allowed).
#   redteam.sh filter <review.json> <threat-model.md> <out-dir>
#       Keep a finding only if it names a file, a line (integer >= 1) and a reference: an abuse case
#       row of the threat model (A<n>) or a checklist item (H<n>, or an id in harden.checklist_extra).
#       Writes <out-dir>/kept.json and dropped.json (each dropped finding with its reason) and prints
#       {"kept","dropped","reasons":{...}}.
#   redteam.sh run <probes-dir> <threat-model.md> <results.json>
#       Run every probe <probes-dir>/A<n>-*.sh. A probe exits 0 if the attack SUCCEEDED, 1 if it did not.
#       Any other exit code (or a timeout) is an error: the probe proved nothing. An abuse case with no
#       probe is recorded as "missing". The harness, not the model, runs the probes, from a clean
#       environment: only PATH, HOME (an empty temp folder), BASE_URL and the variables the
#       accounts hook prints. Network isolation beyond that is the sandbox's job, not this script's.
#       Config harden.redteam: .url (default http://127.0.0.1:3000), .start (command that serves the
#       production build; started here, stopped after), .wait_s (default 60), .accounts (command that
#       prints KEY=VALUE lines for the two seeded accounts), .timeout_s per probe (default 60).
#   redteam.sh verdict <results.json> [model-summary.json]
#       From exit codes only. Prints {"probes","succeeded","failed","errors","missing","blocked",
#       "succeeded_names","disagree"}; "disagree" lists probes the model's summary
#       ({"claimed_succeeded":[names]}) got wrong. Exits 1 when any probe succeeded, errored or is missing.
#   redteam.sh regress <results.json> <feature> [probes-dir]
#       Turn each succeeded probe into a protected acceptance test inside the first concrete directory of
#       harden.tests_first.paths: <name>.sh (the probe) and <name>.regress.sh (passes only when the attack no
#       longer succeeds). The caller then opens the tests-first PR (tests-first.sh open <feature>).
source "$(dirname "$0")/lib.sh"
cmd="${1:-}"
die() { jq -nc --arg e "$1" '{error:$e}'; exit 1; }
section() { awk -v h="$2" 'BEGIN{h=tolower(h)} /^## /{ on = (tolower(substr($0,4)) ~ "^"h); next } on' "$1"; }
case_ids() { section "$1" 'abuse cases' | grep -oE '^\|[[:space:]]*A[0-9]+[[:space:]]*\|' | grep -oE 'A[0-9]+' | sort -u -V; }
h_ids() { # checklist ids: H1.. plus the first column of the project's extra file
  local f x; for f in "$HARNESS_DIR/hardening/CHECKLIST.md" "$HARNESS_DIR/hardening/crypto.md" "$(cfg '.harden.checklist_extra // empty' | sed "s#^#$CLAUDEX_ROOT/#;s#^$CLAUDEX_ROOT/\$##")"; do
    [ -f "$f" ] || continue; x="$(grep -oE '^\|[[:space:]]*[A-Za-z][A-Za-z0-9_-]*[[:space:]]*\|' "$f" | tr -d '| ' | grep -vxiE 'ID|-+')"
    printf '%s\n' "$x"; done | sort -u; }
case "$cmd" in
  pack)
    tm="${2:?threat model}"; out="${3:?out file}"; [ -s "$tm" ] || die "threat model missing: $tm"
    { echo "===== threat-model.md ====="; cat "$tm"; echo
      echo "===== harness/hardening/CHECKLIST.md ====="; cat "$HARNESS_DIR/hardening/CHECKLIST.md"; echo
      [ -f "$HARNESS_DIR/hardening/crypto.md" ] && { echo "===== harness/hardening/crypto.md ====="; cat "$HARNESS_DIR/hardening/crypto.md"; echo; }
      extra="$(cfg '.harden.checklist_extra // empty')"
      [ -n "$extra" ] && [ -f "$CLAUDEX_ROOT/$extra" ] && { echo "===== $extra ====="; cat "$CLAUDEX_ROOT/$extra"; echo; }
      while IFS= read -r g; do [ -n "$g" ] || continue
        for f in $CLAUDEX_ROOT/$g; do [ -f "$f" ] || continue; echo "===== scanner log: ${f#"$CLAUDEX_ROOT"/} (last 120 lines) ====="; tail -n 120 "$f"; echo; done
      done < <(cfg '.harden.redteam.scanner_logs[]? // empty'); } > "$out" || die "can't write $out"
    echo "{\"out\":\"$out\",\"lines\":$(wc -l < "$out" | tr -d ' ')}" ;;
  filter)
    rv="${2:?review.json}"; tm="${3:?threat model}"; od="${4:?out dir}"
    [ -s "$tm" ] || die "threat model missing: $tm"; jq -e '.findings|type=="array"' "$rv" >/dev/null 2>&1 || die "review has no findings array: $rv"
    mkdir -p "$od"
    valid="$( { case_ids "$tm"; h_ids "$tm"; } | jq -R . | jq -sc .)"
    jq --argjson valid "$valid" '
      def why: if ((.file // "") | tostring | gsub("\\s";"")) == "" then "no file"
               elif ((.line // null) | type) != "number" or .line < 1 or (.line != (.line|floor)) then "no line"
               elif ((.ref // "") | tostring | gsub("\\s";"")) == "" then "no abuse case or checklist item"
               elif ([.ref] | inside($valid) | not) then "reference not in the threat model or checklist: \(.ref)"
               else null end;
      [.findings[] | . + {_why: why}]' "$rv" > "$od/all.json" || die "can't read $rv"
    jq '[.[] | select(._why == null) | del(._why)]' "$od/all.json" > "$od/kept.json"
    jq '[.[] | select(._why != null) | {finding: del(._why), reason: ._why}]' "$od/all.json" > "$od/dropped.json"; rm -f "$od/all.json"
    jq -nc --slurpfile k "$od/kept.json" --slurpfile d "$od/dropped.json" \
      '{kept: ($k[0]|length), dropped: ($d[0]|length), reasons: ($d[0] | group_by(.reason) | map({key: .[0].reason, value: length}) | from_entries)}' ;;
  run)
    pd="${2:?probes dir}"; tm="${3:?threat model}"; res="${4:?results.json}"
    [ -s "$tm" ] || die "threat model missing: $tm"
    url="$(cfg '.harden.redteam.url // "http://127.0.0.1:3000"')"; wait_s="$(cfg '.harden.redteam.wait_s // 60')"
    tmo="$(cfg '.harden.redteam.timeout_s // 60')"; start="$(cfg '.harden.redteam.start // empty')"; acc="$(cfg '.harden.redteam.accounts // empty')"
    work="$(mktemp -d)"; spid=""
    stop() { [ -n "$spid" ] && { kill "$spid" 2>/dev/null; wait "$spid" 2>/dev/null; }; rm -rf "$work"; }; trap stop EXIT
    if [ -n "$start" ]; then
      (cd "$CLAUDEX_ROOT" && exec bash -c "$start") >"$work/app.log" 2>&1 & spid=$!
      up=""; for _ in $(seq 1 "$wait_s"); do curl -fsS -o /dev/null --max-time 2 "$url" 2>/dev/null && { up=1; break; }; sleep 1; done
      [ -n "$up" ] || die "the app did not answer at $url within ${wait_s}s: $(tail -c 300 "$work/app.log" | tr '\n' ' ')"
    fi
    envs=(); if [ -n "$acc" ]; then
      while IFS= read -r l; do [[ "$l" =~ ^[A-Z][A-Z0-9_]*= ]] && envs+=("$l"); done < <(cd "$CLAUDEX_ROOT" && bash -c "$acc" 2>/dev/null)
      [ "${#envs[@]}" -gt 0 ] || die "harden.redteam.accounts printed no KEY=VALUE lines"
    fi
    mkdir -p "$work/home" "$(dirname "$res")/probe-logs"; rows=()
    while IFS= read -r a; do
      mapfile -t fs < <(ls "$pd"/"$a"-*.sh 2>/dev/null)
      if [ "${#fs[@]}" -eq 0 ]; then rows+=("$(jq -nc --arg c "$a" '{case:$c,probe:null,outcome:"missing"}')"); continue; fi
      for f in "${fs[@]}"; do
        rc="$(python3 -I -c 'import subprocess,sys
try: print(subprocess.run(["env","-i"]+sys.argv[2:-1]+["bash",sys.argv[1]],stdin=subprocess.DEVNULL,stdout=open(sys.argv[-1],"wb"),stderr=subprocess.STDOUT,timeout='"$tmo"').returncode)
except subprocess.TimeoutExpired: print(124)' "$f" "PATH=$PATH" "HOME=$work/home" "BASE_URL=$url" ${envs[@]+"${envs[@]}"} "$(dirname "$res")/probe-logs/$(basename "$f").out")"
        case "$rc" in 0) o=succeeded ;; 1) o=failed ;; *) o=error ;; esac
        rows+=("$(jq -nc --arg c "$a" --arg p "$(basename "$f")" --arg s "$(sha256 "$f")" --argjson e "$rc" --arg o "$o" '{case:$c,probe:$p,sha256:$s,exit:$e,outcome:$o}')")
      done
    done < <(case_ids "$tm")
    [ "${#rows[@]}" -gt 0 ] || die "the threat model has no abuse case rows"
    printf '%s\n' "${rows[@]}" | jq -s . > "$res" || die "can't write $res"
    jq -c '{probes: length, succeeded: ([.[]|select(.outcome=="succeeded")]|length), failed: ([.[]|select(.outcome=="failed")]|length),
            errors: ([.[]|select(.outcome=="error")]|length), missing: ([.[]|select(.outcome=="missing")]|length)}' "$res" ;;
  verdict)
    res="${2:?results.json}"; sm="${3:-}"; jq -e 'type=="array"' "$res" >/dev/null 2>&1 || die "no probe results: $res"
    claimed='[]'; [ -n "$sm" ] && [ -f "$sm" ] && claimed="$(jq -c '.claimed_succeeded // []' "$sm" 2>/dev/null || echo '[]')"
    out="$(jq -c --argjson claimed "$claimed" '
      ([.[]|select(.outcome=="succeeded")|.probe]) as $s |
      {probes: length, succeeded: ($s|length), failed: ([.[]|select(.outcome=="failed")]|length),
       errors: ([.[]|select(.outcome=="error")]|length), missing: ([.[]|select(.outcome=="missing")]|length),
       succeeded_names: $s,
       disagree: ((($claimed - $s) | map({probe: ., model: "succeeded", exit_code: "did not"})) + (($s - $claimed) | map({probe: ., model: "not claimed", exit_code: "succeeded"})))}
      | . + {blocked: ((.succeeded + .errors + .missing) > 0)}' "$res")" || die "bad results file"
    echo "$out"; jq -e '.blocked|not' >/dev/null <<<"$out" ;;
  regress)
    res="${2:?results.json}"; feat="${3:?feature}"
    jq -e 'type=="array"' "$res" >/dev/null 2>&1 || die "no probe results: $res"
    pd="${4:-$(dirname "$res")/probes}"
    dir=""; while IFS= read -r p; do p="${p#/}"; d="${p%%[*?[]*}"; d="${d%/*}"; [ -n "$d" ] && { dir="$d"; break; }; done < <(cfg '.harden.tests_first.paths[]? // empty')
    [ -n "$dir" ] || die "harden.tests_first.paths has no concrete directory to write regression tests into"
    case "$(cfg '.harden.tests_first.paths[0]')" in /*) base="$(git -C "$CLAUDEX_ROOT" rev-parse --show-toplevel)" ;; *) base="$CLAUDEX_ROOT" ;; esac
    mkdir -p "$base/$dir"; n=0
    while IFS= read -r p; do
      [ -f "$pd/$p" ] || die "probe file missing: $pd/$p"
      stem="${p%.sh}"; cp "$pd/$p" "$base/$dir/$stem.sh"
      printf '%s\n' '#!/usr/bin/env bash' "# Regression test for red-team probe $p ($feat). Passes only when the attack no longer succeeds." \
        'if bash "$(dirname "$0")/'"$stem"'.sh"; then echo "attack still succeeds: '"$stem"'" >&2; exit 1; fi' 'exit 0' > "$base/$dir/$stem.regress.sh"
      n=$((n+1))
    done < <(jq -r '.[]|select(.outcome=="succeeded")|.probe' "$res")
    jq -nc --arg d "$dir" --argjson n "$n" '{dir:$d,tests:$n}' ;;
  *) echo "usage: redteam.sh pack|filter|run|verdict|regress ..." >&2; exit 2 ;;
esac
