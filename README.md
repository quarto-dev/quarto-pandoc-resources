# quarto-pandoc-resources

This repository holds the Pandoc side of Quarto: the Lua filters, the Pandoc
data directory, the Typst, LaTeX, and Beamer templates and partials, and the Lua
unit tests. Two programs, called *hosts*, share these files:

- [Quarto 1](https://github.com/quarto-dev/quarto-cli), where the filters run
  the whole pipeline.
- [Quarto 2](https://github.com/quarto-dev/q2), where the filters are the back
  end that writes the output.

[CONTRACT.md](CONTRACT.md) defines what a host must provide to run the filters,
and what a host can rely on in return.

## Layout

The files live in six directories, called *trees*. Each tree mirrors a path in
quarto-cli:

| Tree | Path in quarto-cli |
|---|---|
| `filters/` | `src/resources/filters/` |
| `pandoc/datadir/` | `src/resources/pandoc/datadir/` |
| `formats/typst/pandoc/quarto/` | `src/resources/formats/typst/pandoc/quarto/` |
| `formats/pdf/pandoc/` | `src/resources/formats/pdf/pandoc/` |
| `formats/beamer/pandoc/` | `src/resources/formats/beamer/pandoc/` |
| `tests/unit-lua/` | `tests/unit-lua/` |

The LaTeX and Beamer trees also hold `latex.template`, `latex.common`, and
`beamer.template`. No host renders with these files. They are unmodified pandoc
copies that you compare against when you move to a new pandoc version.

## How hosts take the files

Change these files here, not in a host's copy. A host then pulls the change as a
git subtree:

- **Quarto 2** takes the whole repository as one subtree, at
  `resources/pandoc-resources/`.
- **Quarto 1** takes one subtree per tree, from the branches and tags that
  `scripts/split-trees` builds. These subtrees don't carry `LICENSE` or
  `NOTICE`. For the files that have their own terms, see [NOTICE](NOTICE).

A new Typst partial also needs a change in quarto-cli. Before you add one, see
[Typst partials](CONTRACT.md#typst-partials).

To publish a release for hosts to pull, see [RELEASING.md](RELEASING.md).

## Changes from quarto-cli

quarto-cli doesn't take its copy from here yet, so its six trees can still
change. To bring those changes here, run `scripts/import-from-q1`. The script
applies them as patches and advances the quarto-cli commit in
[PINS.toml](PINS.toml). It never copies directories, because copying would
delete the files that only this repository has. For the full procedure, see
[One import cycle](RELEASING.md#one-import-cycle-from-quarto-cli).

## Update to a new pandoc version

[PINS.toml](PINS.toml) lists the pandoc versions that the hosts target. To add
or change a version:

1. Run `scripts/regenerate-templates <version>` to refresh the pandoc copies in
   the LaTeX and Beamer trees.
2. Compare the modified `common.latex` with the new `latex.common`, and merge
   changes by hand.
3. Compare the Typst partials with the new pandoc templates.
4. Update `pandoc.targets` in `PINS.toml` and the attribution in `NOTICE`.

If a copy must differ at one pandoc version, list it in
`scripts/ci/pandoc-skew.txt`.

## Test your changes

- To run the Lua unit tests, run `scripts/run-luaunit`.
- To run the script tests, run `python3 -m unittest discover -s scripts/tests`.
  These tests need `pandoc`, `luac`, and the pinned `git-filter-repo` on your
  `PATH`.
- To check the promises in CONTRACT.md, run `scripts/check-host-contract`.

## Other scripts

- `scripts/publish-splits` pushes the split branches and tags.
- `scripts/verify-q1-subtrees` checks a quarto-cli checkout after a pull.
- `scripts/check-history` checks the history up to the `q1/base` tag. With
  `--imports`, it also checks the commits after the tag. It needs a quarto-cli
  clone, either at `.cache/q1` or at the path that you pass with `--q1`:

  ```bash
  git clone --bare --filter=blob:none https://github.com/quarto-dev/quarto-cli .cache/q1
  ```

## History

To trace a line past its arrival in one of the six trees, look in quarto-cli.
`git blame` and `git log --follow` stop at that point here. Every rewritten
commit ends with a `Quarto-CLI-Commit:` trailer that names the original commit,
and `scripts/ci/commit-map` maps original commit IDs to rewritten ones.

The history up to the `q1/base` tag is quarto-cli's history, limited to the six
trees. The rewrite changed commit messages so that they don't link into an issue
tracker or mention a person:

| Original | Rewritten |
|---|---|
| `#N` | `quarto-cli#N` |
| `owner/repo#N` | `repo#N` |
| Issue or pull request URL | The same URL without `https://` |
| `@handle` | `handle` |

quarto-cli's tags aren't carried over.

### How the history was built

The history was built once, with `git-filter-repo==2.47.0`
(`git filter-repo --version` prints `a40bce548d2c`), from a full clone of
quarto-cli. Every commit ID depends on the following command. **Don't change it,
and don't rerun it with another build.**

```bash
git clone --bare --no-tags https://github.com/quarto-dev/quarto-cli q1full.git
git clone --bare --no-local --no-tags -q q1full.git work.git
cd work.git
git branch -f base 4550edb47a9e666dfdb4cfa4e19ce96706a04899
for r in $(git for-each-ref --format='%(refname)' | grep -v '^refs/heads/base$'); do git update-ref -d "$r"; done
git symbolic-ref HEAD refs/heads/base
git filter-repo --refs base \
  --path src/resources/filters --path src/resources/pandoc/datadir \
  --path src/resources/formats/typst/pandoc/quarto --path src/resources/formats/pdf/pandoc \
  --path src/resources/formats/beamer/pandoc --path tests/unit-lua \
  --path-rename src/resources/: \
  --replace-message replace-message.txt \
  --commit-callback 'msg = commit.message
if not msg.endswith(b"\n"): msg += b"\n"
commit.message = msg + b"\nQuarto-CLI-Commit: quarto-dev/quarto-cli@" + commit.original_id + b"\n"'
git reflog expire --expire=now --all; git gc --prune=now
```

Here, `replace-message.txt` is `scripts/replace-message.txt`.

## License

MIT. See [LICENSE](LICENSE) and [NOTICE](NOTICE).
