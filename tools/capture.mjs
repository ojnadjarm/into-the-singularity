// Headless captures of dist/: `shots <dir>`, `video <dir>` (frames + tape.json), `fps`, `peek <dir>`, `sound`.
import { chromium } from 'playwright-core';
import { createServer } from 'node:http';
import { readFileSync, mkdirSync, writeFileSync } from 'node:fs';
import { extname, join } from 'node:path';

const [mode = 'shots', out = 'out'] = process.argv.slice(2);
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css' };
const server = createServer((req, res) => {
  const path = new URL(req.url, 'http://x').pathname;
  try {
    const file = join('dist', path === '/' ? 'index.html' : path);
    const body = readFileSync(file);
    res.writeHead(200, { 'content-type': TYPES[extname(file)] ?? 'application/octet-stream' });
    res.end(body);
  } catch { res.writeHead(404); res.end(); }
}).listen(0, '127.0.0.1');
await new Promise((r) => server.once('listening', r));
const base = `http://127.0.0.1:${server.address().port}/`;

const browser = await chromium.launch({
  executablePath: '/usr/bin/google-chrome',
  args: ['--mute-audio', '--use-gl=angle', '--use-angle=gl-egl', '--ignore-gpu-blocklist', '--enable-gpu'],
});
mkdirSync(out, { recursive: true });

// run frames at a virtual clock: keys held, lift target, turn rate
const run = (page, o) => page.evaluate(({ n, keys = [], lift, yaw = 0, dt = 1 / 30 }) => {
  const f = window.fourd;
  f.input.keys.clear();
  for (const k of keys) f.input.keys.add(k);
  for (let i = 0; i < n; i++) {
    if (lift !== undefined) f.cam.lift += Math.max(-dt * 0.4, Math.min(dt * 0.4, lift - f.cam.lift));
    f.input.dx += yaw * dt * 200;
    f.frame(dt);
  }
}, o);

async function open(w, h, query) {
  const page = await browser.newPage({ viewport: { width: w, height: h }, hasTouch: w < 800, isMobile: w < 800 });
  page.on('pageerror', (e) => { console.error('page error:', e.message); process.exitCode = 1; });
  page.on('console', (m) => { if (m.type() === 'error') console.error('console:', m.text()); });
  await page.goto(base + query);
  await page.waitForFunction(() => window.fourd);
  return page;
}

if (mode === 'shots') {
  const sizes = [[400, 860], [768, 1024], [1366, 768], [1920, 1080], [2560, 1440]];
  for (const [i, [w, h]] of sizes.entries()) {
    const page = await open(w, h, `?manual&scale=1&act=${[1, 2, 2, 4, 1][i]}`);
    await run(page, { n: 130, lift: i === 1 || i === 3 ? 0.55 : 0 });
    const m = await page.evaluate(() => {
      const r = (id) => document.getElementById(id).getBoundingClientRect();
      return {
        scroll: document.scrollingElement.scrollWidth - innerWidth,
        left: r('card').left, right: innerWidth - r('lever').right,
        footL: r('foot').left, footR: innerWidth - r('foot').right, bottom: innerHeight - r('foot').bottom,
        overlap: r('card').bottom > r('lever').top && r('card').right > r('lever').left,
        sound: r('sound').width > 40 && r('sound').left >= r('foot').left && Math.abs(r('sound').right - r('dial').right) < 1
          && r('sound').top > r('lever').bottom + 16 && r('keys').right <= Math.min(r('sound').left, r('dial').left),
      };
    });
    console.log(w, JSON.stringify(m));
    if (m.scroll > 0 || Math.abs(m.left - m.right) > 1 || Math.abs(m.footL - m.footR) > 1 || m.overlap || !m.sound) process.exitCode = 1;
    await page.screenshot({ path: join(out, `${w}.png`) });
    await page.close();
  }
}

if (mode === 'peek') {
  // one still per act, level and lifted, for looking over
  for (const act of [0, 1, 2, 3, 4]) for (const lift of [0, 0.5, 1]) {
    const page = await open(1280, 720, `?manual&scale=0.75&act=${act}`);
    await run(page, { n: 1, dt: act === 0 ? 3.6 : act === 1 ? 4.3 : 1 });
    await page.evaluate((l) => { window.fourd.cam.lift = l; window.fourd.frame(0); }, lift);
    await page.screenshot({ path: join(out, `act${act}-lift${lift}.jpg`), quality: 80 });
    await page.close();
  }
}

if (mode === 'fps') {
  for (const act of [1, 4]) {
    const page = await open(1366, 768, `?fps&act=${act}`);
    await page.waitForTimeout(7000);
    console.log(`act ${act}:`, await page.evaluate(() => {
      const r = window.fourd.renderer;
      return `${r.fps.toFixed(0)} fps at scale ${r.scale.toFixed(2)}`;
    }), await page.evaluate(() => {
      const gl = document.createElement('canvas').getContext('webgl2');
      return gl.getParameter(gl.getExtension('WEBGL_debug_renderer_info').UNMASKED_RENDERER_WEBGL);
    }));
    await page.close();
  }
}

if (mode === 'video') {
  const page = await open(1280, 720, '?manual&scale=0.8');
  let n = 0;
  const rec = async (frames, o = {}) => {
    for (let i = 0; i < frames; i++) {
      await run(page, { ...o, n: 1 });
      await page.screenshot({ path: join(out, `f${String(n++).padStart(5, '0')}.jpg`), quality: 92 });
    }
  };
  const act = (i) => page.evaluate((k) => window.fourd.setAct(k), i);
  // Flatland: the circle comes and goes, then the lift shows the sphere
  await rec(200);
  await rec(240, { lift: 1 });
  // Spaceland: a ball from nowhere, then lifted: it glides past
  await act(1);
  await rec(215);
  await rec(300, { lift: 1 });
  // the vault: round the wall through w, then level again inside
  await act(2);
  await rec(20, { keys: ['KeyW'] });
  await rec(85, { lift: 1 });
  await rec(22, { keys: ['KeyD'] });
  await rec(52, { keys: ['KeyW'] });
  await rec(22, { keys: ['KeyA'] });
  await rec(85, { lift: 0 });
  await rec(110, { yaw: 1.7 });
  console.log('inside the vault:', await page.evaluate(() => window.fourd.state.done));
  // two sheets: wall to pole, rod to table
  await act(3);
  await page.click('#guess button[value=line]');
  await rec(40);
  await rec(100, { lift: 1 });
  await rec(60);
  console.log('frames', n);
  writeFileSync(join(out, 'tape.json'), JSON.stringify(await page.evaluate(() => window.fourd.sound.tape)));
}

if (mode === 'sound') {
  // the live page, muted: does the first gesture start the worklet, does mute stop it
  const page = await open(1366, 768, '?act=1');
  const level = () => page.evaluate(async () => {
    const s = window.fourd.sound;
    if (!s.ctx) return 'no context';
    const tap = new AnalyserNode(s.ctx, { fftSize: 32768 });
    s.gain.connect(tap);
    await new Promise((r) => setTimeout(r, 2500));
    const buf = new Float32Array(tap.fftSize);
    tap.getFloatTimeDomainData(buf);
    s.gain.disconnect(tap);
    const peak = buf.reduce((a, x) => Math.max(a, Math.abs(x)), 0);
    return `${s.ctx.state} peak ${(20 * Math.log10(peak + 1e-9)).toFixed(1)} dBFS, stored ${localStorage.getItem('fourd.sound')}`;
  });
  console.log('before a gesture:', await level());
  await page.mouse.click(600, 400);
  console.log('after a click:', await level());
  await page.click('#mute');
  console.log('muted:', await level());
  await page.reload();
  await page.waitForFunction(() => window.fourd);
  await page.mouse.click(600, 400);
  console.log('reload, still muted:', await level());
  await page.click('#mute');
  console.log('unmuted:', await level());
}

await browser.close();
server.close();
