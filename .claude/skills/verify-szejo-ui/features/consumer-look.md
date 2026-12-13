# Consumer look

A szejo-ui change that should not show must leave every consumer page looking as it does in production today. This
is the proof that the package's tokens and pieces match what the portfolio ships.

## Sub-features

- Byte-identical build: the consumer's `dist/` with the change equals its production build.
- Same look: when bytes differ (CSS moved between files, classes renamed), the consumer's `parity.mjs` proves every
  element gets the same winning declarations under every media query and state.

## How to get to it (user POV)

A visitor opens sz3yan.com after the consumer moves its pin; nothing changed for them.

## Driving it with check.mjs and the consumer

```sh
$S/consumer.sh "$HEAD_SHA" "$PORTFOLIO" <ref> "$OUT"
(cd "$PORTFOLIO" && $P/build-base.sh production "$OUT/base")
diff -r "$OUT/base/dist" "$OUT/consumer/dist" > "$OUT/diff-r.txt" && echo BYTE-IDENTICAL
node $P/parity.mjs "$OUT/base/dist" "$OUT/consumer/dist" [--rename old=new ...] | tee "$OUT/parity.txt"
```

Pass: `BYTE-IDENTICAL`, or `parity: same look` (exit 0). Exit 1 lists each element and property that differs.

## Gotchas

- The portfolio builds deterministically, so any byte difference is a real change in its inputs.
- A consumer PR that renames classes passes its renames to `parity.mjs`; without them the scripts' class strings
  differ and parity reports it.
- Screenshots (`npm run shots` in the consumer) need Chromium; not run where there is no browser.
