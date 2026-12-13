#!/usr/bin/env bash
# Check a HARDEN feature's threat model (written by the design workflow's threat-model node).
# Usage: threat-model.sh check <threat-model.md>
# Required, in this order of headings (## level, case-insensitive):
#   ## Assets        what an attacker would want
#   ## Actors        must name each of the config's harden.threat_model.actors
#   ## Entry points  must name each of the config's harden.threat_model.entry_points
#                    (one the app doesn't have is still listed, marked "not present")
#   Both lists are project config; an empty or missing list requires nothing.
#   ## Abuse cases   a table; each row starts "| A<n> |" and has a column holding H items (H1 to H10,
#                    comma-separated) from harness/hardening/CHECKLIST.md
# Prints {"path","sha256","abuse_cases","mapped","h_items":[...]} and exits 0, or prints
# {"error": ...} and exits 1.
source "$(dirname "$0")/lib.sh"
[ "${1:-}" = check ] || { echo "usage: threat-model.sh check <file>" >&2; exit 2; }
f="${2:?file}"
err() { jq -nc --arg e "$1" --arg p "$f" '{error:$e,path:$p}'; exit 1; }
[ -s "$f" ] || err "threat model missing or empty"
section() { # heading text -> section body (until the next ## heading)
  awk -v h="$1" 'BEGIN{h=tolower(h)} /^## /{ on = (tolower(substr($0,4)) ~ "^"h); next } on' "$f"; }
for h in "assets" "actors" "entry points" "abuse cases"; do
  grep -qiE "^## +$h" "$f" || err "missing section: ## ${h^}"
done
[ -n "$(section assets | grep -v '^[[:space:]]*$')" ] || err "Assets section is empty"
act="$(section actors)"
mapfile -t actors < <(cfg '.harden.threat_model.actors[]? // empty')
mapfile -t entries < <(cfg '.harden.threat_model.entry_points[]? // empty')
for a in "${actors[@]}"; do
  grep -qiF -- "$a" <<<"$act" || err "Actors section does not name: $a"
done
ent="$(section 'entry points')"
for e in "${entries[@]}"; do
  grep -qiF -- "$e" <<<"$ent" || err "Entry points section does not name: $e"
done
rows="$(section 'abuse cases' | grep -E '^\|[[:space:]]*A[0-9]+[[:space:]]*\|')"
[ -n "$rows" ] || err "no abuse case rows (| A<n> | ...)"
n=0; mapped=0; items=()
while IFS= read -r r; do
  n=$((n+1))
  hs="$(grep -owE 'H([1-9]|10)|C[1-8]' <<<"$r" | sort -u)"
  if [ -z "$hs" ]; then err "abuse case not mapped to an H or C item: $(cut -c1-80 <<<"$r")"; fi
  mapped=$((mapped+1)); while IFS= read -r h; do items+=("$h"); done <<<"$hs"
done <<<"$rows"
jq -nc --arg p "$f" --arg s "$(sha256 "$f")" --argjson n "$n" --argjson m "$mapped" \
  --argjson h "$(printf '%s\n' "${items[@]}" | sort -u -V | jq -R . | jq -sc .)" \
  '{path:$p,sha256:$s,abuse_cases:$n,mapped:$m,h_items:$h}'
