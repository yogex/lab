#!/usr/bin/env bash
# Parse a brief (stdin). First line: FEATURE <id> ISSUE #<n> TIER <normal|high> [HARDEN].
# Prints {"feature","issue","tier","harden","harden_why","harden_plan","harden_threat","threat_actors","threat_entry_points","tests_first_paths","harden_build","harden_review","harden_redteam","keyword_hits",
#         "app_dir","spec_dir","base"} with paths from the config.
# HARDEN is on when either of these holds:
#   - the first line ends in HARDEN;
#   - state/<feature>.json already says harden: true (an earlier run turned it on).
# A configured harden keyword that matches the brief (whole words; HTML comments and the "Out of scope"
# section's first paragraph and list items are not matched) no longer turns HARDEN on. The matches are
# printed as "keyword_hits"; the risk rating decides, and a disagreement is recorded (risk.sh --keywords).
# A state file that isn't valid JSON, or a failed write of the flag, stops with an error.
# When on, it is recorded in state/<feature>.json, so later workflows keep it even if their
# brief is shorter. Nothing turns it off. A HARDEN brief must be TIER high.
source "$(dirname "$0")/lib.sh"
brief="$(cat)"; first="$(head -1 <<<"$brief")"
[[ "$first" =~ ^FEATURE\ ([^ ]+)\ ISSUE\ \#([0-9]+)\ TIER\ (normal|high)(\ HARDEN)?[[:space:]]*$ ]] \
  || { echo '{"error":"bad brief first line"}'; exit 1; }
feat="${BASH_REMATCH[1]}"; issue="${BASH_REMATCH[2]}"; tier="${BASH_REMATCH[3]}"
state="$CLAUDEX_ROOT/state/$feat.json"
harden=false; why=""; hits=()
[ -n "${BASH_REMATCH[4]}" ] && { harden=true; why="brief"; }
if [ -e "$state" ]; then
  st_json="$(jq -c . "$state")" || { echo '{"error":"state file is not valid JSON"}'; exit 1; }
else st_json='{}'; fi
if [ "$harden" = false ] && [ "$(jq -r '.harden // false' <<<"$st_json")" = true ]; then
  harden=true; why="state"
fi
postbuild="$(jq -r '.postbuild // ""' <<<"$st_json")"
if [ "$harden" = false ]; then
  # Text the keywords are matched against: HTML comments removed (template hints live there).
  # In an "Out of scope" section, its first paragraph and list items are skipped, because naming
  # a later feature there ("sign-in comes in F4") is not this feature touching it. Any later
  # paragraph in that section, and every other section, is matched.
  text="$(perl -0pe 's/<!--.*?-->//gs' <<<"$brief" | awk '
    /^#/ { oos = (tolower($0) ~ /^#+[ \t]*out of scope/); seen = 0; done = 0; blank = 0; if (oos) next; print; next }
    oos && /^[ \t]*$/ { if (seen) blank = 1; next }
    oos && /^[ \t]*([-*+]|[0-9]+\.)[ \t]/ { seen = 1; blank = 0; next }
    oos && !done { if (blank) done = 1; else { seen = 1; next } }
    { print }')"
  # Keywords no longer turn HARDEN on: the risk rating does (claudex-risk). A match is only an alarm.
  while IFS= read -r k; do
    [ -n "$k" ] && grep -qiwF -- "$k" <<<"$text" && hits+=("$k")
  done < <(cfg '.harden.keywords[]? // empty')
fi
if [ "$harden" = true ] && [ "$tier" != high ]; then
  jq -nc --arg why "$why" '{error:"HARDEN needs TIER high: re-run as high tier", harden_why:$why}'; exit 1
fi
if [ "$harden" = true ] && [ "$why" != state ]; then
  mkdir -p "$(dirname "$state")"
  jq --arg f "$feat" '{feature:$f} + . + {harden:true}' <<<"$st_json" > "$state.tmp" && mv "$state.tmp" "$state" \
    && jq -e '.harden == true' "$state" >/dev/null \
    || { echo '{"error":"could not record harden in the state file"}'; exit 1; }
fi
plan=""; threat=""; build=""; review=""; redteam=""
if [ "$harden" = true ]; then
  list="harness/hardening/CHECKLIST.md"; extra="$(cfg '.harden.checklist_extra // empty')"
  [ -n "$extra" ] && list="$list and $extra"
  # Data classes from the rating (state .risk.data_classes) load extra checklists: harden.class_checklists maps a class
  # to a file; unset, credential, otp, encryption and secret load harness/hardening/crypto.md.
  crypto=""
  while IFS= read -r dc; do [ -n "$dc" ] || continue
    cf="$(jq -r --arg c "$dc" '.harden.class_checklists[$c] // empty' "$CFG")"
    [ -n "$cf" ] || case "$dc" in credential|otp|encryption|secret) cf="harness/hardening/crypto.md" ;; esac
    [ -n "$cf" ] && [[ " $list " != *" $cf "* ]] && list="$list and $cf" && { [[ "$cf" == *crypto.md ]] && crypto=1; }
  done < <(jq -r '.risk.data_classes // [] | .[]' <<<"$st_json")
  plan="HARDEN: this feature needs security hardening. Read $list. Add a Hardening section to the plan with one task per checklist item, each citing its ID (H1, ...) and with its own test; mark an item that does not apply as '- [x] (n/a: <reason>)'."
  threat="HARDEN: the newest folder under specs/ has threat-model.md. Every abuse case in it (A1, ...) gets a task whose test shows the outcome in its Test column; the task cites the abuse case ID and its H items."
  if [ -n "$crypto" ]; then
    plan="$plan This feature handles credentials, one-time codes, secrets or encrypted data, so harness/hardening/crypto.md applies too: one task per C item (C1 to C8) with a property test, the library choice written down, and nothing home-made."
    threat="$threat The crypto checklist adds abuse cases: a replayed or guessed one-time code, a code compared in non-constant time, a reused nonce, a secret in a log, a stolen backup. Each cites its C items."
    redteam="Also try the crypto cases from harness/hardening/crypto.md: replay a one-time code, guess codes past the attempt limit, find a secret in logs or error text, read a stored seed or key without the app key."
  fi
  build="HARDEN: this feature needs security hardening. The Hardening tasks in plan.md come from $list; do them with their tests like any other task. Tests and test config written for those tasks are final once committed: if a later round must change one, say which and why in your final message."
  review="HARDEN: a separate security review (fresh Opus, no tools) checks $list against the diff and the threat model; its findings are filtered and recorded by the harness. Your job here is the acceptance criteria. Every file in fix-test-edits.txt is listed on the PR for the owner, whatever you rule."
fi
jq -nc --arg f "$feat" --argjson i "$issue" --arg t "$tier" --argjson h "$harden" --arg why "$why" \
  --arg hp "$plan" --arg ht "$threat" --arg hb "$build" --arg hr "$review" --arg hrt "$redteam" \
  --arg ta "$(cfg '[.harden.threat_model.actors[]?] | join(", ")')" --arg te "$(cfg '[.harden.threat_model.entry_points[]?] | join(", ")')" \
  --arg tp "$(cfg '[.harden.tests_first.paths[]?] | join(", ")')" \
  --argjson kh "$(printf '%s\n' "${hits[@]+"${hits[@]}"}" | jq -R . | jq -sc 'map(select(. != ""))')" --arg pb "$postbuild" --arg app "$(cfg .app_dir)" --arg spec "$(cfg .spec_dir)" --arg base "$BASE_BRANCH" \
  '{feature:$f,issue:$i,tier:$t,harden:$h,harden_why:$why,harden_plan:$hp,harden_threat:$ht,threat_actors:$ta,threat_entry_points:$te,tests_first_paths:$tp,harden_build:$hb,harden_review:$hr,harden_redteam:$hrt,keyword_hits:$kh,postbuild:$pb,app_dir:$app,spec_dir:$spec,base:$base}'
