#!/usr/bin/env bash
# Harness self-test for brief parsing (HARDEN) and the forge adapter. No network, no real gh:
# a fake gh on PATH stands in. Usage: selftest.sh   (uses the fixture config)
set -uo pipefail
export PYTHONDONTWRITEBYTECODE=1   # no __pycache__ left in harness/ for install.sh to copy
H="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export CLAUDEX_ROOT="$tmp/root" CLAUDEX_CONFIG="$H/fixture/claudex.json"; mkdir -p "$CLAUDEX_ROOT"
pass=0; fail=0
ok()  { pass=$((pass+1)); echo "ok   $1"; }
bad() { fail=$((fail+1)); echo "FAIL $1"; }
brief() { printf '%b' "$1" | "$H/scripts/brief.sh"; }
expect() { # name, brief text, jq test on output, expected exit code. F9 starts each case with no state.
  rm -f "$CLAUDEX_ROOT/state/F9.json"; out="$(brief "$2")"; rc=$?
  if [ "$rc" = "$4" ] && jq -e "$3" >/dev/null 2>&1 <<<"$out"; then ok "$1"; else bad "$1 (rc=$rc out=$out)"; fi
}
expect "plain normal brief"            'FEATURE F9 ISSUE #1 TIER normal\nShow a greeting\n'                 '.harden==false and .harden_plan==""' 0
expect "HARDEN on the first line"      'FEATURE F9 ISSUE #1 TIER high HARDEN\nShow a greeting\n'            '.harden==true and .harden_why=="brief" and (.harden_plan|test("CHECKLIST.md"))' 0
expect "keyword is only an alarm"       'FEATURE F9 ISSUE #1 TIER high\nAdd Sign-In for users\n'            '.harden==false and (.keyword_hits|index("sign-in"))' 0
expect "HARDEN refuses normal tier"    'FEATURE F9 ISSUE #1 TIER normal HARDEN\nShow a greeting\n'          '.error|test("TIER high")' 1
expect "keyword at normal tier is allowed" 'FEATURE F9 ISSUE #1 TIER normal\nReset a forgotten password\n'  '.harden==false and (.keyword_hits|index("password"))' 0
expect "whole words only"              'FEATURE F9 ISSUE #1 TIER normal\nPasswordless tokenizer, accessible\n' '.harden==false' 0
expect "out-of-scope mention ignored"  'FEATURE F9 ISSUE #1 TIER normal\n## Summary\nList items\n## Out of scope\nSign-in (later)\n' '.harden==false' 0
expect "keyword after out of scope"    'FEATURE F9 ISSUE #1 TIER high\n## Out of scope\nx\n## Notes\nStore the session\n' '.harden==false and (.keyword_hits|length)>0' 0
expect "hint in an HTML comment ignored" 'FEATURE F9 ISSUE #1 TIER normal\n## Risk tier\nnormal\n<!-- high: sign-in, sessions -->\n' '.harden==false' 0
expect "out-of-scope list items ignored" 'FEATURE F9 ISSUE #1 TIER normal\n## Out of scope\n\n- Sign-in (later)\n- Sessions\n' '.harden==false' 0
expect "text after out-of-scope checked" 'FEATURE F9 ISSUE #1 TIER high\n## Out of scope\nNothing.\n\nAlso: add password reset by email.\n' '(.keyword_hits|length)>0' 0
expect "plural and access words"         'FEATURE F9 ISSUE #1 TIER high\nRate-limit failed logins\n'                 '(.keyword_hits|length)>0' 0
expect "sharing and owners"              'FEATURE F9 ISSUE #1 TIER high\nShare a list; owners can revoke it\n'       '(.keyword_hits|length)>0' 0
expect "uploads and accounts"            'FEATURE F9 ISSUE #1 TIER high\nUsers upload avatars to their account\n'    '(.keyword_hits|length)>0' 0
expect "shared with is a keyword"        'FEATURE F9 ISSUE #1 TIER high\nLists can be shared with other users\n'   '(.keyword_hits|length)>0' 0
expect "shared header stays normal"      'FEATURE F9 ISSUE #1 TIER normal\nA shared header on every page\n'          '.harden==false and (.keyword_hits|length)==0' 0
expect "HARDEN recorded in state"        'FEATURE F7 ISSUE #1 TIER high HARDEN\nx\n'                                  '.harden==true' 0
jq -e '.harden==true' "$CLAUDEX_ROOT/state/F7.json" >/dev/null 2>&1 && ok "state file says harden" || bad "state file says harden"
expect "state keeps HARDEN on"           'FEATURE F7 ISSUE #1 TIER high\nshorter brief\n'                             '.harden==true and .harden_why=="state"' 0
expect "state refuses normal tier"       'FEATURE F7 ISSUE #1 TIER normal\nshorter brief\n'                           '.error|test("TIER high")' 1
expect "bad first line"                'FEATURE F9 TIER high\n'                                             '.error=="bad brief first line"' 1
expect "postbuild exposed (empty)"     'FEATURE F9 ISSUE #1 TIER high\nx\n'                                 '.postbuild==""' 0
expect "review text names the gate"    'FEATURE F9 ISSUE #1 TIER high HARDEN\nx\n'                          '.harden_review|test("fix-test-edits")' 0
expect "threat-model text for HARDEN"    'FEATURE F9 ISSUE #1 TIER high HARDEN\nx\n'                          '.harden_threat|test("threat-model.md")' 0
expect "no threat-model text otherwise" 'FEATURE F9 ISSUE #1 TIER normal\nx\n'                               '.harden_threat==""' 0

# checkpoint.sh keeps harden; review-pack.sh lists test config edits. Needs a git repo.
( cd "$CLAUDEX_ROOT" && git init -q && git config user.email t@t && git config user.name t \
  && mkdir -p harness/fixture src && echo '{}' > harness/fixture/package.json && echo a > src/a.ts \
  && git add -A && git commit -qm base && git update-ref "refs/remotes/origin/$(jq -r .base_branch "$CLAUDEX_CONFIG")" HEAD ) >/dev/null 2>&1
( cd "$CLAUDEX_ROOT" && "$H/scripts/checkpoint.sh" F7 reviewed next ) >/dev/null 2>&1
jq -e '.harden==true and .state=="reviewed"' "$CLAUDEX_ROOT/state/F7.json" >/dev/null 2>&1 && ok "checkpoint keeps harden" || bad "checkpoint keeps harden"
base="$(git -C "$CLAUDEX_ROOT" rev-parse HEAD)"
( cd "$CLAUDEX_ROOT" && echo '{"x":1}' > harness/fixture/package.json && echo b > src/a.ts && git commit -qam fix \
  && mkdir -p specs/007-x && echo '# spec' > specs/007-x/spec.md \
  && jq '.spec_dir="specs/007-x"' state/F7.json > state/F7.tmp && mv state/F7.tmp state/F7.json \
  && printf 'FEATURE F7 ISSUE #1 TIER high\nx\n' > "$tmp/issue.md" && echo '{}' > "$tmp/checks.json" \
  && "$H/scripts/review-pack.sh" "$tmp/pack" "$tmp/issue.md" "$tmp/checks.json" "$base" ) >/dev/null 2>&1
[ "$(cat "$tmp/pack/fix-test-edits.txt" 2>/dev/null)" = "harness/fixture/package.json" ] && ok "test config edit listed" || bad "test config edit listed ($(cat "$tmp/pack/fix-test-edits.txt" 2>/dev/null))"
grep -q "^Reviewed head: $(git -C "$CLAUDEX_ROOT" rev-parse HEAD)$" "$tmp/pack/head.txt" 2>/dev/null && ok "pack records the reviewed head" || bad "pack records the reviewed head"

# Failures stop: a missing comparison, a failed or unreadable state write.
rp() { ( cd "$CLAUDEX_ROOT" && "$H/scripts/review-pack.sh" "$tmp/p2" "$tmp/issue.md" "$tmp/checks.json" "$@" ) >/dev/null 2>&1; }
rp deadbeefdeadbeefdeadbeefdeadbeefdeadbeef; [ $? = 1 ] && ok "review-pack fails on an unknown fix base" || bad "review-pack fails on an unknown fix base"
bref="refs/remotes/origin/$(jq -r .base_branch "$CLAUDEX_CONFIG")"; bsha="$(git -C "$CLAUDEX_ROOT" rev-parse "$bref")"
git -C "$CLAUDEX_ROOT" update-ref -d "$bref"; rp "$base"; [ $? = 1 ] && ok "review-pack fails without the base ref" || bad "review-pack fails without the base ref"
git -C "$CLAUDEX_ROOT" update-ref "$bref" HEAD; rp "$base"; [ $? = 1 ] && ok "review-pack fails on an empty diff" || bad "review-pack fails on an empty diff"
git -C "$CLAUDEX_ROOT" update-ref "$bref" "$bsha"
( cd "$CLAUDEX_ROOT" && "$H/scripts/checkpoint.sh" F7 built next ) >/dev/null 2>&1
jq -e --arg h "$(git -C "$CLAUDEX_ROOT" rev-parse HEAD~1)" '.postbuild==$h and .harden==true' "$CLAUDEX_ROOT/state/F7.json" >/dev/null 2>&1 \
  && ok "built records postbuild" || bad "built records postbuild ($(jq -c . "$CLAUDEX_ROOT/state/F7.json"))"
expect "brief exposes postbuild"       'FEATURE F7 ISSUE #1 TIER high\nx\n'                                 '.postbuild|test("^[0-9a-f]{40}$")' 0
mkdir "$CLAUDEX_ROOT/state/F7.json.tmp"
( cd "$CLAUDEX_ROOT" && "$H/scripts/checkpoint.sh" F7 pr-open next ) >/dev/null 2>&1; rc=$?
{ [ "$rc" = 1 ] && jq -e '.state=="built"' "$CLAUDEX_ROOT/state/F7.json" >/dev/null; } && ok "checkpoint fails when the write fails" || bad "checkpoint fails when the write fails (rc=$rc)"
rmdir "$CLAUDEX_ROOT/state/F7.json.tmp"; mkdir -p "$CLAUDEX_ROOT/state/F6.json.tmp"; rm -f "$CLAUDEX_ROOT/state/F6.json"
out="$(brief 'FEATURE F6 ISSUE #1 TIER high HARDEN\nx\n')"; rc=$?
{ [ "$rc" = 1 ] && jq -e '.error|test("record harden")' >/dev/null <<<"$out"; } && ok "brief fails when HARDEN can't be recorded" || bad "brief fails when HARDEN can't be recorded (rc=$rc $out)"
rmdir "$CLAUDEX_ROOT/state/F6.json.tmp"; echo '{not json' > "$CLAUDEX_ROOT/state/F5.json"
out="$(brief 'FEATURE F5 ISSUE #1 TIER high\nx\n')"; rc=$?
[ "$rc" = 1 ] && ok "brief fails on a corrupt state file" || bad "brief fails on a corrupt state file (rc=$rc $out)"
( cd "$CLAUDEX_ROOT" && "$H/scripts/checkpoint.sh" F5 built next ) >/dev/null 2>&1
[ $? = 1 ] && grep -q 'not json' "$CLAUDEX_ROOT/state/F5.json" && ok "checkpoint refuses a corrupt state file" || bad "checkpoint refuses a corrupt state file"

# Fake gh: a small stand-in for GitHub's REST API through `gh api` (the scripts use REST only), plus
# `gh pr ready` (the one GraphQL call). It applies --jq with real jq and logs writes to $FAKE_LOG.
# FAKE_AUTH=1: the repo can't be read (offline mode). FAKE_PR: the branch's open PR. FAKE_LABELS: labels.
# FAKE_EVENTS: label events, as JSON or as "<label>\t<actor>" lines. FAKE_MERGED: the PR as REST returns it.
mkdir -p "$tmp/bin"; cat > "$tmp/bin/gh" <<'EOF'
#!/usr/bin/env bash
log() { echo "$*" >> "$FAKE_LOG"; }
if [ "$1 $2" = "pr ready" ]; then log "ready $*"; exit 0; fi
[ "$1" = api ] || { echo "fake gh: only 'gh api' and 'gh pr ready', got: $*" >&2; exit 64; }
shift; ep=""; m=""; q=""; fields=()
while [ $# -gt 0 ]; do case "$1" in
  -X|--method) m="$2"; shift 2 ;; -q|--jq) q="$2"; shift 2 ;; -f|-F|--field|--raw-field) fields+=("$2"); shift 2 ;;
  -H|--header) shift 2 ;; --paginate|--silent) shift ;; *) ep="$1"; shift ;; esac; done
[ -n "$m" ] || { [ "${#fields[@]}" -gt 0 ] && m=POST || m=GET; }
field() { local f v; for f in "${fields[@]}"; do [ "${f%%=*}" = "$1" ] || continue; v="${f#*=}"
  [ "${v:0:1}" = @ ] && v="$(cat "${v:1}")"; printf '%s\n' "$v"; done; }
out() { if [ -n "$q" ]; then jq -r "$q" <<<"$1"; else printf '%s\n' "$1"; fi; }
[ -n "${FAKE_API_FAIL:-}" ] && [ "$ep" != 'repos/{owner}/{repo}' ] && { echo "HTTP 502" >&2; exit 1; }
n="$(cut -d/ -f5 <<<"${ep%%\?*}")"; page=1; [[ "$ep" == *page=* ]] && page="${ep##*page=}"; page="${page%%&*}"
case "$m $ep" in
  'GET repos/{owner}/{repo}') [ "${FAKE_AUTH:-0}" = 0 ] || { echo "HTTP 401" >&2; exit 1; }; out '{"full_name":"o/r"}' ;;
  "GET user") out "{\"login\":\"${FAKE_ME:-claudex-bot}\"}" ;;
  "GET repos/o/r/pulls?state=open&head="*) if [ -n "${FAKE_PR:-}" ]; then out "[{\"number\":$FAKE_PR,\"draft\":${FAKE_ISDRAFT:-false}}]"; else out '[]'; fi ;;
  "GET repos/o/r/pulls?state=all&head="*) out "[{\"number\":${FAKE_PR:-12}}]" ;;
  "GET repos/o/r/pulls?"*) out "${FAKE_PULLS:-[]}" ;;
  "GET repos/o/r/pulls/77") out "${FAKE_TF:-{\}}" ;;
  "GET repos/o/r/pulls/"*) if [ -n "${FAKE_MERGED:-}" ]; then out "$FAKE_MERGED"; elif [ -n "${FAKE_ISSUE:-}" ]; then out "$FAKE_ISSUE"
    else out "{\"number\":$n,\"merged\":false,\"base\":{\"ref\":\"main\"},\"head\":{\"sha\":\"h0\"}}"; fi ;;
  "GET repos/o/r/issues/"*/labels*) [ -n "${FAKE_VIEW_FAIL:-}" ] && { echo "HTTP 502" >&2; exit 1; }
    out "$(printf '%s\n' ${FAKE_LABELS:-} | jq -R 'select(. != "") | {name:.}' | jq -sc .)" ;;
  "GET repos/o/r/issues/"*/events*) [ "$page" = 1 ] || { out '[]'; exit 0; }; e="${FAKE_EVENTS:-[]}"
    case "$e" in \[*) out "$e" ;; *) out "$(printf '%b' "$e" | jq -R 'select(. != "") | split("\t") | {event:"labeled",label:{name:.[0]},actor:{login:.[1]}}' | jq -sc .)" ;; esac ;;
  "GET repos/o/r/issues/"*/comments*) [ "$page" = 1 ] || { out '[]'; exit 0; }
    out "$(printf '%b' "${FAKE_COMMENTS:-}" | jq -R 'select(. != "") | {body:.}' | jq -sc .)" ;;
  "POST repos/o/r/labels") log "label $(field name)"; out '{}' ;;
  "POST repos/o/r/issues/"*/labels) log "label-add $n $(field 'labels[]' | tr '\n' ' ')"; out '[]' ;;
  "DELETE repos/o/r/issues/"*/labels/*) log "label-remove $n ${ep##*/}" ;;
  "POST repos/o/r/issues/"*/comments) log "comment $n"; field body >> "$FAKE_LOG"; out '{}' ;;
  "POST repos/o/r/issues") log "issue $(field title) labels=$(field 'labels[]' | tr '\n' ' ')"; out '{"number":90,"html_url":"https://github.com/o/r/issues/90"}' ;;
  "POST repos/o/r/pulls") log "${GH_TOKEN:+token=$GH_TOKEN }create head=$(field head) base=$(field base) title=$(field title) draft=$(field draft)"
    out '{"number":88,"html_url":"https://github.com/o/r/pull/88"}' ;;
  "PATCH repos/o/r/pulls/"*) log "edit $n"; out '{}' ;;
  "PUT repos/o/r/pulls/"*/merge) log "merged $n $(field sha)"; out '{"merged":true,"message":"merged"}' ;;
  *) echo "fake gh: unhandled $m $ep" >&2; exit 64 ;;
esac
EOF
unset GH_TOKEN GITHUB_TOKEN CLAUDEX_BOT_TOKEN CLAUDEX_AGENT CLAUDEX_AGENT_LOGIN; export GITHUB_REPOSITORY=o/r
chmod +x "$tmp/bin/gh"; export PATH="$tmp/bin:$PATH" FAKE_LOG="$tmp/gh.log"; : > "$FAKE_LOG"
FAKE_LABELS="harden other" "$H/scripts/forge.sh" merge 7 2>/dev/null; rc=$?
{ [ "$rc" = 4 ] && ! grep -q "merged 7" "$FAKE_LOG"; } && ok "merge refuses a harden PR" || bad "merge refuses a harden PR (rc=$rc)"
FAKE_LABELS="tests-first" "$H/scripts/forge.sh" merge 5 2>/dev/null; rc=$?
{ [ "$rc" = 4 ] && ! grep -q "merged 5" "$FAKE_LOG"; } && ok "merge refuses a tests-first PR" || bad "merge refuses a tests-first PR (rc=$rc)"
FAKE_VIEW_FAIL=1 "$H/scripts/forge.sh" merge 6 2>/dev/null; rc=$?
{ [ "$rc" = 4 ] && ! grep -q "merged 6" "$FAKE_LOG"; } && ok "merge refuses when labels can't be read" || bad "merge refuses when labels can't be read (rc=$rc)"
FAKE_LABELS="other" "$H/scripts/forge.sh" merge 8 >/dev/null 2>&1; rc=$?
{ [ "$rc" = 0 ] && grep -q "merged 8" "$FAKE_LOG"; } && ok "merge allows other PRs" || bad "merge allows other PRs (rc=$rc)"
"$H/scripts/forge.sh" pr-create b base "t" /dev/null harden >/dev/null 2>&1
{ grep -q "^label harden$" "$FAKE_LOG" && grep -q "^label-add 88 bengine harden" "$FAKE_LOG"; } && ok "pr-create adds the harden label" || bad "pr-create adds the harden label"
: > "$FAKE_LOG"; "$H/scripts/forge.sh" pr-create b base "t" /dev/null harden draft >/dev/null 2>&1
grep -q "create .*draft=true" "$FAKE_LOG" && ok "pr-create opens a draft" || bad "pr-create opens a draft"
: > "$FAKE_LOG"; FAKE_PR=12 "$H/scripts/forge.sh" pr-create b base "t" /dev/null harden draft >/dev/null 2>&1
{ ! grep -q "^create" "$FAKE_LOG" && grep -q "^edit 12$" "$FAKE_LOG" && grep -q "^label-add 12 bengine harden" "$FAKE_LOG" && grep -q "ready pr ready 12 --undo" "$FAKE_LOG"; } \
  && ok "re-ship updates the open PR and makes it a draft" || bad "re-ship updates the open PR and makes it a draft ($(tr '\n' ';' < "$FAKE_LOG"))"
: > "$FAKE_LOG"; FAKE_PR=12 FAKE_ISDRAFT=true "$H/scripts/forge.sh" pr-create b base "t" /dev/null harden >/dev/null 2>&1
{ grep -q "^edit 12$" "$FAKE_LOG" && grep -q "ready pr ready 12$" "$FAKE_LOG"; } && ok "approved re-ship marks the draft ready" || bad "approved re-ship marks the draft ready ($(tr '\n' ';' < "$FAKE_LOG"))"
out="$(FAKE_AUTH=1 "$H/scripts/forge.sh" merge 9)"; rc=$?; f="$(jq -r .request <<<"$out" 2>/dev/null)"
{ [ "$rc" = 3 ] && jq -e '.note|test("harden")' "$f" >/dev/null 2>&1; } && ok "offline merge request carries the harden note" || bad "offline merge request carries the harden note (rc=$rc)"

# verify-claims.sh: checks the review's claims against the repo. The pack from above lists
# harness/fixture/package.json as a test edit.
( cd "$CLAUDEX_ROOT" && mkdir -p harness/fixture/test/unit \
  && printf "test('adds one', () => {})\n" > harness/fixture/test/unit/a.test.mjs && git add -A && git commit -qm tests ) >/dev/null 2>&1
vh="$(git -C "$CLAUDEX_ROOT" rev-parse HEAD)"; rule='{"file":"harness/fixture/package.json","ruling":"accept","why":"x"}'
vc() { # name, ac evidence, rulings json, jq test on output, expected exit code
  jq -nc --arg ev "$2" --argjson r "$3" '{verdict:"approve",ac:[{ac:"AC1",status:"met",evidence:$ev},{ac:"AC2",status:"partial",evidence:"none"}],findings:[],test_edit_rulings:$r,cannot_verify:[]}' > "$tmp/rev.json"
  out="$( cd "$CLAUDEX_ROOT" && "$H/scripts/verify-claims.sh" "$tmp/pack" "$tmp/rev.json" "$vh" 2>&1)"; rc=$?
  if [ "$rc" = "$5" ] && { [ "$5" != 0 ] || jq -e "$4" >/dev/null 2>&1 <<<"$out"; }; then ok "$1"; else bad "$1 (rc=$rc out=$out)"; fi
}
vc "verify: cited test found"        'harness/fixture/test/unit/a.test.mjs: "adds one"' "[$rule]" '.ok and .contradicted==0 and (.claims|length)==2' 0
vc "verify: app-relative path"       'test/unit/a.test.mjs "adds one"'                   "[$rule]" '.ok and .claims[0].status=="verified"' 0
vc "verify: missing file"            'test/unit/gone.test.mjs "adds one"'                "[$rule]" '(.ok|not) and .claims[0].status=="contradicted"' 0
vc "verify: test name not in file"   'test/unit/a.test.mjs "rejects zero"'               "[$rule]" '(.ok|not) and (.claims[0].reason|test("rejects zero"))' 0
vc "verify: no path is unverified"   'covered by the unit tests'                         "[$rule]" '.ok and .claims[0].status=="unverified"' 0
vc "verify: unruled test edit"       'test/unit/a.test.mjs "adds one"'                   '[]'      '(.ok|not) and (.claims|any(.kind=="test_edit" and .status=="contradicted"))' 0
vc "verify: ruling on unlisted file" 'test/unit/a.test.mjs "adds one"' "[$rule,{\"file\":\"other.test.mjs\",\"ruling\":\"accept\",\"why\":\"x\"}]" '.ok and (.claims|any(.claim=="other.test.mjs" and .status=="unverified"))' 0
echo 'not json' > "$tmp/bad.json"
( cd "$CLAUDEX_ROOT" && "$H/scripts/verify-claims.sh" "$tmp/pack" "$tmp/bad.json" "$vh" ) >/dev/null 2>&1; [ $? = 1 ] && ok "verify: unreadable review fails" || bad "verify: unreadable review fails"

# Owner decision: only owner:* labels the owner (fixture-owner) added count. Fake gh prints
# label events as "<label>\t<actor>" lines, oldest first.
od() { "$H/scripts/forge.sh" owner-decision b 2>/dev/null; }
d() { od | jq -r .decision 2>/dev/null; }
[ "$(FAKE_LABELS="needs-owner" d)" = none ] && ok "decision: none without owner labels" || bad "decision: none without owner labels"
[ "$(FAKE_LABELS="owner:accept" FAKE_EVENTS='owner:accept\tfixture-owner\n' d)" = accept ] && ok "decision: owner accept" || bad "decision: owner accept ($(FAKE_LABELS="owner:accept" FAKE_EVENTS='owner:accept\tfixture-owner\n' od))"
out="$(FAKE_LABELS="owner:accept" FAKE_EVENTS='owner:accept\tsome-bot\n' od)"
jq -e '.decision=="none" and (.ignored[0]|test("some-bot"))' >/dev/null 2>&1 <<<"$out" && ok "decision: label by someone else ignored" || bad "decision: label by someone else ignored ($out)"
[ "$(FAKE_LABELS="owner:accept" FAKE_EVENTS='owner:accept\tfixture-owner\nowner:accept\tsome-bot\n' d)" = none ] && ok "decision: last adder counts" || bad "decision: last adder counts"
[ "$(FAKE_LABELS="owner:accept owner:rework" FAKE_EVENTS='owner:accept\tfixture-owner\nowner:rework\tfixture-owner\n' d)" = rework ] && ok "decision: both means rework" || bad "decision: both means rework"
FAKE_LABELS="owner:accept" FAKE_API_FAIL=1 "$H/scripts/forge.sh" owner-decision b >/dev/null 2>&1; [ $? = 4 ] && ok "decision: unreadable events fail closed" || bad "decision: unreadable events fail closed"
: > "$FAKE_LOG"; "$H/scripts/forge.sh" pr-label b add needs-owner >/dev/null 2>&1
grep -q "^label-add 12 needs-owner" "$FAKE_LOG" && ok "pr-label adds a label" || bad "pr-label adds a label ($(tr '\n' ';' < "$FAKE_LOG"))"

# nudge.sh never fails the run. Fake curl prints the status in $FAKE_CURL and logs the call.
cat > "$tmp/bin/curl" <<'EOF2'
#!/usr/bin/env bash
echo "curl $*" >> "$FAKE_LOG"; [ "${FAKE_CURL:-200}" = down ] && exit 7; printf '%s' "${FAKE_CURL:-200}"
EOF2
chmod +x "$tmp/bin/curl"
: > "$FAKE_LOG"; out="$("$H/scripts/nudge.sh" b "T1" m)"
{ jq -e '.sent==true and .via=="github"' >/dev/null 2>&1 <<<"$out" && grep -q "^comment 12$" "$FAKE_LOG" && grep -q "^@fixture-owner \*\*T1" "$FAKE_LOG"; } && ok "nudge: github comment mentions owner" || bad "nudge: github comment mentions owner ($out)"
: > "$FAKE_LOG"; out="$(FAKE_COMMENTS='x\n<!-- claudex-nudge: T1 -->\n' "$H/scripts/nudge.sh" b "T1" m)"
{ jq -e '.sent==false' >/dev/null 2>&1 <<<"$out" && ! grep -q "pr comment" "$FAKE_LOG"; } && ok "nudge: same title sent once" || bad "nudge: same title sent once ($out)"
out="$(FAKE_ME=fixture-owner "$H/scripts/nudge.sh" b "T2" m)"; jq -e '.reason|test("won.t notify")' >/dev/null 2>&1 <<<"$out" && ok "nudge: warns when gh is the owner" || bad "nudge: warns when gh is the owner ($out)"
out="$(CLAUDEX_NUDGE=ntfy CLAUDEX_NTFY_TOPIC='' "$H/scripts/nudge.sh" b t m)"; rc=$?
{ [ "$rc" = 0 ] && jq -e '.sent==false' >/dev/null <<<"$out"; } && ok "nudge: ntfy without topic sends nothing" || bad "nudge: ntfy without topic sends nothing ($out)"
out="$(CLAUDEX_NUDGE=ntfy CLAUDEX_NTFY_TOPIC=tp "$H/scripts/nudge.sh" b t m)"; jq -e '.sent==true' >/dev/null 2>&1 <<<"$out" && ok "nudge: ntfy sent" || bad "nudge: ntfy sent ($out)"
out="$(CLAUDEX_NUDGE=ntfy CLAUDEX_NTFY_TOPIC=tp FAKE_CURL=down "$H/scripts/nudge.sh" b t m)"; rc=$?
{ [ "$rc" = 0 ] && jq -e '.sent==false' >/dev/null <<<"$out"; } && ok "nudge: failure still exits 0" || bad "nudge: failure still exits 0 ($rc $out)"

# feature.sh refuses to stack on a pr-draft feature until the owner accepts it.
git -C "$CLAUDEX_ROOT" branch -q simulation/claudex-f8 2>/dev/null
jq -n '{feature:"F8",state:"pr-draft",branch:"simulation/claudex-f8"}' > "$CLAUDEX_ROOT/state/F8.json"
: > "$FAKE_LOG"; ( cd "$CLAUDEX_ROOT" && FAKE_LABELS="needs-owner" "$H/scripts/feature.sh" start F10 simulation/claudex-f8 ) >/dev/null 2>&1; rc=$?
{ [ "$rc" = 5 ] && grep -q "^comment 12$" "$FAKE_LOG" && grep -q "F10 blocked by F8" "$FAKE_LOG" && ! ls -d "$tmp"/.claudex-wt/*/F10 >/dev/null 2>&1; } && ok "feature: draft dependency blocks and nudges" || bad "feature: draft dependency blocks and nudges (rc=$rc)"
( cd "$CLAUDEX_ROOT" && FAKE_LABELS="owner:accept" FAKE_EVENTS='owner:accept\tfixture-owner\n' "$H/scripts/feature.sh" start F10 simulation/claudex-f8 ) >/dev/null 2>&1; rc=$?
{ [ "$rc" = 0 ] && ls -d "$tmp"/.claudex-wt/*/F10 >/dev/null 2>&1; } && ok "feature: owner accept unblocks" || bad "feature: owner accept unblocks (rc=$rc)"
jq -n '{feature:"F8",state:"merged",branch:"simulation/claudex-f8"}' > "$CLAUDEX_ROOT/state/F8.json"
( cd "$CLAUDEX_ROOT" && FAKE_API_FAIL=1 "$H/scripts/feature.sh" start F11 simulation/claudex-f8 ) >/dev/null 2>&1; [ $? = 0 ] && ok "feature: non-draft dependency not checked" || bad "feature: non-draft dependency not checked"
git -C "$CLAUDEX_ROOT" worktree prune 2>/dev/null

# verify-base.sh (Layer 2a): real node:test runs against the base commit of a scratch repo.
R="$tmp/vb"; mkdir -p "$R/app/src" "$R/app/test/unit"
jq -n '{version:1,project:"vb",owner:"fixture-owner",base_branch:"main",app_dir:"app",spec_dir:"specs",
  test_config:[],hooks:{pre_checks:null},checks:[],
  verify:{base_setup:[],budget_minutes:15,runners:[{glob:"test/unit/*",
    run:"node --test --test-reporter=junit --test-reporter-destination={junit} --test-name-pattern={name} {file}"}]}}' > "$tmp/vb.json"
echo 'export function add(a, b) { return a + b }' > "$R/app/src/add.mjs"
printf "import { test } from 'node:test'\nimport assert from 'node:assert/strict'\nimport { add } from '../../src/add.mjs'\ntest('adds', () => assert.equal(add(1, 2), 3))\n" > "$R/app/test/unit/add.test.mjs"
( cd "$R" && git init -q -b main && git config user.email t@t && git config user.name t && git add -A && git commit -qm base \
  && git update-ref refs/remotes/origin/main HEAD ) >/dev/null 2>&1
printf 'export function add(a, b) { return a + b }\nexport function double(x) { return 2 * x }\n' > "$R/app/src/add.mjs"
cat >> "$R/app/test/unit/add.test.mjs" <<EOF2
test('doubles', async () => { const m = await import('../../src/add.mjs'); assert.equal(m.double?.(2), 4) })
test('flaky one', async () => { const fs = await import('node:fs'); const f = '$tmp/flaky-count'
  const n = fs.existsSync(f) ? Number(fs.readFileSync(f, 'utf8')) : 0; fs.writeFileSync(f, String(n + 1)); assert.equal(n % 2, 1) })
test('evil \$(touch $tmp/PWNED)', () => assert.ok(true))
EOF2
( cd "$R" && git add -A && git commit -qm head ) >/dev/null 2>&1; vbh="$(git -C "$R" rev-parse HEAD)"
jq -n --arg t "$tmp" '{verdict:"approve",findings:[],test_edit_rulings:[],cannot_verify:[],ac:[
  {ac:"A1",status:"met",evidence:"app/test/unit/add.test.mjs \"doubles\""},
  {ac:"A2",status:"met",evidence:"test/unit/add.test.mjs \"adds\""},
  {ac:"A3",status:"met",evidence:"test/unit/add.test.mjs \"flaky one\""},
  {ac:"A4",status:"met",evidence:("test/unit/add.test.mjs \"evil $(touch " + $t + "/PWNED)\"")},
  {ac:"A5",status:"met",evidence:"test/unit/add.test.mjs \"doubles\""}]}' > "$tmp/vb-rev.json"
jq -n '{ok:true,claims:(([range(1;5)] | map({kind:"ac",claim:("A"+tostring),status:"verified",reason:""})) + [{kind:"ac",claim:"A5",status:"unverified",reason:""}])}' > "$tmp/vb-l1.json"
vb() { ( cd "$R" && CLAUDEX_ROOT="$R" CLAUDEX_CONFIG="$1" "$H/scripts/verify-base.sh" "$tmp/vb-rev.json" "$tmp/vb-l1.json" "$vbh" "$tmp/vb-out-$2" 2>&1 ); }
out="$(vb "$tmp/vb.json" 1)"
st() { jq -r --arg a "$1" '.claims[] | select(.ac == $a) | .status + "/" + .reason' <<<"$out" 2>/dev/null; }
[ "$(st A1)" = verified/fails_on_base ] && ok "2a: new test fails on base" || bad "2a: new test fails on base ($(st A1) $out)"
[ "$(st A2)" = open/passes_on_base ] && ok "2a: old test passes on base" || bad "2a: old test passes on base ($(st A2))"
[ "$(st A3)" = open/flaky_on_base ] && ok "2a: flaky test stays open" || bad "2a: flaky test stays open ($(st A3))"
{ [ "$(st A4)" = open/passes_on_base ] && [ ! -e "$tmp/PWNED" ]; } && ok "2a: test name can't run shell" || bad "2a: test name can't run shell ($(st A4); pwned=$([ -e "$tmp/PWNED" ] && echo yes))"
{ [ -z "$(st A5)" ] && jq -e '.needs_judge=="yes" and .open==3' >/dev/null <<<"$out"; } && ok "2a: only layer 1 verified claims run" || bad "2a: only layer 1 verified claims run"
[ "$(git -C "$R" worktree list | wc -l | tr -d ' ')" = 1 ] && ok "2a: scratch worktree removed" || bad "2a: scratch worktree removed ($(git -C "$R" worktree list))"
jq '.verify.budget_minutes = 0' "$tmp/vb.json" > "$tmp/vb0.json"; out="$(vb "$tmp/vb0.json" 2)"
[ "$(st A1)" = open/not_runnable ] && ok "2a: budget used up" || bad "2a: budget used up ($(st A1))"
jq '.verify.base_setup = ["false"]' "$tmp/vb.json" > "$tmp/vbf.json"; out="$(vb "$tmp/vbf.json" 3)"
{ [ "$(st A1)" = open/not_runnable ] && jq -e '.claims[0].detail|test("base_setup")' >/dev/null <<<"$out"; } && ok "2a: setup failure is not_runnable" || bad "2a: setup failure is not_runnable ($out)"
echo 'not json' > "$tmp/vb-bad.json"
( cd "$R" && CLAUDEX_ROOT="$R" CLAUDEX_CONFIG="$tmp/vb.json" "$H/scripts/verify-base.sh" "$tmp/vb-bad.json" "$tmp/vb-l1.json" "$vbh" "$tmp/vb-out-4" ) >/dev/null 2>&1
[ $? = 1 ] && ok "2a: unreadable review fails" || bad "2a: unreadable review fails"

# judge-pack.sh (2b input), from the 2a run above.
mkdir -p "$tmp/vbrev"; git -C "$R" diff origin/main...HEAD > "$tmp/vbrev/diff.patch"
pk="$(cd "$R" && CLAUDEX_ROOT="$R" CLAUDEX_CONFIG="$tmp/vb.json" "$H/scripts/judge-pack.sh" "$tmp/vb-rev.json" "$tmp/vb-out-1/verify-base.json" "$tmp/vbrev" "$vbh" "$tmp/pack.md" 2>&1)"
{ grep -q "^## C3" "$tmp/pack.md" && ! grep -q "^## C4" "$tmp/pack.md" && grep -q "test('doubles'" "$tmp/pack.md" \
  && grep -q "Imported by the test: \`app/src/add.mjs\`" "$tmp/pack.md" && grep -q "^+export function double" "$tmp/pack.md" \
  && ! grep -q "^diff --git a/app/test" "$tmp/pack.md"; } && ok "judge-pack: open claims, test, imports, app diff only" || bad "judge-pack: open claims, test, imports, app diff only ($(head -c 300 <<<"$pk"))"

# verify-gate.sh: artifacts fixtures; run from the scratch repo for the tree check.
G="$tmp/gate"
gate() { # handoff, judge-state; prints the gate output
  ( cd "$R" && CLAUDEX_ROOT="$R" CLAUDEX_CONFIG="$tmp/vb.json" "$H/scripts/verify-gate.sh" "$G" "$1" "$2" 2>/dev/null ); }
gset() { # layer1 json, 2a json ('' = missing), judge json ('' = missing)
  rm -rf "$G"; mkdir -p "$G"; printf '%s' "$1" > "$G/verify.json"
  [ -n "$2" ] && printf '%s' "$2" > "$G/verify-base.json"; [ -n "$3" ] && printf '%s' "$3" > "$G/judge.json"
  cp "$tmp/pack.md" "$G/judge-pack.md"; }
L1OK='{"ok":true,"contradicted":0,"unverified":0,"claims":[{"kind":"ac","claim":"A1","status":"verified","reason":""},{"kind":"ac","claim":"A2","status":"verified","reason":""}]}'
B0='{"ok":true,"open":0,"needs_judge":"no","claims":[{"ac":"A1","status":"verified","reason":"fails_on_base","runs":[]}]}'
B1='{"ok":true,"open":1,"needs_judge":"yes","claims":[{"ac":"A1","status":"verified","reason":"fails_on_base","runs":[]},{"ac":"A2","status":"open","reason":"passes_on_base","runs":[]}]}'
q="test('doubles', async () => { const m = await import('../../src/add.mjs'); assert.equal(m.double?.(2), 4) })"
JC="$(jq -nc --arg q "$q" '{claims:[{id:"C1",verdict:"contradicted",quote:$q,why:"x"}]}')"
JF='{"claims":[{"id":"C1","verdict":"contradicted","quote":"this line is not in the pack at all","why":"x"}]}'
gh_() { jq -r "$1" <<<"$out" 2>/dev/null; }
gset "$L1OK" "$B0" ""; out="$(gate ready skipped)"
[ "$(gh_ '.handoff + "/" + (.ok|tostring)')" = ready/true ] && ok "gate: all verified stays ready" || bad "gate: all verified stays ready ($out)"
gset '{"ok":false,"contradicted":1,"unverified":0,"claims":[]}' "" ""; out="$(gate ready none)"
[ "$(gh_ '.handoff + "/" + .draft_reason')" = draft/verifier ] && ok "gate: layer 1 contradiction drafts" || bad "gate: layer 1 contradiction drafts ($out)"
gset "$L1OK" "" ""; out="$(gate ready none)"
{ [ "$(gh_ .handoff)" = draft ] && grep -q "2a could not run" <<<"$(gh_ '.reasons[0]')"; } && ok "gate: missing 2a drafts" || bad "gate: missing 2a drafts ($out)"
gset "$L1OK" "$B1" ""; out="$(gate ready failed)"
{ [ "$(gh_ .handoff)" = draft ] && grep -q "2b could not run" <<<"$(gh_ '.reasons[0]')"; } && ok "gate: failed judge drafts" || bad "gate: failed judge drafts ($out)"
gset "$L1OK" "$B1" "$JC"; out="$(gate ready completed)"
{ [ "$(gh_ '.handoff + "/" + (.contradicted|tostring)')" = draft/1 ] && grep -q "contradicted: \"test('doubles'" "$G/verify-report.md"; } && ok "gate: judge contradiction with real quote drafts" || bad "gate: judge contradiction with real quote drafts ($out)"
gset "$L1OK" "$B1" "$JF"; out="$(gate ready completed)"
{ [ "$(gh_ '.handoff + "/" + (.unverified|tostring)')" = ready/1 ] && grep -q "quote not found" "$G/verify-report.md"; } && ok "gate: invented quote is unverified" || bad "gate: invented quote is unverified ($out)"
gset "$L1OK" "$B0" ""; out="$(gate draft skipped)"
[ "$(gh_ '.handoff + "/" + .draft_reason')" = draft/review ] && ok "gate: never raises a handoff" || bad "gate: never raises a handoff ($out)"
gset "$L1OK" "$B1" "$JF"; echo "0000 changed" > "$G/tree-before.txt"; : > "$FAKE_LOG"; out="$(gate ready completed)"
[ "$(gh_ .handoff)" = stop ] && ok "gate: changed tree stops the run" || bad "gate: changed tree stops the run ($out)"
( cd "$R" && "$H/scripts/tree-print.sh" ) > "$G/tree-before.txt"; out="$(gate ready completed)"
{ [ "$(gh_ .handoff)" = ready ] && jq -e '.handoff == "ready"' "$G/verify-gate.json" >/dev/null 2>&1; } && ok "gate: unchanged tree passes; output saved" || bad "gate: unchanged tree passes; output saved ($out)"

# metrics.py: verifier counts from a small fake Archon database.
python3 - "$tmp/archon.db" <<'PY'
import json, sqlite3, sys
c = sqlite3.connect(sys.argv[1])
c.execute("create table remote_agent_workflow_runs (id text, workflow_name text, status text, started_at text, completed_at text, user_message text)")
c.execute("create table remote_agent_workflow_events (id integer primary key, workflow_run_id text, event_type text, data text)")
def run(rid, feat, day, gate, judged):
    c.execute("insert into remote_agent_workflow_runs values (?,?,?,?,?,?)", (rid, "claudex-ship-normal", "completed", day + " 10:00", day + " 11:00", "FEATURE %s ISSUE #1 TIER normal\nx" % feat))
    ev = [("verify-base", {"ok": True, "open": 1, "needs_judge": "yes", "by_reason": {"fails_on_base": 2, "passes_on_base": 1}}), ("verify-gate", gate)]
    if judged: ev.insert(1, ("verify-judge", {"claims": []}))
    for node, out in ev:
        c.execute("insert into remote_agent_workflow_events (workflow_run_id, event_type, data) values (?,?,?)",
                  (rid, "node_completed", json.dumps({"node": {"id": node}, "node_output": json.dumps(out)})))
run("r1", "F20", "2026-12-01", {"handoff": "draft", "draft_reason": "verifier", "reasons": ["2b: 1 claim(s) contradicted"]}, True)
run("r2", "F21", "2026-12-09", {"handoff": "ready", "draft_reason": "", "reasons": []}, False)
c.commit()
PY
jq -n '{feature:"F20",state:"pr-draft",branch:"simulation/claudex-f20"}' > "$CLAUDEX_ROOT/state/F20.json"
out="$(FAKE_LABELS="owner:rework" FAKE_EVENTS='owner:rework\tfixture-owner\n' python3 "$H/scripts/metrics.py" --db "$tmp/archon.db" --weekly --decisions 2>&1)"
{ jq -e '.features[] | select(.id=="F20") | .verify | .drafts_by_judge==1 and .judge_calls==1 and .base_by_reason.passes_on_base==1 and .owner_decision=="rework"' >/dev/null <<<"$out" \
  && jq -e '[.weekly[].week] == ["2026-W49","2026-W50"] and .weekly[0].owner_rework==1 and .weekly[1].drafts_by_verifier==0' >/dev/null <<<"$out"; } \
  && ok "metrics: verifier counts, weekly, owner decisions" || bad "metrics: verifier counts, weekly, owner decisions ($(head -c 400 <<<"$out"))"

# Guard (W1): an agent change to a protected path fails; the agent is known by label (ever), login or CLAUDEX_AGENT=1.
g="$tmp/g"; mkdir -p "$g/proj/src" "$g/proj/harness" "$g/proj/tests/acceptance" "$g/.github"
( cd "$g" && git init -q && git config user.email t@t && git config user.name t && echo a > proj/src/a && echo h > proj/harness/h \
  && echo t > proj/tests/acceptance/t && echo w > .github/w && git add -A && git commit -qm base && git branch -q gbase ) >/dev/null 2>&1
gd() { ( cd "$g/proj" && CLAUDEX_ROOT="$g/proj" "$H/scripts/guard.sh" "$@" ) 2>&1; }
gchange() { ( cd "$g" && git checkout -q -B "w$RANDOM" gbase && for f in "$@"; do echo x >> "$f"; done && git add -A && git commit -qm c ) >/dev/null 2>&1; }
gchange proj/harness/h; out="$(gd local gbase)"; rc=$?
{ [ "$rc" = 0 ] && grep -q "not an agent change" <<<"$out"; } && ok "guard: non-agent change passes" || bad "guard: non-agent change passes (rc=$rc $out)"
out="$(CLAUDEX_AGENT=1 gd local gbase)"; rc=$?
{ [ "$rc" = 1 ] && grep -q "proj/harness/h" <<<"$out"; } && ok "guard: agent edit to harness/ fails" || bad "guard: agent edit to harness/ fails (rc=$rc $out)"
gchange proj/src/a; out="$(CLAUDEX_AGENT=1 gd local gbase)"; rc=$?
[ "$rc" = 0 ] && ok "guard: agent edit outside protected paths passes" || bad "guard: agent edit outside protected paths passes (rc=$rc $out)"
gchange .github/w proj/tests/acceptance/t; out="$(CLAUDEX_AGENT=1 gd local gbase)"; rc=$?
{ [ "$rc" = 1 ] && grep -q "^  .github/w" <<<"$out" && grep -q "proj/tests/acceptance/t" <<<"$out"; } && ok "guard: repo-root and test paths listed" || bad "guard: repo-root and test paths listed (rc=$rc $out)"
gchange proj/src/a; echo n > "$g/proj/tests/acceptance/new"; out="$(CLAUDEX_AGENT=1 gd local gbase)"; rc=$?; rm -f "$g/proj/tests/acceptance/new"
[ "$rc" = 1 ] && ok "guard: uncommitted new test file fails" || bad "guard: uncommitted new test file fails (rc=$rc $out)"
gchange proj/harness/h; gh0="$(cd "$g" && git rev-parse gbase)"; gh1="$(cd "$g" && git rev-parse HEAD)"
out="$(FAKE_EVENTS='[{"event":"labeled","label":{"name":"bengine"}},{"event":"unlabeled","label":{"name":"bengine"}}]' FAKE_ISSUE='{"labels":[],"user":{"login":"owner"}}' gd ci 5 "$gh0" "$gh1")"; rc=$?
{ [ "$rc" = 1 ] && grep -q "label bengine" <<<"$out"; } && ok "guard: a removed agent label still counts" || bad "guard: a removed agent label still counts (rc=$rc $out)"
out="$(CLAUDEX_AGENT_LOGIN=botty FAKE_EVENTS='[]' FAKE_ISSUE='{"labels":[],"user":{"login":"botty"}}' gd ci 5 "$gh0" "$gh1")"; rc=$?
[ "$rc" = 1 ] && ok "guard: agent login counts" || bad "guard: agent login counts (rc=$rc $out)"
out="$(FAKE_EVENTS='[]' FAKE_ISSUE='{"labels":[],"user":{"login":"owner"}}' gd ci 5 "$gh0" "$gh1")"; rc=$?
[ "$rc" = 0 ] && ok "guard: owner PR without the label passes" || bad "guard: owner PR without the label passes (rc=$rc $out)"
out="$(FAKE_API_FAIL=1 gd ci 5 "$gh0" "$gh1")"; rc=$?
[ "$rc" = 1 ] && ok "guard: fails closed when GitHub can't be read" || bad "guard: fails closed when GitHub can't be read (rc=$rc $out)"

# Tests-first (W4): an owner-merged tests-first PR's files may ride in the build PR unchanged.
( cd "$g" && git checkout -q -B tfx gbase && echo abuse >> proj/tests/acceptance/t && git add -A && git commit -qm tests-first ) >/dev/null 2>&1
tsha="$(cd "$g" && git rev-parse tfx)"
( cd "$g" && git checkout -q -B featx tfx && echo built >> proj/src/a && git add -A && git commit -qm build ) >/dev/null 2>&1
fsha="$(cd "$g" && git rev-parse featx)"; g0="$(cd "$g" && git rev-parse gbase)"
TFP='[{"number":77,"merged_at":"2026-12-04T00:00:00Z","labels":[{"name":"tests-first"}]}]'
BUILD='{"labels":[{"name":"bengine"}],"user":{"login":"owner"},"head":{"ref":"featx"}}'
out="$(FAKE_ISSUE="$BUILD" FAKE_PULLS="$TFP" FAKE_TF="{\"merged_by\":{\"login\":\"fixture-owner\"},\"merge_commit_sha\":\"$tsha\"}" gd ci 5 "$g0" "$fsha")"; rc=$?
{ [ "$rc" = 0 ] && grep -q "allowed, identical" <<<"$out"; } && ok "tests-first: unchanged owner-merged tests pass in the build PR" || bad "tests-first: unchanged owner-merged tests pass in the build PR (rc=$rc $out)"
( cd "$g" && git checkout -q featx && echo weakened >> proj/tests/acceptance/t && git commit -qam weaken ) >/dev/null 2>&1; wsha="$(cd "$g" && git rev-parse HEAD)"
out="$(FAKE_ISSUE="$BUILD" FAKE_PULLS="$TFP" FAKE_TF="{\"merged_by\":{\"login\":\"fixture-owner\"},\"merge_commit_sha\":\"$tsha\"}" gd ci 5 "$g0" "$wsha")"; rc=$?
{ [ "$rc" = 1 ] && grep -q "proj/tests/acceptance/t" <<<"$out"; } && ok "tests-first: a changed test fails the build PR" || bad "tests-first: a changed test fails the build PR (rc=$rc $out)"
out="$(CLAUDEX_AGENT_LOGIN=botty FAKE_ISSUE="$BUILD" FAKE_PULLS="$TFP" FAKE_TF="{\"merged_by\":{\"login\":\"botty\"},\"merge_commit_sha\":\"$tsha\"}" gd ci 5 "$g0" "$fsha")"; rc=$?
[ "$rc" = 1 ] && ok "tests-first: a PR merged by the agent doesn't count" || bad "tests-first: a PR merged by the agent doesn't count (rc=$rc $out)"
out="$(FAKE_ISSUE="$BUILD" FAKE_PULLS="$TFP" FAKE_TF="{\"merged_by\":{\"login\":\"alice\"},\"merge_commit_sha\":\"$tsha\"}" gd ci 5 "$g0" "$fsha")"; rc=$?
{ [ "$rc" = 1 ] && grep -q "merged by 'alice', not the owner" <<<"$out"; } && ok "tests-first: a PR merged by another collaborator doesn't count (guard)" || bad "tests-first: a PR merged by another collaborator doesn't count (guard) (rc=$rc $out)"
jq '.harden.tests_first.approvers=["alice"]' "$CLAUDEX_CONFIG" > "$tmp/appr.json"
out="$(CLAUDEX_CONFIG="$tmp/appr.json" FAKE_ISSUE="$BUILD" FAKE_PULLS="$TFP" FAKE_TF="{\"merged_by\":{\"login\":\"alice\"},\"merge_commit_sha\":\"$tsha\"}" gd ci 5 "$g0" "$fsha")"; rc=$?
[ "$rc" = 0 ] && ok "tests-first: a listed approver's merge counts (guard)" || bad "tests-first: a listed approver's merge counts (guard) (rc=$rc $out)"
TFPR='{"labels":[{"name":"tests-first"},{"name":"bengine"}],"user":{"login":"owner"},"head":{"ref":"tfx"}}'
out="$(FAKE_ISSUE="$TFPR" gd ci 6 "$g0" "$tsha")"; rc=$?
[ "$rc" = 0 ] && ok "tests-first: a tests-only tests-first PR passes" || bad "tests-first: a tests-only tests-first PR passes (rc=$rc $out)"
out="$(FAKE_ISSUE="$TFPR" gd ci 6 "$g0" "$fsha")"; rc=$?
{ [ "$rc" = 1 ] && grep -q "proj/src/a" <<<"$out"; } && ok "tests-first: a tests-first PR touching other files fails" || bad "tests-first: a tests-first PR touching other files fails (rc=$rc $out)"
( cd "$g" && git checkout -q featx && git reset -q --hard "$fsha" ) >/dev/null 2>&1; mkdir -p "$g/proj/state"
out="$(CLAUDEX_AGENT=1 gd local gbase)"; rc=$?
[ "$rc" = 1 ] && ok "tests-first local: without a recorded merge the tests fail" || bad "tests-first local: without a recorded merge the tests fail (rc=$rc $out)"
echo "{\"tests_first\":{\"merge_sha\":\"$tsha\"}}" > "$g/proj/state/FX.json"
out="$(CLAUDEX_AGENT=1 gd local gbase)"; rc=$?
[ "$rc" = 0 ] && ok "tests-first local: recorded owner merge allows the unchanged tests" || bad "tests-first local: recorded owner merge allows the unchanged tests (rc=$rc $out)"
echo edit >> "$g/proj/tests/acceptance/t"; out="$(CLAUDEX_AGENT=1 gd local gbase)"; rc=$?; ( cd "$g" && git checkout -q -- proj/tests/acceptance/t )
[ "$rc" = 1 ] && ok "tests-first local: an uncommitted edit to a merged test fails" || bad "tests-first local: an uncommitted edit to a merged test fails (rc=$rc $out)"
rm -rf "$g/proj/state"

# tests-first.sh (W4): check, open (branch + PR into the feature branch), gate (owner merge in the branch).
o="$tmp/origin.git"; t="$tmp/tf"; git init -q --bare "$o"
( git clone -q "$o" "$t" && cd "$t" && git config user.email t@t && git config user.name t && mkdir -p proj/src proj/tests/acceptance \
  && echo a > proj/src/a && git add -A && git commit -qm base && git checkout -q -b feat-f7 && git push -q -u origin feat-f7 ) >/dev/null 2>&1
tf() { ( cd "$t/proj" && CLAUDEX_ROOT="$t/proj" "$H/scripts/tests-first.sh" "$@" ) 2>&1; }
mkdir -p "$t/proj/state"; echo '{"feature":"F7","harden":true}' > "$t/proj/state/F7.json"
echo abuse > "$t/proj/tests/acceptance/f7.spec"; echo x > "$t/proj/src/x"
out="$(tf check)"; rc=$?; { [ "$rc" = 1 ] && grep -q "proj/src/x" <<<"$out"; } && ok "tests-first: check refuses non-test files" || bad "tests-first: check refuses non-test files (rc=$rc $out)"
rm "$t/proj/src/x"; out="$(tf check)"; [ $? = 0 ] && ok "tests-first: check passes test files only" || bad "tests-first: check passes test files only ($out)"
out="$(tf gate F7)"; rc=$?; { [ "$rc" = 1 ] && grep -q "no tests-first PR recorded" <<<"$out"; } && ok "tests-first: gate refuses before the PR exists" || bad "tests-first: gate refuses before the PR exists (rc=$rc $out)"
: > "$FAKE_LOG"; out="$(tf open F7)"; rc=$?
{ [ "$rc" = 0 ] && grep -q "create head=feat-f7-tests base=feat-f7 " "$FAKE_LOG" && grep -q "^label-add 88 bengine tests-first" "$FAKE_LOG" && git -C "$o" rev-parse -q --verify feat-f7-tests >/dev/null \
  && [ "$(git -C "$t" rev-parse --abbrev-ref HEAD)" = feat-f7 ] && [ ! -e "$t/proj/tests/acceptance/f7.spec" ] \
  && jq -e '.tests_first.pr=="88" and .tests_first.base=="feat-f7"' "$t/proj/state/F7.json" >/dev/null; } \
  && ok "tests-first: open pushes the tests branch and opens a PR into the feature branch" || bad "tests-first: open pushes the tests branch and opens a PR into the feature branch (rc=$rc $out; $(cat "$FAKE_LOG"))"
out="$(tf gate F7)"; rc=$?; { [ "$rc" = 1 ] && grep -q "not merged" <<<"$out"; } && ok "tests-first: gate refuses an unmerged PR" || bad "tests-first: gate refuses an unmerged PR (rc=$rc $out)"
tsha="$(git -C "$o" rev-parse feat-f7-tests)"
out="$(FAKE_MERGED="{\"merged\":true,\"merge_commit_sha\":\"$tsha\",\"merged_by\":{\"login\":\"fixture-owner\"},\"base\":{\"ref\":\"feat-f7\"},\"head\":{\"sha\":\"x\"}}" tf gate F7)"; rc=$?
{ [ "$rc" = 1 ] && grep -q "is not in feat-f7" <<<"$out"; } && ok "tests-first: gate refuses when the merge isn't in the branch" || bad "tests-first: gate refuses when the merge isn't in the branch (rc=$rc $out)"
( cd "$tmp" && git clone -q "$o" own && cd own && git config user.email o@o && git config user.name o && git checkout -q feat-f7 \
  && git merge -q --no-ff -m "Merge tests-first" origin/feat-f7-tests && git push -q origin feat-f7 ) >/dev/null 2>&1
msha="$(git -C "$o" rev-parse feat-f7)"; M="{\"merged\":true,\"merge_commit_sha\":\"$msha\",\"merged_by\":{\"login\":\"%s\"},\"base\":{\"ref\":\"feat-f7\"},\"head\":{\"sha\":\"x\"}}"
out="$(CLAUDEX_AGENT_LOGIN=botty FAKE_MERGED="$(printf "$M" botty)" tf gate F7)"; rc=$?
{ [ "$rc" = 1 ] && grep -q "merged by 'botty'" <<<"$out"; } && ok "tests-first: gate refuses a PR the agent merged" || bad "tests-first: gate refuses a PR the agent merged (rc=$rc $out)"
out="$(FAKE_MERGED="$(printf "$M" alice)" tf gate F7)"; rc=$?
{ [ "$rc" = 1 ] && grep -q "merged by 'alice', who is not the owner" <<<"$out"; } && ok "tests-first: gate refuses a merge by another collaborator" || bad "tests-first: gate refuses a merge by another collaborator (rc=$rc $out)"
out="$(FAKE_MERGED="$(printf "$M" fixture-owner | sed 's/"base":{"ref":"feat-f7"}/"base":{"ref":"main"}/')" tf gate F7)"; rc=$?
{ [ "$rc" = 1 ] && grep -q "merged into 'main', not the feature branch 'feat-f7'" <<<"$out"; } && ok "tests-first: gate refuses a merge into another base" || bad "tests-first: gate refuses a merge into another base (rc=$rc $out)"
out="$(FAKE_MERGED="$(printf "$M" fixture-owner)" tf gate F7)"; rc=$?
{ [ "$rc" = 0 ] && [ -e "$t/proj/tests/acceptance/f7.spec" ] && jq -e --arg s "$msha" '.tests_first.merge_sha==$s' "$t/proj/state/F7.json" >/dev/null; } \
  && ok "tests-first: gate passes after the owner's merge and pulls it in" || bad "tests-first: gate passes after the owner's merge and pulls it in (rc=$rc $out)"
echo '{"feature":"F8"}' > "$t/proj/state/F8.json"; out="$(tf gate F8)"; rc=$?
{ [ "$rc" = 0 ] && grep -q '"required":false' <<<"$out"; } && ok "tests-first: gate doesn't apply to non-HARDEN features" || bad "tests-first: gate doesn't apply to non-HARDEN features (rc=$rc $out)"

# Forge identity (W1.4, V4): agent label on every PR; bot token used when configured.
: > "$FAKE_LOG"; "$H/scripts/forge.sh" pr-create b base "t" /dev/null >/dev/null 2>&1
grep -q "^label-add 88 bengine" "$FAKE_LOG" && ok "forge: pr-create adds the agent label" || bad "forge: pr-create adds the agent label ($(tr '\n' ';' < "$FAKE_LOG"))"
: > "$FAKE_LOG"; CLAUDEX_BOT_TOKEN=bot-xyz "$H/scripts/forge.sh" pr-create b base "t" /dev/null >/dev/null 2>&1
grep -q "token=bot-xyz create" "$FAKE_LOG" && ok "forge: bot token used when configured" || bad "forge: bot token used when configured ($(tr '\n' ';' < "$FAKE_LOG"))"
: > "$FAKE_LOG"; FAKE_LABELS="harden" "$H/scripts/forge.sh" merge 7 2>/dev/null; rc=$?
{ [ "$rc" = 4 ] && ! grep -q "merged" "$FAKE_LOG"; } && ok "forge: no bot, harden PR: merge refused" || bad "forge: no bot, harden PR: merge refused (rc=$rc)"
out="$(FAKE_AUTH=1 "$H/scripts/forge.sh" pr-create b base t /dev/null)"; f="$(jq -r .request <<<"$out" 2>/dev/null)"
jq -e '.agent_label=="bengine"' "$f" >/dev/null 2>&1 && ok "forge: offline PR request carries the agent label" || bad "forge: offline PR request carries the agent label"

# render.sh refuses a config that leaves a template value unset.
mkdir -p "$tmp/rr"; jq 'del(.models.verify)' "$H/fixture/claudex.json" > "$tmp/rr/c.json"
out="$(CLAUDEX_ROOT="$tmp/rr" CLAUDEX_CONFIG="$tmp/rr/c.json" "$H/scripts/render.sh" 2>&1)"; rc=$?
{ [ "$rc" = 1 ] && grep -q "models.verify.model" <<<"$out" && ! ls "$tmp/rr/.archon/workflows"/claudex-* >/dev/null 2>&1; } \
  && ok "render: missing model fails" || bad "render: missing model fails (rc=$rc $out)"
out="$(CLAUDEX_ROOT="$tmp/rr" CLAUDEX_CONFIG="$H/fixture/claudex.json" "$H/scripts/render.sh" 2>&1)"; rc=$?
{ [ "$rc" = 0 ] && ! grep -rqE '(model|effort): *null' "$tmp/rr/.archon/workflows"; } && ok "render: fixture config renders" || bad "render: fixture config renders (rc=$rc $out)"
# checks.sh CLAUDEX_ONLY / CLAUDEX_SKIP (W3): a known-red gate gets its own CI status.
mkdir -p "$tmp/ck/app"; jq -n '{app_dir:"app",spec_dir:"specs",base_branch:"main",checks:[{name:"good",run:"true"},{name:"red",run:"false"},{name:"also",run:"true"}]}' > "$tmp/ck/c.json"
ck() { CLAUDEX_ROOT="$tmp/ck" CLAUDEX_CONFIG="$tmp/ck/c.json" "$H/scripts/checks.sh" "$tmp/ck/out" 2>&1; }
out="$(CLAUDEX_ONLY=red ck)"; rc=$?
{ [ "$rc" = 1 ] && jq -e '.checks|map(.check)==["red"]' "$tmp/ck/out/checks.json" >/dev/null; } && ok "checks: CLAUDEX_ONLY runs only the named check" || bad "checks: CLAUDEX_ONLY runs only the named check (rc=$rc $out)"
out="$(CLAUDEX_ONLY="good also" ck)"; rc=$?
{ [ "$rc" = 0 ] && jq -e '.ok and (.checks|map(.check)==["good","also"])' "$tmp/ck/out/checks.json" >/dev/null; } && ok "checks: CLAUDEX_ONLY passes when its checks pass" || bad "checks: CLAUDEX_ONLY passes when its checks pass (rc=$rc $out)"
out="$(CLAUDEX_ONLY=nosuch ck)"; rc=$?
[ "$rc" = 1 ] && ok "checks: CLAUDEX_ONLY with an unknown name fails" || bad "checks: CLAUDEX_ONLY with an unknown name fails (rc=$rc $out)"
out="$(CLAUDEX_SKIP=red ck)"
{ grep -q "red .*skipped" <<<"$out" && ! jq -e '.checks|map(.check)|index("red")' "$tmp/ck/out/checks.json" >/dev/null && jq -e '.checks|map(.check)|index("also")' "$tmp/ck/out/checks.json" >/dev/null; } && ok "checks: CLAUDEX_SKIP skips only the named check" || bad "checks: CLAUDEX_SKIP skips only the named check ($out)"
out="$(ck)"; jq -e '.checks|map(.check)|index("red")' "$tmp/ck/out/checks.json" >/dev/null && ok "checks: no env runs every check" || bad "checks: no env runs every check ($out)"

# threat-model.sh (W4): structure, actors, entry points, every abuse case mapped to an H item.
tm="$tmp/tm.md"; printf '%s\n' '# Threat model: F9' '## Assets' '- records' '## Actors' '- other user, signed-out caller, stolen session, cross-site page, admin' \
  '## Entry points' '- REST, GraphQL, admin panel, uploads (not present), exports (not present)' '## Abuse cases' '| ID | Case | H |' '|---|---|---|' \
  '| A1 | read by id as other user | H1 |' '| A2 | same over GraphQL | H1, H10 |' > "$tm"
jq '.harden.threat_model={actors:["other user","signed-out caller","stolen session","cross-site page","admin"],entry_points:["REST","GraphQL","admin panel","uploads","exports"]}' "$CLAUDEX_CONFIG" > "$tmp/tm.json"
tmc() { CLAUDEX_CONFIG="$tmp/tm.json" "$H/scripts/threat-model.sh" check "$1"; }
out="$(tmc "$tm")"; rc=$?
{ [ "$rc" = 0 ] && jq -e '.abuse_cases==2 and .mapped==2 and .h_items==["H1","H10"]' <<<"$out" >/dev/null; } && ok "threat model: valid file counted" || bad "threat model: valid file counted (rc=$rc $out)"
sed 's/stolen session, //' "$tm" > "$tm.a"; tmc "$tm.a" >/dev/null; [ $? = 1 ] && ok "threat model: missing actor fails" || bad "threat model: missing actor fails"
sed 's/GraphQL, //' "$tm" > "$tm.e"; tmc "$tm.e" >/dev/null; [ $? = 1 ] && ok "threat model: missing entry point fails" || bad "threat model: missing entry point fails"
sed 's/| A1 | read by id as other user | H1 |/| A1 | read by id as other user | - |/' "$tm" > "$tm.h"; tmc "$tm.h" >/dev/null; [ $? = 1 ] && ok "threat model: unmapped abuse case fails" || bad "threat model: unmapped abuse case fails"
tmc "$tmp/none.md" >/dev/null; [ $? = 1 ] && ok "threat model: missing file fails" || bad "threat model: missing file fails"
jq '.harden.threat_model={actors:[],entry_points:["CLI"]}' "$CLAUDEX_CONFIG" > "$tmp/tm2.json"
out="$(CLAUDEX_CONFIG="$tmp/tm2.json" "$H/scripts/threat-model.sh" check "$tm")"; rc=$?
[ "$rc" = 1 ] && grep -q 'does not name: CLI' <<<"$out" && ok "threat model: entry points come from config" || bad "threat model: entry points come from config (rc=$rc $out)"

# redteam.sh (W6): the harness, not the model, decides what a review finding or a probe result counts as.
rt() { PATH="${PATH#"$tmp/bin:"}" CLAUDEX_CONFIG="$tmp/rt.json" "$H/scripts/redteam.sh" "$@"; }   # real curl, not the fake one
rp="$tmp/rt"; mkdir -p "$rp/probes" "$rp/logs"
port="$(python3 -c 'import socket;s=socket.socket();s.bind(("127.0.0.1",0));print(s.getsockname()[1])')"
jq --arg u "http://127.0.0.1:$port" '.harden.redteam={url:$u,start:("python3 -m http.server " + ($u|split(":")[2]) + " --bind 127.0.0.1"),wait_s:15,timeout_s:2,accounts:"printf \"USER_A=alice\\nUSER_B=bob\\n\"",scanner_logs:["logs/*.log"]}
  | .harden.tests_first.paths=["tests/abuse/**"]' "$tmp/tm.json" > "$tmp/rt.json"
printf 'semgrep: 1 finding\n' > "$tmp/root/logs-scan.log"; mkdir -p "$tmp/root/logs"; printf 'semgrep: 1 finding\n' > "$tmp/root/logs/semgrep.log"
out="$(rt pack "$tm" "$rp/pack.md")"; rc=$?
{ [ "$rc" = 0 ] && grep -q "A1 | read by id" "$rp/pack.md" && grep -q "H10" "$rp/pack.md" && grep -q "semgrep: 1 finding" "$rp/pack.md"; } \
  && ok "redteam: pack holds the threat model, the checklist and scanner logs" || bad "redteam: pack holds the threat model, the checklist and scanner logs (rc=$rc $out)"
cat > "$rp/review.json" <<'JSON'
{"findings":[
 {"severity":"critical","file":"src/a.ts","line":12,"ref":"A1","issue":"read by id works across users"},
 {"severity":"important","file":"src/b.ts","line":7,"ref":"H10","issue":"export skips the owner check"},
 {"severity":"important","file":"","line":3,"ref":"A1","issue":"no file"},
 {"severity":"important","file":"src/c.ts","line":0,"ref":"A1","issue":"no line"},
 {"severity":"minor","file":"src/d.ts","line":4,"issue":"no reference"},
 {"severity":"minor","file":"src/e.ts","line":5,"ref":"A9","issue":"unknown abuse case"}]}
JSON
out="$(rt filter "$rp/review.json" "$tm" "$rp/f")"; rc=$?
{ [ "$rc" = 0 ] && jq -e '.kept==2 and .dropped==4 and (.reasons|length)==4' <<<"$out" >/dev/null \
  && jq -e 'map(.ref)==["A1","H10"]' "$rp/f/kept.json" >/dev/null && jq -e 'map(.finding.issue)|index("no file") and index("unknown abuse case")' "$rp/f/dropped.json" >/dev/null; } \
  && ok "redteam: findings without file, line or a real reference are dropped and counted" || bad "redteam: findings without file, line or a real reference are dropped and counted (rc=$rc $out)"
printf '%s\n' '#!/usr/bin/env bash' 'curl -fsS -o /dev/null "$BASE_URL/" && [ "$USER_A" = alice ] && [ "$USER_B" = bob ]' > "$rp/probes/A1-read.sh"
printf '%s\n' '#!/usr/bin/env bash' '[ -n "${SECRET_LEAK:-}" ] && exit 0; exit 1' > "$rp/probes/A2-gql.sh"
printf '%s\n' '#!/usr/bin/env bash' 'sleep 6' > "$rp/probes/A3-slow.sh"
{ cat "$tm"; echo '| A3 | slow | H6 |'; echo '| A4 | no probe written | H6 |'; } > "$rp/tm4.md"
out="$(SECRET_LEAK=1 rt run "$rp/probes" "$rp/tm4.md" "$rp/results.json")"; rc=$?
{ [ "$rc" = 0 ] && jq -e '.probes==4 and .succeeded==1 and .failed==1 and .errors==1 and .missing==1' <<<"$out" >/dev/null \
  && jq -e '(map({(.case):.outcome})|add)=={"A1":"succeeded","A2":"failed","A3":"error","A4":"missing"} and (.[0].sha256|length)==64' "$rp/results.json" >/dev/null; } \
  && ok "redteam: harness runs every probe from exit codes (0 succeeded, 1 failed, other error, none missing), app served, secrets not passed" \
  || bad "redteam: harness runs every probe from exit codes (rc=$rc $out $(cat "$rp/results.json" 2>/dev/null))"
printf '{"claimed_succeeded":["A2-gql.sh"]}\n' > "$rp/summary.json"
out="$(rt verdict "$rp/results.json" "$rp/summary.json")"; rc=$?
{ [ "$rc" = 1 ] && jq -e '.blocked and .succeeded_names==["A1-read.sh"] and (.disagree|length)==2' <<<"$out" >/dev/null; } \
  && ok "redteam: verdict follows exit codes when the model's summary disagrees" || bad "redteam: verdict follows exit codes when the model's summary disagrees (rc=$rc $out)"
jq '[.[]|select(.outcome=="failed")]' "$rp/results.json" > "$rp/clean.json"
out="$(rt verdict "$rp/clean.json")"; rc=$?
{ [ "$rc" = 0 ] && jq -e '.blocked==false and .succeeded==0' <<<"$out" >/dev/null; } && ok "redteam: only failed probes means not blocked" || bad "redteam: only failed probes means not blocked (rc=$rc $out)"
out="$(rt regress "$rp/results.json" F9 "$rp/probes")"; rc=$?
{ [ "$rc" = 0 ] && jq -e '.tests==1 and .dir=="tests/abuse"' <<<"$out" >/dev/null && [ -f "$tmp/root/tests/abuse/A1-read.sh" ] && [ -f "$tmp/root/tests/abuse/A1-read.regress.sh" ]; } \
  && ok "redteam: a succeeded probe becomes a regression test in the tests-first paths" || bad "redteam: a succeeded probe becomes a regression test in the tests-first paths (rc=$rc $out)"
printf '%s\n' '#!/usr/bin/env bash' 'exit 0' > "$tmp/root/tests/abuse/A1-read.sh"   # the attack works (the real probe needs the app)
bash "$tmp/root/tests/abuse/A1-read.regress.sh" >/dev/null 2>&1; r1=$?
printf '%s\n' '#!/usr/bin/env bash' 'exit 1' > "$tmp/root/tests/abuse/A1-read.sh"; bash "$tmp/root/tests/abuse/A1-read.regress.sh" >/dev/null 2>&1; r2=$?
{ [ "$r1" = 1 ] && [ "$r2" = 0 ]; } && ok "redteam: the regression test fails while the attack works and passes once it is fixed" || bad "redteam: the regression test fails while the attack works and passes once it is fixed (r1=$r1 r2=$r2)"
rm -rf "$tmp/root/tests" "$tmp/root/logs" "$tmp/root/logs-scan.log"

# verdict.sh and mutation.sh (W7): the HARDEN verdict is deterministic; a model's approval alone passes nothing.
vd="$tmp/vd"; mkdir -p "$vd"
echo '{"verdict":"approve","ac":[],"findings":[],"test_edit_rulings":[],"cannot_verify":[]}' > "$vd/review.json"
echo '{"ok":true,"checks":[]}' > "$vd/checks.json"; echo '{"kept":0,"dropped":0,"blocking":0}' > "$vd/sec.json"
echo '{"probes":2,"succeeded":0,"failed":2,"errors":0,"missing":0,"blocked":false}' > "$vd/probes.json"
echo '{"ok":true}' > "$vd/guard.json"; echo '{"enforced":true,"ok":true,"score":82,"floor":75}' > "$vd/mut.json"
vdc() { "$H/scripts/verdict.sh" "$vd/review.json" "$vd/checks.json" "$vd/sec.json" "$vd/probes.json" "$vd/guard.json" "$vd/mut.json"; }
out="$(vdc)"; rc=$?; { [ "$rc" = 0 ] && jq -e '.pass and (.gates|all(.[];.)) and (.reasons|length)==0' <<<"$out" >/dev/null; } && ok "verdict: every gate green passes" || bad "verdict: every gate green passes (rc=$rc $out)"
echo '{"probes":2,"succeeded":1,"failed":1,"errors":0,"missing":0,"blocked":true,"succeeded_names":["A1-x.sh"]}' > "$vd/probes.json"
out="$(vdc)"; rc=$?; { [ "$rc" = 1 ] && jq -e '.pass==false and .gates.review==true and .gates.probes==false' <<<"$out" >/dev/null; } \
  && ok "verdict: the review approves but one probe succeeded, the verdict fails" || bad "verdict: the review approves but one probe succeeded, the verdict fails (rc=$rc $out)"
echo '{"probes":2,"succeeded":0,"failed":2,"errors":0,"missing":0,"blocked":false}' > "$vd/probes.json"
echo '{"kept":1,"dropped":0,"blocking":1}' > "$vd/sec.json"; out="$(vdc)"; rc=$?
{ [ "$rc" = 1 ] && jq -e '.gates.security==false and (.reasons|map(test("security"))|any)' <<<"$out" >/dev/null; } && ok "verdict: a critical or important security finding fails" || bad "verdict: a critical or important security finding fails (rc=$rc $out)"
echo '{"kept":0,"dropped":0,"blocking":0}' > "$vd/sec.json"
echo '{"ok":false}' > "$vd/checks.json"; out="$(vdc)"; rc=$?; { [ "$rc" = 1 ] && jq -e '.gates.checks==false' <<<"$out" >/dev/null; } && ok "verdict: a red check fails" || bad "verdict: a red check fails (rc=$rc $out)"
echo '{"ok":true}' > "$vd/checks.json"; echo '{"ok":false}' > "$vd/guard.json"; out="$(vdc)"; rc=$?; { [ "$rc" = 1 ] && jq -e '.gates.guard==false' <<<"$out" >/dev/null; } && ok "verdict: a protected-path change fails" || bad "verdict: a protected-path change fails (rc=$rc $out)"
echo '{"ok":true}' > "$vd/guard.json"; echo '{"enforced":true,"ok":false,"score":60,"floor":75}' > "$vd/mut.json"; out="$(vdc)"; rc=$?
{ [ "$rc" = 1 ] && jq -e '.gates.mutation==false and (.reasons|map(test("60 < 75"))|any)' <<<"$out" >/dev/null; } && ok "verdict: a mutation score below the floor fails" || bad "verdict: a mutation score below the floor fails (rc=$rc $out)"
echo '{"enforced":true,"ok":true,"score":82,"floor":75}' > "$vd/mut.json"
jq '.test_edit_rulings=[{"file":"t.ts","ruling":"reject","why":"x"}]' "$vd/review.json" > "$vd/review2.json"
out="$("$H/scripts/verdict.sh" "$vd/review2.json" "$vd/checks.json" "$vd/sec.json" "$vd/probes.json" "$vd/guard.json" "$vd/mut.json")"; rc=$?
{ [ "$rc" = 1 ] && jq -e '.gates.review==false' <<<"$out" >/dev/null; } && ok "verdict: a rejected test edit fails the review gate" || bad "verdict: a rejected test edit fails the review gate (rc=$rc $out)"
out="$("$H/scripts/verdict.sh" "$vd/review.json" "$vd/checks.json" "$vd/sec.json" "$vd/probes.json" "$vd/none.json" "$vd/mut.json")"; rc=$?
{ [ "$rc" = 1 ] && jq -e '.gates.guard==false' <<<"$out" >/dev/null; } && ok "verdict: a missing input fails its gate (fail closed)" || bad "verdict: a missing input fails its gate (rc=$rc $out)"
mu="$tmp/mu"; mkdir -p "$mu/reports/mutation"
python3 - "$tmp/mu/rep.json" <<'PY'
import json,sys
m=lambda s,n:[{"status":s}]*n
json.dump({"files":{"src/access/a.ts":{"mutants":m("Killed",7)+m("Timeout",1)+m("Survived",1)+m("NoCoverage",1)+m("Ignored",5)},"src/other/b.ts":{"mutants":m("Survived",10)}}},open(sys.argv[1],"w"))
PY
out="$("$H/scripts/mutation.sh" score "$mu/rep.json" 'src/access/*')"; { jq -e '.score==80 and .mutants==10' <<<"$out" >/dev/null; } && ok "mutation: score counts killed and timeout over killed, timeout, survived and no coverage" || bad "mutation: score (got $out)"
out="$("$H/scripts/mutation.sh" score "$mu/rep.json")"; jq -e '.score==40' <<<"$out" >/dev/null && ok "mutation: no globs scores every file" || bad "mutation: no globs scores every file ($out)"
mur() { jq --argjson fl "$1" --arg c "cp $mu/rep.json reports/mutation/mutation.json" '.harden.mutation={run:$c,paths:["src/access/*"],floor:$fl}' "$CLAUDEX_CONFIG" > "$mu/c.json"; CLAUDEX_ROOT="$mu" CLAUDEX_CONFIG="$mu/c.json" "$H/scripts/mutation.sh" run "$mu/out.json"; }
out="$(mur 75)"; rc=$?; { [ "$rc" = 0 ] && jq -e '.enforced and .ok and .score==80 and .floor==75' <<<"$out" >/dev/null; } && ok "mutation: a score at or above the floor passes" || bad "mutation: a score at or above the floor passes (rc=$rc $out)"
out="$(mur 85)"; rc=$?; { [ "$rc" = 1 ] && jq -e '.ok==false and .score==80' <<<"$out" >/dev/null; } && ok "mutation: a score below the floor fails" || bad "mutation: a score below the floor fails (rc=$rc $out)"
out="$(mur null)"; rc=$?; { [ "$rc" = 0 ] && jq -e '.record_only and .ok and .score==80' <<<"$out" >/dev/null; } && ok "mutation: a null floor records the score and passes" || bad "mutation: a null floor records the score and passes (rc=$rc $out)"
out="$(CLAUDEX_ROOT="$mu" CLAUDEX_CONFIG="$CLAUDEX_CONFIG" "$H/scripts/mutation.sh" run "$mu/out2.json")"; rc=$?; { [ "$rc" = 0 ] && jq -e '.enforced==false and .ok' <<<"$out" >/dev/null; } && ok "mutation: not configured means not enforced" || bad "mutation: not configured means not enforced (rc=$rc $out)"
jq '.harden.mutation={run:"exit 3",floor:50}' "$CLAUDEX_CONFIG" > "$mu/c2.json"; out="$(CLAUDEX_ROOT="$mu" CLAUDEX_CONFIG="$mu/c2.json" "$H/scripts/mutation.sh" run "$mu/out3.json")"; rc=$?
{ [ "$rc" = 1 ] && jq -e '.ok==false and (.error|test("failed"))' <<<"$out" >/dev/null; } && ok "mutation: a failing run fails the gate" || bad "mutation: a failing run fails the gate (rc=$rc $out)"

# evidence-pack.sh (W8): the HARDEN PR body lists the threat model, checks, probes, scanners, mutation, test edits, open items.
ep="$tmp/ep"; mkdir -p "$ep/art/checks/latest" "$ep/art/sec" "$ep/root/state" "$ep/root/specs/001-f9"
echo '{"spec_dir":"specs/001-f9"}' > "$ep/root/state/F9.json"
cp "$tm" "$ep/root/specs/001-f9/threat-model.md"
echo '{"ok":false,"checks":[{"check":"unit","status":"pass","seconds":3},{"check":"semgrep","status":"pass","seconds":9},{"check":"audit","status":"fail","seconds":2},{"check":"e2e","status":"fail","seconds":50}]}' > "$ep/art/checks/latest/checks.json"
echo '[{"case":"A1","probe":"A1-read.sh","exit":0,"outcome":"succeeded"},{"case":"A2","probe":"A2-gql.sh","exit":1,"outcome":"failed"},{"case":"A3","probe":null,"outcome":"missing"}]' > "$ep/art/probe-results.json"
echo '{"probes":3,"succeeded":1,"failed":1,"errors":0,"missing":1,"blocked":true,"succeeded_names":["A1-read.sh"],"disagree":[{"probe":"A2-gql.sh","model":"succeeded","exit_code":"did not"}]}' > "$ep/art/probe-verdict.json"
echo '{"kept":1,"dropped":3,"blocking":1}' > "$ep/art/sec-filter.json"
echo '[{"severity":"critical","file":"src/a.ts","line":12,"ref":"A1","issue":"read by id works across users"}]' > "$ep/art/sec/kept.json"
echo '{"enforced":true,"ok":false,"score":60,"floor":75,"mutants":20}' > "$ep/art/mutation.json"
printf 'tests/abuse/a.test.ts\n' > "$ep/art/handoff-edits.txt"
echo '{"verdict":"approve","cannot_verify":["rate limit under load"]}' > "$ep/art/handoff-review.json"
echo '{"gates":{"review":true,"probes":false},"reasons":["probes blocked: 2","mutation score below the floor (60 < 75)"]}' > "$ep/art/handoff-gates.json"
echo '{"severity":"High","likelihood_level":"MEDIUM","impact_level":"HIGH","tier":"high","harden":true,"rule_fired":["severity High"],"disagreement":"keyword(s) password found but the rating is not HARDEN"}' > "$ep/root/specs/001-f9/risk.json"
epk() { CLAUDEX_ROOT="$ep/root" CLAUDEX_CONFIG="$CLAUDEX_CONFIG" "$H/scripts/evidence-pack.sh" "$ep/art" F9 "$@"; }
out="$(epk https://example.test/o/r/blob/abc123)"; rc=$?; echo "$out" > "$ep/body.md"
{ [ "$rc" = 0 ] && grep -q '\](https://example.test/o/r/blob/abc123/specs/001-f9/threat-model.md): 2 abuse case(s)' <<<"$out" \
  && grep -q '4 check(s) run, 2 failed: audit, e2e' <<<"$out" && grep -q '| A1 | A1-read.sh | \*\*ATTACK SUCCEEDED\*\* |' <<<"$out" && grep -q '| A3 | none written | missing |' <<<"$out" \
  && grep -q -- '- semgrep: pass' <<<"$out" && grep -q -- '- audit: fail' <<<"$out" && ! grep -q -- '- unit:' <<<"$out" \
  && grep -q '60% over 20 mutants; floor 75 (BELOW THE FLOOR)' <<<"$out" && grep -q '`tests/abuse/a.test.ts`' <<<"$out" \
  && grep -q -- '- critical `src/a.ts:12` (A1)' <<<"$out" && grep -q -- '- mutation score below the floor (60 < 75)' <<<"$out" \
  && grep -q 'Severity High (likelihood MEDIUM, impact HIGH); outcome TIER high, HARDEN' <<<"$out" && grep -q 'Disagreement:\*\* keyword(s) password' <<<"$out" && grep -q -- '- rate limit under load' <<<"$out" && grep -q 'disagreed with the exit code for `A2-gql.sh`' <<<"$out"; } \
  && ok "evidence pack: lists threat model link, checks, probe table, scanners, mutation, test edits, open items, cannot-verify" || bad "evidence pack: lists every part ($out)"
rm "$ep/art/mutation.json" "$ep/art/probe-results.json" "$ep/root/specs/001-f9/threat-model.md"; out="$(epk)"
{ grep -q 'not available: no threat model' <<<"$out" && grep -q 'not available: mutation result missing' <<<"$out" && grep -q 'not available: probe results missing' <<<"$out"; } \
  && ok "evidence pack: a missing source is said so, not dropped" || bad "evidence pack: a missing source is said so ($out)"
grep -q "evidence-pack.sh" "$H/archon/templates/ship.yaml" && ok "templates: ship builds the HARDEN PR body with evidence-pack.sh" || bad "templates: ship builds the HARDEN PR body with evidence-pack.sh"

# risk.sh (W9): OWASP arithmetic and the HARDEN decision rule. Models score factors; the script decides.
rk="$tmp/rk"; mkdir -p "$rk"
rater() { # file, 16 scores in factor order (8 likelihood, 4 technical, 4 business); DC=csv sets data_classes
  local f="$1"; shift
  jq -nc --arg v "$*" --arg dc "${DC:-}" '["skill","motive","opportunity","size","discovery","exploit","awareness","detection","confidentiality","integrity","availability","accountability","financial","reputation","noncompliance","privacy"] as $k
    | ($v|split(" ")|map(tonumber)) as $s | {factors: ([range(0;16)|{key:$k[.],value:{score:$s[.],reason:"t"}}]|from_entries), data_classes: ($dc|split(",")|map(select(. != "")))}' > "$f"; }
# shellcheck disable=SC2086
uni() { local l="$1" i="$2" o=""; for _ in 1 2 3 4 5 6 7 8; do o="$o $l"; done; for _ in 1 2 3 4 5 6 7 8; do o="$o $i"; done; echo $o; }
rk_rate() { CLAUDEX_CONFIG="$CLAUDEX_CONFIG" "$H/scripts/risk.sh" rate "$rk/a.json" "$rk/b.json" "$@"; }
# shellcheck disable=SC2086
rate2() { rater "$rk/a.json" $1; rater "$rk/b.json" ${2:-$1}; }
rate2 "5 2 7 1 3 6 9 2  9 7 5 8  1 1 2 3"; out="$(rk_rate)"
{ jq -e '.likelihood==4.375 and .likelihood_level=="MEDIUM" and .technical==7.25 and .business==1.75 and .impact==7.25 and .impact_level=="HIGH" and .severity=="High" and .harden and .tier=="high"' <<<"$out" >/dev/null; } \
  && ok "risk: OWASP worked example (likelihood 4.375 MEDIUM; impact is the higher of technical 7.25 and business 1.75)" || bad "risk: OWASP worked example ($out)"
exp='LOW LOW Note|LOW MEDIUM Low|LOW HIGH Medium|MEDIUM LOW Low|MEDIUM MEDIUM Medium|MEDIUM HIGH High|HIGH LOW Medium|HIGH MEDIUM High|HIGH HIGH Critical'; allok=1
IFS='|' read -ra cells <<<"$exp"
for c in "${cells[@]}"; do read -r il ll want <<<"$c"   # impact level, likelihood level, severity
  v() { case "$1" in LOW) echo 1 ;; MEDIUM) echo 4 ;; HIGH) echo 8 ;; esac; }
  rate2 "$(uni "$(v "$ll")" "$(v "$il")")"; got="$(rk_rate | jq -r .severity)"; [ "$got" = "$want" ] || { allok=0; echo "  severity: impact $il likelihood $ll gave $got, wanted $want"; }
done
[ "$allok" = 1 ] && ok "risk: all nine corners of the severity matrix" || bad "risk: all nine corners of the severity matrix"
rater "$rk/a.json" "$(uni 2 2)"; rater "$rk/b.json" 2 2 8 2 2 2 2 2  2 2 2 2  2 2 2 2; out="$(rk_rate)"
{ jq -e '[.factors[]|select(.factor=="opportunity")][0] | .a==2 and .b==8 and .used==8 and .differ' <<<"$out" >/dev/null && jq -e '.likelihood==2.75' <<<"$out" >/dev/null; } \
  && ok "risk: the higher of the two raters' scores is used per factor" || bad "risk: the higher of the two raters' scores is used per factor ($out)"
rate2 "$(uni 1 1)"; rater "$rk/a.json" 1 1 1 1 1 1 1 1  1 1 1 1  9 9 9 9; cp "$rk/a.json" "$rk/b.json"; out="$(rk_rate)"
{ jq -e '.technical==1 and .business==9 and .impact==9 and .impact_level=="HIGH"' <<<"$out" >/dev/null; } && ok "risk: impact is the higher of technical and business" || bad "risk: impact is the higher of technical and business ($out)"
rate2 "$(uni 1 8)"; out="$(rk_rate)"
{ jq -e '.likelihood_level=="LOW" and .impact_level=="HIGH" and .severity=="Medium" and .harden and (.rule_fired|map(test("impact HIGH"))|any)' <<<"$out" >/dev/null; } && ok "risk: the impact floor fires on low likelihood" || bad "risk: the impact floor fires on low likelihood ($out)"
rate2 "$(uni 8 4)"; out="$(rk_rate)"; { jq -e '.severity=="High" and .harden and (.rule_fired|map(test("severity High"))|any)' <<<"$out" >/dev/null; } && ok "risk: severity High turns HARDEN on" || bad "risk: severity High turns HARDEN on ($out)"
rate2 "1 1 1 1 1 1 1 1  7 1 1 1  1 1 1 1"; out="$(rk_rate)"; { jq -e '.severity=="Note" and .harden and (.rule_fired|map(test("confidentiality 7 >= 7"))|any)' <<<"$out" >/dev/null; } && ok "risk: confidentiality 7 turns HARDEN on by itself" || bad "risk: confidentiality 7 turns HARDEN on by itself ($out)"
rate2 "1 1 1 1 1 1 1 1  1 1 1 1  1 1 1 1"; out="$(rk_rate)"; { jq -e '.harden==false and .tier=="normal"' <<<"$out" >/dev/null; } && ok "risk: all low scores are normal" || bad "risk: all low scores are normal ($out)"
rate2 "$(uni 1 1)"; DC=credential rater "$rk/a.json" "$(uni 1 1)"; cp "$rk/a.json" "$rk/b.json"; out="$(rk_rate)"; { jq -e '.harden and (.rule_fired|map(test("data class credential"))|any)' <<<"$out" >/dev/null; } && ok "risk: data class credential turns HARDEN on" || bad "risk: data class credential turns HARDEN on ($out)"
DC=personal rater "$rk/a.json" "$(uni 1 1)"; cp "$rk/a.json" "$rk/b.json"; out="$(rk_rate)"; { jq -e '.harden==false and .data_classes==["personal"]' <<<"$out" >/dev/null; } && ok "risk: data class personal alone does not turn HARDEN on" || bad "risk: data class personal alone does not turn HARDEN on ($out)"
rate2 "$(uni 8 2)"; out="$(rk_rate)"; { jq -e '.severity=="Medium" and .tier=="high" and .harden==false' <<<"$out" >/dev/null; } && ok "risk: severity Medium is TIER high without HARDEN" || bad "risk: severity Medium is TIER high without HARDEN ($out)"
rate2 "$(uni 1 1)"; echo '{"harden":true,"tier":"high"}' > "$rk/prior.json"; out="$(rk_rate --prior "$rk/prior.json")"
{ jq -e '.harden and .tier=="high" and .held_by_prior and (.raised|not)' <<<"$out" >/dev/null; } && ok "risk: a lower re-rating cannot turn HARDEN off" || bad "risk: a lower re-rating cannot turn HARDEN off ($out)"
echo '{"harden":false,"tier":"normal"}' > "$rk/prior.json"; rate2 "$(uni 8 4)"; out="$(rk_rate --prior "$rk/prior.json")"; { jq -e '.harden and .raised' <<<"$out" >/dev/null; } && ok "risk: a higher re-rating raises the outcome" || bad "risk: a higher re-rating raises the outcome ($out)"
echo '{"harden":false,"tier":"high"}' > "$rk/prior.json"; rate2 "$(uni 1 1)"; out="$(rk_rate --prior "$rk/prior.json")"; { jq -e '.tier=="high" and .harden==false and .held_by_prior' <<<"$out" >/dev/null; } && ok "risk: a lower re-rating cannot lower TIER high" || bad "risk: a lower re-rating cannot lower TIER high ($out)"
rate2 "$(uni 1 1)"; out="$(rk_rate --keywords password,login)"; { jq -e '.harden==false and (.disagreement|test("password, login"))' <<<"$out" >/dev/null; } && ok "risk: keywords with a non-HARDEN rating record a disagreement" || bad "risk: keywords with a non-HARDEN rating record a disagreement ($out)"
rate2 "$(uni 8 4)"; out="$(rk_rate --keywords password)"; { jq -e '.harden and (has("disagreement")|not)' <<<"$out" >/dev/null; } && ok "risk: keywords with a HARDEN rating record no disagreement" || bad "risk: keywords with a HARDEN rating record no disagreement ($out)"
rate2 "$(uni 1 1)"; out="$(rk_rate --out "$rk/risk.json")"; cmp -s <(echo "$out") "$rk/risk.json" && ok "risk: --out writes the result" || bad "risk: --out writes the result"
jq 'del(.factors.privacy)' "$rk/a.json" > "$rk/a2.json"; out="$(CLAUDEX_CONFIG="$CLAUDEX_CONFIG" "$H/scripts/risk.sh" rate "$rk/a2.json" "$rk/b.json")"; rc=$?; { [ "$rc" = 1 ] && jq -e '.error|test("invalid")' <<<"$out" >/dev/null; } && ok "risk: a rater file missing a factor is refused" || bad "risk: a rater file missing a factor is refused (rc=$rc $out)"
jq '.factors.skill.score=10' "$rk/a.json" > "$rk/a3.json"; out="$(CLAUDEX_CONFIG="$CLAUDEX_CONFIG" "$H/scripts/risk.sh" rate "$rk/a3.json" "$rk/b.json")"; rc=$?; [ "$rc" = 1 ] && ok "risk: a score above 9 is refused" || bad "risk: a score above 9 is refused (rc=$rc)"
{ jq -e 'length==8 and (to_entries|all(.value=="HARDEN" or .value=="normal"))' "$H/risk/fixtures/expected.json" >/dev/null && [ "$(jq -r '[.[]|select(.=="HARDEN")]|length' "$H/risk/fixtures/expected.json")" = 6 ] \
  && for k in $(jq -r 'keys[]' "$H/risk/fixtures/expected.json"); do [ -s "$H/risk/fixtures/$k.md" ] || exit 1; done; } \
  && ok "risk fixtures: eight briefs with owner-approved outcomes (6 HARDEN, 2 normal)" || bad "risk fixtures: eight briefs with owner-approved outcomes"

# risk-trigger.sh and risk-apply.sh (W9): re-rating triggers, state updates, escalation, HARDEN never lowered.
rz="$tmp/rz"; mkdir -p "$rz/src/access" "$rz/specs/001-f6" "$rz/state"; ( cd "$rz" && git init -q -b main && git config user.email t@t && git config user.name t && echo x > README && git add -A && git commit -qm base && git tag base )
jq '.risk.sensitive_paths=["src/access/**","app.config.ts"]' "$CLAUDEX_CONFIG" > "$rz/c.json"
rrr() { CLAUDEX_ROOT="$rz" CLAUDEX_CONFIG="$rz/c.json" "$H/scripts/$1" "${@:2}"; }
rate2 "$(uni 1 1)"; echo "{}" > /dev/null; CLAUDEX_CONFIG="$rz/c.json" "$H/scripts/risk.sh" rate "$rk/a.json" "$rk/b.json" --out "$rz/low.json" >/dev/null
rate2 "$(uni 8 8)"; CLAUDEX_CONFIG="$rz/c.json" "$H/scripts/risk.sh" rate "$rk/a.json" "$rk/b.json" --keywords password --out "$rz/hard.json" >/dev/null
( cd "$rz" && echo y > README2 && git add -A && git commit -qm doc )
out="$(rrr risk-trigger.sh paths F6 base)"; jq -e '.triggered==false and .paths==[]' <<<"$out" >/dev/null && ok "risk-trigger: a change outside the sensitive paths does not trigger" || bad "risk-trigger: outside paths ($out)"
( cd "$rz" && echo z > src/access/a.ts && git add -A && git commit -qm access )
out="$(rrr risk-trigger.sh paths F6 base)"; jq -e '.triggered==true and .paths==["src/access/a.ts"] and .unrated==["src/access/a.ts"]' <<<"$out" >/dev/null && ok "risk-trigger: a change to a sensitive path triggers a re-rating" || bad "risk-trigger: sensitive path ($out)"
# initial rating, no build yet
out="$(rrr risk-apply.sh F6 "$rz/hard.json" initial)"; rc=$?
{ [ "$rc" = 0 ] && jq -e '.action=="raised" and .harden' <<<"$out" >/dev/null && jq -e '.harden==true and .risk.stage=="initial" and (.risk.disagreement|not)' "$rz/state/F6.json" >/dev/null && [ -s "$rz/state/F6.risk.json" ]; } \
  && ok "risk-apply: an initial HARDEN rating is recorded in the state file and risk.json" || bad "risk-apply: initial rating (rc=$rc $out)"
# mid-build escalation
echo '{"feature":"F8","spec_dir":"specs/001-f6"}' > "$rz/state/F8.json"; ( cd "$rz" && git add -A && git commit -qm state )
rrr checkpoint.sh F8 built "run ship" >/dev/null
out="$(rrr risk-apply.sh F8 "$rz/hard.json" gap)"; rc=$?
{ [ "$rc" = 0 ] && jq -e '.action=="escalated"' <<<"$out" >/dev/null && jq -e '.state=="escalated" and .harden==true and .risk.stage=="gap"' "$rz/state/F8.json" >/dev/null \
  && grep -q 'checkpoint: F8 escalated' <<<"$(git -C "$rz" log --format=%s)" && [ -s "$rz/specs/001-f6/risk.json" ] && grep -q 'HARDEN' "$rz/specs/001-f6/risk.md"; } \
  && ok "risk-apply: a re-rating that turns HARDEN on mid-build escalates (state escalated, committed, risk.json in the spec folder)" || bad "risk-apply: escalation (rc=$rc $out $(cat "$rz/state/F8.json" 2>/dev/null))"
out="$(rrr risk-apply.sh F8 "$rz/low.json" plan)"; { jq -e '.action=="none" and .harden' <<<"$out" >/dev/null && jq -e '.harden==true and .state=="escalated"' "$rz/state/F8.json" >/dev/null; } \
  && ok "risk-apply: a lower rating never turns HARDEN off" || bad "risk-apply: HARDEN never lowered ($out)"
# sensitive-path trigger: rerate-needed returns to built when the rating does not raise HARDEN
echo '{"feature":"F7"}' > "$rz/state/F7.json"; rrr checkpoint.sh F7 rerate-needed "re-rate" >/dev/null
out="$(rrr risk-apply.sh F7 "$rz/low.json" paths base)"; { jq -e '.action=="none"' <<<"$out" >/dev/null && jq -e '.state=="built"' "$rz/state/F7.json" >/dev/null; } \
  && ok "risk-apply: a paths re-rating that does not raise HARDEN returns rerate-needed to built" || bad "risk-apply: rerate-needed to built ($out)"
out="$(rrr risk-trigger.sh paths F7 base)"; jq -e '.triggered==false and .paths==["src/access/a.ts"] and .unrated==[]' <<<"$out" >/dev/null && ok "risk-trigger: paths already rated do not trigger again" || bad "risk-trigger: rated paths ($out)"
echo '{"harden":"yes"}' > "$rz/bad.json"; rrr risk-apply.sh F7 "$rz/bad.json" plan >/dev/null 2>&1; [ $? = 1 ] && ok "risk-apply: a file that is not a risk.sh result is refused" || bad "risk-apply: refuses bad file"
echo '{"feature":"F5"}' > "$rz/state/F5.json"; rate2 "$(uni 1 1)"; CLAUDEX_CONFIG="$rz/c.json" "$H/scripts/risk.sh" rate "$rk/a.json" "$rk/b.json" --keywords password --out "$rz/alarm.json" >/dev/null
rrr risk-apply.sh F5 "$rz/alarm.json" initial >/dev/null; jq -e '.risk.disagreement|test("password")' "$rz/state/F5.json" >/dev/null && grep -q 'Disagreement' "$rz/state/F5.risk.md" && ok "risk-apply: a keyword disagreement is kept in the state and risk.md" || bad "risk-apply: keyword disagreement"

# Workflow templates: Archon shell-quotes $node.output substitutions in bash nodes, so one inside
# double quotes becomes a literal quoted string. when: conditions and cancel: messages are not shell.
q="$(grep -nE '"[^"]*\$[a-z][a-z0-9-]*\.output' "$H"/archon/templates/*.yaml | grep -vE '^[^:]+:[0-9]+:[[:space:]]*(when|cancel):' || true)"
[ -z "$q" ] && ok "templates: no Archon substitution inside double quotes" || bad "templates: no Archon substitution inside double quotes ($q)"

# CI workflows rendered from harness/templates/{ci,guard,dast}.yml (ci-render.sh), in a scratch repo.
r="$tmp/cirepo"; mkdir -p "$r/proj" && git -C "$r" init -q
cir() { CLAUDEX_ROOT="$r/proj" "$H/scripts/ci-render.sh" "$@"; }
w="$r/.github/workflows"
cir write >/dev/null; rc=$?
{ [ "$rc" = 0 ] && [ -f "$w/claudex-proj.yml" ] && [ -f "$w/claudex-proj-guard.yml" ] && [ -f "$w/claudex-proj-dast.yml" ]; } \
  && ok "ci-render: writes three workflows with default names" || bad "ci-render: writes three workflows with default names (rc=$rc)"
! grep -qE '\{\{[A-Z_]+\}\}' "$w"/*.yml && ok "ci-render: no placeholder left" || bad "ci-render: no placeholder left"
grep -q "branches: \['simulation/claudex', 'simulation/claudex-\*\*'\]" "$w/claudex-proj-guard.yml" \
  && grep -q "cd \"\$base/proj\"" "$w/claudex-proj-guard.yml" && ok "ci-render: branches and folder from config" || bad "ci-render: branches and folder from config"
grep -q "if: contains(github.event.pull_request.labels.\*.name, 'harden')$" "$w/claudex-proj-dast.yml" \
  && ok "ci-render: DAST on the harden label only by default" || bad "ci-render: DAST on the harden label only by default"
cir check >/dev/null && ok "ci-render: check passes on a fresh rendering" || bad "ci-render: check passes on a fresh rendering"
echo "# hand edit" >> "$w/claudex-proj-guard.yml"
cir write >/dev/null; grep -q "# hand edit" "$w/claudex-proj-guard.yml" && ok "ci-render: write keeps existing files" || bad "ci-render: write keeps existing files"
cir check >/dev/null; [ $? = 1 ] && ok "ci-render: check fails on a drifted workflow" || bad "ci-render: check fails on a drifted workflow"
jq '.ci.dast.branch_prefix="sec-" | .ci.files.dast="zap.yml"' "$CLAUDEX_CONFIG" > "$tmp/ci2.json"
CLAUDEX_CONFIG="$tmp/ci2.json" cir write --force >/dev/null
{ grep -q "startsWith(github.head_ref, 'sec-')" "$w/zap.yml" && ! grep -q "# hand edit" "$w/claudex-proj-guard.yml"; } \
  && ok "ci-render: --force, file names and DAST branch prefix from config" || bad "ci-render: --force, file names and DAST branch prefix from config"

# Portability helpers (lib.sh) and fail-closed defaults.
( source "$H/scripts/lib.sh"
  mkdir -p "$tmp/rp/a/b"; ln -s "$tmp/rp/a" "$tmp/rp/link"
  [ "$(relpath "$tmp/rp/a/b/c/../d" "$tmp/rp")" = a/b/d ] && [ "$(relpath "$tmp/rp" "$tmp/rp")" = . ] \
    && [ "$(relpath "$tmp/rp/link/b" "$tmp/rp/a")" = b ] ) && ok "lib: relpath (missing paths, same dir, symlinks)" || bad "lib: relpath"
( source "$H/scripts/lib.sh"; printf abc > "$tmp/abc"
  d=ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad
  [ "$(sha256 "$tmp/abc")" = "$d" ] && [ "$(printf abc | sha256)" = "$d" ] ) && ok "lib: sha256 of a file and of stdin" || bad "lib: sha256"
( source "$H/scripts/lib.sh"; timeout 5 true ) && ok "lib: timeout available" || bad "lib: timeout available"
mkdir -p "$tmp/gp/F1/gaps"; for g in G10 G2 G1; do echo '{}' > "$tmp/gp/F1/gaps/$g.json"; done
[ "$("$H/scripts/gaps.sh" unsettled "$tmp/gp/F1" | xargs -n1 basename | tr '\n' ' ')" = "G1.json G2.json G10.json " ] \
  && ok "gaps: numeric order (G2 before G10)" || bad "gaps: numeric order ($("$H/scripts/gaps.sh" unsettled "$tmp/gp/F1" | tr '\n' ' '))"
[ -z "$("$H/scripts/gaps.sh" unsettled "$tmp/gp/none")" ] && ok "gaps: no gaps folder prints nothing" || bad "gaps: no gaps folder prints nothing"
jq '.checks=[]' "$tmp/ck/c.json" > "$tmp/ck/empty.json"
out="$(CLAUDEX_ROOT="$tmp/ck" CLAUDEX_CONFIG="$tmp/ck/empty.json" "$H/scripts/checks.sh" "$tmp/ck/out" 2>&1)"; rc=$?
{ [ "$rc" = 2 ] && grep -q "no checks" <<<"$out"; } && ok "checks: an empty checks[] fails closed" || bad "checks: an empty checks[] fails closed (rc=$rc $out)"
( cd "$tmp/ck" && git init -q . && git -c user.email=t@t -c user.name=t commit -q --allow-empty -m i && mkdir -p app/e2e && echo x > app/e2e/a.t )
jq '.checks=[{name:"good",run:"true"}] | .e2e_repeat={glob:"e2e/*.t",times:3,run:"echo run >> runs.log; true"}' "$tmp/ck/c.json" > "$tmp/ck/rep.json"
CLAUDEX_ROOT="$tmp/ck" CLAUDEX_CONFIG="$tmp/ck/rep.json" "$H/scripts/checks.sh" "$tmp/ck/out" >/dev/null 2>&1
[ "$(wc -l < "$tmp/ck/app/runs.log" | tr -d ' ')" = 3 ] && ok "checks: e2e_repeat runs a new spec e2e_repeat.times times" || bad "checks: e2e_repeat runs ($(cat "$tmp/ck/app/runs.log" 2>/dev/null | wc -l))"
"$H/scripts/doctor.sh" > "$tmp/doc.out" 2>&1; rc=$?
{ grep -q "ok       jq" "$tmp/doc.out" && { [ "$rc" = 0 ] || grep -q MISSING "$tmp/doc.out"; }; } && ok "doctor: reports tools, fails only with a MISSING line" || bad "doctor: ($(cat "$tmp/doc.out"))"

# Review of PR #72 (P1/P2): worktrees per product, dependency state from its branch, checkpoint commits,
# merge read-back, gap files, metrics scope, render atomicity.
mkrepo() { # dir: a repo with a project folder "app" holding the config, pushed to its own bare origin
  git init -q --bare "$1.git" && git clone -q "$1.git" "$1" 2>/dev/null && ( cd "$1" && git config user.email t@t && git config user.name t \
    && mkdir -p app/state && jq '.base_branch="main" | .branch_prefix="claudex-"' "$H/fixture/claudex.json" > app/c.json \
    && git checkout -q -b main && git add -A && git commit -qm init && git push -q -u origin main ) >/dev/null 2>&1; }
fs() { local d="$1"; shift; ( cd "$d/app" && CLAUDEX_ROOT="$d/app" CLAUDEX_CONFIG="$d/app/c.json" "$H/scripts/feature.sh" "$@" ); }
mkdir -p "$tmp/two"; mkrepo "$tmp/two/a"; mkrepo "$tmp/two/b"
wa="$(fs "$tmp/two/a" start F1 2>&1)"; wb="$(fs "$tmp/two/b" start F1 2>&1)"
ca="$(cd "$wa" && cd "$(git rev-parse --git-common-dir)" && pwd -P)"; cb="$(cd "$wb" && cd "$(git rev-parse --git-common-dir)" && pwd -P)"
{ [ "$wa" != "$wb" ] && [ "$ca" = "$(cd "$tmp/two/a/.git" && pwd -P)" ] && [ "$cb" = "$(cd "$tmp/two/b/.git" && pwd -P)" ]; } \
  && ok "feature: two products with the same feature ID get their own worktrees" || bad "feature: two products with the same feature ID ($wa | $wb)"
[ "$(fs "$tmp/two/a" start F1 2>&1)" = "$wa" ] && ok "feature: start reuses this product's worktree" || bad "feature: start reuses this product's worktree"
d="$(dirname "${wa%/app/}")/F9"; mkdir -p "$d" && git -C "$d" init -q
out="$(fs "$tmp/two/a" start F9 2>&1)"; rc=$?
{ [ "$rc" = 6 ] && grep -q "not reusing it" <<<"$out"; } && ok "feature: refuses to reuse a folder from another repository" || bad "feature: refuses to reuse a folder from another repository (rc=$rc $out)"
out="$(fs "$tmp/two/a" start F8 no-such-ref 2>&1)"; rc=$?
{ [ "$rc" = 1 ] && grep -q "can't resolve start point" <<<"$out"; } && ok "feature: an unknown start point fails start" || bad "feature: an unknown start point fails start (rc=$rc $out)"
( cd "$wa" && mkdir -p state && jq -n '{feature:"F1",state:"pr-draft",branch:"claudex-f1"}' > state/F1.json && git add -A && git commit -qm "checkpoint: F1 pr-draft" && git push -q -u origin claudex-f1 ) >/dev/null 2>&1
[ ! -e "$tmp/two/a/app/state/F1.json" ] || bad "feature: test setup (F1 state leaked into main checkout)"
out="$(FAKE_LABELS="needs-owner" fs "$tmp/two/a" start F2 claudex-f1 2>&1)"; rc=$?
{ [ "$rc" = 5 ] && grep -q "F2 builds on F1" <<<"$out"; } && ok "feature: a draft dependency is read from its branch, not this checkout" || bad "feature: a draft dependency is read from its branch (rc=$rc $out)"

# Divergent dependency: origin says reviewed, the local branch has a newer pr-draft commit (its push failed).
# Each start point is judged by its own checkpoint, and the new branch starts at that same commit.
mkrepo "$tmp/dv"; wd="$(fs "$tmp/dv" start F1 2>&1)"
( cd "$wd" && mkdir -p state && jq -n '{feature:"F1",state:"reviewed",branch:"claudex-f1"}' > state/F1.json && git add -A && git commit -qm "checkpoint: F1 reviewed" \
  && git push -q -u origin claudex-f1 && jq '.state="pr-draft"' state/F1.json > s.tmp && mv s.tmp state/F1.json && git add -A && git commit -qm "checkpoint: F1 pr-draft" ) >/dev/null 2>&1
out="$(FAKE_LABELS="needs-owner" fs "$tmp/dv" start F2 claudex-f1 2>&1)"; rc=$?
{ [ "$rc" = 5 ] && [ ! -e "$(dirname "${wd%/app/}")/F2" ] && ! git -C "$tmp/dv" rev-parse -q --verify refs/heads/claudex-f2 >/dev/null; } \
  && ok "feature: the local start point's draft checkpoint blocks, though origin says reviewed; no F2 branch or worktree" \
  || bad "feature: local draft blocks (rc=$rc $out)"
out="$(FAKE_LABELS="needs-owner" fs "$tmp/dv" start F2 origin/claudex-f1 2>&1)"; rc=$?
{ [ "$rc" = 0 ] && [ "$(git -C "$out" rev-parse HEAD)" = "$(git -C "$tmp/dv" rev-parse origin/claudex-f1)" ] \
  && [ "$(git -C "$out" show HEAD:app/state/F1.json | jq -r .state)" = reviewed ]; } \
  && ok "feature: the branch starts at the commit whose checkpoint was read" || bad "feature: branch at the checked commit (rc=$rc $out)"

# spec.sh snapshot in a project that has no spec folder yet (first design run after install).
mkdir -p "$tmp/nospec/project" && jq '.spec_dir="specs"' "$H/fixture/claudex.json" > "$tmp/nospec/project/claudex.json"
CLAUDEX_ROOT="$tmp/nospec" CLAUDEX_CONFIG="$tmp/nospec/project/claudex.json" "$H/scripts/spec.sh" snapshot "$tmp/nospec/snap.txt"; rc=$?
{ [ "$rc" = 0 ] && [ -f "$tmp/nospec/snap.txt" ] && [ ! -s "$tmp/nospec/snap.txt" ]; } && ok "spec: snapshot with no spec folder yet is an empty list" || bad "spec: snapshot with no spec folder (rc=$rc)"

# ship: PR title from the brief's second line, with a fallback for a blank line or a heading.
for l2 in "F0: French greeting" "" "## Summary"; do
  # The snippet is eval'd from ship.yaml; it reads f and iss and sets title.
  # shellcheck disable=SC2034,SC2154
  tl="$(printf 'FEATURE F0 ISSUE #1 TIER normal\n%s\nbody\n' "$l2" > "$tmp/br.md"; f=F0; iss=1
    eval "$(sed -n '/# PR title: the brief/,/esac/p' "$H/archon/templates/ship.yaml" | sed 's/^ *//' | sed 's|\$ARTIFACTS_DIR/brief.md|$tmp/br.md|')"; echo "$title")"
  want="F0 (issue #1)"; [ -n "$l2" ] && [ "${l2#\#}" = "$l2" ] && want="$l2"
  [ "$tl" = "$want" ] && ok "ship: PR title for second line '${l2}' is '$tl'" || bad "ship: PR title for '${l2}' is '$tl', want '$want'"
done

# checkpoint.sh: a rejected commit fails; the same transition recorded twice is one commit.
mkrepo "$tmp/cp"; cpk() { ( cd "$tmp/cp/app" && CLAUDEX_ROOT="$tmp/cp/app" CLAUDEX_CONFIG="$tmp/cp/app/c.json" "$H/scripts/checkpoint.sh" "$@" ) 2>&1; }
h0="$(git -C "$tmp/cp" rev-parse HEAD)"; printf '#!/bin/sh\nexit 1\n' > "$tmp/cp/.git/hooks/pre-commit"; chmod +x "$tmp/cp/.git/hooks/pre-commit"
out="$(cpk F3 built ship)"; rc=$?
{ [ "$rc" = 1 ] && [ "$(git -C "$tmp/cp" rev-parse HEAD)" = "$h0" ] && grep -q "commit of state/F3.json failed" <<<"$out"; } \
  && ok "checkpoint: a rejected commit fails the step" || bad "checkpoint: a rejected commit fails the step (rc=$rc $out)"
rm "$tmp/cp/.git/hooks/pre-commit"
cpk F3 built ship >/dev/null; h1="$(git -C "$tmp/cp" rev-parse HEAD)"; out="$(cpk F3 built ship)"; rc=$?
{ [ "$rc" = 0 ] && [ "$(git -C "$tmp/cp" rev-parse HEAD)" = "$h1" ] && jq -e '.state=="built"' >/dev/null <<<"$out"; } \
  && ok "checkpoint: recording the committed transition again is a no-op success" || bad "checkpoint: same transition again (rc=$rc $out)"
out="$(cpk F3 reviewed push)"; rc=$?
{ [ "$rc" = 0 ] && [ "$(git -C "$tmp/cp" show HEAD:app/state/F3.json | jq -r .state)" = reviewed ]; } && ok "checkpoint: a new state is in HEAD" || bad "checkpoint: a new state is in HEAD (rc=$rc $out)"

# forge.sh pr-merged: merged only for the expected head and base.
MG='{"merged":true,"merge_commit_sha":"m1","merged_by":{"login":"fixture-owner"},"base":{"ref":"main"},"head":{"sha":"h1"}}'
FAKE_MERGED="$MG" "$H/scripts/forge.sh" pr-merged b h1 main >/dev/null && ok "forge: pr-merged confirms the expected head and base" || bad "forge: pr-merged confirms the expected head and base"
out="$(FAKE_MERGED="$MG" "$H/scripts/forge.sh" pr-merged b h2 main)"; rc=$?
{ [ "$rc" = 1 ] && jq -e '.merged and (.ok|not)' >/dev/null <<<"$out"; } && ok "forge: pr-merged refuses a different merged head" || bad "forge: pr-merged refuses a different merged head (rc=$rc $out)"
FAKE_MERGED="$MG" "$H/scripts/forge.sh" pr-merged b h1 dev >/dev/null; [ $? = 1 ] && ok "forge: pr-merged refuses another base" || bad "forge: pr-merged refuses another base"
"$H/scripts/forge.sh" available && ok "forge: available when the repo can be read" || bad "forge: available when the repo can be read"
FAKE_AUTH=1 "$H/scripts/forge.sh" available; [ $? = 1 ] && ok "forge: not available offline" || bad "forge: not available offline"
# REST only: GraphQL is refused in some environments. `gh pr ready` (draft toggle, no REST endpoint) is the one exception.
g="$(grep -nE '(^|[^-[:alnum:]_])gh (pr|issue|label|repo|auth|release|run)( |$)' "$H"/scripts/*.sh "$H"/archon/templates/*.yaml "$H"/templates/*.yml \
  | grep -v '/selftest.sh:' | grep -vE 'gh pr ready "\$n"' | grep -vE ':[0-9]+:\s*#' || true)"
[ -z "$g" ] && ok "forge: scripts and templates call GitHub through REST only" || bad "forge: scripts and templates call GitHub through REST only ($g)"
grep -q 'forge.sh pr-merged "$br" "$sha" "$base"' "$H/archon/templates/ship.yaml" && ok "ship: merged is recorded only after pr-merged confirms it" || bad "ship: merged is recorded only after pr-merged confirms it"

# gaps.sh show: the rating node gets a validated question.
jq -n '{question:"Charge per seat or per team?",options:[{id:"a",summary:"seat",tradeoff:"x"},{id:"b",summary:"team",tradeoff:"y"}],recommendation:"a",risk_if_wrong:"revenue",size:"small"}' > "$tmp/g1.json"
out="$("$H/scripts/gaps.sh" show "$tmp/g1.json")"; jq -e '.question=="Charge per seat or per team?" and (.options|length)==2' >/dev/null <<<"$out" \
  && ok "gaps: show prints a valid gap" || bad "gaps: show prints a valid gap ($out)"
jq 'del(.risk_if_wrong)' "$tmp/g1.json" > "$tmp/g2.json"; "$H/scripts/gaps.sh" show "$tmp/g2.json" >/dev/null 2>&1; [ $? = 1 ] && ok "gaps: show rejects a gap missing a field" || bad "gaps: show rejects a gap missing a field"
grep -q 'gaps.sh show' "$H/archon/templates/build.yaml" && grep -q 'park:(.*\$inv)' "$H/archon/templates/build.yaml" \
  && ok "build: gap rating sees the question; an invalid gap is parked" || bad "build: gap rating sees the question; an invalid gap is parked"

# metrics.py --path: two products' F1 runs on one machine stay apart.
python3 - "$tmp/am.db" "$tmp/prodA" "$tmp/prodB" <<'PY'
import sqlite3, sys
c = sqlite3.connect(sys.argv[1])
c.execute("create table remote_agent_workflow_runs (id text, workflow_name text, status text, started_at text, completed_at text, user_message text, working_path text)")
c.execute("create table remote_agent_workflow_events (id integer primary key, workflow_run_id text, event_type text, data text)")
for rid, path in (("a1", sys.argv[2] + "/wt/F1/app"), ("b1", sys.argv[3] + "/wt/F1/app")):
    c.execute("insert into remote_agent_workflow_runs values (?,?,?,?,?,?,?)", (rid, "claudex-build-normal", "completed", "2026-12-01 10:00", "2026-12-01 11:00", "FEATURE F1 ISSUE #1 TIER normal\nx", path))
c.commit()
PY
mkdir -p "$tmp/prodA" "$tmp/prodB"
out="$(python3 "$H/scripts/metrics.py" --db "$tmp/am.db" --project A --path "$tmp/prodA" 2>&1)"
jq -e '(.features|length)==1 and .features[0].key=="A:F1" and .features[0].archon_runs==1 and .features[0].runs[0].run=="a1"' >/dev/null <<<"$out" \
  && ok "metrics: --path keeps one product's runs" || bad "metrics: --path keeps one product's runs ($(head -c 300 <<<"$out"))"
python3 "$H/scripts/metrics.py" --db "$tmp/archon.db" --path "$tmp/prodA" >/dev/null 2>&1; [ $? != 0 ] && ok "metrics: --path fails on a database without working_path" || bad "metrics: --path fails on a database without working_path"

# render.sh: a failing render leaves the workflows that were there.
CLAUDEX_ROOT="$tmp/rr" CLAUDEX_CONFIG="$H/fixture/claudex.json" "$H/scripts/render.sh" >/dev/null 2>&1
n0="$(ls "$tmp/rr/.archon/workflows"/claudex-*.yaml | wc -l)"
CLAUDEX_ROOT="$tmp/rr" CLAUDEX_CONFIG="$tmp/rr/c.json" "$H/scripts/render.sh" >/dev/null 2>&1; rc=$?
{ [ "$rc" = 1 ] && [ "$(ls "$tmp/rr/.archon/workflows"/claudex-*.yaml | wc -l)" = "$n0" ] && [ "$n0" -gt 0 ] && ! ls -d "$tmp/rr/.archon/workflows"/.render.* >/dev/null 2>&1; } \
  && ok "render: a failed render keeps the previous workflows" || bad "render: a failed render keeps the previous workflows (rc=$rc n0=$n0)"

# Codex effort for loop nodes (codex-effort.sh): Archon ignores `effort` on loops, so the build writes it
# into the project's .codex/config.toml and audits Codex's own session logs. Fake sessions, no Codex.
ce="$H/scripts/codex-effort.sh"; cr="$tmp/ce"; mkdir -p "$cr/.codex"; export CODEX_HOME="$tmp/codex-home"
printf '[projects."x"]\ntrust_level = "trusted"\nmodel_reasoning_effort = "low"\n' > "$cr/.codex/config.toml"
CLAUDEX_ROOT="$cr" "$ce" set high "$tmp/ce.stamp" >/dev/null; rc=$?
{ [ "$rc" = 0 ] && [ "$(head -1 "$cr/.codex/config.toml")" = 'model_reasoning_effort = "high"  # set by harness/scripts/codex-effort.sh' ] \
  && [ "$(grep -c model_reasoning_effort "$cr/.codex/config.toml")" = 1 ] && grep -q 'trust_level = "trusted"' "$cr/.codex/config.toml"; } \
  && ok "codex-effort: set writes one top-level effort line and keeps the rest" || bad "codex-effort: set writes one top-level effort line and keeps the rest (rc=$rc)"
CLAUDEX_ROOT="$cr" "$ce" set extreme >/dev/null 2>&1; [ $? = 2 ] && ok "codex-effort: set refuses an unknown effort" || bad "codex-effort: set refuses an unknown effort"
ses() { # name, cwd, effort ("" for none): one fake Codex session (fixture/codex/session.jsonl, Codex's log format)
  mkdir -p "$CODEX_HOME/sessions/2026/12/12"; local f="$CODEX_HOME/sessions/2026/12/12/rollout-$1.jsonl"
  local e=null; [ -n "$3" ] && e="\"$3\""
  sed -e "s#@CWD@#$2#g" -e "s#@EFFORT@#$e#g" "$H/fixture/codex/session.jsonl" > "$f"; }
sleep 1; ses a "$cr" high; ses b "$cr" high; ses other "$tmp/elsewhere" low
out="$(CLAUDEX_ROOT="$cr" "$ce" audit "$tmp/ce.stamp" high build)"; rc=$?
{ [ "$rc" = 0 ] && jq -e '.ok and .calls==2 and .at_expected==2' >/dev/null <<<"$out"; } \
  && ok "codex-effort: audit passes when every call in this folder ran at the effort" || bad "codex-effort: audit passes when every call in this folder ran at the effort (rc=$rc $out)"
ses c "$cr" ""
out="$(CLAUDEX_ROOT="$cr" "$ce" audit "$tmp/ce.stamp" high build)"; rc=$?
{ [ "$rc" = 1 ] && jq -e '(.ok|not) and .calls==3 and .at_expected==2 and ([.sessions[]|select(.effort=="default")]|length)==1' >/dev/null <<<"$out"; } \
  && ok "codex-effort: audit fails on a call at Codex's default effort" || bad "codex-effort: audit fails on a call at Codex's default effort (rc=$rc $out)"
sed -i.bak 's/^model_reasoning_effort = "high"/model_reasoning_effort = "medium"/' "$cr/.codex/config.toml"
out="$(CLAUDEX_ROOT="$cr" "$ce" audit "$tmp/ce.stamp" high build)"; rc=$?
sed -i.bak 's/^model_reasoning_effort = "medium"/model_reasoning_effort = "high"/' "$cr/.codex/config.toml"; ses c "$cr" high
CLAUDEX_ROOT="$cr" "$ce" audit "$tmp/ce.stamp" high build >/dev/null; rc2=$?
{ [ "$rc" = 1 ] && jq -e '.project_config=="medium" and (.ok|not)' >/dev/null <<<"$out" && [ "$rc2" = 0 ]; } \
  && ok "codex-effort: audit fails when the project file doesn't hold the effort, even if every call matches" || bad "codex-effort: audit fails when the project file doesn't hold the effort (rc=$rc rc2=$rc2 $out)"
touch "$tmp/ce2.stamp"; out="$(CLAUDEX_ROOT="$cr" "$ce" audit "$tmp/ce2.stamp" high fix)"; rc=$?
{ [ "$rc" = 1 ] && jq -e '.calls==0 and (.ok|not)' >/dev/null <<<"$out"; } && ok "codex-effort: audit fails when no call is found" || bad "codex-effort: audit fails when no call is found (rc=$rc)"
CLAUDEX_ROOT="$cr" "$ce" record F9 '{"label":"build","expected":"high","calls":2,"at_expected":2,"ok":true,"sessions":[]}' >/dev/null
e1="$(jq -c .codex_effort "$cr/state/F9.json")"
CLAUDEX_ROOT="$cr" "$ce" record F9 '{"label":"fix","expected":"high","calls":1,"at_expected":0,"ok":false,"sessions":[]}' >/dev/null
CLAUDEX_ROOT="$cr" "$ce" record F9 '{"label":"build","expected":"high","calls":1,"at_expected":1,"ok":true,"sessions":[]}' >/dev/null
{ jq -e '.ok and (.runs|length)==1' >/dev/null <<<"$e1" && jq -e '.codex_effort.ok==false and (.codex_effort.runs|length)==3 and (.codex_effort.runs[0]|has("sessions")|not)' "$cr/state/F9.json" >/dev/null; } \
  && ok "codex-effort: record keeps every run and a failed run stays failed" || bad "codex-effort: record keeps every run and a failed run stays failed"
unset CODEX_HOME
grep -q "codex-effort.sh set {{BUILD_EFFORT}}" "$H/archon/templates/build.yaml" && grep -q "codex-effort.sh set {{BUILD_EFFORT}}" "$H/archon/templates/ship.yaml" \
  && [ -z "$(awk '/^  - id:/{id=$3} /^    loop:/{l=1} /^  - id:/{l=0} l && /^    effort:/{print id}' "$H"/archon/templates/*.yaml)" ] \
  && ok "templates: loop nodes get effort from codex-effort.sh, not an ignored effort key" || bad "templates: loop nodes get effort from codex-effort.sh, not an ignored effort key"

# crypto (W10): dependency list, outside-review gate, class checklists, C items in the threat model.
cy="$tmp/cy"; mkdir -p "$cy/app" "$cy/state" "$cy/project"; ( cd "$cy" && git init -q -b main && git config user.email t@t && git config user.name t \
  && echo '{"dependencies":{"express":"1"}}' > app/package.json && git add -A && git commit -qm base && git tag cbase )
jq '.app_dir="app"' "$CLAUDEX_CONFIG" > "$cy/c.json"
cyd() { CLAUDEX_ROOT="$cy" CLAUDEX_CONFIG="$cy/c.json" "$H/scripts/crypto-deps.sh" "$@"; }
cyr() { CLAUDEX_ROOT="$cy" CLAUDEX_CONFIG="$cy/c.json" "$H/scripts/crypto-review.sh" "$@"; }
( cd "$cy" && echo '{"dependencies":{"express":"1","lodash":"4"}}' > app/package.json && git commit -qam plain )
out="$(cyd check cbase)"; rc=$?; [ "$rc" = 0 ] && ok "crypto-deps: a plain dependency passes" || bad "crypto-deps: a plain dependency passes (rc=$rc $out)"
( cd "$cy" && echo '{"dependencies":{"express":"1","lodash":"4","otplib":"12","bcryptjs":"2"}}' > app/package.json && git commit -qam otp )
out="$(cyd check cbase)"; rc=$?; { [ "$rc" = 1 ] && grep -q '"otplib"' <<<"$out" && grep -q '"bcryptjs"' <<<"$out"; } && ok "crypto-deps: unapproved otp and hashing packages fail and are named" || bad "crypto-deps: unapproved crypto packages fail (rc=$rc $out)"
echo '{"allowed":["otplib","bcryptjs"]}' > "$cy/project/crypto-libs.json"
out="$(cyd check cbase)"; rc=$?; [ "$rc" = 0 ] && ok "crypto-deps: owner-approved packages pass" || bad "crypto-deps: owner-approved packages pass (rc=$rc $out)"
rm -f "$cy/project/crypto-libs.json"
cyh="$(git -C "$cy" rev-parse HEAD)"; cyb="$(git -C "$cy" rev-parse cbase)"
out="$(cyr ci 5 "$cyb" "$cyh")"; rc=$?; { [ "$rc" = 0 ] && grep -q "not needed" <<<"$out"; } && ok "crypto-review: not needed when no changed state lists encryption or otp" || bad "crypto-review: not needed (rc=$rc $out)"
( cd "$cy" && echo '{"feature":"F20","risk":{"data_classes":["otp"]}}' > state/F20.json && git add -A && git commit -qm state )
cyh="$(git -C "$cy" rev-parse HEAD)"
out="$(FAKE_LABELS="" cyr ci 5 "$cyb" "$cyh" 2>&1)"; rc=$?; [ "$rc" = 1 ] && ok "crypto-review: an otp feature without the label fails" || bad "crypto-review: no label fails (rc=$rc $out)"
out="$(FAKE_LABELS="crypto-reviewed" FAKE_EVENTS='crypto-reviewed\tsome-bot\n' cyr ci 5 "$cyb" "$cyh" 2>&1)"; rc=$?; [ "$rc" = 1 ] && ok "crypto-review: a label added by someone other than the owner is ignored" || bad "crypto-review: non-owner label (rc=$rc $out)"
out="$(FAKE_LABELS="crypto-reviewed" FAKE_EVENTS='crypto-reviewed\tfixture-owner\n' cyr ci 5 "$cyb" "$cyh" 2>&1)"; rc=$?; [ "$rc" = 0 ] && ok "crypto-review: the owner's crypto-reviewed label passes" || bad "crypto-review: owner label (rc=$rc $out)"
out="$(FAKE_LABELS="crypto-review-deferred" FAKE_EVENTS='crypto-review-deferred\tfixture-owner\n' cyr ci 5 "$cyb" "$cyh" 2>&1)"; rc=$?; [ "$rc" = 0 ] && ok "crypto-review: the owner's crypto-review-deferred label passes" || bad "crypto-review: deferred label (rc=$rc $out)"
out="$(FAKE_API_FAIL=1 FAKE_LABELS="crypto-reviewed" FAKE_EVENTS='crypto-reviewed\tfixture-owner\n' cyr ci 5 "$cyb" "$cyh" 2>&1)"; rc=$?; [ "$rc" = 1 ] && ok "crypto-review: an unreadable PR fails closed" || bad "crypto-review: fail closed (rc=$rc $out)"
# risk-apply stores the data classes; brief maps them to the crypto checklist
jq -n --slurpfile h "$rz/hard.json" '$h[0] + {data_classes:["otp","credential"]}' > "$rz/hard-dc.json"
rrr risk-apply.sh F21 "$rz/hard-dc.json" initial >/dev/null 2>&1
jq -e '.risk.data_classes==["otp","credential"]' "$rz/state/F21.json" >/dev/null && ok "risk-apply: data classes are kept in the state file" || bad "risk-apply: data classes are kept in the state file"
out="$(CLAUDEX_ROOT="$rz" CLAUDEX_CONFIG="$rz/c.json" "$H/scripts/brief.sh" <<<"FEATURE F21 ISSUE #9 TIER high" 2>&1)"
{ jq -e '.harden==true and (.harden_plan|test("hardening/crypto.md")) and (.harden_plan|test("C1 to C8")) and (.harden_redteam|test("one-time code")) and (.harden_threat|test("crypto"))' <<<"$out" >/dev/null; } && ok "brief: otp and credential classes load the crypto checklist and red-team text" || bad "brief: crypto checklist ($out)"
out="$(CLAUDEX_ROOT="$rz" CLAUDEX_CONFIG="$rz/c.json" "$H/scripts/brief.sh" <<<"FEATURE F22 ISSUE #9 TIER high HARDEN" 2>&1)"
jq -e '.harden==true and (.harden_plan|test("crypto.md")|not) and .harden_redteam==""' <<<"$out" >/dev/null && ok "brief: a HARDEN feature without those classes does not load the crypto checklist" || bad "brief: no crypto without classes ($out)"
cm="$tmp/cm.md"; printf '# TM\n\n## Abuse cases\n\n| ID | Case | Test |\n|---|---|---|\n| A1 | replay a code | probe |\n\n' > "$cm"
out="$("$H/scripts/threat-model.sh" check "$cm" 2>&1)"; rc=$?; [ "$rc" = 1 ] && ok "threat-model: an abuse case with no H or C item fails" || bad "threat-model: unmapped (rc=$rc $out)"
sed -i 's/| replay a code | probe |/| replay a code | C4 | probe |/' "$cm"
out="$("$H/scripts/threat-model.sh" check "$cm" 2>&1)"; grep -q "not mapped" <<<"$out" && bad "threat-model: a C item maps an abuse case ($out)" || ok "threat-model: a C item maps an abuse case"
grep -q "^  crypto-review:" "$H/templates/guard.yml" && grep -q "^  crypto-libs:" "$H/templates/guard.yml" && ok "guard template: has the crypto-review and crypto-libs jobs" || bad "guard template: crypto jobs"

echo "selftest: $pass passed, $fail failed"; [ "$fail" = 0 ]
