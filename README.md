# szejo-ui

szejo-ui is the shared look of the SZEJO apps, including sz3yan.com and atlas.sz3yan.com. It started as the
sz3yan.com portfolio's own styles, lifted out unchanged.

- `tokens.css`: colours, type sizes, spacing, radii, shadows and easing as CSS variables, with the dark theme
  (`data-theme='dark'`) and accent choices (`data-accent`).
- `fonts/inter-tight.css` and `fonts/files/`: the upright variable faces from `@fontsource-variable/inter-tight`
  5.3.0. `fonts/OFL.txt` is the font licence.
- `szejo.css`: the pieces the apps share, as `sz-` classes (below).
- `tailwind-preset.js`: a Tailwind 3 preset whose theme reads the variables in `tokens.css`.

szejo-ui is the source of the look. Change a token or a piece here first; an app gets it when it moves its pin.

## Use it in a Node app

Add szejo-ui as a git dependency pinned to a tag:

```json
"szejo-ui": "github:Sz3yan/szejo-ui#v0.2.0"
```

Import the font and the tokens once, before your own styles. Put your own resets between the tokens and the pieces:

```css
@import 'szejo-ui/fonts/inter-tight.css';
@import 'szejo-ui/tokens.css';
@import 'szejo-ui/szejo.css';
```

In a Tailwind 3 app, add the preset as well:

```js
presets: [require('szejo-ui/tailwind-preset.js')],
```

The preset adds the token colours (`bg-bg-elev`, `text-fg-muted`, `border-line`, `bg-accent`, `bg-glass`), radii
(`rounded-chip`, `rounded-panel`, `rounded-hero`, `rounded-pill`), spacing (`p-space-4`, `px-gutter`), `max-w-page`,
`shadow-soft`, `shadow-float` and `ease-spring`. It replaces Tailwind's `font-sans`, `font-mono`, `text-sm`, `text-lg`
and `ease-out` with the tokens' values and adds `text-md`. The colours are plain `var()`s, so opacity modifiers such
as `bg-fg/50` don't apply.

## Pieces in szejo.css

Each one is copied from where the portfolio uses it. Chips and panels read `--tint`, which the app sets.

| Piece | Classes |
| --- | --- |
| Glass and pills; the name pill is both | `sz-glass`, `sz-pill` |
| Filter pills: a label round a radio or checkbox; checked is ink | `sz-filter`, `sz-filter__count` |
| Lead sentence | `sz-lead` |
| Fact rows (a `<dl>`, one column under 600px) | `sz-facts`, `sz-facts__row` |
| Chips | `sz-chip`, `sz-chip--tint` |
| Tinted panel; what it holds bleeds off the bottom right | `sz-panel` |
| Dark log panel and its monospace stack | `sz-log`, `sz-log__cmd`, `sz-log__prompt`, `sz-log__out`, `sz-mono` |
| Confirm card | `sz-card`, `sz-card__title`, `sz-card__rows`, `sz-card__actions` |
| Buttons; the primary is ink | `sz-btn`, `sz-btn--ink` |
| Docked ask bar | `sz-dock`, `sz-ask`, `sz-ask__field`, `sz-ask__input`, `sz-ask__send` |

## Use it in an app without Node

Copy `tokens.css`, `szejo.css` and the `fonts/` folder from a tag into the app. Keep `fonts/files/` next to `fonts/inter-tight.css`, because the CSS loads the fonts by relative path.

## Check a change

`.szejo/bin/szejo gate` runs `make -f Makefile gate` after refusing a stray `GNUmakefile` or `makefile` at the repo
root. Plain `make gate` can read such a stray file instead of `Makefile`. The gate runs on a clean tree:
`scripts/hygiene`, the package check, the tests in `tests/` and gitleaks. A skipped test fails it. A new file in
`tests/` must be added to `SZEJO_TESTS` in the `Makefile`, and a change to `check.mjs` needs its new
`PACKAGE_CHECK_SHA256` there. It needs `make`, `node`, `npm` and Python 3.11 or newer.
`make check-kit` checks that the shared gate kit matches the pinned `szejo-build` commit.

The portfolio imports szejo-ui, so a change here is checked by building the portfolio with it. Follow
`.claude/skills/verify-szejo-ui/SKILL.md`; in short, from this folder at a pushed commit:

```sh
S=.claude/skills/verify-szejo-ui/scripts
node $S/check.mjs .
$S/consumer.sh "$(git rev-parse HEAD)" "$PORTFOLIO" <ref> "$OUT"
```

`<ref>` is the portfolio branch that uses the change. Then the portfolio's own verify skill compares that build with
production: `diff -r`, else its `parity.mjs`. A change
that should not show must come out byte-identical or "same look"; a change that does show waits for sy.
