# Pieces

`szejo.css` gives every app the same pills, lead sentence, fact rows, chips, panels, log panel, confirm card, buttons
and docked ask bar, as `sz-` classes copied from where the portfolio used them. A consumer imports it after its own
resets and puts the classes on its markup.

## Sub-features

- Glass and pills (`sz-glass`, `sz-pill`), filter pills (`sz-filter`, checked is ink), lead (`sz-lead`), fact rows
  (`sz-facts`, `sz-facts__row`), chips (`sz-chip`, `sz-chip--tint`), tinted panel (`sz-panel`), dark log panel
  (`sz-log*`, `sz-mono`), confirm card (`sz-card*`), buttons (`sz-btn`, `sz-btn--ink`), docked ask bar (`sz-dock`,
  `sz-ask*`). The README's table is the list.
- Chips and panels read `--tint`, which the app sets.

## How to get to it (user POV)

In the portfolio: the nav pills, the ask box and its answers on `/`, and the changelog's chips, pictures and cards on
`/changelog/`.

## Driving it with check.mjs and the consumer

```sh
node $S/check.mjs .            # "szejo.css: every var() it reads is defined" (only --tint may come from the app)
$S/consumer.sh "$HEAD_SHA" "$PORTFOLIO" <consumer branch that uses the classes> "$OUT"
$P/drive.sh "$OUT/consumer" "$OUT"
(cd "$PORTFOLIO" && $P/build-base.sh production "$OUT/base")
node $P/parity.mjs "$OUT/base/dist" "$OUT/consumer/dist" --rename <old>=<new> ... | tee "$OUT/parity.txt"
```

Pass: `parity: same look`. Its class lines list every class the consumer swapped for an `sz-` one; each must be one
the consumer PR meant. Pass `--rename` for a class a page script builds (the portfolio's `facts__row=sz-facts__row`).

## Gotchas

- `szejo.css` must come after the consumer's resets: `:focus-visible { border-radius: 6px }` in the portfolio's
  `global.css` ties with `.sz-pill`, and the later one wins.
- A piece moved out of a scoped component drops from two classes of specificity to one, so a consumer rule of one
  class can now beat it. `parity.mjs` finds these (it found `[data-view-out] { transition }` against `.sz-ask__send`
  until `parity.json` said which elements carry that attribute).
- A piece only some breakpoints use (the changelog's wide filter pills and lead) can't move without a visible change
  at the others; the consumer keeps its own until a PR that means to change the look.
