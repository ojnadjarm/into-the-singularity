import { test } from 'node:test';
import assert from 'node:assert/strict';
import type { V4 } from '../src/math4.ts';
import { EYE } from '../src/camera.ts';
import { idle, type Intent } from '../src/lost/game.ts';
import { walk } from '../src/lost/bot.ts';
import { frag, ghostFrag } from '../src/lost/shader.ts';
import { type Group, ground, sdGroups, clear, treadW } from '../src/lost/stair.ts';
import { flat } from '../src/lost/bend.ts';
import { TREADS, RUN, RISE, HW, DROP, FLIGHT_A, CORE, BALCONY } from '../src/lost/house/plan.ts';
import { HouseGame } from '../src/lost/house/game.ts';
import { tone, hplace } from '../src/lost/house/look.ts';
import { PARTS, house } from '../src/lost/house/index.ts';
import { FRONT } from '../src/lost/house/front.ts';
import { SELVES } from '../src/lost/house/selves.ts';
import { TOWER } from '../src/lost/house/tower.ts';
import type { Station } from '../src/lost/house/part.ts';

const DT = 1 / 30;
const GS: Group[] = PARTS.flatMap((p) => p.groups);
const air = (p: V4): number => sdGroups(p, GS);
/** The parts with no goal: he is never out, so every rule can be walked anywhere. */
const NOGOAL = PARTS.map((p) => ({ ...p, goal: undefined }));
/** Facing -x: up flight A. */
const UP_A = -Math.PI / 2;
const LANE_Z = FLIGHT_A.foot[2], TREAD0 = FLIGHT_A.foot[1] + RISE;
/** The stake on A's first tread, 0.22 up from its foot. */
const FOOT_X = FLIGHT_A.foot[0] - 0.22;
const onBalcony = (g: HouseGame): boolean => {
  const [x, , z] = g.cam.pos;
  return x >= BALCONY.lo[0] && x <= BALCONY.hi[0] && z >= BALCONY.lo[2] && z <= BALCONY.hi[2] && Math.abs(g.feet - BALCONY.hi[1]) < 1e-6;
};
const near = (a: number, b: number): boolean => Math.abs(a - b) < 1e-6;
/** He stands: the ground under his middle is at his feet. */
const stands = (g: HouseGame): boolean => Math.abs(ground(GS, g.cam.pos[0], g.cam.pos[2], g.cam.pos[3], g.feet) - g.feet) < 1e-6;
/** His body is air on the slice his body is on. */
const free = (g: HouseGame): boolean => clear(air, g.ride && g.stake ? g.slice() : flat(g.cam.pos[3]), g.cam.pos[0], g.cam.pos[2], g.feet);

/** Put him at x z w, feet high, in station room, facing +z turned by yaw. */
function at(g: HouseGame, room: number, x: number, z: number, w: number, feet: number, yaw = 0): HouseGame {
  g.place(room);
  g.cam.pos = [x, feet + EYE, z, w];
  g.feet = feet;
  g.wb = w;
  if (yaw) g.cam.yaw(yaw);
  return g;
}
/** Staked on A's first tread at w 0 (or `off` further along +x on the terrace), facing up the flight. */
function staked(off = 0, ride = true): HouseGame {
  const g = new HouseGame(NOGOAL);
  g.ride = ride;
  at(g, 1, FOOT_X + off, LANE_Z, 0, off ? FLIGHT_A.foot[1] : TREAD0, UP_A);
  walk(g, [[0.1, { use: true }], [0.1, {}]]);
  assert.ok(g.stake);
  return g;
}
/** The treads of A at their middles that are matter on his slice. */
function treadsIn(g: HouseGame): number {
  const s = g.slice();
  let n = 0;
  for (let i = 0; i < TREADS; i++) {
    const x = FLIGHT_A.foot[0] - RUN * (i + 0.5);
    if (air([x, FLIGHT_A.foot[1] + (i + 1) * RISE - 0.01, LANE_Z, s(x, LANE_Z)]) < 0) n++;
  }
  return n;
}
/** A's treads within HW of a level slice at w. */
const count = (w: number): number => Array.from({ length: TREADS }, (_, i) => treadW(FLIGHT_A, i)).filter((t) => Math.abs(w - t) <= HW).length;
/** Can he walk from the terrace by A's foot to the balcony on the level slice w? A flood over a 0.1 grid by ground, STEP and DROP (his body left out: a superset of his ways). */
function joins(w: number): boolean {
  const seen = new Set<string>(), todo: [number, number, number][] = [[38, -66, 6]];
  while (todo.length) {
    const [ix, iz, feet] = todo.pop()!;
    const key = `${ix},${iz},${feet.toFixed(3)}`;
    if (seen.has(key)) continue;
    seen.add(key);
    const x = ix / 10, z = iz / 10;
    if (x >= BALCONY.lo[0] && x <= BALCONY.hi[0] && z >= BALCONY.lo[2] && z <= BALCONY.hi[2] && feet >= BALCONY.hi[1] - 1e-6) return true;
    for (const [dx, dz] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const jx = ix + dx, jz = iz + dz;
      if (jx < -80 || jx > 80 || jz < -80 || jz > -36) continue;
      const h = ground(GS, jx / 10, jz / 10, w, feet);
      if (h >= feet - DROP) todo.push([jx, jz, h]);
    }
  }
  return false;
}

test('a. no level slice from w -1.5 to 3 joins the terrace and the balcony; flight A shows 4 or 5 treads, 4 at w 0', () => {
  for (let k = 0; k <= 90; k++) {
    const w = -1.5 + k * 0.05;
    assert.ok(!joins(w), `a way up on the level slice w ${w.toFixed(2)}`);
    if (w - HW >= treadW(FLIGHT_A, 0) && w + HW <= treadW(FLIGHT_A, TREADS - 1)) assert.ok([4, 5].includes(count(w)), `w ${w.toFixed(2)}: ${count(w)}`);
  }
  assert.equal(count(0), 4);
});

test('b. staked at A\'s foot, the rest slid 2: all 16 treads in his slice, he walks up, his w on the slice, the rest\'s w on the balcony; also at 1.6 and 2.1', () => {
  for (const wb of [2, 1.6, 2.1]) {
    const g = staked();
    if (wb === 2) walk(g, [[1.66, { slide: 1 }]]);
    else g.wb = wb;
    assert.ok(Math.abs(g.wb - wb) < 1e-9, `rest ${g.wb}`);
    assert.equal(treadsIn(g), TREADS, `rest ${wb}`);
    walk(g, [[3.4, { fwd: 1 }]], DT, () => assert.ok(Math.abs(g.cam.pos[3] - g.slice()(g.cam.pos[0], g.cam.pos[2])) < 1e-9));
    assert.ok(onBalcony(g), `rest ${wb}: at ${g.cam.pos.map((x) => x.toFixed(2))}, feet ${g.feet}`);
    assert.ok(Math.abs(g.cam.pos[3] - wb) < 1e-9);
    assert.equal(g.fell, 0);
  }
});

test('c. slid kata, or staked 3 away from the foot: no way up, he still stands, nothing is lost', () => {
  for (const [off, slide] of [[0, -1], [3, 1]]) {
    const g = staked(off);
    walk(g, [[1.66, { slide }]]);
    walk(g, [[4, { fwd: 1 }]], DT, () => assert.ok(g.feet < BALCONY.hi[1] - 0.1 && g.feet >= FLIGHT_A.foot[1] - 1e-6 && free(g)));
    // back down to the terrace, pull the stake: he stands where he was, level
    walk(g, [[2, { fwd: -1 }], [0.1, { use: true }], [1, {}]], DT, () => assert.ok(free(g)));
    assert.equal(g.stake, null);
    assert.ok(stands(g) && free(g));
    assert.equal(g.fell, 0);
    assert.equal(g.out, false);
  }
});

test('d. the stake pulled mid flight: he keeps the treads about him; a slide sets him down on the terrace, never inside matter, fell 0', () => {
  const g = staked();
  walk(g, [[1.66, { slide: 1 }], [1.5, { fwd: 1 }]]);
  assert.ok(g.feet > 7.5, `feet ${g.feet}`);
  walk(g, [[0.1, { use: true }], [1, {}], [1, { slide: -1 }], [0.5, {}]], DT, () => assert.ok(free(g)));
  assert.equal(g.stake, null);
  assert.ok(Math.abs(g.feet - FLIGHT_A.foot[1]) < 1e-6 && stands(g), `feet ${g.feet}`);
  assert.equal(g.fell, 0);
});

test('e. D1: with no stake walking never changes w; with ride false it never does, staked or not', () => {
  for (const ride of [true, false]) {
    const g = new HouseGame(NOGOAL);
    g.ride = ride;
    let n = 0;
    for (const [secs, hold] of FRONT.path) {
      const i: Intent = { ...idle(), ...hold };
      for (let t = 0; t < secs - 1e-9; t += DT) {
        const w = g.cam.pos[3], was = !!g.stake;
        g.step(i, DT);
        const plain = !was && !g.stake;
        if (!i.slide && (ride ? plain : true) || (!ride && i.slide && was)) { assert.equal(g.cam.pos[3], w, `ride ${ride}`); n++; }
      }
    }
    assert.ok(n > 200, `${n} frames`);
  }
});

test('f. from the start pose the core spans at least 40 % of the picture\'s height', () => {
  const g = new HouseGame(), p = g.cam.pos, { u, f } = g.cam.basis();
  const ys: number[] = [];
  for (const x of [CORE.lo[0], CORE.hi[0]]) for (const y of [CORE.lo[1], CORE.hi[1]]) for (const z of [CORE.lo[2], CORE.hi[2]]) {
    const d = [x - p[0], y - p[1], z - p[2]], df = d[0] * f[0] + d[1] * f[1] + d[2] * f[2];
    assert.ok(df > 0);
    ys.push(1.3 * (d[0] * u[0] + d[1] * u[1] + d[2] * u[2]) / df);
  }
  const span = (Math.min(1, Math.max(...ys)) - Math.max(-1, Math.min(...ys))) / 2;
  assert.ok(span >= 0.4, `span ${span}`);
});

test('g. a step off the stage, the terrace or the balcony is refused; the sea, or a fall over 3 under his station, puts him back there', () => {
  const g = new HouseGame(NOGOAL);
  at(g, 0, 1.8, -17, 0, 0.5);
  walk(g, [[1, { strafe: 1 }]]);
  assert.ok(g.cam.pos[0] <= 2 && near(g.feet, 0.5), 'stage');
  at(g, 1, 3, -6.8, 0, 6);
  walk(g, [[1, { fwd: -1 }]]);
  assert.ok(g.cam.pos[2] >= -7 && near(g.feet, 6), 'terrace');
  for (const [hold, ok] of [[{ fwd: -1 }, () => g.cam.pos[2] >= BALCONY.lo[2]], [{ strafe: -1 }, () => g.cam.pos[0] >= BALCONY.lo[0]]] as const) {
    at(g, 1, -4.3, -6.5, 2, 10);
    walk(g, [[1, hold]]);
    assert.ok(ok() && near(g.feet, 10), 'balcony');
  }
  assert.equal(g.fell, 0);
  for (const [room, x, z, feet] of [[0, 15, -15, 3], [1, 10, -6, 6]]) {
    at(g, room, x, z, 0, feet);
    walk(g, [[1.5, {}]]);
    const s = g.world.rooms[room] as Station;
    assert.equal(g.room, room);
    assert.deepEqual([g.cam.pos[0], g.cam.pos[2], g.cam.pos[3], g.feet], [s.start[0], s.start[1], s.start[2], s.feet]);
  }
  assert.equal(g.fell, 2);
});

test('h. a tread\'s tone: below 0 kata of him, above 0 ana, 0 within 0.05', () => {
  assert.ok(tone(-0.2, 0) < 0 && tone(0.7, 1) < 0);
  assert.ok(tone(0.2, 0) > 0 && tone(1.7, 1.5) > 0);
  for (const d of [0, 0.049, -0.049, 0.03]) assert.equal(tone(2 + d, 2), 0);
});

test('i. the parts in a row: each ends where the next starts; the whole path ends out, never fell, within 40 s', () => {
  const d = house(true), g = d.make() as HouseGame;
  assert.deepEqual(PARTS.map((p) => p.mark), ['front', 'selves', 'tower']);
  assert.deepEqual(d.marks, { front: 0, selves: FRONT.path.reduce((t, [s]) => t + s, 0), tower: [...FRONT.path, ...SELVES.path].reduce((t, [s]) => t + s, 0) });
  const secs = d.path.reduce((t, [s]) => t + s, 0);
  walk(g, d.path);
  assert.ok(g.out && g.fell === 0 && secs <= 40, `out ${g.out}, fell ${g.fell}, ${secs} s`);
  const h = new HouseGame(NOGOAL);
  walk(h, FRONT.path);
  const [x, , z, w] = h.cam.pos;
  assert.ok(Math.abs(x + 4.3) < 0.35 && Math.abs(z + 5.5) < 0.35 && h.feet === 10 && w >= 1.5 && w <= 2.1 && !h.stake, `front ends at ${h.cam.pos}, feet ${h.feet}`);
  walk(h, SELVES.path);
  assert.ok(h.cam.pos[0] === x && h.cam.pos[2] === z && h.feet === 10 && h.cam.pos[3] >= 5 && h.cam.pos[3] <= 5.4, `selves ends at ${h.cam.pos}`);
  walk(h, TOWER.path);
  assert.equal(h.fell, 0);
});

test('j. the house holds at most 32 slabs, 6 flights, 4 ramps; its shaders within 56000 bytes', () => {
  const n = (k: keyof Group): number => GS.reduce((t, g) => t + (g[k]?.length ?? 0), 0);
  assert.ok(n('slabs') <= 32 && n('flights') <= 6 && n('ramps') <= 4);
  for (const plain of [false, true]) {
    const pl = hplace(plain);
    assert.ok(frag(pl).length <= 56000, `view ${frag(pl).length}`);
    assert.ok(ghostFrag(pl).length <= 56000);
  }
});

