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

## Acceptance checks

`tests/extract.sh <lab-repo> [branch]` runs the extraction and checks:

1. the result holds `refs/heads/<branch>` and no other ref: no lab tags, no other branches
2. its HEAD tree is exactly lab's `claudex-harness/` tree
3. the last harness before the move is a `harness/` tree in the history
4. the first harness commit (#37) is in the history, with the same `harness/` tree

The commit count depends on lab's history, so it is printed, not checked. `tests/extract.sh` with no argument runs the same checks on a small lab-shaped fixture with a lab tag and a second branch; `tests/run-all.sh` runs that.

## Steps

1. Install git-filter-repo: `pip install git-filter-repo`, `apt-get install git-filter-repo` or `brew install git-filter-repo`.
2. After #72 has merged with a merge commit, check and extract lab's actual master:
   ```sh
   git clone https://github.com/yogex/lab.git lab && cd lab
   claudex-harness/tests/extract.sh "$PWD" master
   claudex-harness/extract.sh "$PWD" ../claudex-harness-repo master
   ```
   `extract.sh` prints the lab commit it read and the new HEAD and tree. Record both SHAs in the release notes.
3. Check the result:
   ```sh
   cd ../claudex-harness-repo
   CLAUDEX_STRICT=1 tests/run-all.sh
   git for-each-ref --format='%(refname)'     # only refs/heads/master
   ```
4. Choose the repository's visibility and add a LICENSE before any public release. `harness/vendor/superpowers/LICENSE` (MIT) must stay with the vendored skills.
5. Create the empty GitHub repository (no README, no licence) and push the one branch. Let its CI run.
   ```sh
   git remote add origin <new-repo-url>
   git push -u origin master
   ```
6. Tag a candidate and push only that tag:
   ```sh
   v="$(cat harness/VERSION)"; git tag "v$v-rc1" && git push origin "refs/tags/v$v-rc1"
   ```
   Install the candidate into a clean project and run one real feature, supervised, by [harness/FIRST-FEATURE.md](harness/FIRST-FEATURE.md): Spec Kit skills found, design → build → CI → reviewed PR, and a confirmed terminal state in `state/<feature>.json`.
7. Tag the release the same way (`v$v`, pushed by its full ref name; never `--tags`).
8. Switch lab to that exact release, in one PR:
   - clone the new repo at `v<version>` and run its `harness/install.sh orchestrator-sim-claudex`
   - check that the installed copy equals the tagged `harness/` and that lab's CI passes
   - then delete `claudex-harness/` and `.github/workflows/claudex-harness.yml`
   - keep `orchestrator-sim-claudex/harness/VERSION` as the record of the pinned version

## Tested

On 2026-12-05, `tests/extract.sh` against branch `claudex-harness-standalone` at `e73fc64`: 47 commits kept; only that branch's ref; HEAD tree identical to `claudex-harness/` (`b8d078f`, the same tree the owner got from a rehearsed merge into master); the last pre-move harness and the #37 commit are in the history. Earlier (41 commits at that time), `tests/run-all.sh` passed inside the extracted repo.

## Known limits

- Commit messages keep their `#NN` references. In the new repository those numbers point at its own issues and PRs, not lab's.
- Only the given branch is extracted. Other branches and tags are not carried over (`--no-tags` clone; `extract.sh` fails if any other ref is left).
