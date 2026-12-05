#!/usr/bin/env bash
# mask:   in CI, tell GitHub Actions to hide each configured secret's current value.
# filter: copy stdin to stdout with each configured secret value replaced by ***.
# scan F: exit 1 if file F contains any configured secret value.
source "$(dirname "$0")/lib.sh"
mapfile -t names < <(cfg '.secrets[]?')
vals=(); for n in "${names[@]}"; do v="${!n:-}"; [ -n "$v" ] && vals+=("$v"); done
case "${1:-}" in
  mask) [ "${CI:-}" = "true" ] && for v in "${vals[@]}"; do echo "::add-mask::$v"; done; exit 0 ;;
  filter) python3 -c 'import sys
vals=[v for v in sys.argv[1:] if v]
for line in sys.stdin:
    for v in vals: line=line.replace(v,"***")
    sys.stdout.write(line)' "${vals[@]}" ;;
  # ::add-mask:: lines are consumed by the Actions runner and never shown; anywhere else is a leak.
  scan) f="${2:?file}"; for v in "${vals[@]}"; do grep -v '^::add-mask::' "$f" | grep -qF -- "$v" && { echo "secret value found in $f"; exit 1; }; done; exit 0 ;;
  *) echo "usage: secret-guard.sh mask|filter|scan <file>" >&2; exit 2 ;;
esac
