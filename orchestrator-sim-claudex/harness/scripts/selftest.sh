#!/usr/bin/env bash
# Harness self-test for brief parsing (HARDEN) and the forge adapter. No network, no real gh:
# a fake gh on PATH stands in. Usage: selftest.sh   (uses the fixture config)
set -uo pipefail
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
expect "keyword turns HARDEN on"       'FEATURE F9 ISSUE #1 TIER high\nAdd Sign-In for users\n'            '.harden==true and (.harden_why|test("sign-in"))' 0
expect "HARDEN refuses normal tier"    'FEATURE F9 ISSUE #1 TIER normal HARDEN\nShow a greeting\n'          '.error|test("TIER high")' 1
expect "keyword refuses normal tier"   'FEATURE F9 ISSUE #1 TIER normal\nReset a forgotten password\n'      '.error|test("TIER high")' 1
expect "whole words only"              'FEATURE F9 ISSUE #1 TIER normal\nPasswordless tokenizer, accessible\n' '.harden==false' 0
expect "out-of-scope mention ignored"  'FEATURE F9 ISSUE #1 TIER normal\n## Summary\nList items\n## Out of scope\nSign-in (later)\n' '.harden==false' 0
expect "keyword after out of scope"    'FEATURE F9 ISSUE #1 TIER high\n## Out of scope\nx\n## Notes\nStore the session\n' '.harden==true' 0
expect "hint in an HTML comment ignored" 'FEATURE F9 ISSUE #1 TIER normal\n## Risk tier\nnormal\n<!-- high: sign-in, sessions -->\n' '.harden==false' 0
expect "out-of-scope list items ignored" 'FEATURE F9 ISSUE #1 TIER normal\n## Out of scope\n\n- Sign-in (later)\n- Sessions\n' '.harden==false' 0
expect "text after out-of-scope checked" 'FEATURE F9 ISSUE #1 TIER high\n## Out of scope\nNothing.\n\nAlso: add password reset by email.\n' '.harden==true' 0
expect "plural and access words"         'FEATURE F9 ISSUE #1 TIER high\nRate-limit failed logins\n'                 '.harden==true' 0
expect "sharing and owners"              'FEATURE F9 ISSUE #1 TIER high\nShare a list; owners can revoke it\n'       '.harden==true' 0
expect "uploads and accounts"            'FEATURE F9 ISSUE #1 TIER high\nUsers upload avatars to their account\n'    '.harden==true' 0
expect "shared with is a keyword"        'FEATURE F9 ISSUE #1 TIER high\nLists can be shared with other users\n'   '.harden==true' 0
expect "shared header stays normal"      'FEATURE F9 ISSUE #1 TIER normal\nA shared header on every page\n'          '.harden==false' 0
expect "HARDEN recorded in state"        'FEATURE F7 ISSUE #1 TIER high HARDEN\nx\n'                                  '.harden==true' 0
jq -e '.harden==true' "$CLAUDEX_ROOT/state/F7.json" >/dev/null 2>&1 && ok "state file says harden" || bad "state file says harden"
expect "state keeps HARDEN on"           'FEATURE F7 ISSUE #1 TIER high\nshorter brief\n'                             '.harden==true and .harden_why=="state"' 0
expect "state refuses normal tier"       'FEATURE F7 ISSUE #1 TIER normal\nshorter brief\n'                           '.error|test("TIER high")' 1
expect "bad first line"                'FEATURE F9 TIER high\n'                                             '.error=="bad brief first line"' 1
expect "postbuild exposed (empty)"     'FEATURE F9 ISSUE #1 TIER high\nx\n'                                 '.postbuild==""' 0
expect "review text names the gate"    'FEATURE F9 ISSUE #1 TIER high HARDEN\nx\n'                          '.harden_review|test("fix-test-edits")' 0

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

# Fake gh: logged in; "pr view" prints the labels in $FAKE_LABELS; records merges.
mkdir -p "$tmp/bin"; cat > "$tmp/bin/gh" <<'EOF'
#!/usr/bin/env bash
case "$1 $2" in
  "auth status") exit "${FAKE_AUTH:-0}" ;;
  "pr view") [ -n "${FAKE_VIEW_FAIL:-}" ] && { echo "HTTP 502" >&2; exit 1; }
    case "$*" in *isDraft*) [ -n "${FAKE_PR:-}" ] || exit 1; echo "$FAKE_PR ${FAKE_ISDRAFT:-false}" ;;
      *"json number"*) echo "${FAKE_PR:-12}" ;; *"json comments"*) printf '%b' "${FAKE_COMMENTS:-}" ;;
      *"json url"*) echo "https://github.com/o/r/pull/12" ;; *) printf '%s\n' ${FAKE_LABELS:-} ;; esac ;;
  "api user") echo "${FAKE_ME:-claudex-bot}" ;;
  "api "*) [ -n "${FAKE_API_FAIL:-}" ] && { echo "HTTP 502" >&2; exit 1; }
    # Guard tests set FAKE_ISSUE and read JSON; owner-decision tests read FAKE_EVENTS lines.
    if [ -n "${FAKE_ISSUE:-}" ]; then case "$2" in *events*page=1) echo "${FAKE_EVENTS:-[]}" ;; *events*) echo '[]' ;; *) echo "${FAKE_ISSUE:-{\}}" ;; esac; else printf '%b' "${FAKE_EVENTS:-}"; fi ;;
  "pr comment") echo "comment $*" >> "$FAKE_LOG" ;;
  "pr edit") echo "edit $*" >> "$FAKE_LOG" ;;
  "pr ready") echo "ready $*" >> "$FAKE_LOG" ;;
  "pr merge") echo "merged $3" >> "$FAKE_LOG" ;;
  "label create") echo "label $3" >> "$FAKE_LOG" ;;
  "pr create") echo "${GH_TOKEN:+token=$GH_TOKEN }create $*" >> "$FAKE_LOG" ;;
esac
EOF
unset GH_TOKEN GITHUB_TOKEN CLAUDEX_BOT_TOKEN CLAUDEX_AGENT CLAUDEX_AGENT_LOGIN; export GITHUB_REPOSITORY=o/r
chmod +x "$tmp/bin/gh"; export PATH="$tmp/bin:$PATH" FAKE_LOG="$tmp/gh.log"; : > "$FAKE_LOG"
FAKE_LABELS="harden other" "$H/scripts/forge.sh" merge 7 2>/dev/null; rc=$?
{ [ "$rc" = 4 ] && ! grep -q "merged 7" "$FAKE_LOG"; } && ok "merge refuses a harden PR" || bad "merge refuses a harden PR (rc=$rc)"
FAKE_VIEW_FAIL=1 "$H/scripts/forge.sh" merge 6 2>/dev/null; rc=$?
{ [ "$rc" = 4 ] && ! grep -q "merged 6" "$FAKE_LOG"; } && ok "merge refuses when labels can't be read" || bad "merge refuses when labels can't be read (rc=$rc)"
FAKE_LABELS="other" "$H/scripts/forge.sh" merge 8 >/dev/null 2>&1; rc=$?
{ [ "$rc" = 0 ] && grep -q "merged 8" "$FAKE_LOG"; } && ok "merge allows other PRs" || bad "merge allows other PRs (rc=$rc)"
"$H/scripts/forge.sh" pr-create b base "t" /dev/null harden >/dev/null 2>&1
{ grep -q "label harden" "$FAKE_LOG" && grep -q "create.*--label harden" "$FAKE_LOG"; } && ok "pr-create adds the harden label" || bad "pr-create adds the harden label"
: > "$FAKE_LOG"; "$H/scripts/forge.sh" pr-create b base "t" /dev/null harden draft >/dev/null 2>&1
grep -q "create.*--draft" "$FAKE_LOG" && ok "pr-create opens a draft" || bad "pr-create opens a draft"
: > "$FAKE_LOG"; FAKE_PR=12 "$H/scripts/forge.sh" pr-create b base "t" /dev/null harden draft >/dev/null 2>&1
{ ! grep -q "^create" "$FAKE_LOG" && grep -q "edit pr edit 12" "$FAKE_LOG" && grep -q "ready pr ready 12 --undo" "$FAKE_LOG"; } \
  && ok "re-ship updates the open PR and makes it a draft" || bad "re-ship updates the open PR and makes it a draft ($(tr '\n' ';' < "$FAKE_LOG"))"
: > "$FAKE_LOG"; FAKE_PR=12 FAKE_ISDRAFT=true "$H/scripts/forge.sh" pr-create b base "t" /dev/null harden >/dev/null 2>&1
{ grep -q "edit pr edit 12" "$FAKE_LOG" && grep -q "ready pr ready 12$" "$FAKE_LOG"; } && ok "approved re-ship marks the draft ready" || bad "approved re-ship marks the draft ready ($(tr '\n' ';' < "$FAKE_LOG"))"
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
grep -q "edit pr edit b --add-label needs-owner" "$FAKE_LOG" && ok "pr-label adds a label" || bad "pr-label adds a label ($(tr '\n' ';' < "$FAKE_LOG"))"

# nudge.sh never fails the run. Fake curl prints the status in $FAKE_CURL and logs the call.
cat > "$tmp/bin/curl" <<'EOF2'
#!/usr/bin/env bash
echo "curl $*" >> "$FAKE_LOG"; [ "${FAKE_CURL:-200}" = down ] && exit 7; printf '%s' "${FAKE_CURL:-200}"
EOF2
chmod +x "$tmp/bin/curl"
: > "$FAKE_LOG"; out="$("$H/scripts/nudge.sh" b "T1" m)"
{ jq -e '.sent==true and .via=="github"' >/dev/null 2>&1 <<<"$out" && grep -q "comment pr comment b --body" "$FAKE_LOG" && grep -q "^@fixture-owner \*\*T1" "$FAKE_LOG"; } && ok "nudge: github comment mentions owner" || bad "nudge: github comment mentions owner ($out)"
: > "$FAKE_LOG"; out="$(FAKE_COMMENTS='x\n<!-- claudex-nudge: T1 -->\n' "$H/scripts/nudge.sh" b "T1" m)"
{ jq -e '.sent==false' >/dev/null 2>&1 <<<"$out" && ! grep -q "pr comment" "$FAKE_LOG"; } && ok "nudge: same title sent once" || bad "nudge: same title sent once ($out)"
out="$(FAKE_ME=fixture-owner "$H/scripts/nudge.sh" b "T2" m)"; jq -e '.reason|test("won.t notify")' >/dev/null 2>&1 <<<"$out" && ok "nudge: warns when gh is the owner" || bad "nudge: warns when gh is the owner ($out)"
out="$(CLAUDEX_NUDGE=ntfy CLAUDEX_NTFY_TOPIC= "$H/scripts/nudge.sh" b t m)"; rc=$?
{ [ "$rc" = 0 ] && jq -e '.sent==false' >/dev/null <<<"$out"; } && ok "nudge: ntfy without topic sends nothing" || bad "nudge: ntfy without topic sends nothing ($out)"
out="$(CLAUDEX_NUDGE=ntfy CLAUDEX_NTFY_TOPIC=tp "$H/scripts/nudge.sh" b t m)"; jq -e '.sent==true' >/dev/null 2>&1 <<<"$out" && ok "nudge: ntfy sent" || bad "nudge: ntfy sent ($out)"
out="$(CLAUDEX_NUDGE=ntfy CLAUDEX_NTFY_TOPIC=tp FAKE_CURL=down "$H/scripts/nudge.sh" b t m)"; rc=$?
{ [ "$rc" = 0 ] && jq -e '.sent==false' >/dev/null <<<"$out"; } && ok "nudge: failure still exits 0" || bad "nudge: failure still exits 0 ($rc $out)"

# feature.sh refuses to stack on a pr-draft feature until the owner accepts it.
git -C "$CLAUDEX_ROOT" branch -q simulation/claudex-f8 2>/dev/null
jq -n '{feature:"F8",state:"pr-draft",branch:"simulation/claudex-f8"}' > "$CLAUDEX_ROOT/state/F8.json"
: > "$FAKE_LOG"; ( cd "$CLAUDEX_ROOT" && FAKE_LABELS="needs-owner" "$H/scripts/feature.sh" start F10 simulation/claudex-f8 ) >/dev/null 2>&1; rc=$?
{ [ "$rc" = 5 ] && grep -q "pr comment simulation/claudex-f8 .*F10 blocked by F8" "$FAKE_LOG" && [ ! -d "$tmp/.claudex-wt/F10" ]; } && ok "feature: draft dependency blocks and nudges" || bad "feature: draft dependency blocks and nudges (rc=$rc)"
( cd "$CLAUDEX_ROOT" && FAKE_LABELS="owner:accept" FAKE_EVENTS='owner:accept\tfixture-owner\n' "$H/scripts/feature.sh" start F10 simulation/claudex-f8 ) >/dev/null 2>&1; rc=$?
{ [ "$rc" = 0 ] && [ -d "$tmp/.claudex-wt/F10" ]; } && ok "feature: owner accept unblocks" || bad "feature: owner accept unblocks (rc=$rc)"
jq -n '{feature:"F8",state:"merged",branch:"simulation/claudex-f8"}' > "$CLAUDEX_ROOT/state/F8.json"
( cd "$CLAUDEX_ROOT" && FAKE_API_FAIL=1 "$H/scripts/feature.sh" start F11 simulation/claudex-f8 ) >/dev/null 2>&1; [ $? = 0 ] && ok "feature: non-draft dependency not checked" || bad "feature: non-draft dependency not checked"
git -C "$CLAUDEX_ROOT" worktree prune 2>/dev/null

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

# Forge identity (W1.4, V4): agent label on every PR; bot token used when configured.
: > "$FAKE_LOG"; "$H/scripts/forge.sh" pr-create b base "t" /dev/null >/dev/null 2>&1
grep -q "create.*--label bengine" "$FAKE_LOG" && ok "forge: pr-create adds the agent label" || bad "forge: pr-create adds the agent label ($(tr '\n' ';' < "$FAKE_LOG"))"
: > "$FAKE_LOG"; CLAUDEX_BOT_TOKEN=bot-xyz "$H/scripts/forge.sh" pr-create b base "t" /dev/null >/dev/null 2>&1
grep -q "token=bot-xyz create" "$FAKE_LOG" && ok "forge: bot token used when configured" || bad "forge: bot token used when configured ($(tr '\n' ';' < "$FAKE_LOG"))"
: > "$FAKE_LOG"; FAKE_LABELS="harden" "$H/scripts/forge.sh" merge 7 2>/dev/null; rc=$?
{ [ "$rc" = 4 ] && ! grep -q "merged" "$FAKE_LOG"; } && ok "forge: no bot, harden PR: merge refused" || bad "forge: no bot, harden PR: merge refused (rc=$rc)"
out="$(FAKE_AUTH=1 "$H/scripts/forge.sh" pr-create b base t /dev/null)"; f="$(jq -r .request <<<"$out" 2>/dev/null)"
jq -e '.agent_label=="bengine"' "$f" >/dev/null 2>&1 && ok "forge: offline PR request carries the agent label" || bad "forge: offline PR request carries the agent label"

echo "selftest: $pass passed, $fail failed"; [ "$fail" = 0 ]
