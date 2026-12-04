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
[ "$(git -C "$R" worktree list | wc -l)" = 1 ] && ok "2a: scratch worktree removed" || bad "2a: scratch worktree removed ($(git -C "$R" worktree list))"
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
{ [ "$(gh_ .handoff)" = draft ] && gh_ '.reasons[0]' | grep -q "2a could not run"; } && ok "gate: missing 2a drafts" || bad "gate: missing 2a drafts ($out)"
gset "$L1OK" "$B1" ""; out="$(gate ready failed)"
{ [ "$(gh_ .handoff)" = draft ] && gh_ '.reasons[0]' | grep -q "2b could not run"; } && ok "gate: failed judge drafts" || bad "gate: failed judge drafts ($out)"
gset "$L1OK" "$B1" "$JC"; out="$(gate ready completed)"
{ [ "$(gh_ '.handoff + "/" + (.contradicted|tostring)')" = draft/1 ] && grep -q "contradicted: \"test('doubles'" "$G/verify-report.md"; } && ok "gate: judge contradiction with real quote drafts" || bad "gate: judge contradiction with real quote drafts ($out)"
gset "$L1OK" "$B1" "$JF"; out="$(gate ready completed)"
{ [ "$(gh_ '.handoff + "/" + (.unverified|tostring)')" = ready/1 ] && grep -q "quote not found" "$G/verify-report.md"; } && ok "gate: invented quote is unverified" || bad "gate: invented quote is unverified ($out)"
gset "$L1OK" "$B0" ""; out="$(gate draft skipped)"
[ "$(gh_ '.handoff + "/" + .draft_reason')" = draft/review ] && ok "gate: never raises a handoff" || bad "gate: never raises a handoff ($out)"
gset "$L1OK" "$B1" "$JF"; echo "0000 changed" > "$G/tree-before.txt"; : > "$FAKE_LOG"; out="$(gate ready completed)"
[ "$(gh_ .handoff)" = stop ] && ok "gate: changed tree stops the run" || bad "gate: changed tree stops the run ($out)"
( cd "$R" && echo "$(git rev-parse HEAD) $(git status --porcelain | sha256sum | cut -c1-16)" ) > "$G/tree-before.txt"; out="$(gate ready completed)"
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

# Forge identity (W1.4, V4): agent label on every PR; bot token used when configured.
: > "$FAKE_LOG"; "$H/scripts/forge.sh" pr-create b base "t" /dev/null >/dev/null 2>&1
grep -q "create.*--label bengine" "$FAKE_LOG" && ok "forge: pr-create adds the agent label" || bad "forge: pr-create adds the agent label ($(tr '\n' ';' < "$FAKE_LOG"))"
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

echo "selftest: $pass passed, $fail failed"; [ "$fail" = 0 ]
