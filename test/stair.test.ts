import { test } from 'node:test';
import assert from 'node:assert/strict';
import type { V4 } from '../src/math4.ts';
import { Game, FALL, PILOT, type World } from '../src/lost/game.ts';
import { EYE } from '../src/camera.ts';
import { walk, PATHS } from '../src/lost/bot.ts';
import { type Bent, flat, tent, march } from '../src/lost/bend.ts';
import { type Group, type Flight, type Ramp, type Slab, ALLW, STEP, treadW, sdGroups, ground, clear, groupsGLSL } from '../src/lost/stair.ts';

// a fixed sequence, so every run samples the same points
let seed = 11;
const rnd = (): number => ((seed = (seed * 16807) % 2147483647) / 2147483647);
const lerp = (a: number, b: number, t: number): number => a + (b - a) * t;

// brute force: every tread a box in world coordinates, a ramp its sheared box solved by coordinate descent
type Shape = { lo: V4; hi: V4 } | { ramp: Ramp };
const ax = (a: Flight['axis']): [number, number, number] => [a[0] === 'x' ? 0 : 2, a[0] === 'x' ? 2 : 0, a[1] === '+' ? 1 : -1];
function treads(f: Flight): Shape[] {
  const [a, c, s] = ax(f.axis);
  return Array.from({ length: f.n }, (_, i) => {
    const lo: V4 = [0, f.foot[1] + i * f.rise - f.th, 0, treadW(f, i) - f.hw], hi: V4 = [0, f.foot[1] + (i + 1) * f.rise, 0, treadW(f, i) + f.hw];
    [lo[a], hi[a]] = [f.foot[a] + s * i * f.run, f.foot[a] + s * (i + 1) * f.run].sort((m, n) => m - n);
    [lo[c], hi[c]] = [f.foot[c] - f.width / 2, f.foot[c] + f.width / 2];
    return { lo, hi };
  });
}
const shapes = (gs: Group[]): Shape[] => gs.flatMap((g) => [...(g.slabs ?? []), ...(g.flights ?? []).flatMap(treads), ...(g.ramps ?? []).map((ramp) => ({ ramp }))]);
const clamp = (x: number, a: number, b: number): number => Math.max(a, Math.min(b, x));
/** p lies in the shape, at least e within its faces. */
function contains(sh: Shape, p: V4, e = 0): boolean {
  if ('lo' in sh) return p.every((v, i) => v >= sh.lo[i] + e && v <= sh.hi[i] - e);
  const r = sh.ramp, [a, c, s] = ax(r.axis), k = r.rise / r.len, kw = r.dw / r.len, pa = s * (p[a] - r.foot[a]), dy = p[1] - r.foot[1] - k * pa;
  return pa >= e && pa <= r.len - e && Math.abs(p[c] - r.foot[c]) <= r.width / 2 - e && dy <= -e && dy >= -r.th + e && Math.abs(p[3] - r.w0 - kw * pa) <= r.hw - e;
}
/** Unsigned distance to a shape, 0 inside. */
function dist(sh: Shape, p: V4): number {
  if ('lo' in sh) return Math.hypot(...p.map((v, i) => Math.max(sh.lo[i] - v, 0, v - sh.hi[i])));
  const r = sh.ramp, [a, c, s] = ax(r.axis), k = r.rise / r.len, kw = r.dw / r.len;
  const pa = s * (p[a] - r.foot[a]), pc = p[c] - r.foot[c], py = p[1] - r.foot[1], pw = p[3] - r.w0;
  let u = clamp(pa, 0, r.len), sy = 0, tw = 0;
  for (let i = 0; i < 400; i++) {
    sy = clamp(py - k * u, -r.th, 0); tw = clamp(pw - kw * u, -r.hw, r.hw);
    u = clamp((pa + k * (py - sy) + kw * (pw - tw)) / (1 + k * k + kw * kw), 0, r.len);
  }
  sy = clamp(py - k * u, -r.th, 0); tw = clamp(pw - kw * u, -r.hw, r.hw);
  return Math.hypot(pa - u, pc - clamp(pc, -r.width / 2, r.width / 2), py - k * u - sy, pw - kw * u - tw);
}
const brute = (ss: Shape[], p: V4): number => Math.min(...ss.map((s) => dist(s, p)));
const inside = (ss: Shape[], p: V4, e = 0): boolean => ss.some((s) => contains(s, p, e));

const slab = (x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, w: [number, number] = ALLW): Slab => ({ lo: [x0, y0, z0, w[0]], hi: [x1, y1, z1, w[1]] });
const flight = (o: Partial<Flight>): Flight => ({ foot: [0, 0, 2], axis: 'z+', n: 16, run: 0.4, rise: 0.25, width: 1.6, th: 0.3, w0: 0, dw: 0, hw: ALLW[1], ...o });
const ramp = (o: Partial<Ramp>): Ramp => ({ foot: [0, 0, 2], axis: 'z+', len: 8, rise: 2, width: 1.6, th: 0.3, w0: 0, dw: 0, hw: ALLW[1], ...o });

// every kind and axis: a slab, a straight flight, a flight leaning in w, a ramp, a ramp whose window leans
const MIX: Group[] = [
  { slabs: [slab(-3, -1, 0, 2, -3, -1, [-0.5, 1.5])], flights: [flight({ foot: [-2, 0, 0], n: 8 })] },
  { flights: [flight({ foot: [3, 0.5, -2], axis: 'x-', n: 10, w0: 0.2, dw: 0.125, hw: 0.3 })] },
  { ramps: [ramp({ foot: [1, 0, 5], axis: 'z-', len: 4, rise: 1.4, dw: 1, hw: 0.3 }), ramp({ foot: [-4, 0, 3], axis: 'x+', len: 3, rise: 1 })] },
];
const MIXS = shapes(MIX);
const somewhere = (): V4 => [lerp(-6, 6, rnd()), lerp(-1, 5, rnd()), lerp(-5, 7, rnd()), lerp(-1, 2.5, rnd())];

test('stair: the field is never above the brute-force 4D distance, and 0 on the surface', (t) => {
  let worst = -Infinity;
  for (let i = 0; i < 20000; i++) {
    const p = somewhere(), d = sdGroups(p, MIX);
    if (inside(MIXS, p)) { assert.ok(d <= 1e-9, `inside at ${p}: ${d}`); continue; }
    const b = brute(MIXS, p);
    worst = Math.max(worst, d - b);
    assert.ok(d <= b + 1e-6, `at ${p}: field ${d} over the true ${b}`);
  }
  t.diagnostic(`worst overshoot against brute force ${worst.toExponential(2)}`);
  let on = 0;
  for (const sh of MIXS) for (let k = 0; k < 60; k++) {
    let p: V4;
    if ('lo' in sh) {
      p = sh.lo.map((l, i) => lerp(l, sh.hi[i], rnd())) as V4;
      const a = Math.floor(rnd() * 4);
      p[a] = rnd() < 0.5 ? sh.lo[a] : sh.hi[a];
    } else {
      const r = sh.ramp, [a, c, s] = ax(r.axis), q = [rnd() * r.len, lerp(-r.width / 2, r.width / 2, rnd()), -r.th * rnd(), lerp(-r.hw, r.hw, Math.min(1, rnd()))];
      const f = Math.floor(rnd() * 4);
      q[f] = [rnd() < 0.5 ? 0 : r.len, (rnd() < 0.5 ? -1 : 1) * r.width / 2, rnd() < 0.5 ? 0 : -r.th, (rnd() < 0.5 ? -1 : 1) * r.hw][f];
      p = [0, r.foot[1] + q[0] * r.rise / r.len + q[2], 0, r.w0 + r.dw * q[0] / r.len + q[3]];
      p[a] = r.foot[a] + s * q[0]; p[c] = r.foot[c] + q[1];
    }
    if (inside(MIXS, p, 1e-9)) continue;
    on++;
    assert.ok(Math.abs(sdGroups(p, MIX)) <= 1e-3, `on the surface at ${p}: ${sdGroups(p, MIX)}`);
  }
  assert.ok(on > 1000, `${on} surface points`);
});

test('stair: the march never passes through a tread, on a level slice and on a tent of slope 0.5', () => {
  for (const [s, k] of [[flat(0.9), 0], [tent(2.9, 0, 1, 0.9, 4), 0.5]] as [Bent, number][]) {
    let hits = 0;
    for (let i = 0; i < 200; i++) {
      let ro: V4;
      do { const x = lerp(-6, 6, rnd()), z = lerp(-5, 7, rnd()); ro = [x, lerp(0, 4, rnd()), z, s(x, z)]; } while (sdGroups(ro, MIX) < 0.05);
      // aimed at a tread of the leaning flight or the straight one
      const f = MIX[i % 2].flights![0], j = Math.floor(rnd() * f.n), tr = treads(f)[j] as { lo: V4; hi: V4 };
      const goal = [lerp(tr.lo[0], tr.hi[0], rnd()), lerp(tr.lo[1], tr.hi[1], rnd()), lerp(tr.lo[2], tr.hi[2], rnd())];
      const v = [goal[0] - ro[0], goal[1] - ro[1], goal[2] - ro[2]], n = Math.hypot(...v), dir = v.map((c) => c / n) as [number, number, number];
      const at = (t: number): V4 => { const x = ro[0] + dir[0] * t, z = ro[2] + dir[2] * t; return [x, ro[1] + dir[1] * t, z, s(x, z)]; };
      const tm = march((p) => sdGroups(p, MIX), s, k, ro, dir, 15);
      for (let t = 0; t < tm - 0.01; t += 0.002) assert.ok(!inside(MIXS, at(t)), `ray ${i}: the march ends at ${tm}, the matter begins at ${t}`);
      if (tm < 15) hits++;
    }
    assert.ok(hits > 100, `${hits} rays meet matter`);
  }
});

/** A test world of groups on a level slice: a floor at 0 unless `floor` is false. */
function world(gs: Group[], o: Partial<World> = {}, floor = true, start: [number, number, number] = [0, 0.5, 0]): World {
  const air = (p: V4): number => sdGroups(p, gs);
  return { rooms: [{ name: 't', line: '', start }], free: (x, z, w, y = 0) => clear(air, flat(w), x, z, y), roomAt: () => 0, exitZ: 1e9, creature: false,
    ground: (x, z, w, f) => (floor ? Math.max(0, ground(gs, x, z, w, f)) : ground(gs, x, z, w, f)), drop: 1.2, ...o };
}
/** A walker whose every step lands on the slice s. */
class Rider extends Game {
  s: Bent;
  constructor(gs: Group[], s: Bent) {
    const air = (p: V4): number => sdGroups(p, gs);
    super(0, { ...world(gs), free: (x, z, _w, y = 0) => clear(air, s, x, z, y) });
    this.s = s;
    this.cam.pos[3] = s(this.cam.pos[0], this.cam.pos[2]);
  }
  protected land(q: V4): V4 { return [q[0], q[1], q[2], this.s(q[0], q[2])]; }
}
/** Walk and return the largest change of his eye in one frame. */
function jumps(g: Game, path: Parameters<typeof walk>[1]): number {
  let y = g.cam.pos[1], worst = 0;
  walk(g, path, 1 / 30, () => { worst = Math.max(worst, Math.abs(g.cam.pos[1] - y)); y = g.cam.pos[1]; });
  return worst;
}

test('stair: a bot holding forward climbs 16 treads to feet 4 and walks back down to 0, its eye easing', () => {
  const g = new Game(0, world([{ flights: [flight({})] }]));
  const up = jumps(g, [[5, { fwd: 1 }]]);
  assert.equal(g.feet, 4);
  assert.ok(Math.abs(g.cam.pos[1] - 4 - EYE) < 1e-3, `eye ${g.cam.pos[1]}`);
  const down = jumps(g, [[5, { fwd: -1 }]]);
  assert.equal(g.feet, 0);
  assert.ok(up <= 0.1 && down <= 0.1, `the eye moved ${up} up, ${down} down in one frame`);
  g.step({ strafe: 0, fwd: 0, slide: 0, yaw: 0, pitch: 0, turn: false }, 0);
  assert.equal(g.cam.pos[1], EYE, 'exact at dt 0');
});

test('stair: a riser higher than STEP stops him, one under it does not', () => {
  for (const [h, up] of [[STEP + 0.05, false], [STEP - 0.02, true]] as [number, boolean][]) {
    const g = new Game(0, world([{ slabs: [slab(-1, 1, 0, h, 2, 6)] }]));
    walk(g, [[1.5, { fwd: 1 }]]);
    assert.equal(g.feet, up ? h : 0, `riser ${h}`);
    assert.ok(up ? g.cam.pos[2] > 2 : g.cam.pos[2] < 2 - 0.2, `riser ${h}: at z ${g.cam.pos[2]}`);
  }
});

test('stair: a walked step over a drop is refused; without drop he steps off and falls at FALL', () => {
  const top = (o: Partial<World>): Game => { const g = new Game(0, world([{ slabs: [slab(-1, 1, 0, 2, -1, 3)] }], o)); g.feet = 2; g.cam.pos[1] = 2 + EYE; return g; };
  const held = top({});
  walk(held, [[2, { fwd: 1 }]]);
  assert.equal(held.feet, 2);
  assert.ok(held.cam.pos[2] <= 3, `at z ${held.cam.pos[2]}`);
  const off = top({ drop: undefined }), feet: number[] = [];
  walk(off, [[2, { fwd: 1 }]], 1 / 30, () => feet.push(off.feet));
  assert.equal(off.feet, 0);
  assert.ok(off.cam.pos[2] > 3.3, `he stepped off: z ${off.cam.pos[2]}`);
  const fell = feet.slice(1).map((f, i) => feet[i] - f).filter((d) => d > 0);
  assert.ok(fell.every((d) => d <= FALL / 30 + 1e-9) && fell.filter((d) => Math.abs(d - FALL / 30) < 1e-9).length >= 3, `falls at FALL: ${fell}`);
});

test('stair: a slide that takes the tread away sets him on what is below; under the sea he is back at the start, fell 1', () => {
  const high = slab(-1, 1, 0, 1, -1, 3, [-0.5, 0.5]);
  const g = new Game(0, world([{ slabs: [high, slab(-1, 1, 0, 0.5, -1, 3)] }]));
  g.feet = 1; g.cam.pos[1] = 1 + EYE;
  walk(g, [[1, { slide: 1 }]]);
  assert.ok(g.cam.pos[3] > 0.5, `slid to w ${g.cam.pos[3]}`);
  assert.equal(g.feet, 0.5);
  const s = new Game(0, world([{ slabs: [high, slab(4, 6, -1, 0, 4, 6)] }], { sea: -1 }, false, [5, 5, 0]));
  s.cam.pos = [0, 1 + EYE, 0.5, 0]; s.feet = 1;
  const events: string[] = [];
  walk(s, [[1.5, { slide: 1 }]], 1 / 30, () => events.push(...s.frame().events));
  assert.equal(s.fell, 1);
  assert.ok(events.includes('fell'));
  assert.deepEqual([s.cam.pos[0], s.cam.pos[2], s.feet], [5, 5, 0]);
});

test('stair: a flight leaning along w shows 4 or 5 treads on a level slice, all 16 on the tent from its foot slid 2; the bot climbs it', () => {
  const f = flight({ dw: 0.125, hw: 0.3 }), gs: Group[] = [{ flights: [f] }];
  // the middle of tread i's top, on the slice
  const has = (s: Bent, i: number): boolean => { const z = 2 + (i + 0.5) * f.run; return sdGroups([0, (i + 1) * f.rise - 0.01, z, s(0, z)], gs) < 0; };
  for (let w = 0.3; w <= 1.7; w += 0.05) {
    const n = Array.from({ length: 16 }, (_, i) => has(flat(w), i)).filter(Boolean).length;
    assert.ok(n === 4 || n === 5, `level at w ${w}: ${n} treads`);
  }
  const s = tent(2, 0, 2, 0, 6.4);
  for (let i = 0; i < 16; i++) assert.ok(has(s, i), `tread ${i} on the tent`);
  const g = new Rider(gs, s);
  walk(g, [[5, { fwd: 1 }]]);
  assert.equal(g.feet, 4);
  const lv = new Game(0, world(gs));
  lv.cam.pos[3] = f.w0 + f.dw / 2;
  walk(lv, [[5, { fwd: 1 }]]);
  assert.ok(lv.feet < 1, `level, he stops at ${lv.feet}`);
});

test('stair: a ramp is walked up and down, also one whose window of w leans (on a tent of its lean)', () => {
  for (const [r, s] of [[ramp({}), flat(0)], [ramp({ dw: 1, hw: 0.3 }), tent(1, 0, 2, 0, 8)]] as [Ramp, Bent][]) {
    const g = new Rider([{ ramps: [r] }], s);
    walk(g, [[5, { fwd: 1 }]]);
    assert.ok(g.feet > 1.9 && g.feet <= 2, `up: feet ${g.feet}`);
    walk(g, [[5, { fwd: -1 }]]);
    assert.equal(g.feet, 0);
  }
  const lv = new Game(0, world([{ ramps: [ramp({ dw: 1, hw: 0.3 })] }]));
  walk(lv, [[5, { fwd: 1 }]]);
  assert.ok(lv.feet < 0.8, `level, the leaning ramp ends under him at ${lv.feet}`);
});

test('stair: a world without ground keeps feet 0 and walks the pilot\'s bot exactly as at 121985c', () => {
  // [room, caught, x, y, z, w] after each room's path, recorded at 121985c
  const AT = [[1, 0, 0, 1.6, 10.560000000000008, 2.1400000000000015], [2, 0, 0, 1.6, 13.440000000000003, 5.660000000000005], [3, 0, -4.8000000000000025, 1.6, 12.26, 3.4799999999999978],
    [4, 0, -5.560000000000001, 1.6, 28.939999999999728, 5.760000000000002], [4, 0, -5.5, 1.6, 38.379999999999775, 0.27999999999999525]];
  PATHS.forEach((p, r) => {
    const g = new Game(r, PILOT);
    walk(g, p, 1 / 30, () => assert.equal(g.feet, 0));
    [g.room, g.caught, ...g.cam.pos].forEach((v, i) => assert.ok(Math.abs(v - AT[r][i]) <= 1e-9, `room ${r}: ${[g.room, g.caught, ...g.cam.pos]}`));
  });
});

test('stair: the GLSL is made from the same groups, one function each', () => {
  const s = groupsGLSL(MIX, 'solid');
  assert.match(s, /float solid\(vec4 p\)/);
  assert.match(s, /float gTread\(vec4 p\)/);
  assert.equal(s.match(/gFlight\(\(q = /g)!.length, 4, 'two flights in solid, two in gTread');
  assert.equal(s.match(/gRamp\(\(q = /g)!.length, 2);
  assert.ok(s.includes('vec4(-q.x, q.yzw)') && s.includes('vec4(-q.z, q.y, q.x, q.w)'), 'both axes turned');
});
