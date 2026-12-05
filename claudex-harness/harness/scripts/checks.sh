#!/usr/bin/env bash
# Plain checks. The same script gates locally (Archon) and in CI.
# Usage: checks.sh <out-dir>
#   CLAUDEX_ONLY="a b"  run only these config checks (no hook, e2e-repeat, guard or secrets). For CI jobs
#                       that give one check its own status, e.g. a gate that is known red.
#   CLAUDEX_SKIP="a b"  skip these config checks; everything else runs. Use with a CLAUDEX_ONLY job.
# Writes <out-dir>/checks.json {"ok":bool,"checks":[{check,status,seconds}]} and one log per check.
source "$(dirname "$0")/lib.sh"
OUT="${1:?usage: checks.sh <out-dir>}"; mkdir -p "$OUT"; OUT="$(cd "$OUT" && pwd)"
results=(); fail=0
run() { # name, command...
  local name="$1"; shift; local start; start=$(date +%s)
  if (cd "$APP_DIR" && bash -c "$*") > "$OUT/$name.log" 2>&1; then s=pass; else s=fail; fail=1; fi
  results+=("{\"check\":\"$name\",\"status\":\"$s\",\"seconds\":$(( $(date +%s) - start ))}")
  printf '%-10s %s\n' "$name" "$s"
}
only=" ${CLAUDEX_ONLY:-} "; skip=" ${CLAUDEX_SKIP:-} "
hook="$(cfg '.hooks.pre_checks // empty')"
if [ -n "$hook" ] && [ "$only" = "  " ]; then run pre-checks "$CLAUDEX_ROOT/$hook"; fi
# Load env the hook wrote; mask generated secrets in CI logs.
if [ -f "$APP_DIR/.env" ]; then set -a; . "$APP_DIR/.env"; set +a; fi
"$HARNESS_DIR/scripts/secret-guard.sh" mask
n=$(cfg '.checks|length')
# No checks is a setup error, never a pass: a starter config must not let every change through.
[ "$n" -gt 0 ] || { echo "checks: config has no checks; set checks[] in $CLAUDEX_CONFIG" >&2; exit 2; }
ran=0
for ((i = 0; i < n; i++)); do
  c="$(cfg ".checks[$i].name")"
  if [ "$only" != "  " ] && [[ "$only" != *" $c "* ]]; then continue; fi
  if [[ "$skip" == *" $c "* ]]; then printf '%-10s %s\n' "$c" "skipped (CLAUDEX_SKIP)"; continue; fi
  run "$c" "$(cfg ".checks[$i].run")"; ran=$((ran+1))
done
if [ "$only" != "  " ]; then
  [ "$ran" -gt 0 ] || { echo "checks: CLAUDEX_ONLY matched no check:$only"; fail=1; }
  (IFS=,; echo "{\"ok\":$([ $fail = 0 ] && echo true || echo false),\"checks\":[${results[*]}]}") > "$OUT/checks.json"
  if [ "${CI:-}" = "true" ] && [ $fail = 1 ]; then for f in "$OUT"/*.log; do echo "::group::$(basename "$f" .log)"; tail -n 150 "$f" | "$HARNESS_DIR/scripts/secret-guard.sh" filter; echo "::endgroup::"; done; fi
  cat "$OUT/checks.json"; exit $fail
fi
# Flake gate: changed or new e2e specs run several times.
glob="$(cfg '.e2e_repeat.glob // empty')"
if [ -n "$glob" ]; then
  base="origin/$BASE_BRANCH"; git rev-parse -q --verify "$base" >/dev/null || base=HEAD
  changed=$(cd "$APP_DIR" && git diff --name-only --relative "$base" -- $glob 2>/dev/null; cd "$APP_DIR" && git ls-files --others --exclude-standard -- $glob)
  changed=$(echo "$changed" | sort -u | grep -v '^$' || true)
  if [ -n "$changed" ]; then
    cmd="$(cfg .e2e_repeat.run) $(echo $changed)"
    # Tools that repeat by themselves (Playwright --repeat-each) run once; others run N times.
    if [ "$(cfg '.e2e_repeat.self_repeats // false')" != "true" ]; then
      cmd="for ((i = 0; i < $(cfg .e2e_repeat.times); i++)); do $cmd || exit 1; done"
    fi
    run e2e-repeat "$cmd"
  fi
fi
# Protected-path guard: an agent change (CLAUDEX_AGENT=1, set by the engine's workflows) must not touch
# guard.protected. Passes with a note for anyone else; CI runs the PR-level guard separately.
run guard "\"$HARNESS_DIR/scripts/guard.sh\" local"
# Secret scan: commits on this branch and the app's working tree.
scan() {
  cd "$CLAUDEX_ROOT" || return 1
  if git ls-files | grep -E '(^|/)\.env(\..+)?$' | grep -v '\.example$'; then echo "tracked .env file"; return 1; fi
  local range="origin/$BASE_BRANCH..HEAD"; git rev-parse -q --verify "origin/$BASE_BRANCH" >/dev/null || range=HEAD
  (cd "$(git rev-parse --show-toplevel)" && gitleaks git --no-banner --redact --log-opts="$range" .) || return 1
  gitleaks dir --no-banner --redact "$APP_DIR" --max-target-megabytes 2 -c "$HARNESS_DIR/gitleaks.toml" || return 1
}
start=$(date +%s); if scan > "$OUT/secrets.log" 2>&1; then s=pass; else s=fail; fail=1; fi
results+=("{\"check\":\"secrets\",\"status\":\"$s\",\"seconds\":$(( $(date +%s) - start ))}"); printf '%-10s %s\n' secrets "$s"
# In CI, print failing logs so the job log alone explains a failure.
if [ "${CI:-}" = "true" ]; then
  for r in "${results[@]}"; do case "$r" in *'"fail"'*)
    c=$(sed 's/.*"check":"\([^"]*\)".*/\1/' <<<"$r"); echo "::group::$c (last 150 lines)"
    tail -n 150 "$OUT/$c.log" | "$HARNESS_DIR/scripts/secret-guard.sh" filter; echo "::endgroup::";;
  esac; done
fi
(IFS=,; echo "{\"ok\":$([ $fail = 0 ] && echo true || echo false),\"checks\":[${results[*]}]}") > "$OUT/checks.json"
cat "$OUT/checks.json"; exit $fail
