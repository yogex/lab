#!/usr/bin/env bash
# Render workflow templates into <root>/.archon/workflows, one copy per tier, with models
# and limits from the config. Run again whenever the config or a template changes.
#   CLAUDEX_RENDER_DIR  render there instead (install.sh validates an upgrade this way before promoting it)
# Renders into a scratch folder first; the existing workflows are replaced only when everything rendered.
source "$(dirname "$0")/lib.sh"
set -e
final="${CLAUDEX_RENDER_DIR:-$CLAUDEX_ROOT/.archon/workflows}"
[ -L "$final" ] && { echo "render: $final is a symlink; replace it with a folder" >&2; exit 1; }
mkdir -p "$final"; dst="$(mktemp -d "$final/.render.XXXXXX")"; trap 'rm -rf "$dst"' EXIT
# Settings the templates no longer read: fail rather than ignore them.
[ "$(cfg 'has("address_rounds")')" = true ] && { echo "render: address_rounds is not supported (ship has one fixed address round); remove it from the config" >&2; exit 1; }
# Every value the templates take must be set: a missing one would render as "null" and
# Archon rejects the workflow (or worse, runs with a default model).
missing=""
for k in .models.spec.normal .models.spec.high .models.plan.normal .models.plan.high \
         .models.review.normal .models.review.high .models.triage .models.build.model \
         .models.build.effort.normal .models.build.effort.high .models.verify.model .models.verify.effort .fix_rounds; do
  [ "$(cfg "$k")" = null ] && missing="$missing $k"
done
[ -z "$missing" ] || { echo "render: config is missing:$missing (see harness/templates/claudex.json for defaults)" >&2; exit 1; }
for tier in normal high; do
  for t in "$HARNESS_DIR"/archon/templates/*.yaml; do
    sed -e "s/{{TIER}}/$tier/g" \
        -e "s/{{SPEC_MODEL}}/$(cfg ".models.spec.$tier")/g" \
        -e "s/{{PLAN_MODEL}}/$(cfg ".models.plan.$tier")/g" \
        -e "s/{{REVIEW_MODEL}}/$(cfg ".models.review.$tier")/g" \
        -e "s/{{TRIAGE_MODEL}}/$(cfg .models.triage)/g" \
        -e "s/{{BUILD_MODEL}}/$(cfg .models.build.model)/g" \
        -e "s/{{BUILD_EFFORT}}/$(cfg ".models.build.effort.$tier")/g" \
        -e "s/{{VERIFY_MODEL}}/$(cfg .models.verify.model)/g" \
        -e "s/{{VERIFY_EFFORT}}/$(cfg .models.verify.effort)/g" \
        -e "s/{{FIX_ROUNDS}}/$(cfg .fix_rounds)/g" \
        -e "s/{{RISK_MODEL_A}}/$(cfg '.models.risk.a // .models.review.high')/g" \
        -e "s/{{RISK_MODEL_B}}/$(cfg '.models.risk.b // .models.build.model')/g" \
        -e "s/{{THREAT_MODEL}}/$(cfg '.models.threat_model.model // .models.spec.high')/g" \
        -e "s/{{THREAT_EFFORT}}/$(cfg '.models.threat_model.effort // "high"')/g" \
        "$t" > "$dst/claudex-$(basename "$t" .yaml)-$tier.yaml"
  done
done
n=$(ls "$dst"/claudex-*.yaml 2>/dev/null | wc -l); [ "$n" -gt 0 ] || { echo "render: nothing rendered into $dst" >&2; exit 1; }
if grep -l '{{' "$dst"/claudex-*.yaml; then echo "unfilled placeholder" >&2; exit 1; fi
rm -f "$final"/claudex-*.yaml; mv "$dst"/claudex-*.yaml "$final"/
for f in "$final"/claudex-*.yaml; do echo "rendered ${f##*/}"; done
