#!/usr/bin/env bash
# Render workflow templates into <root>/.archon/workflows, one copy per tier, with models
# and limits from the config. Run again whenever the config or a template changes.
source "$(dirname "$0")/lib.sh"
dst="$CLAUDEX_ROOT/.archon/workflows"; mkdir -p "$dst"; rm -f "$dst"/claudex-*.yaml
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
        "$t" > "$dst/claudex-$(basename "$t" .yaml)-$tier.yaml"
  done
done
grep -l '{{' "$dst"/claudex-*.yaml && { echo "unfilled placeholder" >&2; exit 1; }
ls "$dst" | sed 's/^/rendered /'
