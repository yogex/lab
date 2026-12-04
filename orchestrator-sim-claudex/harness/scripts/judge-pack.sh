#!/usr/bin/env bash
# Build the 2b judge's only input: one section per claim 2a left open.
# Usage: judge-pack.sh <review.json> <verify-base.json> <review-dir> <reviewed-head> <out-file>
# Per claim (id C1, C2, ...): the criterion, the reviewer's evidence, the 2a result with the
# last 50 lines of its log, each cited test file at the reviewed head, and the local files it
# imports (one level). Then the app diff (test files left out). Files are capped at 20 KB and
# the app diff at 60 KB, with a marker where text was cut. verify-gate.sh checks the judge's
# quotes against this file, so the pack is written once and not changed afterwards.
# Exits 1 when an input is unreadable.
source "$(dirname "$0")/lib.sh"
rev="${1:?review.json}"; base="${2:?verify-base.json}"; dir="${3:?review-dir}"; head="${4:?head}"; out="${5:?out-file}"
die() { echo "judge-pack: $*" >&2; exit 1; }
jq -e '(.ac|type) == "array"' "$rev" >/dev/null 2>&1 || die "unreadable review output: $rev"
jq -e '(.claims|type) == "array"' "$base" >/dev/null 2>&1 || die "unreadable 2a output: $base"
[ -f "$dir/diff.patch" ] || die "missing $dir/diff.patch"
top="$(git rev-parse --show-toplevel)" || die "not in a git repo"
pre_app="$(realpath --relative-to="$top" "$APP_DIR")"
pat='(^|/)(tests?|__tests__)/|\.(test|spec)\.'
cap() { python3 -c 'import sys; n=int(sys.argv[1]); t=sys.stdin.read(); print(t if len(t)<=n else t[:n]+"\n[... cut at %d bytes ...]" % n)' "$1"; }
show() { git -C "$top" show "$head:$1" 2>/dev/null; }
imports() { # local imports of a repo-root path, resolved at the head, one per line
  local f="$1" d; d="$(dirname "$f")"
  show "$f" | grep -oE "(from|import\()[[:space:]]*['\"]\.{1,2}/[^'\"]+['\"]" | sed -E "s/.*['\"](\.[^'\"]+)['\"].*/\1/" | sort -u \
  | while read -r rel; do
      p="$(realpath -m --relative-to="$top" "$top/$d/$rel")"
      for c in "$p" "$p.ts" "$p.tsx" "$p.js" "$p.mjs" "$p.mts" "$p/index.ts" "$p/index.js"; do
        git -C "$top" cat-file -e "$head:$c" 2>/dev/null && { echo "$c"; break; }; done
    done
}
{
  echo "# Judge pack"; echo
  echo "Reviewed head: \`$head\`. Each claim below is one acceptance criterion a reviewer marked met. The 2a run put the cited test against the code before the change; it did not settle the claim."
  i=0
  while IFS= read -r c; do
    i=$((i+1)); a="$(jq -r .ac <<<"$c")"
    ev="$(jq -r --arg a "$a" '.ac[] | select(.ac == $a) | .evidence // ""' "$rev" | head -1)"
    echo; echo "## C$i"; echo
    echo "**Criterion:** $a"; echo; echo "**Reviewer's evidence:** $ev"; echo
    echo "**2a result:** $(jq -r '.reason + (if .detail then " (" + .detail + ")" else "" end)' <<<"$c")"
    log="$(jq -r '.runs[-1].log // empty' <<<"$c")"
    if [ -n "$log" ] && [ -f "$log" ]; then echo; echo '```text'; tail -n 50 "$log" | grep -v '^# VB_'; echo '```'; fi
    while IFS= read -r t; do
      [ -n "$t" ] || continue; rp="$pre_app/$t"; rp="${rp#./}"
      echo; echo "### Test file \`$rp\`"; echo; echo '```'; show "$rp" | cap 20000; echo '```'
      while IFS= read -r m; do
        [ -n "$m" ] || continue
        echo; echo "### Imported by the test: \`$m\`"; echo; echo '```'; show "$m" | cap 20000; echo '```'
      done < <(imports "$rp")
    done < <(jq -r '[.runs[].file] | unique[]' <<<"$c")
  done < <(jq -c '.claims[] | select(.status == "open")' "$base")
  echo; echo "## App diff (test files left out)"; echo; echo '```diff'
  python3 - "$dir/diff.patch" "$pat" <<'PY' | cap 60000
import re, sys
text = open(sys.argv[1], encoding="utf-8", errors="replace").read()
pat = re.compile(sys.argv[2])
for part in re.split(r"(?m)^(?=diff --git )", text):
    m = re.match(r"diff --git a/(\S+) b/(\S+)", part)
    if m and not pat.search(m.group(2)):
        sys.stdout.write(part)
PY
  echo '```'
} > "$out"
cat "$out"
