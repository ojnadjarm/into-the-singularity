import { test } from 'node:test';
import assert from 'node:assert/strict';
import { type V4, dot } from '../src/math4.ts';
import { Camera } from '../src/camera.ts';
import { P, NP, PITCH, Synth } from '../src/synth.ts';
import { BOXES, ROOMS, HALL, EXIT_Z, BODY, air, free, roomAt, marks } from '../src/lost/level.ts';
import { PR, REACH, HOME, TOUCH, tips, sdPresence, presGain } from '../src/lost/presence.ts';
import { Game, idle, square, mirrored, type Frame } from '../src/lost/game.ts';
import { PATHS, walk } from '../src/lost/bot.ts';
import { Score, TONE, EVENTS } from '../src/lost/score.ts';

const STEP = 0.25;
type P3 = [number, number, number];

/** Every place he can stand that he can reach from `from` (x, z, w); with `fixW` he may not move along w. */
function reach(from: P3, fixW = false): Set<string> {
  const key = (p: P3): string => p.map((c) => Math.round(c / STEP)).join(',');
  const seen = new Set([key(from)]), todo = [from];
  while (todo.length) {
    const p = todo.pop()!;
    for (const ax of fixW ? [0, 1] : [0, 1, 2]) for (const s of [-STEP, STEP]) {
      const q = [...p] as P3;
      q[ax] += s;
      if (seen.has(key(q)) || !free(q[0], q[1], q[2])) continue;
      seen.add(key(q));
      todo.push(q);
    }
  }
  return seen;
}
const has = (set: Set<string>, ok: (x: number, z: number, w: number) => boolean): boolean =>
  [...set].some((k) => { const [x, z, w] = k.split(',').map((c) => Number(c) * STEP); return ok(x, z, w); });

/** How far a ray from p along d runs before rock. */
function ray(p: V4, d: V4): number {
  let t = 0;
  while (t < 50 && air(p.map((c, i) => c + d[i] * t) as V4) > 0) t += 0.02;
  return t;
}

/** Separate pieces of the presence in the slice dw along w from its centre. */
function pieces(dw: number, time = 0): number {
  const n = 46, h = 0.1, tip = tips(time), c: V4 = [0, 0, 0, 0];
  const inside = new Uint8Array(n * n * n);
  for (let i = 0; i < n; i++) for (let j = 0; j < n; j++) for (let k = 0; k < n; k++)
    inside[(i * n + j) * n + k] = sdPresence([(i - n / 2) * h, (j - n / 2) * h, (k - n / 2) * h, dw], c, tip) < 0 ? 1 : 0;
  let count = 0;
  for (let s = 0; s < inside.length; s++) {
    if (inside[s] !== 1) continue;
    count++;
    const todo = [s];
    inside[s] = 2;
    while (todo.length) {
      const a = todo.pop()!, i = Math.floor(a / n / n), j = Math.floor(a / n) % n, k = a % n;
      for (const [x, y, z] of [[i - 1, j, k], [i + 1, j, k], [i, j - 1, k], [i, j + 1, k], [i, j, k - 1], [i, j, k + 1]]) {
        if (x < 0 || y < 0 || z < 0 || x >= n || y >= n || z >= n) continue;
        const b = (x * n + y) * n + z;
        if (inside[b] === 1) { inside[b] = 2; todo.push(b); }
      }
    }
  }
  return count;
}

test('the level: every air box is joined to the rest, and the start poses are in their rooms', () => {
  ROOMS.forEach((r, i) => {
    assert.ok(free(...r.start), `room ${i} start is in rock`);
    assert.equal(roomAt([r.start[0], 1, r.start[1], r.start[2]]), i);
  });
  const all = reach(ROOMS[0].start);
  for (const b of BOXES) assert.ok(has(all, (x, z, w) =>
    Math.abs(x - b.c[0]) < b.h[0] && Math.abs(z - b.c[2]) < b.h[2] && Math.abs(w - b.c[3]) < b.h[3]), 'a box nobody can reach');
});

test('room 1, slide along w: the wall seals the cell in his slice and ends in w', () => {
  const [x, z, w] = ROOMS[0].start;
  assert.ok(air([0, 1, 5.3, w]) < 0, 'the wall is rock in his slice');
  assert.ok(air([0, 1, 5.3, 2]) > 0, 'the same spot is air further along w');
  assert.ok(!has(reach([x, z, w], true), (_x, zz) => zz > 5.6), 'no way past it without moving in w');
  assert.ok(has(reach([x, z, w]), (_x, zz) => zz > 5.6), 'a way past it through w');
});

test('room 2, turn the slice: the cell is a corridor along the axis he could not see', () => {
  const p: V4 = [0, 1, 10, 3], cam = new Camera();
  const level = [cam.viewR(), cam.F].flatMap((d) => [ray(p, d), ray(p, d.map((c) => -c) as V4)]);
  assert.ok(Math.max(...level) < 1.1, `level, every wall is a step away: ${level}`);
  cam.lift = 1;
  const r = cam.viewR();
  assert.ok(Math.abs(r[3]) > 0.999, 'turned, his right is w');
  assert.ok(ray(p, r) + ray(p, r.map((c) => -c) as V4) > 6, 'turned, the cell runs 6 long');
  assert.ok(!has(reach([0, 10, 3], true), (x, z) => Math.abs(x) > 1 || z > 11 || z < 9), 'at w 3 it has no door');
});

test('room 3, bearings: the same x y z on another w is another room, and the marks tell them apart', () => {
  const [x, z, w] = ROOMS[2].start, wb = 3.6;
  assert.ok(free(x, z, w) && free(x, z, wb), 'he can stand on the spot on both w');
  assert.ok(air([1.5, 1, z, w]) > 0 && air([1.5, 1, z, wb]) < 0, 'room A is wide here, room B is not');
  assert.ok(air([-2.5, 1, 12.7, wb]) > 0 && air([-2.5, 1, 12.7, w]) < 0, 'the door west exists only on B');
  assert.notEqual(marks(w), marks(wb));
  assert.ok(!has(reach([x, z, w], true), (xx) => xx < -3), 'no way to the hall on A');
  assert.ok(!free(x, z, 4.6), 'rock between the two on this spot: he cannot slide straight down');
  assert.ok(has(reach([x, z, w]), (xx) => xx < -3), 'a way round: slide elsewhere, come back');
});

test('the marks read w: one more stroke per unit, the same along a level slice', () => {
  assert.deepEqual([0.5, 1.5, 2.2, 3.6, 5.6].map(marks), [1, 2, 3, 4, 6]);
});

test('room 4, the presence: cross-sections appear, are several, merge into one, and are gone again', () => {
  assert.equal(pieces(REACH + 0.05), 0, 'beyond its reach the slice is empty');
  assert.equal(pieces(1.4), 3, 'three limbs cut the slice as three bodies');
  assert.equal(pieces(-1.4), 3);
  assert.equal(pieces(0.6), 1, 'nearer, they are one body');
  assert.equal(pieces(0), 1);
  assert.equal(pieces(-REACH - 0.05), 0);
});

test('room 4: it is heard before it is seen, and louder as it comes', () => {
  assert.ok(presGain(REACH + 0.8) > 0.3, 'audible where the slice is still empty');
  let last = 0;
  for (let dw = 6; dw >= 0; dw -= 0.5) { assert.ok(presGain(dw) > last); last = presGain(dw); }
});

test('room 4: out of its slice he walks through where it is; in its slice it fills the hall', () => {
  const tip = tips(0), c: V4 = [...HOME];
  for (let x = -6.75; x <= -4.25; x += 0.25) for (let z = 16; z <= 22; z += 0.25) {
    assert.ok(sdPresence([x, 1.3, z, c[3] + REACH + BODY], c, tip) > TOUCH, 'touched outside its slice');
  }
  const gap = [-6.75, -4.25].map((x) => sdPresence([x, 1.3, c[2], c[3]], c, tip));
  assert.ok(Math.max(...gap) < TOUCH, `no way past it in its own slice: ${gap}`);
  assert.ok(PR * 2 < 3, 'it fits the hall');
});

test('room 4: standing still in the hall it comes for him; he is put back at the door, gently', () => {
  const g = new Game(HALL);
  walk(g, [[0.6, { strafe: -1 }], [3.5, { fwd: 1 }], [20, {}]]);
  assert.ok(g.caught >= 1, 'it never reached him');
  assert.equal(g.room, HALL);
  assert.ok(Math.abs(g.cam.pos[2] - ROOMS[HALL].start[1]) < 0.5 || g.caught > 1);
});

test('room 4: it hunts only what its slice holds; out of its slice it stands still, and the door is never in its grasp', () => {
  const g = new Game(HALL);
  walk(g, [[30, {}]]);
  assert.equal(g.caught, 0, 'caught at the door of the hall');
  walk(g, [[0.6, { strafe: -1 }], [8, {}]]);
  assert.ok(Math.abs(g.cam.pos[3] - g.pres[3]) < REACH, 'it never came');
  walk(g, [[2.4, { slide: 1 }]]);
  assert.ok(Math.abs(g.cam.pos[3] - g.pres[3]) > REACH, 'he could not leave its slice');
  const at = [...g.pres];
  walk(g, [[5, { fwd: 1 }]]);
  assert.deepEqual(g.pres, at, 'it followed him out of its slice');
  assert.equal(g.caught, 0);
});

test('room 5, the way out: no single slice holds a way out, the moves together do', () => {
  const [x, z] = ROOMS[4].start;
  for (const w of [0.5, 2, 5.6])
    assert.ok(!has(reach([x, z > 28 ? z : 28.2, w], true), (_x, zz) => zz > EXIT_Z), `a way out at w ${w} alone`);
  assert.ok(has(reach(ROOMS[4].start), (_x, zz) => zz > EXIT_Z));
  assert.ok(has(reach(ROOMS[0].start), (_x, zz) => zz > EXIT_Z), 'the exit can be reached from the first cell');
  assert.ok(!has(reach(ROOMS[0].start, true), (_x, zz) => zz > 9), 'and not without w');
});

test('every room is solved by its scripted path, in order, never touched', () => {
  PATHS.forEach((path, i) => {
    const g = new Game(i);
    walk(g, path);
    assert.equal(g.caught, 0, `room ${i}: caught`);
    if (i < 4) assert.equal(g.room, i + 1, `room ${i} does not lead on, he is at ${g.cam.pos}`);
    else assert.ok(g.out, `not out, he is at ${g.cam.pos}`);
  });
});

test('half a turn through w brings him back mirrored; turning in his own slice never does', () => {
  const g = new Game();
  const quarter = Math.PI / 2 / 30;
  for (let i = 0; i < 120; i++) g.step({ ...idle(), yaw: quarter }, 1 / 30);
  assert.ok(!mirrored(g.cam), 'a full turn in the slice mirrored him');
  walk(g, [[1.3, { turn: 1 }]]);
  for (let i = 0; i < 60; i++) g.step({ ...idle(), yaw: quarter }, 1 / 30);
  walk(g, [[1.3, { turn: -1 }]]);
  assert.ok(mirrored(g.cam));
  // the slice is his own space again, yet his right hand points where his left did
  const { r, f, a } = g.cam.basis();
  assert.ok(Math.abs(a[3]) > 0.999 && f[2] < -0.999, 'he faces back along z in a slice with no w');
  assert.ok(r[0] > 0.999, 'turned about in 3D his right would be -x; it is +x');
});

test('squaring up gives a slice with no w and keeps his handedness', () => {
  const g = new Game();
  for (let i = 0; i < 300; i++) {
    g.step({ ...idle(), yaw: Math.sin(i) * 0.2, turnTo: (Math.sin(i * 0.37) + 1) / 2 }, 1 / 30);
    const was = mirrored(g.cam), c = new Camera();
    Object.assign(c, { R: g.cam.R, F: g.cam.F, A: g.cam.A, lift: g.cam.lift });
    if (Math.abs(c.viewA()[3]) < 0.35) continue;
    square(c);
    const { r, f, a } = c.basis();
    assert.ok(Math.abs(a[3]) === 1 && r[3] === 0 && f[3] === 0);
    assert.ok(Math.abs(dot(r, f)) < 1e-9);
    assert.equal(mirrored(c), was);
  }
});

test('sound: every fundamental is under 400 Hz, and no pitch moves except at a room change', () => {
  for (const [name, pings] of Object.entries(EVENTS)) for (const T of TONE) for (const e of pings)
    assert.ok((e.n ? Math.max(e.f, e.f2 ?? 0) : Math.max(e.f, e.f2 ?? 0) * T.root) <= 400, `${name} is too high`);
  PATHS.forEach((path, i) => {
    const g = new Game(i), score = new Score();
    let last: number[] | null = null, room = i;
    walk(g, path, 1 / 30, () => {
      const fr = g.frame(), m = score.step(fr, false, 1 / 30);
      assert.equal(m.p.length, NP);
      for (const k of PITCH) if (k !== P.root && !(k >= P.chord && k < P.chord + 6) && (k - P.body) % 7 !== 4)
        assert.ok(m.p[k] <= 400, `slot ${k}: ${m.p[k]} Hz`);
      for (let j = 0; j < 6; j++) assert.ok(m.p[P.root] * m.p[P.chord + j] <= 400);
      if (last && fr.room === room) for (const k of PITCH) assert.equal(m.p[k], last[k], `pitch slot ${k} moved inside room ${room}`);
      last = m.p;
      room = fr.room;
    });
  });
});

test('sound: the presence is in the mix before it is in the slice, and the bed falls quiet under it', () => {
  const far = { ...new Game(HALL).frame(), dw: REACH + 0.8, ds: 3 } as Frame, close = { ...far, dw: 0.2 };
  const a = new Score().step(far, false, 1 / 30).p, b = new Score().step(close, false, 1 / 30).p;
  assert.ok(a[P.body + 1] > 0.05, 'silent while unseen');
  assert.ok(b[P.body + 1] > a[P.body + 1] && b[P.wall] > a[P.wall]);
  assert.ok(b[P.bed] < 0.5 * a[P.bed], 'the bed does not make room for it');
});

test('sound: a scripted hall, rendered offline, stays under the ceiling and mostly below 500 Hz', () => {
  const sr = 24000, g = new Game(HALL), score = new Score(), synth = new Synth(sr);
  let peak = 0, low = 0, high = 0, lp = 0;
  const a = 1 - Math.exp(-2 * Math.PI * 500 / sr);
  walk(g, [[0.6, { strafe: -1 }], [3.5, { fwd: 1 }], [6, {}]], 1 / 30, () => {
    const m = score.step(g.frame(), false, 1 / 30);
    synth.set(m.p);
    for (const p of m.pings) synth.play(p);
    const L = new Float32Array(sr / 30), R = new Float32Array(sr / 30);
    synth.render(L, R);
    for (const x of L) {
      peak = Math.max(peak, Math.abs(x));
      lp += a * (x - lp);
      low += lp * lp;
      high += (x - lp) * (x - lp);
    }
  });
  assert.ok(peak < 0.89 && peak > 0.02, `peak ${peak}`);
  assert.ok(low > 4 * high, `energy under 500 Hz ${low.toFixed(2)} vs above ${high.toFixed(2)}`);
});
