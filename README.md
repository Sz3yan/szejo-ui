# szejo-ui

szejo-ui has the design tokens and the Inter Tight font of the sz3yan.com portfolio. The SZEJO apps, including sz3yan.com and atlas.sz3yan.com, use it for one shared look.

- `tokens.css` is a copy of the token section of `src/styles/global.css` in the portfolio.
- `fonts/inter-tight.css` and `fonts/files/` are the upright variable faces from `@fontsource-variable/inter-tight` 5.3.0.
- `fonts/OFL.txt` is the font licence.

The portfolio is the source of the tokens until it imports szejo-ui. Change a token in the portfolio first, then copy it here.

## Use it in a Node app

Add szejo-ui as a git dependency pinned to a tag:

```json
"szejo-ui": "github:Sz3yan/szejo-ui#v0.1.0"
```

Import both files once, before your own styles:

```css
@import 'szejo-ui/fonts/inter-tight.css';
@import 'szejo-ui/tokens.css';
```

## Use it in an app without Node

Copy `tokens.css` and the `fonts/` folder from a tag into the app. Keep `fonts/files/` next to `fonts/inter-tight.css`, because the CSS loads the fonts by relative path.

## Check that tokens.css matches the portfolio

Run this from the szejo-ui folder, with `$PORTFOLIO` set to a portfolio checkout:

```sh
awk '/---------- base/{exit} 1' "$PORTFOLIO/src/styles/global.css" | sed '$d' | diff - tokens.css && echo TOKENS MATCH
```
