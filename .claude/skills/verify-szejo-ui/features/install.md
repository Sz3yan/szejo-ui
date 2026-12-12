# Install

A consumer adds `"szejo-ui": "github:Sz3yan/szejo-ui#<full-sha>"` to `package.json`; `npm ci` fetches that commit's
tarball from GitHub over HTTPS and the consumer imports `szejo-ui/<export>` from its CSS or JS.

## Sub-features

- `package.json` `exports`: one entry per file a consumer may import. Anything not listed can't be imported.
- `package.json` `files`: what `npm pack` (and so a git install) ships.
- The lock entry: `resolved` is `git+ssh://git@github.com/Sz3yan/szejo-ui.git#<sha>`, yet npm fetches
  `codeload.github.com` over HTTPS, so no SSH key is needed.

## How to get to it (user POV)

In a consumer: `npm pkg set dependencies.szejo-ui=github:Sz3yan/szejo-ui#<sha>`, `GIT_SSH_COMMAND=false npm install`,
then `@import 'szejo-ui/tokens.css'` in CSS or `import 'szejo-ui/tokens.css'` in an Astro frontmatter.

## Driving it with check.mjs and the consumer

```sh
node $S/check.mjs . | tee "$OUT/check.txt"          # "export ./x -> x exists and ships" per export
$S/consumer.sh "$HEAD_SHA" "$PORTFOLIO" <ref> "$OUT"  # consumer.txt
```

Pass: `check.mjs` exit 0; `consumer.txt` ends `consumer: 0 FAIL` with `npm ci with SSH disabled`, `N installed files
equal git show <sha>:<file>` and one `resolve szejo-ui/<export>` line per export.

## Gotchas

- The commit must be on GitHub: `doctor.sh` checks codeload answers 200 for HEAD.
- `consumer.sh` re-pins with `npm install` when the consumer branch pins another SHA; the lock it writes stays in the
  throwaway worktree. A real consumer PR commits that lock.
- npm keeps a cache: `npm ci` may not hit the network for a SHA it fetched before. The installed-files check still
  proves the content.
