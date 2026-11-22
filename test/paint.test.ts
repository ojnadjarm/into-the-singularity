import { test } from 'node:test';
import assert from 'node:assert/strict';
import type { V4 } from '../src/math4.ts';
import { idle, SLIDE } from '../src/lost/game.ts';
import { sair } from '../src/lost/slant.ts';
import { MODES, SETTLE, LEANT, PILLAR, PED, WALL, Trail, PaintGame, PAINT_FRAG, anchorOf, normalAt, carry, project, ray } from '../src/lost/paint.ts';

const W = 1024, H = 576;
type Cam = { pos: V4; r: V4; u: V4; f: V4 };

/** Where a pixel's ray meets the room, as the shader marches it; null for the sky. */
function cast(cam: Cam, x: number, y: number): { p: V4; t: number } | null {
  const rd = ray(x, y, cam, W, H);
  let t = 0.02;
  for (let i = 0; i < 400; i++) {
    const p = cam.pos.map((c, k) => c + rd[k] * t) as V4, d = sair(p);
    if (d < 1e-7) return { p, t };
    t += d;
    if (t > 25) return null;
  }
  return null;
}

/** Three places he stands: before the leaning wall, in the ring, before the screen. */
function views(): Cam[] {
  return [[0, 0, 1.3], [1, 0.9, 1.6], [2, 0, 1.2]].map(([room, yaw, w]) => {
    const g = new PaintGame(room);
    g.cam.yaw(yaw);
    g.cam.pos[3] = w;
    const fr = g.frame();
    return { pos: [...fr.pos] as V4, r: fr.r, u: fr.u, f: fr.f };
  });
}

/** Every stroke the test follows: a pixel's hit away from any edge of its surface, its anchor, the same feature a slide s later. */
function samples(s: number): { cam: Cam; to: Cam; x: number; y: number; p: V4; a: [number, number, number]; q: V4 | null }[] {
  const out = [];
  for (const cam of views()) for (let x = 12; x < W; x += 29) for (let y = 12; y < H; y += 23) {
    const hit = cast(cam, x, y);
    if (!hit) continue;
    const n = normalAt(hit.p);
    // a flat piece of one surface: no edge within a hand
    if ([0.04, 0.08].some((e) => Math.abs(sair(hit.p.map((c, k) => c + n[k] * e) as V4) - e) > 1e-3)) continue;
    const to = { ...cam, pos: [cam.pos[0], cam.pos[1], cam.pos[2], cam.pos[3] + s] as V4 };
    out.push({ cam, to, x, y, p: hit.p, a: anchorOf(hit.p, n), q: carry(hit.p, n, s) });
  }
  return out;
}
const moves = (id: number): boolean => id === LEANT || (id >= PILLAR && id <= PED);
const same = (a: number[], b: number[], tol: number): boolean => a[2] === b[2] && Math.abs(a[0] - b[0]) < tol && Math.abs(a[1] - b[1]) < tol;

test('paint: a stroke\'s anchor is a point of a 4D surface, the same point on every slice', () => {
  let kept = 0, died = 0, moving = 0;
  for (const s of [0.12, -0.12]) for (const { p, a, q } of samples(s)) {
    assert.ok(Math.abs(sair(p)) < 1e-6, 'the anchor lies on the surface');
    if (!q) { died++; continue; }
    kept++;
    if (moves(a[2])) moving++;
    assert.ok(Math.abs(q[3] - p[3] - s) < 1e-12 && Math.abs(sair(q)) < 1e-6, `carried along w it is still on the surface: ${p} -> ${q}`);
    assert.ok(same(anchorOf(q, normalAt(q)), a, 2e-3), `and keeps its anchor: ${a} -> ${anchorOf(q, normalAt(q))} at ${q}`);
  }
  console.log(`strokes followed: ${kept} (${moving} on surfaces the slide moves), ${died} died with their surface`);
  assert.ok(kept > 1500 && moving > 150 && died < 0.1 * kept);
});

test('paint: after a slide a stroke is drawn where the same 4D feature projects; strokes that kept their place on the canvas (a cross-fade) are not', () => {
  let seen = 0, hidden = 0, moving = 0, shifted = 0, stale = 0;
  for (const s of [0.12, -0.12]) for (const { to, x, y, a, q } of samples(s)) {
    if (!q) continue;
    const at = project(q, to, W, H);
    if (!at || at[0] < 0 || at[0] >= W || at[1] < 0 || at[1] >= H) continue;
    // the shader paints the stroke of whatever the pixel's ray meets: at the feature's projection that is the feature
    const hit = cast(to, at[0], at[1])!;
    if (hit.t < Math.hypot(...q.map((c, k) => c - to.pos[k])) - 0.02) { hidden++; continue; }
    seen++;
    assert.ok(Math.hypot(...hit.p.map((c, k) => c - q[k])) < 5e-3, `the ray through its projection meets it: ${q} vs ${hit.p}`);
    assert.ok(same(anchorOf(hit.p, normalAt(hit.p)), a, 1e-2), `and finds the same stroke: ${a} at ${q}`);
    if (!moves(a[2])) continue;
    // a cross-fade leaves the stroke on its pixel: the pixel now holds another stroke
    moving++;
    if (Math.hypot(at[0] - x, at[1] - y) > 1) shifted++;
    const old = cast(to, x, y);
    if (!old || !same(anchorOf(old.p, normalAt(old.p)), a, 4e-3)) stale++;
  }
  console.log(`strokes found again at their feature's projection: ${seen} (${hidden} behind something); on moving surfaces ${moving}: ${shifted} moved over a pixel, ${stale} gone from their old pixel`);
  assert.ok(seen > 1500 && moving > 150);
  assert.ok(shifted > 0.9 * moving && stale > 0.9 * moving, 'the canvas-fixed model fails on the moving surfaces');
});

test('paint: walls flat in w keep their strokes in a slide, walking never changes an anchor', () => {
  let flat = 0;
  for (const { p, a, q } of samples(0.2)) {
    if (a[2] < WALL || !q) continue;
    flat++;
    assert.ok(Math.hypot(q[0] - p[0], q[1] - p[1], q[2] - p[2]) < 1e-6, `${p} -> ${q}`);
  }
  assert.ok(flat > 300);
  // the anchor reads the surface point only: no camera in it
  assert.equal(anchorOf.length, 2);
});

test('paint: new paint settles in SETTLE seconds; at rest two frames a second apart are the same frame', () => {
  const g = new PaintGame(0), dt = 1 / 60;
  for (let i = 0; i < 60; i++) g.step({ ...idle(), slide: 1 }, dt);
  assert.ok(Math.abs(g.cam.pos[3] - g.wl - SLIDE * SETTLE) < 0.03, `sliding, the slice he came from trails by ${g.cam.pos[3] - g.wl}`);
  let t = 0;
  while (g.wl !== g.cam.pos[3] && t < 3) { g.step(idle(), dt); t += dt; }
  console.log(`settle: ${t.toFixed(2)} s`);
  assert.ok(t > 0.5 * SETTLE && t <= SETTLE + 2 * dt && SETTLE <= 1.1);
  // the underdrawing (the ghost slices) fades in its own second
  while (g.ghost > 0 && t < 3) { g.step(idle(), dt); t += dt; }
  assert.ok(t <= 1.05, `the frame is at rest after ${t} s`);
  const a = JSON.stringify({ ...g.frame(), events: [] });
  for (let i = 0; i < 60; i++) g.step(idle(), dt);
  assert.ok(JSON.stringify({ ...g.frame(), events: [] }) === a, 'no boil: nothing in the frame has changed');
  assert.equal(g.frame().time, 0);
  assert.ok(!PAINT_FRAG.includes('uTime'), 'the stroke pass has no clock');
  // walking does not wet the paint
  for (let i = 0; i < 30; i++) g.step({ ...idle(), fwd: 1, strafe: 1 }, dt);
  assert.equal(g.wl, g.cam.pos[3]);
});

test('paint: the trail gives back the w he stood on SETTLE ago', () => {
  const tr = new Trail(1);
  let wl = 1;
  for (let i = 1; i <= 90; i++) wl = tr.step(1 + i * 0.01, 0.01);
  assert.ok(Math.abs(wl - 1) < 1e-9, 'at SETTLE he is still on the first slice');
  for (let i = 91; i <= 150; i++) wl = tr.step(1 + i * 0.01, 0.01);
  assert.ok(Math.abs(wl - 1.6) < 1e-9);
});

test('paint: three transitions, each named in two words', () => {
  assert.equal(MODES.length, 3);
  for (const m of MODES) assert.equal(m.split(' ').length, 2);
  assert.equal(new Set(MODES).size, 3);
});
