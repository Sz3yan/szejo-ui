# szejo-ui verification map

The maintained source for verifying what a consumer of szejo-ui gets. Read this index, then the feature file you are
proving.

## Baseline preconditions

- This checkout at the PR's head SHA, pushed: `$S/doctor.sh` prints no `FAIL`.
- `$S`, `$OUT`, `$PORTFOLIO` and `$P` are set as in `SKILL.md` Launch.
- A consumer clone with its own verify skill. Today that is the portfolio (`Sz3yan/portfolio`). Atlas joins when it
  imports `tailwind-preset.js`; add it here then.
- No browser is assumed. Steps that need Playwright's Chromium say so.

## Driving conventions

- The consumer installs szejo-ui the way its deploy does: `GIT_SSH_COMMAND=false npm ci` (Cloudflare has no SSH key).
- Assert on what the consumer receives: the installed files, its built `dist/`, the served bytes and headers.
- Use the consumer's own scripts for its pages (`$P/drive.sh`, `$P/parity.mjs`); don't copy them here.

## Proof and skip reporting

- Each proof names the command, its exit code, and the evidence file in `$OUT`.
- Report a step that needs a browser as "not run: no browser", never as passed by another route.
- A consumer check that fails at the consumer's base too is a base problem: say so in one line, don't count it here.

## Feature entry contract

Each feature file starts with an H1 and one paragraph on what a consumer gets, then four H2s in this order:
`Sub-features`, `How to get to it (user POV)`, `Driving it with check.mjs and the consumer`, `Gotchas`.

## Features

- [Install](./install.md): a consumer pins a commit, installs it over HTTPS and imports each export.
- [Tokens](./tokens.md): `tokens.css`, the custom properties every app's look is built from.
- [Fonts](./fonts.md): Inter Tight as a variable WOFF2 per script subset.
- [Consumer look](./consumer-look.md): proof that a consumer built with the change looks as it does today.
- [Pieces](./pieces.md): `szejo.css`, the `sz-` classes the apps share.
- [Tailwind preset](./tailwind-preset.md): `tailwind-preset.js`, the tokens as a Tailwind 3 theme.
