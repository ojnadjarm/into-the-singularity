import { test } from 'node:test';
import assert from 'node:assert/strict';
import { type V4, dot } from '../src/math4.ts';
import { Camera } from '../src/camera.ts';
import { P, NP, PITCH, Synth } from '../src/synth.ts';
import { BOXES, ROOMS, HALL, EXIT_Z, BODY, air, free, roomAt, marks } from '../src/lost/level.ts';
import { REACH, HOME, TOUCH, Creature, sdCreature, presGain } from '../src/lost/creature.ts';
import { Game, idle, TURN, type Frame } from '../src/lost/game.ts';
import { PATHS, walk } from '../src/lost/bot.ts';
import { Score, TONE, EVENTS } from '../src/lost/score.ts';
import { pieces } from './pieces.ts';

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

test('room 4, the creature: its cross-sections appear, are several pieces of one animal, join in its body, and are gone again', () => {
  const J = new Creature().joints, w = HOME[3];
  assert.equal(pieces(J, w + REACH + 0.05), 0, 'beyond its reach the slice is empty');
  assert.equal(pieces(J, w + 1.3), 2, 'first the two legs that brace it, far from his slice');
  assert.equal(pieces(J, w + 0.7), 3, 'then its body, where everything joins');
  assert.equal(pieces(J, w), 10, 'in the slice it hunts in, ten pieces with nothing between them');
  assert.equal(pieces(J, w - 0.3), 1, 'then one last point');
  assert.equal(pieces(J, w - REACH - 0.05), 0);
});

test('room 4: it is heard before it is seen, and louder as it comes', () => {
  assert.ok(presGain(REACH + 0.8) > 0.3, 'audible where the slice is still empty');
  let last = 0;
  for (let dw = 6; dw >= 0; dw -= 0.5) { assert.ok(presGain(dw) > last); last = presGain(dw); }
});

test('room 4: out of its slice he walks through where it is; in its slice he does not get past it', () => {
  const wait: [number, object][] = [[0.6, { strafe: -1 }], [12, {}]];
  const g = new Game(HALL);
  walk(g, wait, 1 / 30, () => {
    for (let x = -6.75; x <= -4.25; x += 0.5) for (let z = 14.5; z <= 24; z += 0.5)
      assert.ok(sdCreature([x, 1.3, z, g.pres[3] + REACH + BODY], g.creature.joints) > TOUCH, 'touched outside its slice');
  });
  // it has come to his w and stands past the screen: by either side of the arch or its middle, it has him
  for (const side of [-0.2, 0, 0.2]) {
    const h = new Game(HALL);
    walk(h, wait);
    assert.equal(h.caught, 0, 'caught in the gallery');
    assert.ok(Math.abs(h.cam.pos[3] - h.pres[3]) < 0.01, 'it did not come to his slice');
    walk(h, [[Math.abs(side), { strafe: Math.sign(side) }], [5, { fwd: 1 }]]);
    assert.ok(h.caught >= 1, `he got past it in its own slice, ${side} off the middle`);
  }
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

test('walking never changes w: random walking, looking and turning, held or not, in every room', () => {
  let seed = 7;
  const rnd = (): number => ((seed = (seed * 16807) % 2147483647) / 2147483647);
  ROOMS.forEach((_, room) => {
    const g = new Game(room);
    for (let n = 0; n < 1500; n++) {
      const w = g.cam.pos[3], i = { ...idle(), strafe: rnd() * 2 - 1, fwd: rnd() * 2 - 1, yaw: rnd() - 0.5, pitch: rnd() * 0.2 - 0.1, turn: rnd() < 0.4 };
      g.step(i, 1 / 30 + rnd() * 0.02);
      if (g.room === room) assert.equal(g.cam.pos[3], w, `room ${room}, step ${n}: w moved without a slide`);
    }
  });
});

test('the turn is a held look: it swings eased while held, back to level on release, and he does not walk while turned', () => {
  const g = new Game(1), dt = 1 / 30;
  g.step({ ...idle(), turn: true }, dt);
  const at = [...g.cam.pos], lifts = [g.cam.lift];
  for (let t = 0; t < 1 / TURN + 0.1; t += dt) { g.step({ ...idle(), turn: true, fwd: 1, yaw: 0.1 }, dt); lifts.push(g.cam.lift); }
  assert.equal(g.cam.lift, 1, 'held, the slice is fully turned');
  assert.ok(lifts[0] > 0 && lifts[0] < 0.01 && lifts[1] - lifts[0] < lifts[Math.floor(lifts.length / 2)] - lifts[Math.floor(lifts.length / 2) - 1], 'it starts slow');
  assert.ok(lifts.every((l, k) => k === 0 || l >= lifts[k - 1]));
  assert.deepEqual(g.cam.pos, at, 'turned, he walked');
  assert.ok(Math.abs(g.cam.viewR()[3]) > 0.999, 'turned, his right is w');
  for (let t = 0; t < 1 / TURN + 0.1; t += dt) g.step(idle(), dt);
  assert.equal(g.cam.lift, 0, 'released, the slice is level again');
  const { r, f, a } = g.cam.basis();
  assert.ok(a[3] === 1 && r[3] === 0 && f[3] === 0, 'level: no w in his slice, the same handedness');
  g.step({ ...idle(), fwd: 1 }, dt);
  assert.ok(g.cam.pos[2] > at[2], 'level, he walks again');
});

test('the slide is the one way along w, level or turned', () => {
  for (const turn of [false, true]) {
    const g = new Game(1);
    for (let k = 0; k < 45; k++) g.step({ ...idle(), turn }, 1 / 30);
    const p = [...g.cam.pos];
    for (let k = 0; k < 30; k++) g.step({ ...idle(), turn, slide: 1 }, 1 / 30);
    assert.ok(g.cam.pos[3] - p[3] > 1, `turned ${turn}: no slide along w`);
    assert.ok(g.cam.pos[0] === p[0] && g.cam.pos[2] === p[2], `turned ${turn}: the slide left w`);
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
