# Tailwind preset

`tailwind-preset.js` is a Tailwind 3 preset whose theme reads the variables in `tokens.css`: colours, `font-sans` and
`font-mono`, three type sizes, radii, `space-N` spacing, `max-w-page`, shadows and easing. Atlas is its first consumer.

## Sub-features

- Adds token colours (`bg-bg-elev`, `text-fg-muted`, `bg-glass-strong`), radii, spacing, `max-w-page`, shadows,
  `ease-spring`.
- Replaces Tailwind's `font-sans`, `font-mono`, `text-sm`, `text-lg` and `ease-out`; adds `text-md`.

## How to get to it (user POV)

`presets: [require('szejo-ui/tailwind-preset.js')]` in a Tailwind 3 config, with `tokens.css` and the font imported.

## Driving it with check.mjs and the consumer

Until a consumer builds with it, compile one utility per preset key with a Tailwind 3 that a repo already declares
(Atlas's `atlas-ui`, installed with `GIT_SSH_COMMAND=false npm ci` in a throwaway worktree):

```sh
node $S/check.mjs .            # "tailwind-preset.js: every var() it reads is defined"
printf '@tailwind utilities;\n' > in.css
echo "module.exports = { presets: [require('$PWD/tailwind-preset.js')], content: ['./content.html'] }" > tw.config.cjs
<atlas-ui>/node_modules/.bin/tailwindcss -c tw.config.cjs -i in.css -o "$OUT/tailwind-out.css"
```

`content.html` holds one element whose class list names every utility in Sub-features. Pass: each class has a rule in
`tailwind-out.css` whose value is the token's `var()`.

## Gotchas

- The colours are plain `var()`s, so opacity modifiers (`bg-fg/50`) produce nothing.
- `text-sm` from the preset sets no line height, unlike Tailwind's.
- Never install Tailwind for this; use one a repo's lock already declares.
