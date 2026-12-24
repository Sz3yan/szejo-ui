---
name: verify-szejo-ui
description: Verify a change to szejo-ui, the CSS-first package (tokens, Inter Tight font, shared pieces, Tailwind preset) that every SZEJO app imports. Proves the package ships what its exports promise, the fonts are real variable WOFF2 files, and a consumer (the sz3yan.com portfolio) installs it over HTTPS, builds, serves it under its CSP and looks the same. Use before calling a szejo-ui PR verified or deciding whether it may auto-merge.
---

# Verify szejo-ui

szejo-ui has no app of its own. A user meets it through a consumer: the portfolio (and later Atlas) pins it by
commit SHA in `package.json`, `npm ci` fetches it from GitHub over HTTPS, and the consumer's build bundles its CSS and
fonts. So verifying means checking the package, then installing the PR's head into a consumer and driving the
consumer with the consumer's own verify skill.

## What verified means

A PR is verified at its head SHA, pushed to GitHub, when every row passes. Only then may it auto-merge, and only if
nothing in the second list applies.

| Row | Command | Pass |
| --- | --- | --- |
| 1 | `node $S/check.mjs .` | exit 0: every export ships, every `var()` is defined, every `@font-face` file is a WOFF2 with the declared family and weight range |
| 2 | `$S/consumer.sh <head> <portfolio> <ref> "$OUT"` | `0 FAIL`: `npm ci` with SSH disabled, installed files equal the commit, every export resolves, the consumer's `npm run check` and `npm run build` pass |
| 3 | the consumer's `drive.sh` on `$OUT/consumer` | `0 FAIL`: pages, CSS and fonts served with the right types under the CSP |
| 4 | `diff -r` of the consumer's production build and `$OUT/consumer/dist`, else the consumer's `parity.mjs` | empty diff, or `parity: same look` |
| 5 | the consumer's `npm test` and `npm run shots` | pass; only where Playwright's Chromium is installed. Otherwise write "not run: no browser"; `.szejo/bin/szejo check` then fails unless `--local`, and it fails on any skipped or flaky test |

`<ref>` is the consumer branch that uses the change (the consumer PR stacked on it), or the consumer's `production`
when the change only edits files the consumer already imports. `consumer.sh` moves the pin to `<head>` if the branch
pins something else.

Always waits for sy, whatever the rows say:

- Any change a consumer shows: row 4 not "same look". Token values, piece declarations and fonts are the look.
- Removing or renaming an export, a token, a `sz-` class or a preset key: consumers that move their pin break.
- `fonts/` (the files and the OFL licence) and `package.json` `version`; tags are sy's.
- `tailwind-preset.js` while no consumer builds with it: no row can show what a change to it does.
- This skill's own folder: a change to the bar can't approve itself.

## Launch

```sh
S=.claude/skills/verify-szejo-ui/scripts
HEAD_SHA=$(git rev-parse HEAD)
OUT=${VERIFY_OUT:-$HOME/verify-evidence}/szejo-ui/$(date -u +%Y%m%dT%H%M%SZ)-${HEAD_SHA:0:7}
PORTFOLIO=/path/to/a/portfolio/clone
P=$PORTFOLIO/.claude/skills/verify-portfolio/scripts
mkdir -p "$OUT"
$S/doctor.sh | tee "$OUT/doctor.txt"
node $S/check.mjs . | tee "$OUT/check.txt"
$S/consumer.sh "$HEAD_SHA" "$PORTFOLIO" production "$OUT"
```

`PORTFOLIO` is a clone whose origin is Sz3yan/portfolio, and `P` is that consumer's own verify skill, with
`node_modules` beside it. To verify a stacked consumer PR, give `consumer.sh` its branch in place of `production`.

Ready means `doctor.sh` prints no `FAIL`: above all, GitHub serves the head commit's tarball, or no consumer can
install it. Push first.

## Doctor

`$S/doctor.sh` is read-only: node and npm versions, a clean tree, and that
`https://codeload.github.com/Sz3yan/szejo-ui/tar.gz/<HEAD>` answers 200, the exact fetch `npm ci` makes in a
consumer and on Cloudflare.

## Drive

Read `features/README.md`, then the feature you are proving. After `consumer.sh`, drive the consumer with its own
skill (see the portfolio's `.claude/skills/verify-portfolio/SKILL.md`):

```sh
$P/drive.sh "$OUT/consumer" "$OUT"
(cd "$PORTFOLIO" && $P/build-base.sh production "$OUT/base")
diff -r "$OUT/base/dist" "$OUT/consumer/dist" > "$OUT/diff-r.txt" && echo BYTE-IDENTICAL
node $P/parity.mjs "$OUT/base/dist" "$OUT/consumer/dist" [--rename old=new ...] 2>&1 | tee "$OUT/parity.txt"
```

`drive.sh` is row 3 and writes `$OUT/drive.txt`; `build-base.sh` builds what visitors get today.

Run `parity.mjs` only when `diff -r` is not empty, which it will be once a consumer change moves CSS between files.
While the portfolio's `production` still carries its own `:root` block, also run the tokens diff in
`features/tokens.md` (`$OUT/tokens-diff.txt`).

## Evidence

Everything goes in `$OUT`: `doctor.txt`, `check.txt`, `consumer.txt` with `consumer-npm-ci.txt`,
`consumer-check.txt` and `consumer-build.txt`, then `drive.txt`, `diff-r.txt`, `parity.txt`, `tokens-diff.txt`.
Report the head SHA, the consumer ref and SHA, each row's result, and what was not run and why. Prove what a consumer
gets: the installed package and the consumer's built and served files, not this repo's source.

## Cleanup

`git -C "$PORTFOLIO" worktree remove --force "$OUT/consumer"` and `rm -rf "$OUT/base/dist"` (`build-base.sh` removes
its own worktree; if interrupted, `git -C "$PORTFOLIO" worktree prune`). `drive.sh` stops the server it started.
Never delete `$OUT/*.txt`, and never kill a process by name.

## Helpers

All in `scripts/`, run from this repo's root:

- `doctor.sh`: the read-only check above. Exit 1 on a `FAIL`.
- `check.mjs [dir]`: package checks with no dependencies. Reads each WOFF2 as a browser must (header, table
  directory, brotli stream, `name` and `fvar` tables). Exit 0 ok, 1 a `FAIL`.
- `consumer.sh <full-sha> <consumer-repo> <ref> <out>`: installs the commit into a throwaway consumer worktree at
  `<out>/consumer` and builds it. Exit 0 ok, 1 a `FAIL`, 2 could not start.
