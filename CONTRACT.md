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

<!-- The rollback commands go here once the revert rehearsal (plan 07.3) has
     settled them. -->
