// Headless captures of the pilot (dist/play, or $DIST): `peek <dir> [views]`, `shots <dir>`, `evidence <dir> <prefix> [view]`, `slices <dir>`, `turn <dir>`, `video <dir>` (frames + tape.json), `steps <dir>` (the fold with a w readout), `ghosts <dir>` (T1805 steps + stills), `ink <dir>` (ghost ink and its two stills, T1806), `fps [scale] [ghosts]`, `bench [scale] [ghosts]`, `load` (a blocked page's ms, printed; fails on a fragment shader over 56000 bytes), `demo <id> <dir>` (a mechanic demo's bot filmed, its ms a frame), `walk <query> <dir> <tag> [mark]` (the page's own path filmed 15 s from its mark, 3 stills, its ms a frame), `menu <dir>` (the demos' menu and a demo page at five widths), `bend <dir>` (the bent slice: k 0 against ?slant, the leaning wall's edge at k 0.4, ms a frame at k 0, 0.4, 1), `pbend <dir>` (the painted stake: still at rest, the far half repainted while the rest slides, its foot dry), `hread <dir>` (flight A from the terrace, staked and slid 2: how many of its 16 treads read, plain and painted), `stations <dir> <tag> [rooms]` (the house's stations, default sea (the landing turned), balcony, lit door, painted and plain: <tag>-<look>-<room>.png).
import { chromium } from 'playwright-core';
import { createServer } from 'node:http';
import { readFileSync, mkdirSync, writeFileSync, unlinkSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir, loadavg } from 'node:os';
import { execFileSync } from 'node:child_process';
import { extname, join } from 'node:path';

const [mode = 'peek', arg = 'out'] = process.argv.slice(2);
const out = mode === 'demo' || mode === 'walk' ? process.argv[4] ?? 'out' : arg;
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.woff2': 'font/woff2', '.mp4': 'video/mp4' };
const server = createServer((req, res) => {
  const path = new URL(req.url, 'http://x').pathname;
  try {
    const file = join(process.env.DIST ?? 'dist/play', path === '/' ? 'index.html' : path);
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
  await page.waitForFunction(() => window.lost?.renderer.ready(), null, { timeout: 60000 });
  await page.evaluate(() => document.fonts.ready);
  // the painting's underdrawing is the ghost pass: wait for it too
  if (query.includes('paint')) await page.waitForFunction(() => window.lost.renderer.ghosts.ready(), null, { timeout: 60000 });
  return page;
}

// n frames on a virtual clock with keys held; `set` first: room, pres (w offset from him), swing of the look
const run = (page, o) => page.evaluate(({ n = 1, keys = [], yaw = 0, pitch = 0, dt = 1 / 30, set = {} }) => {
  const L = window.lost, g = L.game;
  if (set.room !== undefined) g.place(set.room);
  if (set.swing !== undefined) g.swing = set.swing;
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
const KEYS = { strafe: ['KeyA', 'KeyD'], fwd: ['KeyS', 'KeyW'], slide: ['KeyQ', 'KeyE'], turn: ['', 'KeyR'], use: ['', 'KeyF'], alt: ['', 'KeyG'] };
const held = (hold) => Object.entries(hold).filter(([, v]) => v).map(([k, v]) => KEYS[k][v > 0 ? 1 : 0]);

const VIEWS = {
  cell: [{ set: { room: 0 }, n: 2 }],
  past: [{ set: { room: 0 }, n: 40, keys: ['KeyE'] }],
  fold: [{ set: { room: 1 }, n: 12, yaw: 1.2 }, { n: 50, keys: ['KeyR'] }],
  two: [{ set: { room: 2 }, n: 20, keys: ['KeyW'] }, { n: 28, keys: ['KeyQ'] }],
  limbs: [{ set: { room: 3 }, n: 18, keys: ['KeyA'] }, { n: 62, keys: ['KeyW'] }, { n: 1, set: { pres: -1.35, presZ: 21 } }],
  exit: [{ set: { room: 4, pos: [-5.5, 34.6, 0.4] }, n: 2 }],
  gallery: [{ set: { room: 3 }, n: 18, keys: ['KeyA'] }, { n: 24, keys: ['KeyS'] }, { n: 380 }, { n: 6, pitch: 0.5 }],
  half: [{ set: { room: 3 }, n: 18, keys: ['KeyA'] }, { n: 24, keys: ['KeyS'] }, { n: 380 }, { n: 6, pitch: 0.5 }, { n: 19, keys: ['KeyR'] }],
  turned: [{ set: { room: 3 }, n: 18, keys: ['KeyA'] }, { n: 24, keys: ['KeyS'] }, { n: 380 }, { n: 6, pitch: 0.5 }, { n: 40, keys: ['KeyR'] }],
  vault: [{ set: { room: 0 }, n: 8, pitch: 2.2 }],
  sky: [{ set: { room: 0 }, n: 12, pitch: -3 }],
  nave: [{ set: { room: 3 }, n: 18, keys: ['KeyA'] }, { n: 24, keys: ['KeyS'] }, { n: 1, set: { pres: 5 } }, { n: 6, pitch: -1.2 }],
  near: [{ set: { room: 3 }, n: 18, keys: ['KeyA'] }, { n: 16, keys: ['KeyW'] }, { n: 200 }, { n: 1, set: { pres: 0, presZ: 16.4 } }, { n: 8, pitch: 0.45 }],
  heart: [{ set: { room: 3 }, n: 18, keys: ['KeyA'] }, { n: 16, keys: ['KeyW'] }, { n: 200 }, { n: 1, set: { pres: -0.42, presZ: 16.4 } }, { n: 8, pitch: 0.45 }],
  hand: [{ set: { room: 3 }, n: 18, keys: ['KeyA'] }, { n: 16, keys: ['KeyW'] }, { n: 200 }, { n: 1, set: { pres: -1.45, presZ: 16.4 } }, { n: 40 }, { n: 8, pitch: 0.3 }],
  close: [{ set: { room: 3 }, n: 18, keys: ['KeyA'] }, { n: 16, keys: ['KeyW'] }, { n: 380 }, { n: 1, set: { pres: 0, presZ: 17.4 } }, { n: 2 }, { n: 6, pitch: 0.6 }],
  body: [{ set: { room: 3 }, n: 18, keys: ['KeyA'] }, { n: 62, keys: ['KeyW'] }, { n: 1, set: { pres: -0.4, presZ: 21 } }],
};
const view = async (page, name) => { for (const o of VIEWS[name]) await run(page, o); };
// the slant room (T1807), from its start: the wall leaning in w, the ring, the lamp and the bore
const SVIEWS = {
  start: [{ set: { room: 0 }, n: 2 }],
  wall: [{ set: { room: 0 }, n: 20, keys: ['KeyE'] }],
  open: [{ set: { room: 0 }, n: 33, keys: ['KeyE'] }, { n: 30 }],
  ring: [{ set: { room: 1, pos: [9.7, 4.96, 1.6] }, n: 10, yaw: 1.9 }],
  shrink: [{ set: { room: 1, pos: [9.7, 4.96, 1.6] }, n: 10, yaw: 1.9 }, { n: 18, keys: ['KeyQ'] }],
  lamp: [{ set: { room: 2, pos: [12, 12.85, 0.9] }, n: 2 }, { n: 12, keys: ['KeyE'] }],
  through: [{ set: { room: 2, pos: [12, 12.85, 0.9] }, n: 2 }, { n: 36, keys: ['KeyE'] }, { n: 30 }],
  // T1808: mid slide, the wall leaving and coming back, the ring shrinking, the bore walking
  mid: [{ set: { room: 0 }, n: 30, keys: ['KeyE'] }],
  mid2: [{ set: { room: 0 }, n: 44, keys: ['KeyE'] }],
  settle: [{ set: { room: 0 }, n: 44, keys: ['KeyE'] }, { n: 12 }],
  back: [{ set: { room: 0 }, n: 50, keys: ['KeyE'] }, { n: 40 }, { n: 22, keys: ['KeyQ'] }],
  ringmid: [{ set: { room: 1, pos: [9.7, 4.96, 1.6] }, n: 10, yaw: 1.9 }, { n: 40 }, { n: 12, keys: ['KeyQ'] }],
  bore: [{ set: { room: 2, pos: [12, 12.2, 0.9] }, n: 2 }, { n: 20, keys: ['KeyE'] }],
};
const sview = async (page, name) => { for (const o of SVIEWS[name]) await run(page, o); };


if (mode === 'peek') {
  const names = process.argv[4] ? process.argv[4].split(',') : Object.keys(VIEWS);
  for (const name of names) {
    const page = await open(960, 540, '?manual&scale=1');
    await run(page, { set: { did: true } });
    await view(page, name);
    await page.screenshot({ path: join(out, `${name}.jpg`), quality: 80 });
    await page.close();
  }
}

if (mode === 'shots' || mode === 'sshots' || mode === 'pshots') {
  // `sshots`: the slant room (T1807); `pshots`: the living painting (T1808)
  const sl = mode !== 'shots';
  const sizes = [[400, 860], [768, 1024], [1366, 768], [1920, 1080], [2560, 1440]];
  for (const [i, [w, h]] of sizes.entries()) {
    // one frame of the hall at full size is too much for this GPU: render as the page does when it plays
    const page = await open(w, h, `?${mode === 'pshots' ? 'paint&' : sl ? 'slant&' : ''}manual&scale=${Math.min(1, 960 / w)}`);
    await run(page, { set: { did: i > 1 } });
    if (sl) await sview(page, ['start', 'shrink', 'open', 'lamp', 'through'][i]);
    else await view(page, ['cell', 'fold', 'gallery', 'past', 'turned'][i]);
    const m = await page.evaluate(() => {
      const r = (id) => document.getElementById(id).getBoundingClientRect();
      const inside = ['foot', 'say', 'keys', 'sound'].every((id) => r(id).left >= -0.5 && r(id).right <= innerWidth + 0.5
        && r(id).top >= -0.5 && r(id).bottom <= innerHeight + 0.5);
      return {
        scroll: document.scrollingElement.scrollWidth - innerWidth,
        footL: r('foot').left, footR: innerWidth - r('foot').right, bottom: innerHeight - r('foot').bottom,
        sayL: r('say').left, sayR: innerWidth - r('say').right,
        inside,
      };
    });
    console.log(w, JSON.stringify(m));
    const sym = (a, b) => Math.abs(a - b) <= 1;
    if (m.scroll > 0 || !sym(m.footL, m.footR) || !sym(m.sayL, m.sayR)
      || !sym(m.footL, m.bottom) || !m.inside) { console.error('layout fails at', w); process.exitCode = 1; }
    await page.screenshot({ path: join(out, `${w}.png`) });
    await page.close();
  }
}

if (mode === 'speek' || mode === 'ppeek') {
  // `ppeek <dir> [views] [t]`: the living painting (T1808)
  const names = process.argv[4] ? process.argv[4].split(',') : Object.keys(SVIEWS);
  for (const name of names) {
    const page = await open(960, 540, mode === 'ppeek' ? `?paint&t=${process.argv[5] ?? 1}&manual&scale=1` : '?slant&manual&scale=1');
    await run(page, { set: { did: true } });
    await sview(page, name);
    await page.screenshot({ path: join(out, `${name}.jpg`), quality: 80 });
    await page.close();
  }
}

if (mode === 'pstill') {
  // no boil: the painting at rest, two frames a second apart, pixel for pixel; then mid slide, which must differ
  const page = await open(1366, 768, '?paint&manual&scale=0.75');
  const grab = () => page.evaluate(() => {
    const L = window.lost, gl = document.getElementById('view').getContext('webgl2');
    const { drawingBufferWidth: w, drawingBufferHeight: h } = gl, a = new Uint8Array(4 * w * h);
    L.frame(0); gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, a);
    let x = 0;
    for (let i = 0; i < a.length; i++) x = (Math.imul(x, 31) + a[i]) | 0;
    return `${w}x${h}:${x}`;
  });
  for (const [name, v] of [['wall', 'open'], ['ring', 'shrink'], ['lamp', 'through']]) {
    await sview(page, v);
    await run(page, { n: 45 });
    const a = await grab();
    await run(page, { n: 30 });
    const b = await grab();
    await run(page, { n: 8, keys: ['KeyE'] });
    const c = await grab();
    console.log(`${name}: at rest, 1 s apart: ${a === b ? 'identical' : 'DIFFER'} (${a}); sliding: ${a === c ? 'IDENTICAL' : 'differs'}`);
    if (a !== b || a === c) process.exitCode = 1;
  }
}

if (mode === 'pdisc') {
  // T1814: the far wall of the first room at two distances. Each frame drawn twice, as painted and with each pixel's stroke level (floor and fraction of
  // log2 depth) and surface; the colour step across a level's border (a sphere about his eye, a circle on a flat wall) over the step between neighbours
  // beside the border on one level. A hard disc reads well above 1; fails above 1.25. `pdisc <dir> [prefix] [paint|pilot|slant]`: <dir>/<prefix>-far.png, -near.png
  // T1815: the pilot (the cell's far wall) and the slant room, their dabs' level (shader.ts dab) the same way
  const world = process.argv[5] ?? 'paint';
  const TIDE = [['vec4 dab(vec2 c, float t, float len){\n  float l = ', 'float gLv = -8.;\nvec4 dab(vec2 c, float t, float len){\n  float l = gLv = '],
    ['o = vec4(col, 1.);', 'o = s.kind == 1 ? vec4(fract(gLv), (floor(gLv) + 8.) / 16., fract(dot(s.n, vec4(1.3, 2.9, 4.7, 6.1)) * 3.7 + .37), 1.) : vec4(0.);']];
  const W = {
    paint: { q: '?paint&manual&scale=0.75', probe: [['o = vec4(mix(col * (1. - uFade), EXIT, clamp(uOut * .5, 0., 1.)), 1.);', 'o = vec4(fract(l), (floor(l) + 8.) / 16., fract(gA.w / 64.), 1.);']],
      go: [{ set: { room: 0, did: true }, n: 2 }, { n: 33, keys: ['KeyE'] }, { n: 40 }], at: (z) => [12, z, 1.62], z: [1.2, 2.75] },
    slant: { q: '?slant&manual&scale=0.75', probe: TIDE, go: [{ set: { room: 0, did: true }, n: 2 }, { n: 33, keys: ['KeyE'] }, { n: 40 }], at: (z) => [12, z, 1.62], z: [1.2, 2.75] },
    pilot: { q: '?manual&scale=0.75', probe: TIDE, go: [{ set: { room: 0, did: true }, n: 2 }], at: (z) => [0, z, 0.5], z: [1.2, 3.5] },
  }[world];
  const pages = [await open(1366, 768, W.q), await browser.newPage({ viewport: { width: 1366, height: 768 } })];
  await pages[1].addInitScript((a) => {
    const P = WebGL2RenderingContext.prototype, src = P.shaderSource;
    P.shaderSource = function (sh, s) { for (const [f, t] of a) s = s.replace(f, t); return src.call(this, sh, s); };
  }, W.probe);
  await pages[1].goto(base + W.q);
  await pages[1].waitForFunction((p) => window.lost?.renderer.ready() && (!p || window.lost.renderer.ghosts.ready()), world === 'paint', { timeout: 60000 });
  const grab = (page) => page.evaluate(() => {
    const L = window.lost, gl = document.getElementById('view').getContext('webgl2');
    const { drawingBufferWidth: w, drawingBufferHeight: h } = gl, a = new Uint8Array(4 * w * h);
    L.frame(0); gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, a);
    return [w, h, Array.from(a)];
  });
  let worst = 0;
  for (const [name, z] of [['far', W.z[0]], ['near', W.z[1]]]) {
    const got = [];
    for (const page of pages) {
      await page.addStyleTag({ content: '#foot, #say { visibility: hidden }' });
      for (const o of W.go) await run(page, o);
      await run(page, { set: { pos: W.at(z) }, n: 40 });
      got.push(await grab(page));
    }
    await pages[0].screenshot({ path: join(out, `${process.argv[4] ?? 'before'}-${name}.png`) });
    const [[w, h, a], [, , b]] = got;
    let seam = 0, ns = 0, flat = 0, nf = 0;
    for (let y = 0; y < h - 1; y++) for (let x = 0; x < w - 1; x++) for (const j of [4 * (y * w + x + 1), 4 * ((y + 1) * w + x)]) {
      const i = 4 * (y * w + x);
      if (b[i + 2] !== b[j + 2] || b[i] === 0 && b[i + 1] === 0) continue;
      const d = Math.abs(a[i] - a[j]) + Math.abs(a[i + 1] - a[j + 1]) + Math.abs(a[i + 2] - a[j + 2]);
      // one surface without a step in depth: on one level, or across a border
      const li = Math.round(b[i + 1] * 16 / 255), lj = Math.round(b[j + 1] * 16 / 255);
      if (Math.abs(lj + b[j] / 255 - li - b[i] / 255) > 0.08) continue;
      if (li !== lj) { seam += d; ns++; } else if (Math.abs(b[i] / 255 - 0.5) > 0.4) { flat += d; nf++; }
    }
    const r = ns > 200 ? (seam / ns) / (flat / nf) : NaN;
    console.log(`${name}: step across a level's border ${(seam / ns).toFixed(1)} over ${(flat / nf).toFixed(1)} on one level = ${r.toFixed(2)} (${ns} border pairs)`);
    worst = Math.max(worst, Number.isNaN(r) ? 9 : r);
  }
  if (!(worst <= 1.25)) process.exitCode = 1;
}

if (mode === 'cdisc') {
  // T1817: the cell's far wall (z 5) at two distances, his look level at its middle. Its grey by ring about the middle of the view in 24 sectors; at each
  // ring the step to the next one, the median over the sectors: a circle steps at one ring all round, strokes and ledges do not. Largest over the mean
  // step of one sector at one ring; fails above 1.5. `cdisc <dir> [prefix]`: <dir>/<prefix>-far.png, -near.png
  const q = '?manual&scale=0.75';
  const pages = [await open(1366, 768, q), await browser.newPage({ viewport: { width: 1366, height: 768 } })];
  await pages[1].addInitScript((a) => {
    const P = WebGL2RenderingContext.prototype, src = P.shaderSource;
    P.shaderSource = function (sh, s) { return src.call(this, sh, s.replace(a, 'o = vec4(s.kind == 1 && n.z < -.9 && p.z > 4.7 ? 1. : 0., 0., 0., 1.);')); };
  }, 'o = vec4(col, 1.);');
  await pages[1].goto(base + q);
  await pages[1].waitForFunction(() => window.lost?.renderer.ready(), null, { timeout: 60000 });
  const grab = (page) => page.evaluate(() => {
    const L = window.lost, gl = document.getElementById('view').getContext('webgl2');
    const { drawingBufferWidth: w, drawingBufferHeight: h } = gl, a = new Uint8Array(4 * w * h);
    L.frame(0); gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, a);
    return [w, h, Array.from(a)];
  });
  let worst = 0;
  for (const [name, z] of [['far', 2.4], ['near', 3.5]]) {
    const got = [];
    for (const page of pages) {
      await page.addStyleTag({ content: '#foot, #say { visibility: hidden }' });
      await run(page, { set: { room: 0, did: true }, n: 2 });
      await run(page, { set: { pos: [0, z, 0.5] }, n: 40 });
      got.push(await grab(page));
    }
    await pages[0].screenshot({ path: join(out, `${process.argv[4] ?? 'before'}-${name}.png`) });
    const [[w, h, a], [, , b]] = got, B = 3, NS = 24, sum = [], cnt = [];
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const i = 4 * (y * w + x), dx = x + 0.5 - w / 2, dy = y + 0.5 - h / 2;
      if (b[i] < 128) continue;
      const c = Math.floor(Math.hypot(dx, dy) / B) * NS + Math.floor((Math.atan2(dy, dx) / Math.PI + 1) / 2 * NS) % NS;
      sum[c] = (sum[c] ?? 0) + a[i] + a[i + 1] + a[i + 2]; cnt[c] = (cnt[c] ?? 0) + 1;
    }
    const m = (k, j) => (cnt[k * NS + j] > 40 ? sum[k * NS + j] / cnt[k * NS + j] : NaN);
    let top = [0, 0], all = 0, na = 0;
    for (let k = 1; k * NS < sum.length; k++) {
      const st = [];
      for (let j = 0; j < NS; j++) { const d = m(k + 1, j) - m(k - 1, j); if (!Number.isNaN(d)) st.push(d); }
      if (st.length < NS / 2) continue;
      st.sort((x, y) => x - y);
      const med = Math.abs(st[st.length >> 1]);
      for (const d of st) { all += Math.abs(d); na++; }
      if (med > top[0]) top = [med, k * B];
    }
    const r = top[0] / (all / na);
    console.log(`${name}: median step all round ${top[0].toFixed(1)} at ${top[1]} px over the mean step ${(all / na).toFixed(1)} = ${r.toFixed(2)}`);
    worst = Math.max(worst, r);
  }
  if (!(worst <= 1.5)) process.exitCode = 1;
}

if (mode === 'pdiscvideo') {
  // T1814: the same spot as `pdisc`, walking toward the far wall and away at a third of play speed, twice, then one slide back; frames in <dir>
  const page = await open(1366, 768, '?paint&manual&scale=0.75');
  await page.addStyleTag({ content: '#foot, #say { visibility: hidden }' });
  await run(page, { set: { room: 0, did: true }, n: 2 });
  await run(page, { n: 33, keys: ['KeyE'] });
  await run(page, { set: { pos: [12, 1.2, 1.62] }, n: 40 });
  let n = 0;
  const rec = async (frames, o = {}) => {
    for (let i = 0; i < frames; i++) {
      await run(page, { ...o, n: 1 });
      await page.screenshot({ path: join(out, `f${String(n++).padStart(5, '0')}.jpg`), quality: 92 });
    }
  };
  for (let k = 0; k < 2; k++) {
    await rec(15);
    await rec(66, { keys: ['KeyW'], dt: 1 / 90 });
    await rec(15);
    await rec(66, { keys: ['KeyS'], dt: 1 / 90 });
  }
  await rec(15);
  await rec(33, { keys: ['KeyQ'] });
  await rec(45);
  console.log('frames', n, 'seconds', (n / 30).toFixed(1));
}

// T1818: one spot of the painting, his eye set: `pspot <dir> <name> <x,z,w> <yaw> <pitch> [width] [scale]`; PROBE='[[from, to], ...]' edits the shaders first (a term switched off)
const spot = async (page, [x, z, w], yaw, pitch) => {
  await page.evaluate(({ x, z, w, yaw, pitch }) => {
    const g = window.lost.game;
    g.place(0);
    g.cam.pos[0] = x; g.cam.pos[2] = z; g.cam.pos[3] = w;
    g.cam.yaw(yaw); g.cam.look(pitch);
    if (g.trail) g.wl = w;
  }, { x, z, w, yaw, pitch });
  await run(page, { n: 40 });
};
const probed = async (w, h, query, probe) => {
  const page = await browser.newPage({ viewport: { width: w, height: h } });
  page.on('pageerror', (e) => { console.error('page error:', e.message); process.exitCode = 1; });
  page.on('console', (m) => { if (m.type() === 'error') console.error('console:', m.text()); });
  if (probe.length) await page.addInitScript((a) => {
    const P = WebGL2RenderingContext.prototype, src = P.shaderSource;
    P.shaderSource = function (sh, s) { for (const [f, t] of a) s = s.split(f).join(t); return src.call(this, sh, s); };
  }, probe);
  await page.goto(base + query);
  await page.waitForFunction(() => window.lost?.renderer.ready() && window.lost.renderer.ghosts.ready(), null, { timeout: 60000 });
  await page.addStyleTag({ content: '#foot, #say { visibility: hidden }' });
  await run(page, { set: { did: true } });
  return page;
};
if (mode === 'pspot') {
  const [, , , , name, at, yaw = '0', pitch = '0', width = '1920', sc = '0.75'] = process.argv;
  const w = Number(width), page = await probed(w, Math.round(w * 9 / 16), `?paint&manual&scale=${sc}`, JSON.parse(process.env.PROBE ?? '[]'));
  await spot(page, at.split(',').map(Number), Number(yaw), Number(pitch));
  await page.screenshot({ path: join(out, `${name}.png`) });
}

if (mode === 'partifacts') {
  // T1818: the leaning wall's room at 1920 wide, one crop per artifact class, each scored on the painted pixels' grey (lum): `lone` the share of pixels
  // off all four neighbours that agree among themselves (dots, speckle, dotted arcs), `hair` of pixels darker than both neighbours across a 1 px line,
  // `grid` the grey's amplitude on the canvas weave's own screen-fixed pattern (a dither), `slice` of pixels on a horizontal cut. Each fails above its bound. `partifacts <dir>`
  // T1820: `band` of pixels in a 1 or 2 px horizontal slice (lighter or darker than the rows above and below, level with its row), under three ledges; PROBE as pspot
  const SPOTS = { side: [[11.2, 2.2, 0.3], -1.5, -0.2], wall: [[12.4, 3.1, 0.3], 0.15, -0.35], flat: [[13.3, 6.5, 0.3], 1.571, -0.3], candle: [[13.5, 2.1, 0.3], 1.25, -0.5], close: [[13.4, 3, 0.3], 1.571, -0.8] };
  const CLASSES = [['crescents', 'side', [600, 120, 450, 330], 'hair', 0.02], ['arcs', 'wall', [200, 150, 1500, 800], 'lone', 0.0005],
    ['joints', 'flat', [800, 0, 700, 500], 'hair', 0.002], ['checker', 'flat', [800, 0, 700, 500], 'grid', 1],
    ['streaks', 'flat', [0, 860, 560, 200], 'hair', 0.002], ['wave', 'side', [540, 620, 300, 200], 'lone', 0.001],
    ['sand', 'candle', [1150, 380, 250, 200], 'lone', 0.0002],
    ['ledge1', 'flat', [10, 932, 530, 36], 'band', 0.0003], ['ledge2', 'side', [600, 870, 440, 30, -0.05], 'band', 0.0003], ['ledge3', 'close', [490, 581, 300, 40], 'band', 0.0003]];
  const page = await probed(1920, 1080, '?paint&manual&scale=0.75', JSON.parse(process.env.PROBE ?? '[]'));
  for (const [name, at, yaw, pitch] of Object.entries(SPOTS).map(([k, v]) => [k, ...v])) {
    await spot(page, at, yaw, pitch);
    await page.screenshot({ path: join(out, `${name}.png`) });
    const got = await page.evaluate((cl) => {
      const gl = document.getElementById('view').getContext('webgl2');
      const { drawingBufferWidth: w, drawingBufferHeight: h } = gl, a = new Uint8Array(4 * w * h);
      window.lost.frame(0); gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, a);
      const L = (x, y) => { const i = 4 * ((h - 1 - y) * w + x); return 0.3 * a[i] + 0.5 * a[i + 1] + 0.2 * a[i + 2]; };
      // a crop's fifth number slants it: its rows drop that many pixels a pixel to the right (a ledge seen at an angle)
      return cl.map(([, , [x0, y0, cw, ch, sl = 0], m]) => {
        let s = 0, n = 0;
        for (let y0r = y0 + 2; y0r < y0 + ch - 2; y0r++) for (let x = x0 + 2; x < x0 + cw - 2; x++) {
          const y = y0r + Math.round(sl * (x - x0)), c = L(x, y), l = L(x - 1, y), r = L(x + 1, y), u = L(x, y - 1), d = L(x, y + 1);
          n++;
          if (m === 'lone') { const nb = [l, r, u, d]; s += Math.max(...nb) - Math.min(...nb) < 6 && Math.abs(c - (l + r + u + d) / 4) > 14 ? 1 : 0; }
          else if (m === 'hair') s += (l - c > 12 && r - c > 12 && Math.abs(l - r) < 8) || (u - c > 12 && d - c > 12 && Math.abs(u - d) < 8) ? 1 : 0;
          else if (m === 'grid') s += 4 * c * Math.sin((x + 0.5) * 2.1) * Math.sin((h - y - 0.5) * 2.1);
          else if (m === 'band') {
            const e = Math.abs(d - c) < 5 ? L(x, y + 2) : d;
            s += (c - u) * (c - e) > 0 && Math.min(Math.abs(c - u), Math.abs(c - e)) > 10 && Math.abs(c - l) < 5 && Math.abs(c - r) < 5 ? 1 : 0;
          }
          else s += Math.abs(c - u) > 12 && Math.abs(c - l) < 4 && Math.abs(c - r) < 4 ? 1 : 0;
        }
        return Math.abs(s / n);
      });
    }, CLASSES.filter((c) => c[1] === name));
    CLASSES.filter((c) => c[1] === name).forEach(([cls, , , m, bound], k) => {
      console.log(`${cls}: ${m} ${got[k].toFixed(4)} (bound ${bound}) ${got[k] <= bound ? 'ok' : 'FAIL'}`);
      if (!(got[k] <= bound)) process.exitCode = 1;
    });
  }
}

if (mode === 'pwallvideo') {
  // T1818: close along the leaning wall room's long wall with its shelves and candles, at a third of play speed, one slow slide and back; frames in <dir>
  const page = await probed(1366, 768, '?paint&manual&scale=0.75', []);
  await spot(page, [11.2, 0.9, 0.3], -1.5, -0.2);
  let n = 0;
  const rec = async (frames, o = {}) => {
    for (let i = 0; i < frames; i++) {
      await run(page, { ...o, n: 1 });
      await page.screenshot({ path: join(out, `f${String(n++).padStart(5, '0')}.jpg`), quality: 92 });
    }
  };
  await rec(15);
  await rec(240, { keys: ['KeyA'], dt: 1 / 90 });
  await rec(15);
  await rec(66, { keys: ['KeyE'], dt: 1 / 90 });
  await rec(30);
  await rec(66, { keys: ['KeyQ'], dt: 1 / 90 });
  await rec(15);
  await rec(150, { keys: ['KeyD'], dt: 1 / 90 });
  await rec(15);
  console.log('frames', n, 'seconds', (n / 30).toFixed(1));
}

// T1821: flicker in motion. Each frame at 60 a second of game time, every canvas pixel is carried back to the frame before by the known camera move (on
// the same surface point: same surface, anchor within two of his view's texels, else searched for nearby, else left out); the colour change no motion
// explains is its distance to the nearest of the 3 x 3 pixels there. Score: the share of carried pixels that change by more than 10 of 255, in %, over
// the run. `pflicker <dir> [walk,turn,slide]`; PROBE as pspot; MASKS=1 writes <dir>/<motion>-<frame>.png with the flickering pixels in red
const MOTIONS = {
  walk: { at: [[11.2, 0.9, 0.3], -1.5, -0.2], go: [[120, { strafe: -1 }]] },
  turn: { at: [[12.4, 3.1, 0.3], 0.15, -0.35], go: [[120, { yaw: 0.8 / 60 }]] },
  slide: { at: [[12, 1.2, 0.3], 0, -0.1], go: [[60, { slide: 1 }], [60, { slide: -1 }]] },
};
const flickerKit = (page) => page.evaluate(() => {
  const fl = (window.__fl = { prev: null });
  const b64 = (u) => { let s = ''; for (let i = 0; i < u.length; i += 0x8000) s += String.fromCharCode(...u.subarray(i, i + 0x8000)); return btoa(s); };
  // one game step with this intent, drawn; scored against the frame before when asked; mask: the canvas with the flickering pixels in red
  fl.step = (intent, dt, score, mask) => {
    const L = window.lost, g = L.game, R = L.renderer, gl = R.gl, P = R.strokes;
    g.step({ strafe: 0, fwd: 0, slide: 0, yaw: 0, pitch: 0, turn: false, ...intent }, dt);
    const fr = g.frame();
    R.paint(fr);
    if (!score) { fl.prev = null; return null; }
    const W = gl.drawingBufferWidth, H = gl.drawingBufferHeight, vw = P.w, vh = P.h;
    const c = new Uint8Array(4 * W * H), a = new Float32Array(4 * vw * vh);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
    gl.readPixels(0, 0, W, H, gl.RGBA, gl.UNSIGNED_BYTE, c);
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, P.fbo);
    gl.readBuffer(gl.COLOR_ATTACHMENT1);
    gl.readPixels(0, 0, vw, vh, gl.RGBA, gl.FLOAT, a);
    gl.readBuffer(gl.COLOR_ATTACHMENT0);
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, null);
    const cur = { c, a, pos: [...fr.pos], r: [...fr.r], u: [...fr.u], f: [...fr.f] }, prev = fl.prev;
    fl.prev = cur;
    if (!prev) return null;
    const m = Math.min(W, H), mv = Math.min(vw, vh), sx = vw / W, sy = vh / H, pa = prev.a, pc = prev.c;
    const dot = (p, q) => p[0] * q[0] + p[1] * q[1] + p[2] * q[2] + p[3] * q[3];
    let valid = 0, bad = 0, all = 0;
    const red = mask ? new Uint8Array(c) : null, d = [0, 0, 0, 0];
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
      all++;
      const tx = Math.floor((x + 0.5) * sx), ty = Math.floor((y + 0.5) * sy), ti = 4 * (ty * vw + tx), id = a[ti + 3], t = a[ti + 2];
      const ux = (2 * x + 1 - W) / m, uy = (2 * y + 1 - H) / m, l = Math.hypot(ux, uy, 1.3);
      for (let k = 0; k < 4; k++) {
        const rd = (ux * cur.r[k] + uy * cur.u[k] + 1.3 * cur.f[k]) / l;
        d[k] = id === 1 ? rd : cur.pos[k] + rd * t - prev.pos[k];
      }
      const z = dot(d, prev.f);
      if (z < 0.02) continue;
      let px = (dot(d, prev.r) / z * 1.3 * m + W) / 2 - 0.5, py = (dot(d, prev.u) / z * 1.3 * m + H) / 2 - 0.5;
      let qx = Math.floor((px + 0.5) * sx), qy = Math.floor((py + 0.5) * sy);
      if (qx < 0 || qy < 0 || qx >= vw || qy >= vh) continue;
      if (id !== 1) {
        // the same surface point: else the nearest texel of it within 5 (a face that moves in his slice as he slides)
        const tol = 2 * t / (0.65 * mv) + 0.005, ax = a[ti], ay = a[ti + 1];
        const off = (j) => (pa[j + 3] === id ? Math.hypot(pa[j] - ax, pa[j + 1] - ay) : 1e9);
        let best = off(4 * (qy * vw + qx)), bx = 0, by = 0;
        if (best > tol) for (let j = -5; j <= 5; j++) for (let i = -5; i <= 5; i++) {
          const X = qx + i, Y = qy + j;
          if (X < 0 || Y < 0 || X >= vw || Y >= vh) continue;
          const o = off(4 * (Y * vw + X));
          if (o < best) { best = o; bx = i; by = j; }
        }
        if (best > tol) continue;
        px += bx / sx; py += by / sy;
      } else if (pa[4 * (qy * vw + qx) + 3] !== 1) continue;
      const ix = Math.round(px), iy = Math.round(py);
      if (ix < 1 || iy < 1 || ix >= W - 1 || iy >= H - 1) continue;
      valid++;
      const ci = 4 * (y * W + x);
      let e = 1e9;
      for (let j = -1; j <= 1; j++) for (let i = -1; i <= 1; i++) {
        const pj = 4 * ((iy + j) * W + ix + i);
        e = Math.min(e, Math.abs(c[ci] - pc[pj]) + Math.abs(c[ci + 1] - pc[pj + 1]) + Math.abs(c[ci + 2] - pc[pj + 2]));
      }
      if (e > 30) { bad++; if (red) { red[ci] = 255; red[ci + 1] = 0; red[ci + 2] = 0; } }
    }
    return { valid, bad, all, W, H, mask: red && b64(red), prev: red && b64(pc), cur: red && b64(c) };
  };
});
const flicker = async (page, name, o = {}) => {
  const M = MOTIONS[name];
  await spot(page, ...M.at);
  await page.evaluate(() => window.__fl.step({}, 1 / 60, true, false));
  let n = 0, pct = 0, cover = 0;
  for (const [frames, intent] of M.go) for (let i = 0; i < frames; i++) {
    const keep = o.masks && i === frames >> 1;
    const r = await page.evaluate(({ intent, keep }) => window.__fl.step(intent, 1 / 60, true, keep), { intent, keep });
    n++; pct += (100 * r.bad) / Math.max(1, r.valid); cover += r.valid / r.all;
    if (r.mask) for (const [k, s] of [['', r.mask], ['-a', r.prev], ['-b', r.cur]]) {
      const { W, H } = r, px = Buffer.from(s, 'base64'), ppm = Buffer.alloc(3 * W * H);
      for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) for (let j = 0; j < 3; j++) ppm[3 * (y * W + x) + j] = px[4 * ((H - 1 - y) * W + x) + j];
      const f = join(out, `${name}-${n}${k}`);
      writeFileSync(f + '.ppm', Buffer.concat([Buffer.from(`P6 ${W} ${H} 255\n`), ppm]));
      execFileSync('ffmpeg', ['-v', 'error', '-y', '-i', f + '.ppm', f + '.png']);
      unlinkSync(f + '.ppm');
    }
  }
  return { score: pct / n, cover: (100 * cover) / n };
};
if (mode === 'pbench') {
  // T1821: the painting's ms a frame, no vsync, 1366x768 at scale 0.75: at rest and sliding back and forth (ghosts and new paint on), at the sfps spots
  const page = await open(1366, 768, '?paint&manual&scale=0.75');
  for (const [name, room] of [['wall', 0], ['ring', 1], ['lamp', 2]]) {
    console.log(name, await page.evaluate((room) => {
      const L = window.lost, g = L.game, gl = L.renderer.gl, px = new Uint8Array(4);
      g.place(room); g.cam.pos[3] = [0.9, 1.6, 1.4][room]; g.wl = g.cam.pos[3];
      const ms = (slide) => {
        let best = 1e9;
        for (let b = 0; b < 6; b++) {
          const t = performance.now();
          for (let i = 0; i < 10; i++) {
            g.step({ strafe: 0, fwd: 0, slide: slide * (b % 2 ? 1 : -1), yaw: 0, pitch: 0, turn: false }, slide ? 1 / 60 : 0);
            L.renderer.paint(g.frame()); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px);
          }
          best = Math.min(best, (performance.now() - t) / 10);
        }
        return best.toFixed(1);
      };
      return `rest ${ms(0)} ms, sliding ${ms(1)} ms`;
    }, room));
  }
}

if (mode === 'pbend') {
  // T1855: ?m=stakep, a stake driven where he stands, looking down at it: at rest two frames a second apart are equal pixel for pixel;
  // while the rest slides ana the far (upper) half of the picture changes and a 40 px patch at the stake's foot does not (by over 4 levels: the light there still moves by a level or two). Exit 1 otherwise
  const page = await open(1366, 768, '?m=stakep&manual&scale=0.75');
  await page.waitForFunction(() => window.lost.renderer.ghosts.ready(), null, { timeout: 60000 });
  await run(page, { set: { did: true }, n: 0 });
  await page.evaluate(() => { window.lost.game.cam.pitch = -1; });
  await run(page, { n: 1, keys: ['KeyF'] });
  await run(page, { n: 45 });
  // the canvas now, kept in the page; the stake's foot on it (y up)
  const grab = (name) => page.evaluate((name) => {
    const L = window.lost, gl = L.renderer.gl, { drawingBufferWidth: w, drawingBufferHeight: h } = gl, a = new Uint8Array(4 * w * h);
    L.frame(0); gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, a);
    (window.__px ??= {})[name] = a;
    const fr = L.game.frame(), s = L.game.stake, d = [0, 1, 2, 3].map((i) => [s[0], 0, s[2] + 0.2, s[3]][i] - fr.pos[i]), dot = (u, v) => u.reduce((t, x, i) => t + x * v[i], 0);
    const z = dot(d, fr.f), m = Math.min(w, h);
    return { w, h, foot: [Math.round((dot(d, fr.r) / z * 1.3 * m + w) / 2), Math.round((dot(d, fr.u) / z * 1.3 * m + h) / 2)] };
  }, name);
  const diff = (a, b, foot) => page.evaluate(({ a, b, foot }) => {
    const A = window.__px[a], B = window.__px[b], gl = window.lost.renderer.gl, { drawingBufferWidth: w, drawingBufferHeight: h } = gl;
    let all = 0, far = 0, patch = 0, worst = 0;
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const i = 4 * (y * w + x), dv = Math.max(Math.abs(A[i] - B[i]), Math.abs(A[i + 1] - B[i + 1]), Math.abs(A[i + 2] - B[i + 2]));
      if (dv) all++;
      if (y >= h / 2 && dv > 4) far++;
      if (Math.abs(x - foot[0]) < 20 && Math.abs(y - foot[1]) < 20) { worst = Math.max(worst, dv); if (dv > 4) patch++; }
    }
    return { all, far: far / (w * h / 2), patch, worst };
  }, { a, b, foot });
  const r0 = await grab('a');
  await page.screenshot({ path: join(out, 'pbend-rest.png') });
  await run(page, { n: 30 });
  await grab('b');
  await run(page, { n: 15, keys: ['KeyE'] });
  await grab('c');
  await page.screenshot({ path: join(out, 'pbend-slide.png') });
  const rest = await diff('a', 'b', r0.foot), slide = await diff('a', 'c', r0.foot);
  const wb = await page.evaluate(() => [window.lost.game.stake[3], window.lost.game.wb]);
  console.log(`pbend: ${r0.w}x${r0.h}, the stake's foot at ${r0.foot} (y up); at rest, 1 s apart: ${rest.all} pixels differ`);
  console.log(`pbend: the rest slid ${(wb[1] - wb[0]).toFixed(2)} in 0.5 s: ${(100 * slide.far).toFixed(1)} % of the far half changed by over 4 levels; the 40 px patch at the stake's foot (the floor 0.2 before it): ${slide.patch} pixels (${slide.worst} levels at most)`);
  if (rest.all || slide.far < 0.4 || slide.patch) { console.error('pbend: FAIL (at rest 0 pixels; sliding, over 4 levels: far half 40 %, patch 0 pixels)'); process.exitCode = 1; }
}

if (mode === 'pflicker') {
  // fails above a third of the scores before T1821 (walk 1.909, turn 2.044, slide 0.587)
  const BOUND = { walk: 0.636, turn: 0.681, slide: 0.196 };
  const page = await probed(1366, 768, '?paint&manual&scale=0.75', JSON.parse(process.env.PROBE ?? '[]'));
  await flickerKit(page);
  for (const name of (process.argv[4] ?? 'walk,turn,slide').split(',')) {
    const r = await flicker(page, name, { masks: !!process.env.MASKS });
    const ok = r.score <= BOUND[name];
    console.log(`${name}: flicker ${r.score.toFixed(3)} % of carried pixels a frame (${r.cover.toFixed(0)} % of the canvas carried; bound ${BOUND[name]}) ${ok ? 'ok' : 'FAIL'}`);
    if (!ok) process.exitCode = 1;
  }
}

if (mode === 'pflickervideo') {
  // T1821: 60 frames a second of game time in <dir>: along a wall, a turn of the view, toward a wall, a slow slide, a fast slide back (each from its own spot)
  const page = await probed(1366, 768, '?paint&manual&scale=0.75', []);
  await flickerKit(page);
  let n = 0;
  const rec = async (frames, intent = {}) => {
    for (let i = 0; i < frames; i++) {
      await page.evaluate((intent) => window.__fl.step(intent, 1 / 60, false, false), intent);
      await page.screenshot({ path: join(out, `f${String(n++).padStart(5, '0')}.jpg`), quality: 92 });
    }
  };
  await spot(page, [11.2, 0.9, 0.3], -1.5, -0.2);
  await rec(30); await rec(240, { strafe: -1 }); await rec(30);
  await spot(page, [12.4, 3.1, 0.3], 0.15, -0.35);
  await rec(30); await rec(300, { yaw: 0.5 / 60 }); await rec(30);
  await spot(page, [12, 1.2, 0.3], 0, -0.1);
  await rec(30); await rec(150, { fwd: 1 }); await rec(30);
  await spot(page, [12, 1.2, 0.3], 0, -0.1);
  await rec(30); await rec(240, { slide: 0.3 }); await rec(60); await rec(72, { slide: -1 }); await rec(78);
  console.log('frames', n, 'seconds', (n / 60).toFixed(1));
}

if (mode === 'pcrop') {
  // `pcrop <dir> <view> [t]`: one view of the painting as the page plays it (1366x768, scale 0.75)
  const page = await open(1366, 768, `?paint&t=${process.argv[5] ?? 1}&manual&scale=0.75`);
  await page.addStyleTag({ content: '#foot { visibility: hidden }' });
  await run(page, { set: { did: true } });
  await sview(page, process.argv[4]);
  await page.screenshot({ path: join(out, `${process.argv[4]}-${process.argv[5] ?? 1}.png`) });
  await page.close();
}

if (mode === 'evidence') {
  // one view, w and steps: `evidence <dir> <prefix> [view]`
  const page = await open(1366, 768, '?manual&scale=1');
  await run(page, { set: { did: true } });
  await view(page, process.argv[5] ?? 'body');
  await page.screenshot({ path: join(out, `${process.argv[4] ?? 'after'}.png`) });
  await page.close();
}

if (mode === 'fps') {
  // the hall is measured once the creature stands in his slice, seen from the gallery
  for (const room of [0, 3]) {
    const page = await open(1366, 768, `?fps&room=${room}${process.argv[3] ? `&scale=${process.argv[3]}` : ''}`);
    // `fps <scale> ghosts`: the ghost slices held on
    if (process.argv[4] === 'ghosts') await page.evaluate(() => { window.lost.game.ghostAlways = true; });
    await page.mouse.click(600, 300);
    if (room === 3) { await page.keyboard.down('KeyA'); await page.waitForTimeout(600); await page.keyboard.up('KeyA'); }
    await page.waitForTimeout(room === 3 ? 14000 : 8000);
    console.log(`room ${room}:`, await page.evaluate(() => {
      const r = window.lost.renderer, c = document.getElementById('view');
      return `${r.fps.toFixed(0)} fps at scale ${r.scale.toFixed(2)} (${c.width}x${c.height})`;
    }), await page.evaluate(() => {
      const gl = document.createElement('canvas').getContext('webgl2');
      return gl.getParameter(gl.getExtension('WEBGL_debug_renderer_info').UNMASKED_RENDERER_WEBGL);
    }));
    await page.close();
  }
}

if (mode === 'sfps') {
  // the slant room (T1807), real clock: each beat at rest, then sliding back and forth (the ghosts on); fps sampled every 0.4 s
  // `sfps <scale> paint`: the living painting (T1808)
  const page = await open(1366, 768, `?${process.argv[4] === 'paint' ? 'paint' : 'slant'}&fps&scale=${process.argv[3] ?? 0.75}`);
  await page.mouse.click(600, 300);
  const fps = () => page.evaluate(() => window.lost.renderer.fps);
  const sample = async (ms) => { const v = []; for (let t = 0; t < ms; t += 400) { await page.waitForTimeout(400); v.push(await fps()); } return v; };
  const mean = (v) => (v.reduce((a, b) => a + b, 0) / v.length).toFixed(1) + ` (min ${Math.min(...v).toFixed(0)})`;
  for (const [name, room] of [['wall', 0], ['ring', 1], ['lamp', 2]]) {
    await page.evaluate((r) => { window.lost.game.place(r); window.lost.game.cam.pos[3] = [0.9, 1.6, 1.4][r]; }, room);
    await page.waitForTimeout(1500);
    const rest = await sample(3200);
    const slide = [];
    for (const k of ['KeyE', 'KeyQ', 'KeyE', 'KeyQ']) { await page.keyboard.down(k); slide.push(...(await sample(1200)).slice(1)); await page.keyboard.up(k); }
    console.log(`${name}: rest ${mean(rest)} fps, sliding ${mean(slide)} fps`);
  }
}

if (mode === 'live') {
  // the real page on the real clock: wake, slide, walk on, mute; nothing plays (--mute-audio)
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
    return `room ${L.game.room}, asleep ${document.body.classList.contains('asleep')}, ask "${document.body.dataset.ask}", sound ${level}`;
  });
  const hold = async (key, ms) => { await page.keyboard.down(key); await page.waitForTimeout(ms); await page.keyboard.up(key); };
  console.log('before a gesture:', await state());
  await page.mouse.move(600, 300); await page.mouse.down(); await page.mouse.move(700, 300, { steps: 5 }); await page.mouse.move(600, 300, { steps: 5 }); await page.mouse.up();
  console.log('after a drag:', await state());
  await hold('KeyE', 1500);
  await hold('KeyW', 4200);
  console.log('after E then W:', await state());
  await page.keyboard.press('KeyM');
  console.log('muted by M:', await state());
}

if (mode === 'load') {
  // the page stays free while the driver compiles: no main-thread task over 200 ms, a first frame within 3 s, a bounded fragment shader
  // the pilot, then the slant room (T1807), the painted room, every mechanic demo (T1829: the stubs too), the house in both looks (T1854)
  const { DEMOS } = await import('../src/lost/demos.ts');
  for (const query of ['', '?slant', '?paint', ...DEMOS.map((d) => `?m=${d.id}`), '?house', '?house&look=plain']) {
    const page = await browser.newPage({ viewport: { width: 1366, height: 768 } });
    await page.addInitScript(() => {
      const P = WebGL2RenderingContext.prototype, M = (window.__load = { long: [], first: 0, frag: 0 });
      new PerformanceObserver((l) => { for (const e of l.getEntries()) M.long.push(e.duration); }).observe({ type: 'longtask', buffered: true });
      const src = P.shaderSource, draw = P.drawArrays;
      P.shaderSource = function (sh, s) { M.frag = Math.max(M.frag, s.length); return src.call(this, sh, s); };
      // the place's own first frame, not the loading still (T1877): one frame late at most
      P.drawArrays = function (...a) { M.first ||= document.body.classList.contains('loading') ? 0 : performance.now(); return draw.apply(this, a); };
    });
    await page.goto(base + query);
    await page.waitForFunction(() => window.__load.first > 0, null, { timeout: 30000 });
    await page.waitForTimeout(1000);
    const m = await page.evaluate(() => window.__load), longest = Math.max(0, ...m.long);
    console.log(`load${query}: longest main-thread task ${longest.toFixed(0)} ms, first frame ${m.first.toFixed(0)} ms, fragment shader ${m.frag} bytes`);
    if (longest > 200 || m.first > 3000) console.log('load: over the 200 ms task or 3000 ms first-frame mark');
    if (m.frag > 56000) { console.error('load: FAIL (limit 56000 bytes)'); process.exitCode = 1; }
    await page.close();
  }
}
if (mode === 'open') {
  // `open <dir> [query...]` (T1877): the house opens without freezing; longest block (long task or frame gap) under 250 ms, a canvas frame within 1 s, until every pass is linked
  for (const query of process.argv.length > 4 ? process.argv.slice(4) : ['?house', '?house&look=plain']) {
    const page = await browser.newPage({ viewport: { width: 1366, height: 768 } });
    page.on('pageerror', (e) => { console.error('page error:', e.message); process.exitCode = 1; });
    await page.addInitScript(() => {
      const M = (window.__open = { long: 0, gap: 0, first: 0, slow: {} });
      new PerformanceObserver((l) => { for (const e of l.getEntries()) M.long = Math.max(M.long, e.duration); }).observe({ type: 'longtask', buffered: true });
      let last = performance.now();
      const tick = (now) => { M.gap = Math.max(M.gap, now - last); last = now; requestAnimationFrame(tick); };
      requestAnimationFrame(tick);
      // every GL call timed: the slowest of each name, so a blocking one is named
      const P = WebGL2RenderingContext.prototype;
      for (const k of Object.getOwnPropertyNames(P)) {
        const f = Object.getOwnPropertyDescriptor(P, k).value;
        if (typeof f !== 'function' || k === 'constructor') continue;
        P[k] = function (...a) {
          const t = performance.now(), r = f.apply(this, a), ms = performance.now() - t;
          if (ms > (M.slow[k] ?? 20)) M.slow[k] = ms;
          if (k === 'drawArrays') M.first ||= performance.now();
          return r;
        };
      }
    });
    await page.goto(base + query);
    await page.waitForFunction(() => window.lost?.renderer.ready() && window.lost.renderer.ghosts.ready(), null, { timeout: 120000, polling: 100 });
    const done = await page.evaluate(() => performance.now());
    await page.waitForTimeout(1000);
    const m = await page.evaluate(() => window.__open), block = Math.max(m.long, m.gap);
    const slow = Object.entries(m.slow).sort((a, b) => b[1] - a[1]).map(([k, v]) => `${k} ${v.toFixed(0)}`).join(', ') || 'none';
    console.log(`open${query}: longest block ${block.toFixed(0)} ms (task ${m.long.toFixed(0)}, frame gap ${m.gap.toFixed(0)}), first frame ${m.first.toFixed(0)} ms, all passes ${done.toFixed(0)} ms, slow GL calls: ${slow}, load ${loadavg()[0].toFixed(2)}`);
    if (block > 250 || m.first > 1000) console.log('open: over the 250 ms block or 1000 ms first-frame mark');
    if (!m.first) { console.error('open: FAIL, no canvas frame'); process.exitCode = 1; }
    await page.close();
  }
}
if (mode === 'bench') {
  // ms a frame, no vsync: the cell, the hall with the creature far along w, the hall with it in his slice
  const page = await open(1366, 768, `?manual&scale=${process.argv[3] ?? 0.75}`);
  if (process.argv[4] === 'ghosts') await page.evaluate(() => { window.lost.game.ghostAlways = true; });
  const time = () => page.evaluate(() => {
    const L = window.lost, gl = document.getElementById('view').getContext('webgl2'), px = new Uint8Array(4);
    const once = () => { L.frame(0); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); };
    once();
    let best = 1e9;
    for (let b = 0; b < 8; b++) {
      const t = performance.now();
      for (let i = 0; i < 8; i++) once();
      best = Math.min(best, (performance.now() - t) / 8);
    }
    return best.toFixed(1) + ` ms, parts ${L.game.frame().bones.parts}, bones ${L.game.frame().bones.n}, haze ${L.game.frame().bones.hn}`;
  });
  await run(page, { set: { did: true } });
  await view(page, 'cell'); console.log('cell', await time());
  await run(page, { set: { room: 3 }, n: 18, keys: ['KeyA'] }); await run(page, { n: 24, keys: ['KeyS'] }); await run(page, { n: 1, set: { pres: 5 } });
  console.log('hall, creature far', await time());
  await view(page, 'gallery'); console.log('gallery, in his slice', await time());
  await view(page, 'near'); console.log('near', await time());
  await view(page, 'turned'); console.log('turned', await time());
}

/** A path's ms a frame (no vsync, at rest and along it), then the path on the virtual clock at 30 frames a second, 15 s from frame `from` filmed to `file`; `stills` at 0, 7 and 14 s. */
async function film(page, frames, file, from = 0, stills = []) {
  const dt = 1 / 30;
  // the timing first, on a fresh page, its ghosts compiled; then the film on a new load
  await page.waitForFunction(() => { window.lost.frame(0); return window.lost.renderer.ready() && window.lost.renderer.ghosts.ready(); }, null, { timeout: 60000, polling: 100 });
  await run(page, { set: { did: true }, n: 0 });
  const load = loadavg()[0];
  const [rest, along] = await page.evaluate(({ frames, dt }) => {
    const L = window.lost, gl = L.renderer.gl, px = new Uint8Array(4);
    const once = (h, d) => { L.frame(d, h); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); };
    once({}, 0);
    let best = 1e9;
    for (let b = 0; b < 8; b++) {
      const t = performance.now();
      for (let i = 0; i < 8; i++) once({}, 0);
      best = Math.min(best, (performance.now() - t) / 8);
    }
    const t = performance.now();
    for (const h of frames) once(h, dt);
    return [best, (performance.now() - t) / frames.length];
  }, { frames, dt });
  await page.reload();
  await page.waitForFunction(() => window.lost?.renderer.ready(), null, { timeout: 60000 });
  const tmp = mkdtempSync(join(tmpdir(), 'fourd-demo-'));
  await run(page, { set: { did: true }, n: 0 });
  const step = (holds) => page.evaluate(({ holds, dt }) => { for (const h of holds) window.lost.frame(dt, h); }, { holds, dt });
  await step(frames.slice(0, from));
  for (let i = 0; i < 450; i++) {
    await step([frames[from + i] ?? {}]);
    await page.screenshot({ path: join(tmp, `f${String(i).padStart(5, '0')}.jpg`), quality: 92 });
    const still = stills[[0, 210, 420].indexOf(i)];
    if (still) await page.screenshot({ path: still });
  }
  await step(frames.slice(from + 450));
  const end = await page.evaluate(() => { const g = window.lost.game; return { out: g.out, caught: g.caught, at: g.cam.pos.map((x) => +x.toFixed(2)) }; });
  execFileSync('nice', ['-n', '19', 'ffmpeg', '-y', '-loglevel', 'error', '-framerate', '30', '-i', join(tmp, 'f%05d.jpg'), '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '23', '-movflags', '+faststart', file]);
  rmSync(tmp, { recursive: true });
  return { rest, along, load, end };
}
/** A path as one held intent a frame at 30 frames a second. */
const holds = (path) => {
  const frames = [];
  for (const [secs, hold] of path) for (let t = 0; t < secs - 1e-9; t += 1 / 30) frames.push(hold);
  return frames;
};

if (mode === 'demo') {
  // T1829: a demo's ms a frame, no vsync, at rest and along its bot path; then the path on the virtual clock at 30 frames a second, the first 15 s filmed to <dir>/<id>.mp4
  // exit 1 when the path does not end out, on a page or console error; over 12 ms a frame only prints
  const id = process.argv[3], FLOOR = 12, dt = 1 / 30;
  const page = await open(1366, 768, `?m=${id}&manual&scale=0.75`);
  page.on('console', (m) => { if (m.type() === 'error') process.exitCode = 1; });
  const path = await page.evaluate(() => window.lost.demo?.path);
  if (!path) { console.error(`demo: no demo "${id}"`); process.exitCode = 1; } else {
    const frames = holds(path);
    const { rest, along, load, end } = await film(page, frames, join(out, `${id}.mp4`));
    console.log(`demo ${id}: ${frames.length} frames (${(frames.length * dt).toFixed(1)} s), out ${end.out}, caught ${end.caught}, at ${end.at}; video ${join(out, `${id}.mp4`)}`);
    console.log(`demo ${id}: ${rest.toFixed(1)} ms a frame at rest, ${along.toFixed(1)} ms along the path (1366x768, scale 0.75, no vsync), load ${load.toFixed(2)}`);
    if (!end.out) { console.error(`demo ${id}: FAIL, the path does not end out`); process.exitCode = 1; }
    if (Math.max(rest, along) > FLOOR) console.log(`demo ${id}: over ${FLOOR} ms a frame`);
  }
}

if (mode === 'walk') {
  // T1854: `walk <query> <dir> <tag> [mark]`: the page's own path filmed 15 s from its mark (a shorter path holds its last frame), stills <tag>-1..3.png at 0, 7, 14 s
  // exit 1 when the path does not end out, on a page or console error; over 15.5 ms a frame only prints
  const [query, , tag = 'after', mark] = process.argv.slice(3), FLOOR = 15.5, dt = 1 / 30;
  const page = await open(1366, 768, `?${query}&manual&scale=0.75`);
  page.on('console', (m) => { if (m.type() === 'error') process.exitCode = 1; });
  const d = await page.evaluate(() => window.lost.demo && { path: window.lost.demo.path, marks: window.lost.demo.marks ?? {} });
  const at = mark === undefined ? 0 : d?.marks[mark];
  if (!d || at === undefined) { console.error(`walk: no path${d ? ` or no mark "${mark}"` : ''} on ?${query}`); process.exitCode = 1; } else {
    const frames = holds(d.path), from = Math.round(at / dt), file = join(out, `${tag}.mp4`);
    const { rest, along, load, end } = await film(page, frames, file, from, [1, 2, 3].map((n) => join(out, `${tag}-${n}.png`)));
    console.log(`walk ${query}: ${frames.length} frames (${(frames.length * dt).toFixed(1)} s), filmed from ${(from * dt).toFixed(1)} s, out ${end.out}, at ${end.at}; video ${file}`);
    console.log(`walk ${query}: ${rest.toFixed(1)} ms a frame at rest, ${along.toFixed(1)} ms along the path (1366x768, scale 0.75, no vsync), load ${load.toFixed(2)}`);
    if (!end.out) { console.error(`walk ${query}: FAIL, the path does not end out`); process.exitCode = 1; }
    if (Math.max(rest, along) > FLOOR) console.log(`walk ${query}: over ${FLOOR} ms a frame`);
  }
}

if (mode === 'stations') {
  // T1878: a still at each station of the house as he is put there, 30 frames on, painted and plain, the words hidden
  const [tag = 'after', rooms = 'sea,2,4'] = process.argv.slice(4);
  for (const [look, query] of [['paint', '?house'], ['plain', '?house&look=plain']]) for (const room of rooms.split(',')) {
    const page = await open(1366, 768, `${query}&room=${room === 'sea' ? 0 : room}&manual&scale=0.75`);
    await page.waitForFunction(() => window.lost.renderer.ghosts.ready(), null, { timeout: 60000 });
    await page.addStyleTag({ content: '#foot, #say { visibility: hidden }' });
    // `sea`: from the landing, turned to the sea and looking down on it
    await run(page, room === 'sea' ? { set: { did: true, room: 0 }, n: 30, yaw: 4, pitch: 0.6 } : { set: { did: true }, n: 30 });
    await page.screenshot({ path: join(out, `${tag}-${look}-${room}.png`) });
    await page.close();
  }
}

if (mode === 'hread') {
  // T1859: does flight A read? his eye on the terrace 3 behind its foot, the stake at its foot, the rest slid 2 (all 16 treads in his slice);
  // per tread a 5 x 5 px patch at its top's middle and at its riser's: it reads when their means differ by 12 of 255 in a channel. Exit 1 under 10 of 16 painted
  const { FLIGHT_A, TREADS, RUN, RISE } = await import('../src/lost/house/plan.ts');
  const [fx, fy, fz] = FLIGHT_A.foot, count = {};
  for (const [look, query] of [['plain', '?house&look=plain'], ['paint', '?house']]) {
    const page = await open(1366, 768, `${query}&manual&scale=0.75`);
    await page.waitForFunction(() => window.lost.renderer.ghosts.ready(), null, { timeout: 60000 });
    await page.addStyleTag({ content: '#foot, #say { visibility: hidden }' });
    await run(page, { set: { did: true }, n: 0 });
    await page.evaluate(({ fx, fy, fz }) => {
      const g = window.lost.game;
      g.place(1);
      g.cam.pos = [fx - 0.22, fy + 0.25 + 1.6, fz, 0]; g.feet = fy + 0.25; g.wb = 0;
    }, { fx, fy, fz });
    await run(page, { n: 1, keys: ['KeyF'] });
    await page.evaluate(({ fx, fy, fz }) => {
      const g = window.lost.game;
      g.wb = 2;
      g.cam.pos = [fx + 3, fy + 1.6, fz, g.slice()(fx + 3, fz)]; g.feet = fy;
      g.cam.yaw(-Math.PI / 2);
    }, { fx, fy, fz });
    await run(page, { n: 60 });
    const r = await page.evaluate(({ fx, fy, fz, TREADS, RUN, RISE }) => {
      const L = window.lost, gl = L.renderer.gl, { drawingBufferWidth: w, drawingBufferHeight: h } = gl, a = new Uint8Array(4 * w * h);
      L.frame(0); gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, a);
      const fr = L.game.frame(), dot = (u, v) => u.reduce((t, x, i) => t + x * v[i], 0), m = Math.min(w, h);
      // a patch's mean colour about a point of the world (y up, as the shader's)
      const mean = (p) => {
        const d = [0, 1, 2, 3].map((i) => [...p, fr.pos[3]][i] - fr.pos[i]), z = dot(d, fr.f);
        const cx = Math.round((dot(d, fr.r) / z * 1.3 * m + w) / 2), cy = Math.round((dot(d, fr.u) / z * 1.3 * m + h) / 2), c = [0, 0, 0];
        for (let y = cy - 2; y <= cy + 2; y++) for (let x = cx - 2; x <= cx + 2; x++) for (let k = 0; k < 3; k++) c[k] += a[4 * (y * w + x) + k] / 25;
        return c;
      };
      const diffs = [];
      for (let i = 0; i < TREADS; i++) {
        const top = mean([fx - (i + 0.5) * RUN, fy + (i + 1) * RISE, fz]), riser = mean([fx - i * RUN, fy + (i + 0.5) * RISE, fz]);
        diffs.push(Math.round(Math.max(...top.map((c, k) => Math.abs(c - riser[k])))));
      }
      return { diffs, whole: L.game.stake && L.game.wb };
    }, { fx, fy, fz, TREADS, RUN, RISE });
    await page.screenshot({ path: join(out, `hread-${look}.png`) });
    count[look] = r.diffs.filter((d) => d >= 12).length;
    console.log(`hread ${look}: ${count[look]} of ${TREADS} treads read (top against riser, levels: ${r.diffs.join(' ')}); the rest slid to ${r.whole}`);
    await page.close();
  }
  if (!(count.paint >= 10)) { console.error('hread: FAIL, under 10 of 16 treads read painted'); process.exitCode = 1; }
}

if (mode === 'bend') {
  // T1830: the bent slice's proof room at one spot before the leaning wall: at k 0 it is the slant room (mean difference under 1/255);
  // at k 0.4 the wall's edge stands within 8 px of the column bend.ts predicts; ms a frame at k 0, 0.4, 1. Exit 1 on a miss or over 12 ms at k 0 or 0.4
  const { bowl } = await import('../src/lost/bend.ts');
  const { XC, A_Z, A_T, edgeA } = await import('../src/lost/slant.ts');
  const { KMAX } = await import('../src/lost/demos/bend.ts');
  const AT = [XC, 1.2, 1], FACE = A_Z - A_T, Y = 1, FLOOR = 12;
  const at = (page, k) => page.evaluate(({ AT, k }) => {
    const L = window.lost, g = L.game;
    g.place(0);
    [g.cam.pos[0], g.cam.pos[2], g.cam.pos[3]] = AT;
    if (k !== null) g.k = k;
    L.frame(0);
  }, { AT, k });
  // the canvas's pixels right after a frame, bottom row first
  const pixels = (page) => page.evaluate(() => {
    const L = window.lost, gl = L.renderer.gl, c = L.renderer.canvas;
    L.frame(0);
    const px = new Uint8Array(c.width * c.height * 4);
    gl.readPixels(0, 0, c.width, c.height, gl.RGBA, gl.UNSIGNED_BYTE, px);
    let s = '';
    for (let i = 0; i < px.length; i += 0x8000) s += String.fromCharCode(...px.subarray(i, i + 0x8000));
    return { w: c.width, h: c.height, b64: btoa(s) };
  }).then((r) => ({ ...r, px: Buffer.from(r.b64, 'base64') }));
  const hide = (page) => page.addStyleTag({ content: '#foot, #say { visibility: hidden }' });
  const slant = await open(1366, 768, '?slant&manual&scale=0.75'), bent = await open(1366, 768, '?m=bend&manual&scale=0.75');
  await hide(slant); await hide(bent);
  await at(slant, null); await at(bent, 0);
  const a = await pixels(slant), b = await pixels(bent);
  let diff = 0, n = 0;
  for (let i = 0; i < a.px.length; i += 4) for (let c = 0; c < 3; c++) { diff += Math.abs(a.px[i + c] - b.px[i + c]); n++; }
  const mean = diff / n;
  await bent.screenshot({ path: join(out, 'bend-0.png') });
  console.log(`bend: k 0 against ?slant, mean difference ${mean.toFixed(3)} of 255 (${a.w}x${a.h})`);
  if (a.w !== b.w || mean >= 1) { console.error('bend: FAIL, k 0 is not the slant room'); process.exitCode = 1; }
  // the edge: where x = edgeA(w) on the bowl, on the wall's face; projected as the view does, uv = (2 fc - res) / min(res) along (uv, 1.3)
  const s = bowl(AT[0], AT[1], AT[2], KMAX);
  let lo = XC - 3, hi = XC + 3;
  for (let i = 0; i < 60; i++) { const m = (lo + hi) / 2; if (m < edgeA(s(m, FACE))) lo = m; else hi = m; }
  const xe = (lo + hi) / 2, col = (u) => (u * Math.min(b.w, b.h) + b.w) / 2;
  const want = col(1.3 * (xe - AT[0]) / (FACE - AT[1])), row = Math.round((1.3 * (Y - 1.6) / (FACE - AT[1]) * Math.min(b.w, b.h) + b.h) / 2);
  await at(bent, KMAX);
  await bent.screenshot({ path: join(out, 'bend-04.png') });
  // the measure: the same page's shader drawing only the wall's face (its normal toward him), white
  const probe = await browser.newPage({ viewport: { width: 1366, height: 768 } });
  await probe.addInitScript((face) => {
    const P = WebGL2RenderingContext.prototype, src = P.shaderSource;
    P.shaderSource = function (sh, s) { return src.call(this, sh, s.includes('SW(') ? s.replace('o = vec4(col, 1.);', `o = vec4(vec3(s.kind == 1 && abs(p.z - ${face}) < .02 && n.z < -.7 ? 1. : 0.), 1.);`) : s); };
  }, FACE.toFixed(4));
  await probe.goto(base + '?m=bend&manual&scale=0.75');
  await probe.waitForFunction(() => window.lost?.renderer.ready(), null, { timeout: 60000 });
  await at(probe, KMAX);
  const m = await pixels(probe);
  // the longest white run on the row, its left end
  let best = [0, -1], start = -1;
  for (let x = 0; x <= m.w; x++) {
    const white = x < m.w && m.px[(row * m.w + x) * 4] > 127;
    if (white && start < 0) start = x;
    if (!white && start >= 0) { if (x - start > best[1] - best[0]) best = [start, x]; start = -1; }
  }
  const got = best[0], miss = Math.abs(got - want) * 1366 / m.w;
  console.log(`bend: at k ${KMAX} the leaning wall's edge at column ${got}, predicted ${want.toFixed(1)} (x ${xe.toFixed(3)}, w ${s(xe, FACE).toFixed(3)}); miss ${miss.toFixed(1)} px of 1366, the face ${best[1] - best[0]} px wide`);
  if (!(best[1] > best[0]) || miss > 8) { console.error('bend: FAIL, the edge is not where bend.ts puts it'); process.exitCode = 1; }
  await probe.close();
  // ms a frame, no vsync, at rest
  const load = loadavg()[0];
  for (const k of [0, KMAX, 1]) {
    await at(bent, k);
    const ms = await bent.evaluate(() => {
      const L = window.lost, gl = L.renderer.gl, px = new Uint8Array(4);
      const once = () => { L.frame(0); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); };
      once();
      let best = 1e9;
      for (let b = 0; b < 8; b++) {
        const t = performance.now();
        for (let i = 0; i < 8; i++) once();
        best = Math.min(best, (performance.now() - t) / 8);
      }
      return best;
    });
    console.log(`bend: k ${k}: ${ms.toFixed(1)} ms a frame (1366x768, scale 0.75, no vsync), load ${load.toFixed(2)}`);
    if (k < 1 && ms > FLOOR) console.log(`bend: over ${FLOOR} ms a frame at k ${k}`);
  }
}

if (mode === 'menu') {
  // T1829: the demos' menu and one demo page (`menu <dir> [id]`, default the stake) at five widths; exit 1 on a side scroll
  const id = process.argv[4] ?? 'stake';
  const side = async (page, name) => {
    await page.screenshot({ path: join(out, `${name}.png`), fullPage: name.startsWith('menu') });
    const [sw, cw] = await page.evaluate(() => [document.documentElement.scrollWidth, document.documentElement.clientWidth]);
    console.log(`${name}: scroll width ${sw}, width ${cw}`);
    if (sw > cw) { console.error(`${name}: FAIL, side scroll`); process.exitCode = 1; }
  };
  for (const [w, h] of [[400, 860], [768, 1024], [1366, 768], [1920, 1080], [2560, 1440]]) {
    const menu = await browser.newPage({ viewport: { width: w, height: h }, hasTouch: w < 800, isMobile: w < 800 });
    menu.on('pageerror', (e) => { console.error('page error:', e.message); process.exitCode = 1; });
    await menu.goto(base + 'demos.html');
    await menu.evaluate(() => document.fonts.ready);
    await side(menu, `menu-${w}`);
    await menu.close();
    const page = await open(w, h, `?m=${id}&manual&scale=${Math.min(1, 960 / w)}`);
    await run(page, { n: 1 });
    await side(page, `demo-${w}`);
    await page.close();
  }
}

// he stands in the gallery, it has come to his slice and faces him: `slices` holds it at 8 offsets along w, `turn` turns his slice in 8 steps
const SLICES = [-0.3, 0, 0.2, 0.35, 0.5, 0.7, 1, 1.25];
if (mode === 'slices' || mode === 'turn') {
  const page = await open(960, 540, '?manual&scale=1');
  await page.addStyleTag({ content: '#foot { visibility: hidden }' });
  await run(page, { set: { did: true } });
  await run(page, { set: { room: 3 }, n: 17, keys: ['KeyA'] });
  await run(page, { n: 10, keys: ['KeyS'] });
  await run(page, { n: 420 });
  await run(page, { n: 6, pitch: 0.35 });
  for (let i = 0; i < 8; i++) {
    await run(page, { set: mode === 'turn' ? { swing: i / 7 } : { pres: SLICES[i] }, n: 1, dt: 1e-4, keys: mode === 'turn' ? ['KeyR'] : [] });
    await page.screenshot({ path: join(out, `${mode}-${i}.png`) });
  }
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
  const state = () => page.evaluate(() => { const g = window.lost.game; return { met: g.creature.met, caught: g.caught, w: g.cam.pos[3], room: g.room }; });
  // the cell, painted: the torn vault, and the sky as he slides along w
  await rec(45, { set: { room: 0, did: true } });
  await rec(24, { pitch: -1.5 });
  await rec(50);
  await rec(42, { keys: ['KeyE'] });
  await rec(30);
  await rec(24, { pitch: 1.5 });
  await path([paths[0][1]]);
  // the fold: the slice turns
  await rec(20, { set: { room: 1 } });
  await path(paths[1]);
  // two rooms
  await rec(20, { set: { room: 2 } });
  await path(paths[2]);
  // the hall from the gallery: it comes; turned through w the pieces are one animal
  await rec(18, { set: { room: 3 }, keys: ['KeyA'] });
  await rec(24, { keys: ['KeyS'] });
  await rec(6, { pitch: 0.5 });
  await rec(300);
  await rec(90, { keys: ['KeyR'] });
  await rec(40);
  // the sky over the hall: a slide, then a turn
  await rec(26, { pitch: -1.5 });
  await rec(36, { keys: ['KeyQ'] });
  await rec(36, { keys: ['KeyE'] });
  await rec(80, { keys: ['KeyR'] });
  await rec(70);
  console.log('state', JSON.stringify(await state()));
  console.log('frames', n, 'seconds', (n / 30).toFixed(1));
  writeFileSync(join(out, 'tape.json'), JSON.stringify(await page.evaluate(() => window.lost.sound.tape.map(({ p, pings, dt }) => ({ p, pings, dt })))));
}

if (mode === 'svideo' || mode === 'pvideo') {
  // the slant room (T1807) played through at play speed: the wall, the ring, the lamp and the bore; frames, stills in <dir>/shots, tape.json; `pvideo`: as the living painting (T1808), the ring's first slide slowed
  const pv = mode === 'pvideo', slow = pv ? 3 : 1;
  const page = await open(1280, 720, pv ? '?paint&manual&scale=0.75' : '?slant&manual&scale=0.9');
  mkdirSync(join(out, 'shots'), { recursive: true });
  let n = 0;
  const rec = async (frames, o = {}, still) => {
    for (let i = 0; i < frames; i++) {
      await run(page, { ...o, n: 1, set: i === 0 ? o.set : undefined });
      await page.screenshot({ path: join(out, `f${String(n++).padStart(5, '0')}.jpg`), quality: 92 });
      if (still && i === frames - 1) await page.screenshot({ path: join(out, 'shots', `${still}.png`) });
    }
  };
  // a. the leaning wall: slide ana, it travels aside; back a little and on again
  await rec(120, { set: { room: 0, did: true } });
  await rec(20, { keys: ['KeyE'] }, 'wall');
  await rec(13, { keys: ['KeyE'] });
  await rec(60);
  await rec(20, { keys: ['KeyQ'] });
  await rec(40);
  await rec(20, { keys: ['KeyE'] });
  await rec(50);
  await rec(30, { keys: ['KeyA'] });
  await rec(47, { keys: ['KeyW'] });
  // b. the ring: face it, slide kata, they shrink to points; ana a little, they grow; kata again, walk through where they were
  await rec(16, { yaw: 1 });
  await rec(90);
  await rec(12 * slow, { keys: ['KeyQ'], dt: 1 / 30 / slow }, 'pillars');
  await rec(6 * slow, { keys: ['KeyQ'], dt: 1 / 30 / slow });
  await rec(50);
  await rec(12, { keys: ['KeyE'] });
  await rec(40);
  await rec(12, { keys: ['KeyQ'] });
  await rec(40);
  await rec(16, { yaw: -1 });
  await rec(30, { keys: ['KeyD'] });
  await rec(102, { keys: ['KeyW'] });
  // c. the lamp is his; slide ana, the bore walks along the screen to the guide's w; through
  await rec(50);
  await rec(20, { keys: ['KeyE'] });
  await rec(16, { keys: ['KeyE'] }, 'lamp');
  await rec(60);
  await rec(12, { pitch: -0.7 });
  await rec(50);
  await rec(12, { pitch: 0.7 });
  await rec(54, { keys: ['KeyW'] });
  await rec(120);
  console.log('state', JSON.stringify(await page.evaluate(() => { const g = window.lost.game; return { out: g.out, lamp: g.carried, w: g.cam.pos[3] }; })));
  console.log('frames', n, 'seconds', (n / 30).toFixed(1));
  writeFileSync(join(out, 'tape.json'), JSON.stringify(await page.evaluate(() => window.lost.sound.tape.map(({ p, pings, dt }) => ({ p, pings, dt })))));
}

if (mode === 'pstills') {
  // the living painting's four stills, 1920 wide, the words off: the ring at rest, mid slide, a second after; the lamp before the bore
  const page = await open(1920, 1080, '?paint&manual&scale=0.6');
  await page.addStyleTag({ content: '#foot { visibility: hidden }' });
  await run(page, { set: { did: true } });
  await run(page, { set: { room: 1, pos: [10, 4.9, 1.6] }, n: 10, yaw: 0.75 });
  await run(page, { n: 60 });
  await page.screenshot({ path: join(out, 'still.png') });
  await run(page, { n: 13, keys: ['KeyQ'] });
  await page.screenshot({ path: join(out, 'mid-slide.png') });
  await run(page, { n: 45 });
  await page.screenshot({ path: join(out, 'after-slide.png') });
  await sview(page, 'through');
  await run(page, { n: 45 });
  await page.screenshot({ path: join(out, 'lamp.png') });
}

if (mode === 'ptrans') {
  // the three transitions (T1808): the same slow slide (a third of play speed) past the leaning wall and back, then in the ring; <dir>/t1..3, the name on screen
  for (const t of [1, 2, 3]) {
    const page = await open(1280, 720, `?paint&t=${t}&manual&scale=0.75`);
    await page.addStyleTag({ content: '#foot { visibility: hidden } #tname { position: fixed; left: 4vw; top: 6vh; font: 5vh "Fell SC", Fell, serif; letter-spacing: .12em; color: #ebe7c6; text-shadow: 0 0 .4em #000, 0 0 .1em #000 } #tname small { display: block; font: italic 2.6vh Fell, serif; letter-spacing: 0; opacity: .75 }' });
    await page.evaluate((t) => {
      const d = document.createElement('div');
      d.id = 'tname';
      d.innerHTML = `${t} \u00b7 ${document.querySelector('#k-paint button').textContent}<small>the same slide, a third of its speed</small>`;
      document.body.append(d);
    }, t);
    const dir = join(out, `t${t}`);
    mkdirSync(dir, { recursive: true });
    let n = 0;
    const rec = async (frames, o = {}) => {
      for (let i = 0; i < frames; i++) {
        await run(page, { ...o, n: 1, set: i === 0 ? o.set : undefined });
        await page.screenshot({ path: join(dir, `f${String(n++).padStart(5, '0')}.jpg`), quality: 92 });
      }
    };
    const slow = { dt: 1 / 90 };
    await run(page, { set: { room: 0, did: true }, n: 16, keys: ['KeyE'] });
    await rec(20);
    await rec(110, { keys: ['KeyE'], ...slow });
    await rec(40);
    await rec(80, { keys: ['KeyQ'], ...slow });
    await rec(40);
    await run(page, { set: { room: 1, pos: [9.7, 4.96, 1.6] }, n: 10, yaw: 1.9 });
    await run(page, { n: 45 });
    await rec(15);
    await rec(60, { keys: ['KeyQ'], ...slow });
    await rec(45);
    console.log(`t${t} frames`, n);
    await page.close();
  }
}

if (mode === 'compare' || mode === 'pcompare') {
  // one slide in the pilot's first room (a wall that ends in w), one in the slant room (a wall that leans in w): same keys, same speed; <dir>/a, <dir>/b
  // `pcompare`: the slant room as T1807 drew it, and as the living painting
  for (const [dir, query] of mode === 'pcompare' ? [['a', '?slant'], ['b', '?paint']] : [['a', ''], ['b', '?slant']]) {
    const page = await open(960, 540, `${query ? query + '&' : '?'}manual&scale=1`);
    await page.addStyleTag({ content: '#foot { visibility: hidden }' });
    mkdirSync(join(out, dir), { recursive: true });
    let n = 0;
    const rec = async (frames, o = {}) => {
      for (let i = 0; i < frames; i++) {
        await run(page, { ...o, n: 1, set: i === 0 ? o.set : undefined });
        await page.screenshot({ path: join(out, dir, `f${String(n++).padStart(5, '0')}.jpg`), quality: 92 });
      }
    };
    await rec(120, { set: { room: 0, did: true } });
    await rec(42, { keys: ['KeyE'] });
    await rec(75);
    await rec(42, { keys: ['KeyQ'] });
    await rec(75);
    await rec(42, { keys: ['KeyE'] });
    await rec(120);
    console.log(dir, 'frames', n);
    await page.close();
  }
}

if (mode === 'ghosts') {
  // the same steps before and after the ghost slices (T1805): the cell, stand, slide, stop, hold the look, release; the gallery with it, sliding. Stills in <dir>/shots
  const page = await open(1280, 720, '?manual&scale=0.9');
  mkdirSync(join(out, 'shots'), { recursive: true });
  let n = 0;
  const rec = async (frames, o = {}, still) => {
    for (let i = 0; i < frames; i++) {
      await run(page, { ...o, n: 1, set: i === 0 ? o.set : undefined });
      await page.screenshot({ path: join(out, `f${String(n++).padStart(5, '0')}.jpg`), quality: 92 });
      if (still && i === frames - 1) await page.screenshot({ path: join(out, 'shots', `${still}.png`) });
    }
  };
  await rec(60, { set: { room: 0, did: true } });
  await rec(30, { keys: ['KeyE'] }, 'sliding');
  await rec(30, { keys: ['KeyE'] });
  await rec(75, {}, 'rest');
  await rec(45, { keys: ['KeyR'] }, 'looking');
  await rec(45, { keys: ['KeyR'] });
  await rec(75);
  await rec(45, { keys: ['KeyQ'] });
  await rec(45);
  // the gallery: it comes into his slice, he slides away from it and back
  await run(page, { set: { room: 3 }, n: 18, keys: ['KeyA'] });
  await run(page, { n: 24, keys: ['KeyS'] });
  await run(page, { n: 380 });
  await run(page, { n: 6, pitch: 0.5 });
  await rec(45);
  await rec(24, { keys: ['KeyQ'] }, 'creature');
  await rec(16, { keys: ['KeyQ'] });
  await rec(30);
  await rec(60, { keys: ['KeyE'] });
  await rec(60);
  console.log('state', JSON.stringify(await page.evaluate(() => { const g = window.lost.game; return { caught: g.caught, w: g.cam.pos[3], room: g.room }; })));
  console.log('frames', n, 'seconds', (n / 30).toFixed(1));
}

if (mode === 'ink') {
  // ghost ink (T1806): the share of pixels the ghosts change, the same frame drawn with and without them; the cell as `ghosts` films it, sliding and holding the look
  const page = await open(1280, 720, '?manual&scale=0.9');
  const ink = () => page.evaluate(() => {
    const L = window.lost, gl = document.getElementById('view').getContext('webgl2'), fr = L.game.frame();
    const { drawingBufferWidth: w, drawingBufferHeight: h } = gl, a = new Uint8Array(4 * w * h), b = new Uint8Array(4 * w * h);
    L.renderer.paint(fr); gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, a);
    L.renderer.paint({ ...fr, ghost: 0, ana: 0, kata: 0 }); gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, b);
    L.renderer.paint(fr);
    let n = 0;
    for (let i = 0; i < a.length; i += 4) if (Math.max(Math.abs(a[i] - b[i]), Math.abs(a[i + 1] - b[i + 1]), Math.abs(a[i + 2] - b[i + 2])) > 2) n++;
    return `${(100 * n / (w * h)).toFixed(2)}% of ${w}x${h}`;
  });
  await page.waitForFunction(() => window.lost.renderer.ghosts.ready(), null, { timeout: 60000 });
  await run(page, { set: { room: 0, did: true }, n: 60 });
  await run(page, { n: 30, keys: ['KeyE'] });
  console.log('ghost ink, sliding:', await ink());
  await page.screenshot({ path: join(out, 'ink-sliding.png') });
  await run(page, { n: 30, keys: ['KeyE'] });
  await run(page, { n: 75 });
  await run(page, { n: 45, keys: ['KeyR'] });
  console.log('ghost ink, looking:', await ink());
  await page.screenshot({ path: join(out, 'ink-looking.png') });
}

if (mode === 'steps') {
  // the fold: walk, turn, walk, slide, the same keys before and after, with w and the held keys on screen
  const page = await open(1280, 720, '?manual&scale=0.9');
  await page.evaluate(() => {
    const d = document.createElement('div');
    d.id = 'readout';
    d.style.cssText = 'position:fixed;left:24px;top:84px;z-index:9;padding:10px 16px;font:600 34px/1.3 monospace;color:#fff;background:rgb(0 0 0/0.72);white-space:pre';
    document.body.append(d);
  });
  let n = 0;
  const rec = async (frames, label, o = {}) => {
    for (let i = 0; i < frames; i++) {
      await run(page, { ...o, n: 1, set: i === 0 ? o.set : undefined });
      await page.evaluate((label) => {
        document.getElementById('readout').textContent = `w ${window.lost.game.cam.pos[3].toFixed(2)}\n${label}`;
      }, label);
      await page.screenshot({ path: join(out, `f${String(n++).padStart(5, '0')}.jpg`), quality: 92 });
    }
  };
  const ws = [];
  const w = async (step) => ws.push(`${step} ${(await page.evaluate(() => window.lost.game.cam.pos[3])).toFixed(2)}`);
  await rec(45, 'start', { set: { room: 1, did: true } });
  await w('start');
  await rec(36, 'walk: S', { keys: ['KeyS'] });
  await rec(36, 'walk: W', { keys: ['KeyW'] });
  await rec(30, '');
  await w('walk');
  await rec(60, 'turn: R held', { keys: ['KeyR'] });
  await w('turn');
  await rec(90, 'walk: R + D', { keys: ['KeyR', 'KeyD'] });
  await w('walk turned');
  await rec(60, 'R released');
  await rec(60, 'walk: D', { keys: ['KeyD'] });
  await rec(60, 'walk: A', { keys: ['KeyA'] });
  await w('walk after');
  await rec(30, '');
  await rec(120, 'slide: E', { keys: ['KeyE'] });
  await w('slide');
  await rec(60, 'walk: W', { keys: ['KeyW'] });
  await rec(30, '');
  await w('end');
  console.log('w', ws.join(', '));
  console.log('frames', n, 'seconds', (n / 30).toFixed(1));
}

await browser.close();
server.close();
