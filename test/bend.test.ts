import { test } from 'node:test';
import assert from 'node:assert/strict';
import type { V4 } from '../src/math4.ts';
import { Game, type World } from '../src/lost/game.ts';
import { walk } from '../src/lost/bot.ts';
import { XC, SLANT, SROOMS, sair } from '../src/lost/slant.ts';
import { type Bent, flat, tent, bowl, slope, stands, joined, march } from '../src/lost/bend.ts';

// a fixed sequence, so every run samples the same points
let seed = 5;
const rnd = (): number => ((seed = (seed * 16807) % 2147483647) / 2147483647);

for (const [name, s, k, at] of [
  ['a bowl of slope 0.4', bowl(XC, 9, 1, 0.4), 0.4, [XC + 2, 15]],
  ['a tent of slope 1', tent(0.4, XC, 9, 2.4, 2), 1, [XC + 1.3, 10.1]],
] as [string, Bent, number, [number, number]][]) test(`bend: the march along ${name} never enters the rock and lands on the surface, on the slice`, () => {
  assert.ok(Math.abs(slope(s, ...at) - k) < 0.01, `its slope is ${k}`);
  let hits = 0;
  for (let i = 0; i < 2000; i++) {
    let ro: V4;
    do {
      const x = XC - 2.4 + 4.8 * rnd(), z = 0.2 + 17.6 * rnd();
      ro = [x, 0.2 + 4 * rnd(), z, s(x, z)];
    } while (sair(ro) < 0.05);
    const a = 2 * Math.PI * rnd(), c = 2 * rnd() - 1, r = Math.sqrt(1 - c * c), dir: [number, number, number] = [r * Math.cos(a), c, r * Math.sin(a)];
    let deep = 0;
    const t = march((p) => { const d = sair(p); deep = Math.min(deep, d); return d; }, s, k, ro, dir);
    assert.ok(deep >= -0.002, `ray ${i}: a sample ${-deep} deep in the rock`);
    if (t >= 30) continue;
    hits++;
    const x = ro[0] + dir[0] * t, z = ro[2] + dir[2] * t, p: V4 = [x, ro[1] + dir[1] * t, z, s(x, z)];
    assert.ok(Math.abs(sair(p)) <= 0.01, `ray ${i}: the hit is ${sair(p)} off the surface`);
  }
  assert.ok(hits > 1900, `${hits} of 2000 rays hit`);
});

/** A walker on the slant room whose every step lands on a bowl about the room's middle. */
class Rider extends Game {
  s: Bent;
  constructor(s: Bent) {
    const world: World = { ...SLANT, free: (x, z) => stands(sair, s, x, z) };
    super(0, world);
    this.s = s;
    this.cam.pos[3] = s(this.cam.pos[0], this.cam.pos[2]);
  }
  protected land(q: V4): V4 { return [q[0], q[1], q[2], this.s(q[0], q[2])]; }
}

test('bend: a game whose land rides a bowl is on the slice after a walk; on a level slice w never changes (D1)', () => {
  const g = new Rider(bowl(XC - 2, 0.3, 0.3, 0.4)), w0 = g.cam.pos[3];
  walk(g, [[1.2, { fwd: 1 }], [0.6, { strafe: 1 }], [0.8, { fwd: 1, strafe: -1 }], [0.5, { slide: 1 }]]);
  const [x, , z, w] = g.cam.pos;
  assert.ok(Math.hypot(x - SROOMS[0].start[0], z - SROOMS[0].start[1]) > 2, `he walked: ${g.cam.pos}`);
  assert.ok(Math.abs(w - g.s(x, z)) < 1e-12, `w ${w} on the slice ${g.s(x, z)}`);
  assert.ok(Math.abs(w - w0) > 0.1, `the walk moved him in w: ${w0} -> ${w}`);
  for (const lv of [new Rider(flat(0.3)), new Game(0, SLANT)]) {
    const w0 = lv.cam.pos[3];
    walk(lv, [[1.2, { fwd: 1 }], [0.6, { strafe: 1 }], [0.8, { fwd: 1, strafe: -1 }]]);
    assert.equal(lv.cam.pos[3], w0);
  }
});

// cut-math.js (~/drop/T1819, T1819's sketch maths one dimension down), the few lines this test reads, as they are there
const CM_BODY = 0.15;
const rect = (x0: number, x1: number, w0: number, w1: number) => ({ x0, x1, c: (w0 + w1) / 2, k: 0, h: (w1 - w0) / 2 });
const lean = (x0: number, w0: number, x1: number, w1: number, h: number) => ({ x0, x1, c: w0, k: (w1 - w0) / (x1 - x0), h });
type Band = ReturnType<typeof rect>;
const mid = (s: Band, x: number): number => s.c + s.k * (x - s.x0);
const inside = (s: Band, x: number, w: number): boolean => x >= s.x0 && x <= s.x1 && Math.abs(w - mid(s, x)) <= s.h + 1e-9;
const isAir = (p: { air: Band[] }, x: number, w: number): boolean => p.air.some((s) => inside(s, x, w));
const cmTent = (wb: number, sx: number, sw: number, R: number) => (x: number): number => wb + (sw - wb) * Math.max(0, 1 - Math.abs(x - sx) / R);
const standsOn = (p: { air: Band[] }, f: (x: number) => number, x: number): boolean => [-CM_BODY, 0, CM_BODY].every((d) => isAir(p, x + d, f(x + d)));
function cmJoined(p: { air: Band[] }, f: (x: number) => number, xa: number, xb: number, n = 400): boolean {
  for (let i = 0; i <= n; i++) {
    const x = xa + (xb - xa) * i / n;
    if (!isAir(p, x, f(x))) return false;
  }
  return true;
}
const STAKE = { air: [rect(0.5, 3, 0.5, 5.5), rect(9, 11.5, 0.5, 5.5), lean(3, 1.5, 9, 4.5, 0.35)], start: [1.5, 1.5], gold: [10.5, 4.5], R: 6, mouth: [3, 1.5], wb: 4.5 };

test('bend: stands and joined agree with cut-math.js on its stake place, its x read as z', () => {
  // the sketch in 4D: its x is z, its w is w, 4 wide in x about XC
  const air = (p: V4): number => (Math.abs(p[0] - XC) <= 2 && isAir(STAKE, p[2], p[3]) ? 1 : -1);
  const [mx, mw] = STAKE.mouth, staked = cmTent(STAKE.wb, mx, mw, STAKE.R);
  for (let z = 0; z < 12; z += 0.37) assert.ok(Math.abs(tent(STAKE.wb, XC, mx, mw, STAKE.R)(XC, z) - staked(z)) < 1e-12, 'tent at x = XC is the sketch\'s tent');
  const slices: ((z: number) => number)[] = [staked, cmTent(2, 6, 3.5, 4), ...[0.6, 1.5, 3, 4.5, 5.4].map((w) => () => w)];
  let decided = 0;
  for (const f of slices) {
    const s: Bent = (_x, z) => f(z);
    for (let z = 0.3; z < 11.7; z += 0.05) {
      const me = stands(air, s, XC, z);
      // where the sketch's air does not change within a body of his either way
      if (cmJoined(STAKE, f, z - 0.3, z + 0.3)) { assert.ok(me && standsOn(STAKE, f, z), `stands at ${z}`); decided++; }
      if (!isAir(STAKE, z, f(z))) { assert.ok(!me && !standsOn(STAKE, f, z), `in the rock at ${z}`); decided++; }
    }
    for (let i = 0; i < 300; i++) {
      const za = 12 * rnd(), zb = 12 * rnd();
      assert.equal(joined(air, s, [XC, za], [XC, zb]), cmJoined(STAKE, f, za, zb), `joined ${za} -> ${zb}`);
    }
  }
  assert.ok(decided > 800, `${decided} spots decided`);
  // the stake's fact: no level slice joins the chambers, the staked one does
  const [a, b]: [number, number][] = [[XC, STAKE.start[0]], [XC, STAKE.gold[0]]];
  for (let w = 0.5; w <= 5.5; w += 0.05) assert.ok(!joined(air, flat(w), a, b), `level ${w}`);
  assert.ok(joined(air, (_x, z) => staked(z), a, b));
  assert.ok(joined(air, tent(STAKE.wb, XC, mx, mw, STAKE.R), a, b));
});
