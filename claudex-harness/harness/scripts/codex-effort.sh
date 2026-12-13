#!/usr/bin/env bash
# Codex reasoning effort for loop nodes, and an audit of what Codex actually ran at.
# Archon (0.17.1) ignores `effort` on loop nodes, so the build's implement loop and ship's fix loop
# would run at Codex's default. Codex reads <project>/.codex/config.toml for sessions whose working
# folder is the project, and a node's own `effort` still wins over it; so this file sets the loops'
# effort without changing nodes that set their own.
# Usage:
#   codex-effort.sh set <effort> [stamp-file]
#       Write model_reasoning_effort = "<effort>" into $CLAUDEX_ROOT/.codex/config.toml (other lines kept)
#       and touch stamp-file (the audit's start). Prints {"effort","file"}.
#   codex-effort.sh audit <stamp-file> <expected> [label]
#       Codex sessions written since stamp-file whose working folder is $CLAUDEX_ROOT, read from
#       ${CODEX_HOME:-~/.codex}/sessions. Prints {"label","expected","project_config","calls","at_expected","ok","sessions":[...]}.
#       ok: the project's .codex/config.toml holds the expected effort, there is at least one call, and every
#       call ran at it. Exit 0 if ok, else 1.
#   codex-effort.sh record <feature> <audit-json>
#       Append the audit to state/<feature>.json .codex_effort.runs; .codex_effort.ok is true only while
#       every recorded run is ok. Prints the new .codex_effort.
source "$(dirname "$0")/lib.sh"
efforts="minimal low medium high xhigh"
case "${1:-}" in
  set)
    e="${2:?effort}"; [[ " $efforts " == *" $e "* ]] || { echo "codex-effort: unknown effort '$e' (one of: $efforts)" >&2; exit 2; }
    f="$CLAUDEX_ROOT/.codex/config.toml"; mkdir -p "$(dirname "$f")"; touch "$f"
    grep -v '^[[:space:]]*model_reasoning_effort[[:space:]]*=' "$f" > "$f.tmp" || true
    # Top-level keys must come before any [table], so the line goes first.
    { printf 'model_reasoning_effort = "%s"  # set by harness/scripts/codex-effort.sh\n' "$e"; cat "$f.tmp"; } > "$f" && rm -f "$f.tmp"
    [ -n "${3:-}" ] && { mkdir -p "$(dirname "$3")"; touch "$3"; }
    jq -nc --arg e "$e" --arg f "${f#"$CLAUDEX_ROOT"/}" '{effort:$e,file:$f}' ;;
  audit)
    stamp="${2:?stamp file}"; exp="${3:?expected effort}"; label="${4:-}"
    [ -e "$stamp" ] || { jq -nc --arg l "$label" --arg x "$exp" '{label:$l,expected:$x,calls:0,at_expected:0,ok:false,error:"no stamp file"}'; exit 1; }
    root="$(cd "$CLAUDEX_ROOT" && pwd)"; real="$(cd "$CLAUDEX_ROOT" && pwd -P)"; dir="${CODEX_HOME:-$HOME/.codex}/sessions"
    rows="$( { [ -d "$dir" ] && find "$dir" -name '*.jsonl' -newer "$stamp" -print; } | sort | while IFS= read -r s; do
      # A turn_context record's body is the object field that holds the session's cwd.
      jq -c --arg s "$s" -s '[.[] | select(.type=="turn_context") | [.[] | objects | select(has("cwd"))][0] | select(. != null)] as $t
        | select($t|length>0) | {session:($s|split("/")|last), cwd:$t[0].cwd, model:$t[0].model,
          effort:([$t[].effort // "default"]|unique|join(","))}' "$s" 2>/dev/null
    done | jq -c --arg r "$root" --arg p "$real" 'select(.cwd==$r or .cwd==$p)')"
    # The calls alone can't show where an effort came from (a user default can match by chance),
    # so the project's own file must hold the expected effort too.
    pc="$(sed -n 's/^[[:space:]]*model_reasoning_effort[[:space:]]*=[[:space:]]*"\([a-z]*\)".*/\1/p' "$CLAUDEX_ROOT/.codex/config.toml" 2>/dev/null | head -1)"
    out="$(jq -nc --arg l "$label" --arg x "$exp" --arg pc "$pc" --argjson s "$(jq -sc . <<<"$rows")" \
      '{label:$l,expected:$x,project_config:$pc,calls:($s|length),at_expected:([$s[]|select(.effort==$x)]|length),sessions:$s}
       | .ok = (.calls > 0 and .calls == .at_expected and .project_config == $x)')" || exit 1
    echo "$out"; jq -e .ok <<<"$out" >/dev/null ;;
  record)
    feat="${2:?feature}"; a="${3:?audit json}"; st="$CLAUDEX_ROOT/state/$feat.json"
    jq -e . <<<"$a" >/dev/null 2>&1 || { echo "codex-effort: audit is not JSON" >&2; exit 1; }
    mkdir -p "$(dirname "$st")"; [ -e "$st" ] || echo '{}' > "$st"
    jq --argjson a "$a" '.codex_effort.runs = ((.codex_effort.runs // []) + [$a | del(.sessions) + {at:(now|todate)}])
      | .codex_effort.ok = ([.codex_effort.runs[].ok] | all)' "$st" > "$st.tmp" && mv "$st.tmp" "$st" \
      || { echo "codex-effort: can't write $st" >&2; exit 1; }
    jq -c .codex_effort "$st" ;;
  *) echo "usage: codex-effort.sh set <effort> [stamp] | audit <stamp> <expected> [label] | record <feature> <audit-json>" >&2; exit 2 ;;
esac
