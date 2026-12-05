#!/usr/bin/env bash
# A feature's spec folder, relative to the project root (e.g. specs/004-auth-own-todos).
# Usage: spec.sh get <feature>              prints the folder recorded in state/<feature>.json; fails if none
#        spec.sh snapshot <file>            writes the current list of spec folders to <file>
#        spec.sh new <feature> <snapshot>   finds the one folder created since <snapshot>, records it, prints it
#                                           (none created: the folder already recorded for <feature>)
# Folders are never picked by number or by "newest": two branches can create the same number.
source "$(dirname "$0")/lib.sh"
rel() { local p="${1%/}"; echo "${p#$CLAUDEX_ROOT/}"; }
# No spec_dir yet (a fresh project before its first design run) is an empty list, not an error.
list() { local d; for d in "$SPEC_DIR"/*/; do if [ -d "$d" ]; then rel "$d"; fi; done | sort; }
case "${1:-}" in
  get)
    f="$CLAUDEX_ROOT/state/${2:?feature}.json"
    d="$(jq -r '.spec_dir // empty' "$f" 2>/dev/null)"
    [ -n "$d" ] && [ -d "$CLAUDEX_ROOT/$d" ] || { echo "spec.sh: no spec folder recorded for $2 in state/$2.json (run claudex-design first)" >&2; exit 1; }
    echo "$d" ;;
  snapshot) list > "${2:?file}" ;;
  new)
    feat="${2:?feature}"; snap="${3:?snapshot}"; [ -f "$snap" ] || { echo "spec.sh: snapshot $snap not found" >&2; exit 1; }
    new="$(comm -13 "$snap" <(list))"; n=$(grep -c . <<<"$new" || true)
    # A re-run of design (after PARK or a rejected spec) may update the folder it made before.
    if [ "$n" = 0 ] && old="$("$0" get "$feat" 2>/dev/null)"; then echo "$old"; exit 0; fi
    [ "$n" = 1 ] || { echo "spec.sh: expected one new spec folder for $feat, found $n: $(echo $new)" >&2; exit 1; }
    s="$CLAUDEX_ROOT/state"; mkdir -p "$s"; f="$s/$feat.json"
    if [ -f "$f" ]; then jq --arg d "$new" '.spec_dir=$d' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
    else jq -n --arg f "$feat" --arg d "$new" '{feature:$f,state:"spec-draft",spec_dir:$d}' > "$f"; fi
    echo "$new" ;;
  *) echo "usage: spec.sh get <feature> | snapshot <file> | new <feature> <snapshot>" >&2; exit 2 ;;
esac
