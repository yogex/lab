#!/usr/bin/env bash
# Make a standalone claudex-harness repository, with history, from the lab repository.
# Usage: extract.sh <lab-repo-path-or-url> <out-dir> [branch]   (branch default: master)
# Needs git-filter-repo (pip install git-filter-repo). Never touches the source repo: it works on a fresh clone.
#
# Path mapping, per commit:
#   claudex-harness/<x>                 -> <x>          (every commit)
#   orchestrator-sim-claudex/harness/<x> -> harness/<x>  (only commits from before the move; the harness lived there)
#   orchestrator-sim-claudex/harness/<x> -> dropped      (commits that have claudex-harness/harness/VERSION: there it is
#                                                        the lab's installed copy, not the source)
#   everything else                     -> dropped
# Commits left empty are pruned. Only <branch> is cloned (no other branches, no tags), and the result is
# checked to hold that one branch and no other ref. See EXTRACT.md for what to do after.
set -euo pipefail
src="${1:?usage: extract.sh <lab-repo> <out-dir> [branch]}"; out="${2:?out dir}"; br="${3:-master}"
die() { echo "extract.sh: $*" >&2; exit 2; }
command -v git-filter-repo >/dev/null || die "needs git-filter-repo (pip install git-filter-repo)"
[ ! -e "$out" ] || die "$out exists; give a new folder"

git clone -q --no-local --single-branch --no-tags --branch "$br" "$src" "$out"
cd "$out"
src_sha="$(git rev-parse HEAD)"
git cat-file -e HEAD:claudex-harness/harness/VERSION 2>/dev/null || die "$br has no claudex-harness/harness/VERSION"

# Commits that hold the moved harness. Their orchestrator-sim-claudex/harness/ is an install, not the source.
post="$(git rev-parse --git-dir)/claudex-post-move.txt"
git rev-list HEAD | while read -r c; do if git cat-file -e "$c:claudex-harness/harness/VERSION" 2>/dev/null; then echo "$c"; fi; done > "$post"
[ -s "$post" ] || die "found no commit with claudex-harness/harness/VERSION"

CLAUDEX_POST="$post" git filter-repo --force --quiet --replace-refs delete-no-add \
  --path claudex-harness/ --path orchestrator-sim-claudex/harness/ \
  --commit-callback '
    g = globals()
    if "claudex_post" not in g:
        import os
        g["claudex_post"] = set(l.strip().encode() for l in open(os.environ["CLAUDEX_POST"]))
    post = commit.original_id in g["claudex_post"]
    old, new = b"orchestrator-sim-claudex/harness/", b"claudex-harness/"
    kept = []
    for fc in commit.file_changes:
        if fc.filename.startswith(new):
            fc.filename = fc.filename[len(new):]
        elif fc.filename.startswith(old):
            if post:
                continue
            fc.filename = b"harness/" + fc.filename[len(old):]
        kept.append(fc)
    commit.file_changes = kept
  '
git remote remove origin 2>/dev/null || true
refs="$(git for-each-ref --format='%(refname)')"
[ "$refs" = "refs/heads/$br" ] || die "expected only refs/heads/$br, found: $(tr '\n' ' ' <<<"$refs")"
echo "extracted $(git rev-list --count HEAD) commits into $out (harness $(cat harness/VERSION))"
echo "source $br: $src_sha"
echo "result $br: $(git rev-parse HEAD)  tree $(git rev-parse 'HEAD^{tree}')"
