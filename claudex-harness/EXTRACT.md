# Moving claudex-harness to its own repository

`extract.sh` builds the new repository from a fresh clone of lab, so lab itself is never rewritten. The history goes back to the first harness commit (#37).

## What it keeps

| Lab path | In the new repo |
|---|---|
| `claudex-harness/<x>` | `<x>` |
| `orchestrator-sim-claudex/harness/<x>`, before the move commit | `harness/<x>` |
| `orchestrator-sim-claudex/harness/<x>`, from the move commit on | dropped: it is lab's installed copy |
| anything else | dropped |

"From the move commit on" means any commit whose tree has `claudex-harness/harness/VERSION`. Commits left empty are pruned, so lab-only commits disappear.

## Steps

1. Install git-filter-repo: `pip install git-filter-repo`.
2. Run the extraction against lab's master (after this branch has merged):
   ```sh
   claudex-harness/extract.sh https://github.com/yogex/lab.git ../claudex-harness-repo master
   ```
3. Check it:
   ```sh
   cd ../claudex-harness-repo
   CLAUDEX_STRICT=1 tests/run-all.sh
   git log --follow --oneline -- harness/scripts/brief.sh | tail -1   # should be the #37 commit
   ```
4. Add a LICENSE. `harness/vendor/superpowers/LICENSE` (MIT) must stay with the vendored skills.
5. Create the empty GitHub repository (no README, no licence), then push and tag:
   ```sh
   git remote add origin <new-repo-url>
   git push -u origin master
   git tag v$(cat harness/VERSION) && git push origin --tags
   ```
6. Switch lab to the released harness, in one PR:
   - install from the tag: clone the new repo at `v<version>` and run its `harness/install.sh orchestrator-sim-claudex`
   - delete `claudex-harness/` and `.github/workflows/claudex-harness.yml`
   - keep `orchestrator-sim-claudex/harness/VERSION` as the record of the pinned version

## Tested

On 2026-12-05, against branch `claudex-harness-standalone`: 41 commits kept; the new HEAD tree is identical to `claudex-harness/` in lab; the tree at the #71 merge is identical to lab's `orchestrator-sim-claudex/harness/` at that commit; `tests/run-all.sh` passes inside the extracted repo.

## Known limits

- Commit messages keep their `#NN` references. In the new repository those numbers point at its own issues and PRs, not lab's.
- Only the given branch is extracted. Other branches and tags are not carried over.
