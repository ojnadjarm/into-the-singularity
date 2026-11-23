import { test } from 'node:test';
import assert from 'node:assert/strict';
import type { V4 } from '../src/math4.ts';
import { EYE } from '../src/camera.ts';
import { idle, type Intent } from '../src/lost/game.ts';
import { walk } from '../src/lost/bot.ts';
import { type Group, type Flight, type Slab, ground, sdGroups, clear, treadW } from '../src/lost/stair.ts';
import { type Bent, flat, tent } from '../src/lost/bend.ts';
import { TREADS, RUN, RISE, R, STAKE_K, DROP, BALCONY, FLIGHT_T1, FLIGHT_T2, L1, L2 } from '../src/lost/house/plan.ts';
import { HouseGame } from '../src/lost/house/game.ts';
import { tone } from '../src/lost/house/look.ts';
import { PARTS, house } from '../src/lost/house/index.ts';
import { TOWER } from '../src/lost/house/tower.ts';
import type { Station } from '../src/lost/house/part.ts';

const DT = 1 / 30;
const GS: Group[] = PARTS.flatMap((p) => p.groups);
const air = (p: V4): number => sdGroups(p, GS);
const NOGOAL = PARTS.map((p) => ({ ...p, goal: undefined }));
/** Stations 3 and 4: the tower part's two. */
const S3 = PARTS.flatMap((p) => p.stations).length - TOWER.stations.length, S4 = S3 + 1;
/** Facing +x: up T1; facing -x: up T2. */
const EAST = Math.PI / 2, WEST = -Math.PI / 2;
const T1Z = FLIGHT_T1.foot[2], T2Z = FLIGHT_T2.foot[2];
/** Where he stakes: 0.1 before each flight's foot, on the floor it leaves. */
const T1X = FLIGHT_T1.foot[0] - 0.1, T2X = FLIGHT_T2.foot[0] + 0.1;
const top = (s: Slab): number => s.hi[1];
const on = (s: Slab, g: HouseGame): boolean => {
  const [x, , z] = g.cam.pos;
  return x >= s.lo[0] && x <= s.hi[0] && z >= s.lo[2] && z <= s.hi[2] && Math.abs(g.feet - top(s)) < 1e-6;
};
const stands = (g: HouseGame): boolean => Math.abs(ground(GS, g.cam.pos[0], g.cam.pos[2], g.cam.pos[3], g.feet) - g.feet) < 1e-6;
const free = (g: HouseGame): boolean => clear(air, g.ride && g.stake ? g.slice() : flat(g.cam.pos[3]), g.cam.pos[0], g.cam.pos[2], g.feet);

/** Put him at x z w, feet high, in station room, facing +z turned by yaw. */
function at(g: HouseGame, room: number, x: number, z: number, w: number, feet: number, yaw: number): HouseGame {
  g.place(room);
  g.cam.pos = [x, feet + EYE, z, w];
  g.feet = feet;
  g.wb = w;
  g.cam.yaw(yaw);
  return g;
}
/** Staked at a flight's foot at w, the rest slid by dw (Q or E held). */
function staked(t2: boolean, w: number, dw: number): HouseGame {
  const g = new HouseGame(NOGOAL);
  if (t2) at(g, S4, T2X, T2Z, w, top(L1), WEST);
  else at(g, S3, T1X, T1Z, w, top(BALCONY), EAST);
  walk(g, [[0.1, { use: true }], [0.1, {}], [Math.abs(dw) / 1.2, { slide: Math.sign(dw) }]]);
  assert.ok(g.stake && Math.abs(g.wb - (w + dw)) < 1e-9, `rest at ${g.wb}`);
  return g;
}
/** Can he walk from x z at feet onto the slab on the slice? A flood over a 0.1 grid by ground, STEP and DROP (his body left out: a superset of his ways). */
function joins(s: Bent, from: [number, number, number], to: Slab): boolean {
  const seen = new Set<string>(), todo: [number, number, number][] = [[Math.round(from[0] * 10), Math.round(from[1] * 10), from[2]]];
  while (todo.length) {
    const [ix, iz, feet] = todo.pop()!;
    const key = `${ix},${iz},${feet.toFixed(3)}`;
    if (seen.has(key)) continue;
    seen.add(key);
    const x = ix / 10, z = iz / 10;
    if (x >= to.lo[0] && x <= to.hi[0] && z >= to.lo[2] && z <= to.hi[2] && feet >= top(to) - 1e-6) return true;
    for (const [dx, dz] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const jx = ix + dx, jz = iz + dz;
      if (jx < -60 || jx > 60 || jz < -75 || jz > -35) continue;
      const h = ground(GS, jx / 10, jz / 10, s(jx / 10, jz / 10), feet);
      if (h >= feet - DROP) todo.push([jx, jz, h]);
    }
  }
  return false;
}
const FROM_B: [number, number, number] = [-4.3, -5.5, top(BALCONY)], FROM_L1: [number, number, number] = [4.2, -5.5, top(L1)];
/** Tread i of a flight: the middle of its top, just inside. */
const treadAt = (f: Flight, i: number): [number, number, number] => {
  const d = f.axis[1] === '+' ? 1 : -1, a = (i + 0.5) * f.run * d, y = f.foot[1] + (i + 1) * f.rise - 0.01;
  return f.axis[0] === 'x' ? [f.foot[0] + a, y, f.foot[2]] : [f.foot[0], y, f.foot[2] + a];
};
/** The flights of the house by their place: a flight and its foot's wider window share a foot and an axis. */
const FAMILIES = (() => {
  const m = new Map<string, Flight[]>();
  for (const f of GS.flatMap((g) => g.flights ?? [])) { const k = `${f.foot} ${f.axis}`; m.set(k, [...(m.get(k) ?? []), f]); }
  return [...m.values()];
})();

test('a. no level slice joins the balcony and L1, or L1 and L2', () => {
  for (let k = 0; k <= 120; k++) {
    const w = 1 + k * 0.05;
    assert.ok(!joins(flat(w), FROM_B, L1), `balcony to L1 at w ${w.toFixed(2)}`);
    assert.ok(!joins(flat(w), FROM_L1, L2), `L1 to L2 at w ${w.toFixed(2)}`);
  }
});

test('b. staked at T1\'s foot at w 5 to 5.4: slid kata 2 the balcony and L1 are joined and he climbs; slid ana 2 they are not, he still stands', () => {
  for (const w of [5, 5.1, 5.2, 5.3, 5.4]) {
    const g = staked(false, w, -2);
    assert.ok(joins(g.slice(), FROM_B, L1), `kata, w ${w}`);
    walk(g, [[3.4, { fwd: 1 }]], DT, () => assert.ok(free(g)));
    assert.ok(on(L1, g) && g.fell === 0, `kata, w ${w}: at ${g.cam.pos.map((x) => x.toFixed(2))}, feet ${g.feet}`);
    const h = staked(false, w, 2);
    assert.ok(!joins(h.slice(), FROM_B, L1), `ana, w ${w}`);
    walk(h, [[3.4, { fwd: 1 }]], DT, () => assert.ok(free(h)));
    assert.ok(h.feet < top(L1) - 0.1 && stands(h) && h.fell === 0, `ana, w ${w}: feet ${h.feet}`);
  }
});

test('c. staked at T2\'s foot at w 2.9 to 3.4: slid ana 2 L1 and L2 are joined and he climbs; slid kata 2 they are not, he still stands', () => {
  for (const w of [2.9, 3, 3.1, 3.2, 3.3, 3.4]) {
    const g = staked(true, w, 2);
    assert.ok(joins(g.slice(), FROM_L1, L2), `ana, w ${w}`);
    walk(g, [[3.4, { fwd: 1 }]], DT, () => assert.ok(free(g)));
    assert.ok(on(L2, g) && g.fell === 0, `ana, w ${w}: at ${g.cam.pos.map((x) => x.toFixed(2))}, feet ${g.feet}`);
    const h = staked(true, w, -2);
    assert.ok(!joins(h.slice(), FROM_L1, L2), `kata, w ${w}`);
    walk(h, [[3.4, { fwd: 1 }]], DT, () => assert.ok(free(h)));
    assert.ok(h.feet < top(L2) - 0.1 && stands(h) && h.fell === 0, `kata, w ${w}: feet ${h.feet}`);
  }
});

test('d. T1\'s middle tread is cold from the balcony at 5.2, T2\'s warm from L1 at 3.2', () => {
  assert.ok(tone(treadW(FLIGHT_T1, TREADS / 2), 5.2) < 0);
  assert.ok(tone(treadW(FLIGHT_T2, TREADS / 2), 3.2) > 0);
});

test('e. on every level w the foot shows its first 3 treads: T1 from 5 to 5.4, T2 from 2.9 to 3.4', () => {
  for (const [f, w0, w1] of [[FLIGHT_T1, 5, 5.4], [FLIGHT_T2, 2.9, 3.4]] as const)
    for (let w = w0; w <= w1 + 1e-9; w += 0.02)
      for (let i = 0; i < 3; i++) assert.ok(air([...treadAt(f, i), w]) < 0, `${f === FLIGHT_T1 ? 'T1' : 'T2'} tread ${i} at w ${w.toFixed(2)}`);
});

test('f. on no slice he can make do two flights share a tread\'s place', () => {
  assert.equal(FAMILIES.length, 4);
  const treads = FAMILIES.map((fam) => Array.from({ length: fam[0].n }, (_, i) => treadAt(fam[0], i)));
  const stakes = treads.flat().filter(([, y]) => y > 6);
  let n = 0;
  for (const [sx, , sz] of stakes) for (let sw = -1; sw <= 7; sw += 1) for (let wb = sw - R * STAKE_K; wb <= sw + R * STAKE_K + 1e-9; wb += 0.4) {
    const s = tent(wb, sx, sz, sw, R);
    for (let a = 0; a < FAMILIES.length; a++) for (const [x, y, z] of treads[a]) {
      const p: V4 = [x, y, z, s(x, z)];
      if (sdGroups(p, [{ flights: FAMILIES[a] }]) >= 0) continue;
      n++;
      for (let b = 0; b < FAMILIES.length; b++) if (b !== a) assert.ok(sdGroups(p, [{ flights: FAMILIES[b] }]) >= 0, `at ${p}`);
    }
  }
  assert.ok(n > 1000, `${n} treads seen`);
});

test('g. the stake pulled mid flight: he stands, a slide drops him, never inside matter, and puts him back at his station', () => {
  for (const [t2, room] of [[false, S3], [true, S4]] as const) {
    const g = staked(t2, t2 ? 3.2 : 5.2, t2 ? 2 : -2), st = g.world.rooms[room] as Station;
    walk(g, [[1.5, { fwd: 1 }]]);
    const feet = g.feet;
    assert.ok(feet > (t2 ? top(L1) : top(BALCONY)) + 1, `mid flight, feet ${feet}`);
    walk(g, [[0.1, { use: true }], [1, {}]], DT, () => assert.ok(free(g)));
    assert.ok(!g.stake && g.feet === feet && stands(g) && g.room === room);
    walk(g, [[0.5, { slide: t2 ? -1 : 1 }], [1.5, {}]], DT, () => assert.ok(free(g)));
    assert.equal(g.fell, 1);
    assert.equal(g.room, room);
    assert.deepEqual([g.cam.pos[0], g.cam.pos[2], g.cam.pos[3], g.feet], [st.start[0], st.start[1], st.start[2], st.feet]);
  }
  assert.equal(PARTS.flatMap((p) => p.stations)[S3].start[2], 5.2);
  assert.equal(PARTS.flatMap((p) => p.stations)[S4].start[2], 3.2);
});

test('h. D1: with no stake driven walking never changes w', () => {
  const g = new HouseGame(NOGOAL);
  walk(g, [...PARTS[0].path, ...PARTS[1].path]);
  let n = 0;
  for (const [secs, hold] of TOWER.path) {
    const i: Intent = { ...idle(), ...hold };
    for (let t = 0; t < secs - 1e-9; t += DT) {
      const w = g.cam.pos[3], was = !!g.stake;
      g.step(i, DT);
      if (!i.slide && !was && !g.stake) { assert.equal(g.cam.pos[3], w); n++; }
    }
  }
  assert.ok(n > 60, `${n} frames`);
});

test('i. the parts in a row: the bot walks from the sea to the door, out, never fell, within 60 s', () => {
  const d = house(true), g = d.make() as HouseGame;
  const secs = d.path.reduce((t, [s]) => t + s, 0);
  let fell = 0;
  walk(g, d.path, DT, () => { fell = Math.max(fell, g.fell); });
  assert.ok(g.out && fell === 0 && secs <= 60, `out ${g.out}, fell ${fell}, ${secs} s`);
  assert.ok(on(L2, g), `at ${g.cam.pos.map((x) => x.toFixed(2))}, feet ${g.feet}`);
  assert.ok(TOWER.goal?.(g.cam.pos, g.feet, false) && !TOWER.goal?.([0, 0, -19, 0], 0.5, false));
});
