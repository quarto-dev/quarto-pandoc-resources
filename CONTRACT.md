# Contract

This document is a stub. It will describe what a host must provide to run these
filters, and what the filters promise in return.

Releases are described in [RELEASING.md](RELEASING.md).

## Pulling a release into quarto-cli

quarto-cli takes the six trees as six subtrees, one per prefix. Follow these
rules, or the trees drift apart:

- Merge the pull request with a merge commit. Never rebase a branch that holds
  subtree pulls.
- Pull all six prefixes from the split tags of one release,
  `split/<release>/<tree>`.
- After the pull, run this repository's `scripts/verify-q1-subtrees <release>`
  in the quarto-cli checkout. It reads the release's `manifest.json` and checks
  each prefix's tree and recorded split.

### Rolling back

To back out a bad release, **roll forward**: publish a new release with the old
content, and pull it like any other. quarto-cli never moves back to an older
tag.

1. In this repository, revert the commits that caused the problem, and release
   the result as a new PATCH version, as [RELEASING.md](RELEASING.md)
   describes. This lists the candidates between the last good release and the
   bad one:

   ```bash
   git log --oneline vGOOD..vBAD -- filters pandoc/datadir formats tests/unit-lua
   git revert <commit>...
   ```

2. In quarto-cli, point all six rows at the new release's split tags,
   `refs/tags/split/<release>/<tree>`, commit that change, and pull each row:

   ```bash
   quarto dev-call pull-git-subtree <row>
   ```

3. Run `scripts/verify-q1-subtrees <release>` in the quarto-cli checkout, and
   merge the pull request with a merge commit.

Do not undo a release pull in either of these ways:

- **Do not revert the pull request that pulled a release.** The trees go back,
  but git still counts the reverted changes as merged. The next pull succeeds
  with no conflict and leaves them out, so the trees match no release. If such a
  revert has already been merged, revert the revert, then roll forward.
- **Do not pull an older release.** `pull-git-subtree` prints
  `No new commits to merge` and changes nothing. A plain `git subtree pull` of
  older tags does move the trees back, but `verify-q1-subtrees` rejects the
  result.

### Undoing the adoption

To take the six subtrees out of quarto-cli altogether, revert the merge commit
of the pull request that added them:

```bash
git revert -m 1 <merge-commit>
```

This restores quarto-cli's own copies of the trees and removes the six rows. To
adopt them again, revert that revert; do not add the subtrees a second time.
