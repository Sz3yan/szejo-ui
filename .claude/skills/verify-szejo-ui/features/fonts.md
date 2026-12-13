# Fonts

`fonts/inter-tight.css` declares the family `Inter Tight Variable` (weights 100 to 900) as one `@font-face` per script
subset, each pointing at a variable WOFF2 in `fonts/files/` with a `unicode-range`, so a browser downloads only the
subsets a page uses.

## Sub-features

- Seven subsets: latin, latin-ext, cyrillic, cyrillic-ext, greek, greek-ext, vietnamese.
- `font-display: swap`; `format('woff2-variations')`.
- `fonts/OFL.txt`, the licence, ships with the files.

## How to get to it (user POV)

`import 'szejo-ui/fonts/inter-tight.css'`, then `font-family: 'Inter Tight Variable'` (tokens.css `--font`).

## Driving it with check.mjs and the consumer

```sh
node $S/check.mjs .            # one line per file: "WOFF2, family "Inter Tight", wght 100-900, N glyphs"
$P/drive.sh "$OUT/consumer" "$OUT"
grep woff2 "$OUT/drive.txt"    # each subset the page links: 200, font/woff2, wOF2 magic, immutable cache
```

Pass: every font line `ok`, and every woff2 line in `drive.txt` `PASS`. `check.mjs` reads each file the way a browser
must before it can draw with it (WOFF2 header, table directory, brotli stream, `name` and `fvar` tables), which is as
far as "the font loads" can be proved without a browser.

## Gotchas

- The family in the file is `Inter Tight`; the CSS name `Inter Tight Variable` is the alias consumers use. `check.mjs`
  accepts either.
- The consumer's CSP has `font-src 'self'`: fonts must be bundled by the consumer's build, never linked from a CDN.
- Changing a font file waits for sy (licence and look).
