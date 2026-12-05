#!/usr/bin/env bash
# Render the project's GitHub Actions workflows from harness/templates/{ci,guard,dast}.yml and the config.
# Usage: ci-render.sh write [--force] | check | print <ci|guard|dast>
#   write    write each workflow that is missing at the repo's top level (--force: overwrite them all)
#   check    exit 1 if a workflow is missing or differs from its rendering (prints the diff)
#   print    print one rendering to stdout
# Config (all optional), `ci`:
#   name           workflow name prefix (default: claudex-<project folder, with / as ->, or "claudex")
#   files          {ci, guard, dast}: file names under .github/workflows (default <name>.yml,
#                  <name>-guard.yml, <name>-dast.yml)
#   branches[]     PR base branches the workflows run on (default: base_branch and "<branch_prefix>**")
#   dast.branch_prefix   also scan PRs whose head branch starts with this (default: label only)
# Read at run time by the workflows, so changing them needs no re-render: own_jobs, node_version,
# env_file, artifacts, product_words, dast.url.
source "$(dirname "$0")/lib.sh"
shopt -u patsub_replacement 2>/dev/null || true
top="$(git -C "$CLAUDEX_ROOT" rev-parse --show-toplevel 2>/dev/null)" || { echo "ci-render: $CLAUDEX_ROOT is not in a git repo" >&2; exit 2; }
prefix="$(git -C "$CLAUDEX_ROOT" rev-parse --show-prefix)"; prefix="${prefix%/}"
name="$(cfg '.ci.name // empty')"; [ -n "$name" ] || name="claudex${prefix:+-$(tr '/' '-' <<<"$prefix")}"
branches="$(cfg_json '.ci.branches // ([.base_branch, (.branch_prefix // empty | . + "**")] | map(select(. != null and . != "")))
  | map("'"'"'" + . + "'"'"'") | "[" + join(", ") + "]"' | jq -r .)"
dast_if="contains(github.event.pull_request.labels.*.name, 'harden')"
dp="$(cfg '.ci.dast.branch_prefix // empty')"
[ -n "$dp" ] && dast_if="$dast_if || startsWith(github.head_ref, '$dp')"

file_of() { local f; f="$(cfg ".ci.files.$1 // empty")"
  [ -n "$f" ] || { [ "$1" = ci ] && f="$name.yml" || f="$name-$1.yml"; }; echo "$f"; }
render() { # kind -> rendered workflow on stdout
  local k="$1" t n; t="$(cat "$HARNESS_DIR/templates/$k.yml")"
  n="$name"; [ "$k" = ci ] || n="$name-$k"
  t="${t//\{\{NAME\}\}/$n}"; t="${t//\{\{FILE\}\}/$(file_of "$k")}"
  t="${t//\{\{DIR\}\}/${prefix:-.}}"; t="${t//\{\{PATHS\}\}/${prefix:+$prefix/}**}"
  t="${t//\{\{BRANCHES\}\}/$branches}"; t="${t//\{\{DAST_IF\}\}/$dast_if}"
  if grep -qE '\{\{[A-Z_]+\}\}' <<<"$t"; then echo "ci-render: unrendered placeholder in $k.yml" >&2; return 1; fi
  printf '%s\n' "$t"; }

kinds=(ci guard dast)
case "${1:-}" in
  print) render "${2:?ci|guard|dast}" ;;
  write)
    mkdir -p "$top/.github/workflows"
    for k in "${kinds[@]}"; do
      out="$top/.github/workflows/$(file_of "$k")"
      if [ -e "$out" ] && [ "${2:-}" != --force ]; then continue; fi
      render "$k" > "$out.tmp" && mv "$out.tmp" "$out" || { rm -f "$out.tmp"; exit 1; }
      echo "wrote ${out#$top/}"
    done ;;
  check)
    rc=0
    for k in "${kinds[@]}"; do
      out="$top/.github/workflows/$(file_of "$k")"
      if [ ! -e "$out" ]; then echo "ci-render: missing ${out#$top/} (run ci-render.sh write)"; rc=1; continue; fi
      if d="$(diff -u "$out" <(render "$k") )"; then echo "ci-render: ${out#$top/} matches templates/$k.yml"
      else echo "ci-render: ${out#$top/} differs from templates/$k.yml (re-render with ci-render.sh write --force):"; echo "$d"; rc=1; fi
    done; exit "$rc" ;;
  *) echo "usage: ci-render.sh write [--force] | check | print <ci|guard|dast>" >&2; exit 2 ;;
esac
