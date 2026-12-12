# Tokens

`tokens.css` is one `:root` block of custom properties (colours, type scale, spacing, radii, shadows, easing, glass)
with light values, dark values and accent choices. A consumer imports it before its own CSS and reads the values
with `var(--name)`.

## Sub-features

- Light values on `:root`, dark values on `:root[data-theme='dark']`, accents on
  `:root[data-accent=moss|coral|violet|graphite]` (the consumer's theme script sets both attributes).
- Every `var()` in the package without a fallback reads a token defined here, or one the app sets (`--tint`, listed in
  `check.mjs` `APP_VARS`).

## How to get to it (user POV)

`import 'szejo-ui/tokens.css'` in the consumer's base layout, then `color: var(--fg)` anywhere.

## Driving it with check.mjs and the consumer

```sh
node $S/check.mjs .                                   # "<file>: every var() it reads is defined"
# While the portfolio's production branch still carries its own :root block, the two must match:
git -C "$PORTFOLIO" fetch -q origin production
git -C "$PORTFOLIO" show FETCH_HEAD:src/styles/global.css | awk '/---------- base/{exit} 1' | sed '$d' \
  | diff - tokens.css > "$OUT/tokens-diff.txt" && echo TOKENS MATCH
```

Once the portfolio's production imports `szejo-ui/tokens.css` (its `global.css` has no `:root` block), the awk diff
no longer applies: [Consumer look](./consumer-look.md) is the proof that tokens match what the portfolio ships.

## Gotchas

- A token value change is a look change: it waits for sy even when every row passes.
- Lightning CSS in the consumer rewrites colours and orders declarations, so compare built CSS with `parity.mjs`,
  never by eye or grep.
