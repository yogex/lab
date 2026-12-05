#!/usr/bin/env bash
# Lighthouse (mobile and desktop) for each configured page against a started production build.
# Usage: lighthouse.sh <out-dir>   Writes <out-dir>/<form>-<page>.json and summary.json.
source "$(dirname "$0")/lib.sh"
out="${1:?out}"; mkdir -p "$out"; port=$(cfg .eval.port)
mapfile -t pages < <(cfg '.eval.pages[]?')
[ ${#pages[@]} -eq 0 ] && { echo '[]' > "$out/summary.json"; cat "$out/summary.json"; exit 0; }
(cd "$APP_DIR" && python3 -c 'import os,sys; os.setsid(); os.execvp("bash", ["bash", "-c", sys.argv[1]])' "$(cfg .eval.start)" > "$out/server.log" 2>&1 & echo $! > "$out/server.pid")
for _ in {1..60}; do curl -s -o /dev/null "http://localhost:$port/" && break; sleep 1; done
res='[]'
for p in "${pages[@]}"; do for form in mobile desktop; do
  f="$out/$form-$(echo "$p" | tr -c 'a-z0-9\n' '_').json"; extra=""; [ $form = desktop ] && extra="--preset=desktop"
  timeout 240 npx --yes lighthouse@12 "http://localhost:$port$p" --quiet --chrome-flags="--headless=new --no-sandbox" \
    --only-categories=performance,accessibility,best-practices --form-factor=$form $extra --output=json --output-path="$f" >/dev/null 2>&1
  res=$(jq -c --arg p "$p" --arg form "$form" --slurpfile r "$f" '. + [{page:$p, form:$form,
    perf:(($r[0].categories.performance.score // null)|if .==null then null else (.*100|round) end),
    a11y:(($r[0].categories.accessibility.score // null)|if .==null then null else (.*100|round) end),
    best_practices:(($r[0].categories["best-practices"].score // null)|if .==null then null else (.*100|round) end)}]' <<<"$res" 2>/dev/null || echo "$res")
done; done
# The server runs in its own session (process group), so this stops it and every child it started.
kill -- -"$(cat "$out/server.pid")" 2>/dev/null; true
echo "$res" > "$out/summary.json"; cat "$out/summary.json"
