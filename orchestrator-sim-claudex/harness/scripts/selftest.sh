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
  && echo '# i' > "$tmp/issue.md" && echo '{}' > "$tmp/checks.json" \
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
    case "$*" in *isDraft*) [ -n "${FAKE_PR:-}" ] || exit 1; echo "$FAKE_PR ${FAKE_ISDRAFT:-false}" ;; *) printf '%s\n' ${FAKE_LABELS:-} ;; esac ;;
  "pr edit") echo "edit $*" >> "$FAKE_LOG" ;;
  "pr ready") echo "ready $*" >> "$FAKE_LOG" ;;
  "pr merge") echo "merged $3" >> "$FAKE_LOG" ;;
  "label create") echo "label $3" >> "$FAKE_LOG" ;;
  "pr create") echo "${GH_TOKEN:+token=$GH_TOKEN }create $*" >> "$FAKE_LOG" ;;
  api*) [ -n "${FAKE_API_FAIL:-}" ] && { echo "HTTP 502" >&2; exit 1; }
    case "$2" in *events*page=1) echo "${FAKE_EVENTS:-[]}" ;; *events*) echo '[]' ;; *) echo "${FAKE_ISSUE:-{\}}" ;; esac ;;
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

echo "selftest: $pass passed, $fail failed"; [ "$fail" = 0 ]
