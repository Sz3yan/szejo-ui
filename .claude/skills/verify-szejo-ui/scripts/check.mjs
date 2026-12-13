#!/usr/bin/env node
// Package checks for szejo-ui, with no dependencies. Usage: node check.mjs [szejo-ui-dir]
// - every export in package.json is a file `npm pack` ships;
// - every var(--x) without a fallback, in the CSS and the Tailwind preset, is defined in tokens.css or is one the app
//   sets (APP_VARS);
// - every @font-face url is a shipped file, and that file is a WOFF2 whose name table carries the declared family and
//   whose wght axis covers the declared font-weight range.
// Exit 0 all ok, 1 a FAIL.
import { readFileSync, existsSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { join, dirname, resolve } from 'node:path';
import { brotliDecompressSync } from 'node:zlib';

const APP_VARS = new Set(['--tint']);
const dir = resolve(process.argv[2] ?? '.');
let fails = 0;
const row = (ok, what) => {
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${what}`);
  if (!ok) fails++;
};
const pkg = JSON.parse(readFileSync(join(dir, 'package.json'), 'utf8'));
const packed = JSON.parse(execFileSync('npm', ['pack', '--dry-run', '--json', '--ignore-scripts'], { cwd: dir, encoding: 'utf8' }))[0];
const shipped = new Set(packed.files.map((f) => f.path));
console.log(`${pkg.name}@${pkg.version}: npm pack ships ${[...shipped].sort().join(', ')}`);
for (const [key, target] of Object.entries(pkg.exports ?? {})) {
  const file = String(target).replace(/^\.\//, '');
  row(existsSync(join(dir, file)) && shipped.has(file), `export ${key} -> ${file} exists and ships`);
}

const tokens = existsSync(join(dir, 'tokens.css')) ? readFileSync(join(dir, 'tokens.css'), 'utf8') : '';
const defined = new Set([...tokens.matchAll(/(--[\w-]+)\s*:/g)].map((m) => m[1]));
for (const file of [...shipped].filter((f) => /\.(css|js)$/.test(f))) {
  const text = readFileSync(join(dir, file), 'utf8').replace(/\/\*[\s\S]*?\*\//g, '');
  const own = new Set([...text.matchAll(/(--[\w-]+)\s*:/g)].map((m) => m[1]));
  const bare = [...text.matchAll(/var\(\s*(--[\w-]+)\s*\)/g)].map((m) => m[1]);
  const missing = [...new Set(bare.filter((v) => !defined.has(v) && !own.has(v) && !APP_VARS.has(v)))];
  if (bare.length) row(missing.length === 0, `${file}: every var() it reads is defined${missing.length ? ` (missing ${missing.join(' ')})` : ''}`);
  for (const face of text.matchAll(/@font-face\s*{([^}]*)}/g)) {
    const body = face[1];
    const url = body.match(/url\(\s*['"]?([^'")]+)/)?.[1];
    const family = body.match(/font-family:\s*['"]?([^'";]+)/)?.[1];
    const [lo, hi = lo] = (body.match(/font-weight:\s*([\d\s]+);/)?.[1] ?? '400').trim().split(/\s+/).map(Number);
    const path = join(dirname(file), url ?? '');
    if (!url || !shipped.has(path)) {
      row(false, `${file}: @font-face url ${url} is not a shipped file`);
      continue;
    }
    let font;
    try {
      font = woff2(readFileSync(join(dir, path)));
    } catch (e) {
      row(false, `${path}: not a readable WOFF2 (${e.code ?? e.message})`);
      continue;
    }
    const famOk = font.family === family || family === `${font.family} Variable`;
    const axis = font.axes.wght;
    row(famOk && axis && axis[0] <= lo && axis[1] >= hi, `${path}: WOFF2, family "${font.family}", wght ${axis?.join('-') ?? 'none'}, ${font.glyphs} glyphs; declared "${family}" ${lo}-${hi}`);
  }
}
process.exit(fails ? 1 : 0);

// Reads a WOFF2 the way a browser must before it can draw with it: header, table directory, the brotli stream,
// then the name table (family) and the fvar table (axes).
function woff2(buf) {
  if (buf.toString('latin1', 0, 4) !== 'wOF2') throw new Error('not WOFF2');
  const numTables = buf.readUInt16BE(12);
  const compressedLength = buf.readUInt32BE(20);
  const TAGS = 'cmap head hhea hmtx maxp name OS/2 post cvt  fpgm glyf loca prep CFF VORG EBDT EBLC gasp hdmx kern LTSH PCLT VDMX vhea vmtx BASE GDEF GPOS GSUB EBSC JSTF MATH CBDT CBLC COLR CPAL SVG  sbix acnt avar bdat bloc bsln cvar fdsc feat fmtx fvar gvar hsty just lcar mort morx opbd prop trak Zapf Silf Glat Gloc Feat Sill'.match(/.{4}\s?/g).map((t) => t.slice(0, 4));
  let p = 48;
  const base128 = () => {
    let v = 0;
    for (let i = 0; i < 5; i++) {
      const b = buf[p++];
      v = v * 128 + (b & 0x7f);
      if (!(b & 0x80)) return v;
    }
    throw new Error('bad UIntBase128');
  };
  const tables = [];
  for (let i = 0; i < numTables; i++) {
    const flags = buf[p++];
    const tag = (flags & 0x3f) === 0x3f ? buf.toString('latin1', p, (p += 4)) : TAGS[flags & 0x3f];
    const version = flags >> 6;
    const origLength = base128();
    const transformed = tag === 'glyf' || tag === 'loca' ? version !== 3 : version !== 0;
    tables.push({ tag, length: transformed ? base128() : origLength });
  }
  const data = brotliDecompressSync(buf.subarray(p, p + compressedLength));
  let off = 0;
  const at = {};
  for (const t of tables) {
    at[t.tag] = data.subarray(off, off + t.length);
    off += t.length;
  }
  const name = at.name;
  const strOff = name.readUInt16BE(4);
  const names = {};
  for (let i = 0; i < name.readUInt16BE(2); i++) {
    const r = 6 + i * 12;
    if (name.readUInt16BE(r) !== 3) continue;
    const s = name.subarray(strOff + name.readUInt16BE(r + 10), strOff + name.readUInt16BE(r + 10) + name.readUInt16BE(r + 8));
    names[name.readUInt16BE(r + 6)] ??= Buffer.from(s).swap16().toString('utf16le');
  }
  const axes = {};
  if (at.fvar) {
    const f = at.fvar;
    const first = f.readUInt16BE(4);
    for (let i = 0; i < f.readUInt16BE(8); i++) {
      const a = first + i * f.readUInt16BE(10);
      axes[f.toString('latin1', a, a + 4)] = [f.readInt32BE(a + 4) / 65536, f.readInt32BE(a + 12) / 65536];
    }
  }
  return { family: names[16] ?? names[1], axes, glyphs: at.maxp.readUInt16BE(4) };
}
