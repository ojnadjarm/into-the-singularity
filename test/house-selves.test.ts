import { test } from 'node:test';
import assert from 'node:assert/strict';
import type { V4 } from '../src/math4.ts';
import { walk } from '../src/lost/bot.ts';
import { type Group, ALLW, sdGroups, ground } from '../src/lost/stair.ts';
import { TREADS, RUN, RISE, BOWL_K, FLIGHT_A, CORE, BALCONY, ROCK, HOUSE1, HOUSE2, W1, W2 } from '../src/lost/house/plan.ts';
import { HouseGame } from '../src/lost/house/game.ts';
import { PARTS, house } from '../src/lost/house/index.ts';
import { FRONT } from '../src/lost/house/front.ts';
import { SELVES, FIRST, SECOND } from '../src/lost/house/selves.ts';
import type { Slab } from '../src/lost/stair.ts';

const DT = 1 / 30;
const GS: Group[] = PARTS.flatMap((p) => p.groups);
const NOGOAL = PARTS.map((p) => ({ ...p, goal: undefined }));
/** The balcony's station: the first of the selves part. */
const ST = FRONT.stations.length;
const near = (a: number, b: number, e = 1e-6): boolean => Math.abs(a - b) < e;

/** He stands on the balcony at its station's start (w 2), level, no stake. */
function balcony(): HouseGame {
  const g = new HouseGame(NOGOAL);
  g.place(ST);
  return g;
}
/** Points of a slab's x y z on a grid, at w. */
function grid(s: Slab, w: number, step = 0.25): V4[] {
  const ps: V4[] = [];
  for (let x = s.lo[0]; x <= s.hi[0] + 1e-9; x += step) for (let y = s.lo[1]; y <= s.hi[1] + 1e-9; y += 4 * step) for (let z = s.lo[2]; z <= s.hi[2] + 1e-9; z += step) ps.push([x, y, z, w]);
  return ps;
}
/** The points of a slab's x y z laid on his slice. */
const onSlice = (g: HouseGame, s: Slab): V4[] => { const sl = g.slice(); return grid(s, 0).map(([x, y, z]) => [x, y, z, sl(x, z)]); };
const inG = (gr: Group) => (p: V4): boolean => sdGroups(p, [gr]) < 0;
/** A's treads at their middles that are matter on his slice. */
function treadsIn(g: HouseGame): number {
  const s = g.slice(), z = FLIGHT_A.foot[2];
  let n = 0;
  for (let i = 0; i < TREADS; i++) {
    const x = FLIGHT_A.foot[0] - RUN * (i + 0.5);
    if (sdGroups([x, FLIGHT_A.foot[1] + (i + 1) * RISE - 0.01, z, s(x, z)], GS) < 0) n++;
  }
  return n;
}

test('a. R held, tipped either way for 2 s: his position and w stay; walking with R held never changes w (D1)', () => {
  for (const slide of [1, -1]) {
    const g = balcony(), p0 = [...g.cam.pos];
    walk(g, [[2, { turn: true, slide }]], DT, () => assert.deepEqual(g.cam.pos, p0));
    assert.ok(Math.sign(g.k) === slide && Math.abs(g.k) > 0.3, `k ${g.k}`);
  }
  for (const room of [ST - 1, ST]) {
    const g = new HouseGame(NOGOAL);
    g.place(room);
    const w = g.cam.pos[3];
    let moved = 0;
    for (const hold of [{ fwd: 1, slide: 1 }, { strafe: 1, slide: -1 }, { fwd: -1, slide: 1 }, { strafe: -1, slide: 1 }]) {
      const x = g.cam.pos[0], z = g.cam.pos[2];
      walk(g, [[1, { turn: true, ...hold }]], DT, () => assert.equal(g.cam.pos[3], w));
      moved += Math.hypot(g.cam.pos[0] - x, g.cam.pos[2] - z);
    }
    assert.ok(moved > 1, `room ${room}: walked ${moved}`);
  }
});

test('b. from the balcony at w 2: level, no point of the second house; tipped ana 0.3, a point of its tower; tipped kata 0.31, all 16 treads of A', () => {
  const g = balcony();
  assert.equal(g.cam.pos[3], W1);
  for (const s of SECOND.slabs ?? []) assert.ok(!onSlice(g, s).some(inG(SECOND)), 'level');
  g.k = 0.3;
  assert.ok(onSlice(g, HOUSE2.tower).some(inG(SECOND)), 'ana');
  g.k = -0.31;
  assert.equal(treadsIn(g), TREADS);
  g.k = 0;
  assert.ok(treadsIn(g) <= 5);
});

test('c. no 4D point holds both houses; the core, the balcony and the rock are on every w', () => {
  const both = (p: V4): boolean => inG(FIRST)(p) && inG(SECOND)(p);
  for (let w = -3; w <= 8; w += 0.05) {
    for (const s of [HOUSE1.tower, HOUSE1.wing, HOUSE2.tower, HOUSE2.wing]) assert.ok(!grid(s, w, 0.5).some(both), `w ${w.toFixed(2)}`);
    for (const p of [[0, 14, 0], [-4.3, 9.85, -5.5], [0, 1, 0]]) assert.ok(sdGroups([p[0], p[1], p[2], w], GS) < 0, `${p} at w ${w.toFixed(2)}`);
  }
  for (const s of [CORE, BALCONY, ...ROCK]) assert.ok(s.lo[3] <= ALLW[0] && s.hi[3] >= ALLW[1]);
});

test('d. on the balcony a slide from 2 to 5.2 never moves him in x, y, z, and the floor never leaves him', () => {
  const g = balcony(), [x, y, z] = g.cam.pos;
  let n = 0;
  while (g.cam.pos[3] < W2) {
    g.step({ strafe: 0, fwd: 0, slide: 1, yaw: 0, pitch: 0, turn: false }, DT);
    const p = g.cam.pos;
    assert.ok(p[0] === x && p[1] === y && p[2] === z, `moved at w ${p[3]}`);
    assert.ok(g.feet === BALCONY.hi[1] && ground(GS, p[0], p[2], p[3], g.feet) === g.feet, `floor at w ${p[3]}`);
    assert.ok(++n < 200, 'stuck');
  }
  assert.equal(g.fell, 0);
});

test('e. at w 2.9 the first house\'s tower is matter and the second\'s air; at 3.1 the other way round', () => {
  assert.ok(grid(HOUSE1.tower, 2.9).some(inG(FIRST)) && !grid(HOUSE2.tower, 2.9).some(inG(SECOND)));
  assert.ok(!grid(HOUSE1.tower, 3.1).some(inG(FIRST)) && grid(HOUSE2.tower, 3.1).some(inG(SECOND)));
});

test('f. R does nothing while a stake is driven; released, the slope eases back to 0 and his slice is level on his own w', () => {
  const [a, b] = [balcony(), balcony()];
  for (const g of [a, b]) walk(g, [[0.1, { use: true }], [0.1, {}]]);
  walk(a, [[1, { turn: true, slide: 1 }], [0.5, { turn: true, fwd: 1 }]]);
  walk(b, [[1, { slide: 1 }], [0.5, { fwd: 1 }]]);
  assert.ok(a.stake && a.k === 0);
  assert.deepEqual([a.cam.pos, a.wb, a.frame().m], [b.cam.pos, b.wb, b.frame().m]);
  const g = balcony(), w = g.cam.pos[3];
  walk(g, [[1.5, { turn: true, slide: 1 }], [0.3, {}]]);
  assert.ok(g.k > 0 && g.k < BOWL_K, `eases, k ${g.k}`);
  walk(g, [[1, {}]]);
  assert.equal(g.k, 0);
  const s = g.slice();
  for (const [x, z] of [[9, 0], [-9, 3], [0, -15]]) assert.equal(s(x, z), w);
  assert.equal(g.cam.pos[3], w);
});

test('g. the slope is held to BOWL_K', () => {
  const g = balcony();
  walk(g, [[3, { turn: true, slide: 1 }]], DT, () => assert.ok(g.k <= BOWL_K));
  assert.equal(g.k, BOWL_K);
  walk(g, [[5, { turn: true, slide: -1 }]], DT, () => assert.ok(g.k >= -BOWL_K));
  assert.equal(g.k, -BOWL_K);
  assert.equal(g.frame().m?.[6], -BOWL_K);
});

test('h. the parts in a row: the whole path ends out, never fell; the selves part ends on the balcony, w 5 to 5.4, level, no bowl', () => {
  const d = house(true), g = d.make() as HouseGame;
  walk(g, d.path);
  assert.ok(g.out && g.fell === 0, `out ${g.out}, fell ${g.fell}`);
  const h = new HouseGame(NOGOAL);
  walk(h, FRONT.path);
  assert.equal(h.world.rooms[h.room].name, SELVES.stations[0].name);
  const [x, , z] = h.cam.pos;
  walk(h, SELVES.path);
  const p = h.cam.pos;
  assert.ok(p[0] === x && p[2] === z && h.feet === BALCONY.hi[1] && p[3] >= 5 && p[3] <= 5.4, `ends at ${p}`);
  assert.ok(h.k === 0 && !h.stake && h.fell === 0);
  assert.ok(near(h.slice()(9, 9), p[3]));
  assert.ok(SELVES.goal?.(p, h.feet, false) && !SELVES.goal?.([x, 0, z, W1], h.feet, false) && !SELVES.goal?.(p, h.feet, true));
});
