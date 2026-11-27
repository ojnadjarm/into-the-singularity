// The trailer (T2010), headless, from <DIST> (default dist/trailer): `still <dir> <seconds,...> [query]` (png each), `film <dir> [from] [to]` (frames f%05d.jpg, resumable),
// `tape <dir>` (tape.json and tape.wav through the Synth, no browser), `mux <dir> <out.mp4>` (frames + tape at -16 LUFS). Nothing plays on the machine.
import { chromium } from 'playwright-core';
import { createServer } from 'node:http';
import { readFileSync, mkdirSync, writeFileSync, existsSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { extname, join } from 'node:path';
import { FRAMES, FPS, DURATION } from '../src/lost/trailer/timeline.ts';
import { score } from '../src/lost/trailer/score.ts';

const [mode = 'still', out = 'out/trailer', a3, a4] = process.argv.slice(2);
mkdirSync(out, { recursive: true });

if (mode === 'tape') {
  const tape = [];
  for (let n = 1; n <= FRAMES; n++) tape.push({ ...score(n / FPS, 1 / FPS), dt: 1 / FPS });
  writeFileSync(join(out, 'tape.json'), JSON.stringify(tape));
  console.log(execFileSync('node', ['tools/tape.mjs', join(out, 'tape.json'), join(out, 'tape.wav')]).toString().trim());
  process.exit(0);
}
if (mode === 'mux') {
  // two passes of loudnorm: measure, then set to -16 LUFS, peaks under -1.5 dBTP
  const wav = join(out, 'tape.wav'), ln = 'loudnorm=I=-16:TP=-1.5:LRA=11';
  const m = JSON.parse(execFileSync('sh', ['-c', `ffmpeg -hide_banner -i ${wav} -af ${ln}:print_format=json -f null - 2>&1 | sed -n '/^{/,/^}/p'`], { encoding: 'utf8' }));
  const af = `${ln}:measured_I=${m.input_i}:measured_TP=${m.input_tp}:measured_LRA=${m.input_lra}:measured_thresh=${m.input_thresh}:offset=${m.target_offset}:linear=true`;
  execFileSync('nice', ['-n', '19', 'ffmpeg', '-y', '-loglevel', 'error', '-framerate', String(FPS), '-i', join(out, 'f%05d.jpg'), '-i', wav, '-af', af, '-ar', '48000',
    '-c:v', 'libx264', '-preset', 'slow', '-crf', '17', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '192k', '-t', String(DURATION), '-movflags', '+faststart', a3], { stdio: 'inherit' });
  console.log(`${a3}: measured ${m.input_i} LUFS, set to -16`);
  process.exit(0);
}

const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.woff2': 'font/woff2' };
const server = createServer((req, res) => {
  const path = new URL(req.url, 'http://x').pathname;
  try {
    const file = join(process.env.DIST ?? 'dist/trailer', path === '/' ? 'index.html' : path);
    res.writeHead(200, { 'content-type': TYPES[extname(file)] ?? 'application/octet-stream' });
    res.end(readFileSync(file));
  } catch { res.writeHead(404); res.end(); }
}).listen(0, '127.0.0.1');
await new Promise((r) => server.once('listening', r));
const browser = await chromium.launch({ executablePath: '/usr/bin/google-chrome', args: ['--mute-audio', '--use-gl=angle', '--use-angle=gl-egl', '--ignore-gpu-blocklist', '--enable-gpu'] });
const page = await browser.newPage({ viewport: { width: 1920, height: 1080 } });
page.on('pageerror', (e) => { console.error('page error:', e.message); process.exitCode = 1; });
page.on('console', (m) => { if (m.type() === 'error') console.error('console:', m.text()); });
const t0 = Date.now();
await page.goto(`http://127.0.0.1:${server.address().port}/?manual&${mode === 'film' ? 'film' : a4 ?? 'film'}`);
await page.waitForFunction(() => window.trailer, null, { timeout: 180000 });
await page.evaluate(() => document.fonts.ready);
console.log(`ready in ${((Date.now() - t0) / 1000).toFixed(1)} s`);

if (mode === 'still') {
  for (const t of a3.split(',')) {
    const t1 = Date.now();
    await page.evaluate((t) => window.trailer.at(t), Number(t));
    await page.screenshot({ path: join(out, `t${t}.png`) });
    console.log(`t ${t}: ${Date.now() - t1} ms`);
  }
} else if (mode === 'film') {
  const from = Number(a3 ?? 0), to = Number(a4 ?? FRAMES);
  for (let n = from; n < to; n++) {
    const file = join(out, `f${String(n).padStart(5, '0')}.jpg`);
    if (existsSync(file)) continue;
    await page.evaluate((n) => window.trailer.draw(n), n);
    await page.screenshot({ path: file, quality: 95 });
    if (n % 100 === 0) console.log(`frame ${n} of ${to}, ${((Date.now() - t0) / 1000).toFixed(0)} s`);
  }
}
await browser.close();
server.close();
