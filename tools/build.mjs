// Bundle src/main.ts and copy the page to dist/.
import { build } from 'esbuild';
import { cpSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';

mkdirSync('dist', { recursive: true });
await build({ entryPoints: ['src/main.ts'], bundle: true, minify: true, format: 'esm', outfile: 'dist/app.js' });
await build({ entryPoints: ['src/worklet.ts'], bundle: true, minify: true, format: 'esm', outfile: 'dist/worklet.js' });
for (const f of ['index.html', 'style.css']) cpSync(f, `dist/${f}`);

// the pilot (T1785): dist/play/
mkdirSync('dist/play', { recursive: true });
await build({ entryPoints: ['src/lost/main.ts'], bundle: true, minify: true, format: 'esm', outfile: 'dist/play/app.js' });
cpSync('dist/worklet.js', 'dist/play/worklet.js');
for (const f of ['index.html', 'style.css', 'fonts']) cpSync(`lost/${f}`, `dist/play/${f}`, { recursive: true });

// the slant room (T1807): dist/slant/, the same page marked for it
mkdirSync('dist/slant', { recursive: true });
cpSync('dist/play', 'dist/slant', { recursive: true });
writeFileSync('dist/slant/index.html', readFileSync('lost/index.html', 'utf8').replace('<html lang="en">', '<html lang="en" data-world="slant">'));

// the living painting (T1808): dist/paint/, the same page marked for it
mkdirSync('dist/paint', { recursive: true });
cpSync('dist/play', 'dist/paint', { recursive: true });
writeFileSync('dist/paint/index.html', readFileSync('lost/index.html', 'utf8').replace('<html lang="en">', '<html lang="en" data-world="paint">'));
