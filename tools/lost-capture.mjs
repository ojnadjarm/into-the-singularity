// Headless captures of the pilot (dist/play): `peek <dir>`, `shots <dir>`, `video <dir>` (frames + tape.json), `fps`.
import { chromium } from 'playwright-core';
import { createServer } from 'node:http';
import { readFileSync, mkdirSync, writeFileSync } from 'node:fs';
import { extname, join } from 'node:path';

const [mode = 'peek', out = 'out'] = process.argv.slice(2);
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.woff2': 'font/woff2' };
const server = createServer((req, res) => {
  const path = new URL(req.url, 'http://x').pathname;
  try {
    const file = join('dist/play', path === '/' ? 'index.html' : path);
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

async function open(w, h, query) {
  const page = await browser.newPage({ viewport: { width: w, height: h }, hasTouch: w < 800, isMobile: w < 800 });
  page.on('pageerror', (e) => { console.error('page error:', e.message); process.exitCode = 1; });
  page.on('console', (m) => { if (m.type() === 'error') console.error('console:', m.text()); });
  await page.goto(base + query);
  await page.waitForFunction(() => window.lost);
  await page.evaluate(() => document.fonts.ready);
  return page;
}

// n frames on a virtual clock with keys held; `set` first: look, room, pres (w offset from him), lift
const run = (page, o) => page.evaluate(({ n = 1, keys = [], yaw = 0, pitch = 0, dt = 1 / 30, set = {} }) => {
  const L = window.lost, g = L.game;
  if (set.room !== undefined) g.place(set.room);
  if (set.look !== undefined) L.setLook(set.look);
  if (set.lift !== undefined) g.cam.lift = set.lift;
  if (set.pos) [g.cam.pos[0], g.cam.pos[2], g.cam.pos[3]] = set.pos;
  if (set.pres !== undefined) { g.pres[3] = g.cam.pos[3] + set.pres; g.pres[2] = set.presZ ?? g.pres[2]; }
  if (set.did) Object.assign(L.did, { look: true, walk: true, slide: true, turn: true });
  L.input.keys.clear();
  for (const k of keys) L.input.keys.add(k);
  for (let i = 0; i < n; i++) {
    L.input.dx += yaw * dt * 200;
    L.input.dy += pitch * dt * 250;
    L.frame(dt);
  }
  L.input.keys.clear();
}, o);

// a bot move as held keys
const KEYS = { strafe: ['KeyA', 'KeyD'], fwd: ['KeyS', 'KeyW'], slide: ['KeyQ', 'KeyE'], turn: ['KeyF', 'KeyR'] };
const held = (hold) => Object.entries(hold).map(([k, v]) => KEYS[k][v > 0 ? 1 : 0]);

const VIEWS = {
  cell: [{ set: { room: 0 }, n: 2 }],
  past: [{ set: { room: 0 }, n: 40, keys: ['KeyE'] }],
  fold: [{ set: { room: 1 }, n: 50, keys: ['KeyR'] }, { n: 12, yaw: 1.2 }],
  two: [{ set: { room: 2 }, n: 20, keys: ['KeyW'] }, { n: 28, keys: ['KeyQ'] }],
  limbs: [{ set: { room: 3 }, n: 18, keys: ['KeyA'] }, { n: 62, keys: ['KeyW'] }, { n: 1, set: { pres: -1.35, presZ: 21 } }],
  exit: [{ set: { room: 4, pos: [-5.5, 34.6, 0.4] }, n: 2 }],
  gallery: [{ set: { room: 3 }, n: 18, keys: ['KeyA'] }, { n: 24, keys: ['KeyS'] }, { n: 380 }, { n: 6, pitch: 0.5 }],
  half: [{ set: { room: 3 }, n: 18, keys: ['KeyA'] }, { n: 24, keys: ['KeyS'] }, { n: 380 }, { n: 6, pitch: 0.5 }, { n: 19, keys: ['KeyR'] }],
  turned: [{ set: { room: 3 }, n: 18, keys: ['KeyA'] }, { n: 24, keys: ['KeyS'] }, { n: 380 }, { n: 6, pitch: 0.5 }, { n: 40, keys: ['KeyR'] }],
  vault: [{ set: { room: 0 }, n: 8, pitch: 2.2 }],
  body: [{ set: { room: 3 }, n: 18, keys: ['KeyA'] }, { n: 62, keys: ['KeyW'] }, { n: 1, set: { pres: -0.4, presZ: 21 } }],
};
const view = async (page, name) => { for (const o of VIEWS[name]) await run(page, o); };

if (mode === 'peek') {
  const names = process.argv[4] ? process.argv[4].split(',') : Object.keys(VIEWS);
  for (const name of names) for (const look of [0, 1, 2]) {
    const page = await open(960, 540, '?manual&scale=1');
    await run(page, { set: { look, did: true } });
    await view(page, name);
    await page.screenshot({ path: join(out, `${name}-${look + 1}.jpg`), quality: 80 });
    await page.close();
  }
}

if (mode === 'shots') {
  const sizes = [[400, 860], [768, 1024], [1366, 768], [1920, 1080], [2560, 1440]];
  for (const [i, [w, h]] of sizes.entries()) {
    // one frame of the hall at full size is too much for this GPU: render as the page does when it plays
    const page = await open(w, h, `?manual&scale=${Math.min(1, 960 / w)}`);
    await run(page, { set: { look: i % 3, did: i > 1 } });
    await view(page, ['cell', 'fold', 'gallery', 'past', 'turned'][i]);
    const m = await page.evaluate(() => {
      const r = (id) => document.getElementById(id).getBoundingClientRect();
      const inside = ['looks', 'lever', 'foot', 'say', 'keys', 'sound'].every((id) => r(id).left >= -0.5 && r(id).right <= innerWidth + 0.5
        && r(id).top >= -0.5 && r(id).bottom <= innerHeight + 0.5);
      return {
        scroll: document.scrollingElement.scrollWidth - innerWidth,
        footL: r('foot').left, footR: innerWidth - r('foot').right, bottom: innerHeight - r('foot').bottom,
        looksL: r('looks').left, looksR: innerWidth - r('looks').right, top: r('looks').top,
        sayL: r('say').left, sayR: innerWidth - r('say').right, lever: innerWidth - r('lever').right,
        inside, overlap: r('lever').bottom + 16 > r('foot').top || r('looks').bottom > r('lever').top,
      };
    });
    console.log(w, JSON.stringify(m));
    const sym = (a, b) => Math.abs(a - b) <= 1;
    if (m.scroll > 0 || !sym(m.footL, m.footR) || !sym(m.looksL, m.looksR) || !sym(m.sayL, m.sayR) || !sym(m.footL, m.lever)
      || !sym(m.footL, m.bottom) || !sym(m.footL, m.top) || !m.inside || m.overlap) { console.error('layout fails at', w); process.exitCode = 1; }
    await page.screenshot({ path: join(out, `${w}.png`) });
    await page.close();
  }
  // the same view in each look
  for (const look of [0, 1, 2]) {
    const page = await open(1920, 1080, '?manual&scale=0.5');
    await run(page, { set: { look, did: true } });
    await view(page, 'limbs');
    await page.screenshot({ path: join(out, `look-${look + 1}.png`) });
    await page.close();
  }
}

if (mode === 'fps') {
  // the hall is measured once the creature stands in his slice, seen from the gallery
  for (const [look, room] of [[0, 0], [0, 3], [1, 3], [2, 3]]) {
    const page = await open(1366, 768, `?fps&look=${look + 1}&room=${room}`);
    await page.mouse.click(600, 300);
    if (room === 3) { await page.keyboard.down('KeyA'); await page.waitForTimeout(600); await page.keyboard.up('KeyA'); }
    await page.waitForTimeout(room === 3 ? 14000 : 8000);
    console.log(`look ${look + 1} room ${room}:`, await page.evaluate(() => {
      const r = window.lost.renderer, c = document.getElementById('view');
      return `${r.fps.toFixed(0)} fps at scale ${r.scale.toFixed(2)} (${c.width}x${c.height})`;
    }), await page.evaluate(() => {
      const gl = document.createElement('canvas').getContext('webgl2');
      return gl.getParameter(gl.getExtension('WEBGL_debug_renderer_info').UNMASKED_RENDERER_WEBGL);
    }));
    await page.close();
  }
}

if (mode === 'live') {
  // the real page on the real clock: wake, slide, walk on, switch looks, mute; nothing plays (--mute-audio)
  const page = await open(1366, 768, '');
  const state = () => page.evaluate(async () => {
    const L = window.lost, s = L.sound;
    let level = 'no context';
    if (s.ctx) {
      const tap = new AnalyserNode(s.ctx, { fftSize: 32768 });
      s.gain.connect(tap);
      await new Promise((r) => setTimeout(r, 1500));
      const buf = new Float32Array(tap.fftSize);
      tap.getFloatTimeDomainData(buf);
      s.gain.disconnect(tap);
      level = `${s.ctx.state} peak ${(20 * Math.log10(buf.reduce((a, x) => Math.max(a, Math.abs(x)), 0) + 1e-9)).toFixed(1)} dBFS`;
    }
    return `room ${L.game.room}, asleep ${document.body.classList.contains('asleep')}, ask "${document.body.dataset.ask}", look ${document.body.dataset.look}, sound ${level}`;
  });
  const hold = async (key, ms) => { await page.keyboard.down(key); await page.waitForTimeout(ms); await page.keyboard.up(key); };
  console.log('before a gesture:', await state());
  await page.mouse.move(600, 300); await page.mouse.down(); await page.mouse.move(700, 300, { steps: 5 }); await page.mouse.move(600, 300, { steps: 5 }); await page.mouse.up();
  console.log('after a drag:', await state());
  await hold('KeyE', 1500);
  await hold('KeyW', 4200);
  console.log('after E then W:', await state());
  await page.keyboard.press('Digit3');
  await page.click('#looks button:nth-child(2)');
  await page.keyboard.press('KeyM');
  console.log('look 2 by button, muted by M:', await state());
}

if (mode === 'video') {
  const page = await open(1280, 720, '?manual&scale=0.9');
  const paths = await page.evaluate(() => window.lost.PATHS);
  let n = 0;
  const rec = async (frames, o = {}) => {
    for (let i = 0; i < frames; i++) {
      await run(page, { ...o, n: 1, set: i === 0 ? o.set : undefined });
      await page.screenshot({ path: join(out, `f${String(n++).padStart(5, '0')}.jpg`), quality: 92 });
    }
  };
  const path = async (moves) => { for (const [secs, hold] of moves) await rec(Math.round(secs * 30), { keys: held(hold) }); };
  // the cell in the three looks: its walls, its vault
  await rec(50, { set: { room: 0, look: 0, did: true } });
  await rec(40, { yaw: 0.9 });
  await rec(80, { yaw: -0.9 });
  await rec(40, { yaw: 0.9 });
  await rec(30, { pitch: 0.55 });
  await rec(30, { pitch: -0.55 });
  for (const look of [1, 2]) {
    await rec(45, { set: { look } });
    await rec(30, { pitch: 0.55 });
    await rec(30, { pitch: -0.55 });
  }
  // the gallery: it is heard through w, then it comes; turned through w, all of it
  await rec(18, { set: { room: 3, look: 0 }, keys: ['KeyA'] });
  await rec(24, { keys: ['KeyS'] });
  await rec(360);
  for (const look of [0, 1, 2]) {
    await rec(look ? 30 : 6, { set: { look }, pitch: look ? 0 : 0.5 });
    await rec(40, { keys: ['KeyR'] });
    await rec(50);
    await rec(40, { keys: ['KeyF'] });
  }
  // the hunt: he walks into its slice and it takes him
  await rec(18, { set: { room: 3, look: 0 }, keys: ['KeyA'] });
  await rec(150);
  await rec(170, { keys: ['KeyW'] });
  await rec(40);
  console.log('caught', await page.evaluate(() => window.lost.game.caught));
  // the same hall, Vespers: out of its slice, through where it is
  await run(page, { set: { room: 3, look: 2 } });
  await path(paths[3]);
  await rec(60);
  console.log('room', await page.evaluate(() => window.lost.game.room));
  console.log('frames', n, 'seconds', (n / 30).toFixed(1));
  writeFileSync(join(out, 'tape.json'), JSON.stringify(await page.evaluate(() => window.lost.sound.tape.map(({ p, pings, dt }) => ({ p, pings, dt })))));
}

await browser.close();
server.close();
