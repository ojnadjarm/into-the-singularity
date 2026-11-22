import { test } from 'node:test';
import assert from 'node:assert/strict';
import type { V4 } from '../src/math4.ts';
import {
  XC, A_Z, KA, edgeA, PILLARS, RING_R, RING_W, RING_Z, LAMP, BORE_H, boreX, WS, GUIDE, SROOMS, SPATH, SEXIT_Z,
  shapes, screen, solid, sair, sfree, SlantGame,
} from '../src/lost/slant.ts';
import { idle } from '../src/lost/game.ts';
import { walk } from '../src/lost/bot.ts';

// a fixed sequence, so every run samples the same points
let seed = 7;
const rnd = (): number => ((seed = (seed * 16807) % 2147483647) / 2147483647);
const inRoom = (): V4 => [XC - 3 + 6 * rnd(), 3 * rnd(), 18.4 * rnd(), -0.8 + 3.6 * rnd()];
const dist = (p: V4, q: V4): number => Math.hypot(...p.map((c, i) => c - q[i]));

test('slant: every field is a true 4D distance bound, Lipschitz 1 at sampled points', () => {
  for (const f of [shapes, screen, solid, sair]) for (let i = 0; i < 4000; i++) {
    const p = inRoom(), q = rnd() < 0.5 ? inRoom() : p.map((c) => c + (rnd() - 0.5) * 0.2) as V4;
    assert.ok(Math.abs(f(p) - f(q)) <= dist(p, q) + 1e-9, `${f.name} at ${p} ${q}`);
  }
});

test('slant: zero on each surface: the leaning wall, a pillar, the leaning bore; the pillar is a ball in x z w', () => {
  for (let i = 0; i < 200; i++) {
    const w = -0.3 + 2.6 * rnd(), y = 1.7 * rnd();
    assert.ok(Math.abs(shapes([edgeA(w), y, A_Z - 0.2 + 0.4 * rnd(), w])) < 1e-9, 'the wall\'s leaning face');
    // a pillar's outer side: away from the ring's middle, tipped into w
    const [px, pz] = PILLARS[i % 8], a = Math.atan2(px - XC, pz - RING_Z) + (rnd() - 0.5), t = (rnd() - 0.5) * 2;
    const u = [Math.sin(a) * Math.cos(t), Math.cos(a) * Math.cos(t), Math.sin(t)];
    assert.ok(Math.abs(shapes([px + RING_R * u[0], y, pz + RING_R * u[1], RING_W + RING_R * u[2]])) < 1e-9, 'a pillar\'s round face');
    // above the leaning wall, so only the pillar is near
    const k = 1 + 0.2 * rnd(), y2 = 1.85 + 0.3 * rnd();
    assert.ok(Math.abs(shapes([px + k * RING_R * u[0], y2, pz + k * RING_R * u[1], RING_W + k * RING_R * u[2]]) - (k - 1) * RING_R) < 1e-9,
      'out from a pillar, its distance is |x z w| - r');
    const wb = 0.5 + 1.8 * rnd();
    assert.ok(Math.abs(screen([boreX(wb) + (rnd() < 0.5 ? -BORE_H : BORE_H), 1, 14.35 + 0.2 * rnd(), wb])) < 1e-9, 'the bore\'s leaning side');
  }
});

/** Where the 4D field turns to rock along x in his slice at (z, w), from x0 rightwards. */
const crossing = (f: (p: V4) => number, x0: number, z: number, w: number): number => {
  let a = x0, b = x0 + 6;
  for (let i = 0; i < 60; i++) { const m = (a + b) / 2; if (f([m, 1, z, w]) > 0) a = m; else b = m; }
  return a;
};

test('slant: the leaning wall\'s crossing with his slice moves linearly with w', () => {
  const ws = [0, 0.4, 0.8, 1.2, 1.6, 2, 2.4], xs = ws.map((w) => crossing(shapes, XC - 4, A_Z, w));
  xs.forEach((x, i) => assert.ok(Math.abs(x - (xs[0] + KA * (ws[i] - ws[0]))) < 1e-6, `at w ${ws[i]}: ${x}`));
  assert.ok(xs[6] - xs[0] > 2.3, 'it travels a long way: the slide moves it, it does not swap it');
});

test('slant: a pillar\'s radius in his slice is sqrt(r^2 - dw^2), down to a point', () => {
  const [px, pz] = PILLARS[2];
  for (const dw of [0, 0.3, 0.6, 0.8, 0.9, 0.94]) {
    const want = Math.sqrt(RING_R ** 2 - dw ** 2), w = RING_W + dw;
    let a = px, b = px + 1.5;
    for (let i = 0; i < 60; i++) { const m = (a + b) / 2; if (shapes([m, 1, pz, w]) < 0) a = m; else b = m; }
    assert.ok(Math.abs(a - px - want) < 1e-6, `dw ${dw}: ${a - px} vs ${want}`);
  }
  assert.ok(shapes([px, 1, pz, RING_W + RING_R + 0.01]) > 0, 'past r along w it is gone');
});

test('slant: collision agrees with what he sees: the slice field and the 4D field hold the same rock', () => {
  let rock = 0;
  for (let i = 0; i < 20000; i++) {
    const p = inRoom();
    p[1] = 1;
    const a = solid(p) < 0, b = solid(p, true) < 0;
    assert.equal(a, b, `at ${p}`);
    if (b) { rock++; assert.ok(!sfree(p[0], p[2], p[3]), `he stands in rock at ${p}`); }
  }
  assert.ok(rock > 500);
});

const STEP = 0.2;
type P3 = [number, number, number];
/** Every place he can stand that he can reach from `from` (x, z, w); with `fixW` he may not slide. */
function reach(from: P3, fixW: boolean): P3[] {
  const key = (p: P3): string => p.map((c, i) => Math.round((c - from[i]) / STEP)).join(',');
  const seen = new Set([key(from)]), todo = [from], all = [from];
  while (todo.length) {
    const p = todo.pop()!;
    for (const ax of fixW ? [0, 1] : [0, 1, 2]) for (const s of [-STEP, STEP]) {
      const q = [...p] as P3;
      q[ax] += s;
      if (seen.has(key(q)) || !sfree(...q)) continue;
      seen.add(key(q));
      todo.push(q);
      all.push(q);
    }
  }
  return all;
}

test('slant: each beat is solved only by sliding', () => {
  const [a, b, c] = SROOMS.map((r) => r.start);
  assert.ok(!reach(a, true).some((p) => p[1] > A_Z + 0.5), 'the wall holds him on his start w');
  assert.ok(reach(a, false).some((p) => p[1] > A_Z + 0.5), 'a slide moves it aside');
  assert.ok(!reach(b, true).some((p) => p[1] > 12.3), 'the ring holds him on its w');
  assert.ok(!reach(c, true).some((p) => p[1] > SEXIT_Z), 'off the guide\'s w the bore is a niche');
  assert.ok(reach([XC, 12.9, WS], true).some((p) => p[1] > SEXIT_Z), 'on it the bore runs through');
  assert.equal(boreX(GUIDE[3]), XC, 'the guide hangs on the w where the bores line up');
});

test('slant: the bot walks and slides through the room, and the lamp\'s w is his after every slide', () => {
  assert.ok(SPATH.every(([, h]) => !h.turn), 'walk and slide only');
  const g = new SlantGame();
  let t = 0;
  walk(g, SPATH, 1 / 30, () => {
    t += 1 / 30;
    if (g.carried) assert.equal(g.lamp()[3], g.cam.pos[3]);
  });
  assert.ok(g.carried, 'he took the lamp');
  assert.ok(g.out, `he is out: at ${g.cam.pos}`);
  console.log(`bot through the slant room: ${t.toFixed(1)} s`);
  for (const s of [1, -1, 1, -1, -1, 1]) {
    for (let i = 0; i < 20; i++) g.step({ ...idle(), slide: s }, 1 / 30);
    assert.equal(g.lamp()[3], g.cam.pos[3]);
    assert.equal(g.frame().lamps![0][3], g.cam.pos[3]);
  }
  assert.ok(g.frame().bones.n === 0 && g.frame().near === 0, 'no creature here');
  assert.deepEqual(new SlantGame(2).lamp(), LAMP, 'before he takes it, it stands on its pedestal');
});
