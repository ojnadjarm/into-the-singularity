// Bundle src/main.ts and copy the page to dist/ (or $OUT).
import { build } from 'esbuild';
import { cpSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { DEMOS } from '../src/lost/demos.ts';

const OUT = process.env.OUT || 'dist';

mkdirSync(OUT, { recursive: true });
await build({ entryPoints: ['src/main.ts'], bundle: true, minify: true, format: 'esm', outfile: `${OUT}/app.js` });
await build({ entryPoints: ['src/worklet.ts'], bundle: true, minify: true, format: 'esm', outfile: `${OUT}/worklet.js` });
for (const f of ['index.html', 'style.css']) cpSync(f, `${OUT}/${f}`);

// the pilot (T1785): dist/play/
mkdirSync(`${OUT}/play`, { recursive: true });
await build({ entryPoints: ['src/lost/main.ts'], bundle: true, minify: true, format: 'esm', outfile: `${OUT}/play/app.js` });
cpSync(`${OUT}/worklet.js`, `${OUT}/play/worklet.js`);
for (const f of ['index.html', 'style.css', 'fonts']) cpSync(`lost/${f}`, `${OUT}/play/${f}`, { recursive: true });

// the slant room (T1807): dist/slant/, the same page marked for it
mkdirSync(`${OUT}/slant`, { recursive: true });
cpSync(`${OUT}/play`, `${OUT}/slant`, { recursive: true });
writeFileSync(`${OUT}/slant/index.html`, readFileSync('lost/index.html', 'utf8').replace('<html lang="en">', '<html lang="en" data-world="slant">'));

// the living painting (T1808): dist/paint/, the same page marked for it
mkdirSync(`${OUT}/paint`, { recursive: true });
cpSync(`${OUT}/play`, `${OUT}/paint`, { recursive: true });
writeFileSync(`${OUT}/paint/index.html`, readFileSync('lost/index.html', 'utf8').replace('<html lang="en">', '<html lang="en" data-world="paint">'));

// the trailer (T2010): dist/trailer/, the timeline's own page
mkdirSync(`${OUT}/trailer`, { recursive: true });
await build({ entryPoints: ['src/lost/trailer/main.ts'], bundle: true, minify: true, format: 'esm', outfile: `${OUT}/trailer/app.js` });
cpSync(`${OUT}/worklet.js`, `${OUT}/trailer/worklet.js`);
for (const f of ['index.html', 'style.css']) cpSync(`trailer/${f}`, `${OUT}/trailer/${f}`);
cpSync('lost/fonts', `${OUT}/trailer/fonts`, { recursive: true });

// the mechanic demos' menu (T1826): <OUT>/play/demos.html, from the registry, in the pilot's palette and type
const esc = (t) => t.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/"/g, '&quot;');
const items = DEMOS.filter((d) => !d.hidden).map((d) => `  <li id="${d.id}">
    <h2>${esc(d.name)}</h2>
    <p>${esc(d.does)}</p>
    <p class="d1">${d.d1} D1</p>
    <p><a href="./?m=${d.id}">Play</a>${d.built ? '' : ' <span class="soon">· not built yet</span>'}</p>${d.built ? `
    <video src="videos/${d.id}.mp4" controls muted playsinline preload="metadata"></video>` : ''}
  </li>`).join('\n');
writeFileSync(`${OUT}/play/demos.html`, `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Seven ways to play with the slice</title>
<link rel="icon" href="data:,">
<link rel="stylesheet" href="style.css">
<style>
html, body { height: auto; overflow-x: hidden; overflow-y: auto; -webkit-user-select: auto; user-select: auto; }
main { max-width: 48em; margin: 0 auto; padding: var(--m); }
h1 { font: normal clamp(1.2rem, 0.9rem + 1.4vw, 2.2rem) var(--head); letter-spacing: 0.14em; color: var(--title); margin-bottom: 1em; }
ol { list-style: none; display: grid; gap: 1.2em; }
li { padding: 0.8em 1em; background: var(--panel); overflow-wrap: anywhere; }
h2 { font: normal 1.1em var(--head); letter-spacing: 0.12em; color: var(--title); }
li p + p { margin-top: 0.3em; }
.d1, .soon { color: var(--dim); }
a { color: var(--accent); }
video { display: block; width: 100%; height: auto; margin-top: 0.6em; }
</style>
</head>
<body>
<main>
<h1>Seven ways to play with the slice</h1>
<ol>
${items}
</ol>
</main>
</body>
</html>
`);
