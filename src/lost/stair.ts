/** Stairs, slanted floors and slabs (T1852): one set of shapes for his body (`sdGroups`, `ground`, `clear`) and his eye (`groupsGLSL`). */
import type { V4 } from '../math4.ts';
import { BODY } from './level.ts';
import type { Bent } from './bend.ts';

/** A solid 4D box; w from ALLW[0] to ALLW[1]: on every w. */
export interface Slab { lo: V4; hi: V4 }
/** n treads from its foot (the middle of its first riser's base) along axis; tread i is there within hw of w0 + dw (i + 0.5). */
export interface Flight { foot: [number, number, number]; axis: 'x+' | 'x-' | 'z+' | 'z-'; n: number; run: number; rise: number; width: number; th: number; w0: number; dw: number; hw: number }
/** A slanted floor: rise over len from its foot; its w window leans dw over its length. */
export interface Ramp { foot: [number, number, number]; axis: Flight['axis']; len: number; rise: number; width: number; th: number; w0: number; dw: number; hw: number }
/** Matter culled together: a point further than 1 from the group's 4D bound takes the bound, not the shapes. */
export interface Group { slabs?: Slab[]; flights?: Flight[]; ramps?: Ramp[] }

export const ALLW: [number, number] = [-50, 50];
/** The highest riser he walks up. */
export const STEP = 0.3;
export const treadW = (f: Flight, i: number): number => f.w0 + f.dw * (i + 0.5);

/** p from a foot along its axis: along, up, across, w. */
function local(p: V4, foot: [number, number, number], axis: Flight['axis']): V4 {
  const x = p[0] - foot[0], y = p[1] - foot[1], z = p[2] - foot[2];
  return axis === 'x+' ? [x, y, z, p[3]] : axis === 'x-' ? [-x, y, z, p[3]] : axis === 'z+' ? [z, y, x, p[3]] : [-z, y, x, p[3]];
}

/** The exact distance to a 4D box about c of half-sizes h. */
function sdBox(q: V4, c: V4, h: V4): number {
  let o = 0, m = -Infinity;
  for (let i = 0; i < 4; i++) { const a = Math.abs(q[i] - c[i]) - h[i]; o += Math.max(a, 0) ** 2; m = Math.max(m, a); }
  return Math.sqrt(o) + Math.min(m, 0);
}

/** A flight's three treads nearest along its axis; the others lie at least a run away and inside its leaning envelope. */
function sdFlight(f: Flight, p: V4): number {
  const q = local(p, f.foot, f.axis), { n, run, rise, th, width, dw, hw } = f, hy = (th + rise) / 2;
  const i = Math.max(1, Math.min(Math.max(n - 2, 1), Math.floor(q[0] / run)));
  let d = Infinity;
  for (let j = i - 1; j <= i + 1 && j < n; j++) d = Math.min(d, sdBox(q, [(j + 0.5) * run, (j + 1) * rise - hy, 0, treadW(f, j)], [run / 2, hy, width / 2, hw]));
  const k = rise / run, kw = dw / run;
  const env = Math.max(Math.abs(q[0] - n * run / 2) - n * run / 2, Math.abs(q[2]) - width / 2,
    (Math.abs(q[1] - k * q[0] + th / 2) - rise - th / 2) / Math.hypot(1, k), (Math.abs(q[3] - f.w0 - kw * q[0]) - hw - Math.abs(dw) / 2) / Math.hypot(1, kw));
  return Math.min(d, Math.max(env, run));
}

/** A ramp: four slabs, so a lower bound of the true distance, exact on its faces. */
function sdRamp(r: Ramp, p: V4): number {
  const q = local(p, r.foot, r.axis), k = r.rise / r.len, kw = r.dw / r.len;
  return Math.max(Math.abs(q[0] - r.len / 2) - r.len / 2, Math.abs(q[2]) - r.width / 2,
    (Math.abs(q[1] - k * q[0] + r.th / 2) - r.th / 2) / Math.hypot(1, k), (Math.abs(q[3] - r.w0 - kw * q[0]) - r.hw) / Math.hypot(1, kw));
}

/** A footprint along its axis back in world x and z: [x0, x1, z0, z1]. */
function span(foot: [number, number, number], axis: Flight['axis'], len: number, width: number): [number, number, number, number] {
  const s = axis[1] === '+' ? 1 : -1, a = [foot[axis[0] === 'x' ? 0 : 2], foot[axis[0] === 'x' ? 0 : 2] + s * len].sort((m, n) => m - n);
  const c = axis[0] === 'x' ? foot[2] : foot[0], b = [c - width / 2, c + width / 2];
  return axis[0] === 'x' ? [a[0], a[1], b[0], b[1]] : [b[0], b[1], a[0], a[1]];
}

/** The 4D box that holds a group: centre and half-sizes. */
const BOUNDS = new WeakMap<Group, [V4, V4]>();
function bound(g: Group): [V4, V4] {
  let b = BOUNDS.get(g);
  if (b) return b;
  const lo: V4 = [Infinity, Infinity, Infinity, Infinity], hi: V4 = [-Infinity, -Infinity, -Infinity, -Infinity];
  const grow = (l: V4, h: V4): void => { for (let i = 0; i < 4; i++) { lo[i] = Math.min(lo[i], l[i]); hi[i] = Math.max(hi[i], h[i]); } };
  for (const s of g.slabs ?? []) grow(s.lo, s.hi);
  for (const f of g.flights ?? []) {
    const [x0, x1, z0, z1] = span(f.foot, f.axis, f.n * f.run, f.width), wa = treadW(f, 0), wb = treadW(f, f.n - 1);
    grow([x0, f.foot[1] - f.th, z0, Math.min(wa, wb) - f.hw], [x1, f.foot[1] + f.n * f.rise, z1, Math.max(wa, wb) + f.hw]);
  }
  for (const r of g.ramps ?? []) {
    const [x0, x1, z0, z1] = span(r.foot, r.axis, r.len, r.width);
    grow([x0, r.foot[1] - r.th, z0, Math.min(r.w0, r.w0 + r.dw) - r.hw], [x1, r.foot[1] + r.rise, z1, Math.max(r.w0, r.w0 + r.dw) + r.hw]);
  }
  b = [lo.map((l, i) => (l + hi[i]) / 2) as V4, lo.map((l, i) => (hi[i] - l) / 2) as V4];
  BOUNDS.set(g, b);
  return b;
}

/** Distance out of the matter (positive in the air): never more than the true 4D distance, zero on the surface. */
export function sdGroups(p: V4, gs: Group[]): number {
  let d = Infinity;
  for (const g of gs) {
    const [c, h] = bound(g), b = sdBox(p, c, h);
    if (b > 1) { d = Math.min(d, b); continue; }
    for (const s of g.slabs ?? []) d = Math.min(d, sdBox(p, s.lo.map((l, i) => (l + s.hi[i]) / 2) as V4, s.lo.map((l, i) => (s.hi[i] - l) / 2) as V4));
    for (const f of g.flights ?? []) d = Math.min(d, sdFlight(f, p));
    for (const r of g.ramps ?? []) d = Math.min(d, sdRamp(r, p));
  }
  return d;
}

/** The top he stands on at x z w: the highest top not above feet + STEP; -Infinity where there is none. */
export function ground(gs: Group[], x: number, z: number, w: number, feet: number): number {
  const top = feet + STEP + 1e-9;
  let best = -Infinity;
  const take = (h: number): void => { if (h <= top && h > best) best = h; };
  for (const g of gs) {
    for (const s of g.slabs ?? []) if (x >= s.lo[0] && x <= s.hi[0] && z >= s.lo[2] && z <= s.hi[2] && w >= s.lo[3] && w <= s.hi[3]) take(s.hi[1]);
    for (const f of g.flights ?? []) {
      const q = local([x, 0, z, w], f.foot, f.axis);
      if (Math.abs(q[2]) > f.width / 2 || q[0] < 0 || q[0] > f.n * f.run) continue;
      // on a riser's line both treads hold him
      for (let i = Math.max(0, Math.ceil(q[0] / f.run) - 1); i <= Math.min(f.n - 1, Math.floor(q[0] / f.run)); i++)
        if (Math.abs(w - treadW(f, i)) <= f.hw) take(f.foot[1] + (i + 1) * f.rise);
    }
    for (const r of g.ramps ?? []) {
      const q = local([x, 0, z, w], r.foot, r.axis);
      if (Math.abs(q[2]) <= r.width / 2 && q[0] >= 0 && q[0] <= r.len && Math.abs(w - r.w0 - r.dw * q[0] / r.len) <= r.hw) take(r.foot[1] + r.rise * q[0] / r.len);
    }
  }
  return best;
}

const GRID = [-1, -0.5, 0, 0.5, 1].map((k) => k * BODY);
/** His body (5 x 5 of BODY) at feet + STEP + 0.02, + 1 and + 1.6 is air on the slice s. */
export const clear = (air: (p: V4) => number, s: Bent, x: number, z: number, feet: number): boolean =>
  [feet + STEP + 0.02, feet + 1, feet + 1.6].every((y) => GRID.every((a) => GRID.every((b) => air([x + a, y, z + b, s(x + a, z + b)]) >= 0)));

const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
const v4s = (a: number[]): string => `vec4(${a.map(g).join(', ')})`;
const LOCAL = { 'x+': 'q', 'x-': 'vec4(-q.x, q.yzw)', 'z+': 'q.zyxw', 'z-': 'vec4(-q.z, q.y, q.x, q.w)' };
const at = (foot: [number, number, number], axis: Flight['axis']): string => `(q = p - ${v4s([...foot, 0])}, ${LOCAL[axis]})`;
const flightSrc = (f: Flight): string => `gFlight(${at(f.foot, f.axis)}, ${[f.n, f.run, f.rise, f.width, f.th, f.w0, f.dw, f.hw].map(g).join(', ')})`;

/** The same matter in GLSL: `float <name>(vec4 p)` (default name `matter`), and `float gTread`: the own w of the tread nearest p, 1e5 off a flight. */
export const groupsGLSL = (gs: Group[], name = 'matter'): string => `// stairs (T1852): 4D boxes; a flight read at its three nearest treads, the rest by its leaning envelope; a ramp as four slabs
float gBox(vec4 q, vec4 c, vec4 h){ q = abs(q - c) - h; return length(max(q, 0.)) + min(max(max(q.x, q.y), max(q.z, q.w)), 0.); }
float gT(vec4 q, float j, float run, float rise, float w0, float dw, vec4 h){ return gBox(q, vec4((j + .5) * run, (j + 1.) * rise - h.y, 0., w0 + dw * (j + .5)), h); }
// x: the distance, y: the own w of the nearest of the three treads
vec2 gFlight(vec4 q, float n, float run, float rise, float wd, float th, float w0, float dw, float hw){
  vec4 h = vec4(run * .5, (th + rise) * .5, wd * .5, hw);
  float i = clamp(floor(q.x / run), 1., max(n - 2., 1.)), j0 = i - 1., j1 = min(i, n - 1.), j2 = min(i + 1., n - 1.);
  float e0 = gT(q, j0, run, rise, w0, dw, h), e1 = gT(q, j1, run, rise, w0, dw, h), e2 = gT(q, j2, run, rise, w0, dw, h);
  float j = e1 < e0 ? j1 : j0, d = min(e0, e1);
  j = e2 < d ? j2 : j; d = min(d, e2);
  float k = rise / run, kw = dw / run;
  float env = max(max(abs(q.x - n * run * .5) - n * run * .5, abs(q.z) - wd * .5), max((abs(q.y - k * q.x + th * .5) - rise - th * .5) * inversesqrt(1. + k * k), (abs(q.w - w0 - kw * q.x) - hw - abs(dw) * .5) * inversesqrt(1. + kw * kw)));
  return vec2(min(d, max(env, run)), w0 + dw * (j + .5));
}
float gRamp(vec4 q, float len, float rise, float wd, float th, float w0, float dw, float hw){
  float k = rise / len, kw = dw / len;
  return max(max(abs(q.x - len * .5) - len * .5, abs(q.z) - wd * .5), max((abs(q.y - k * q.x + th * .5) - th * .5) * inversesqrt(1. + k * k), (abs(q.w - w0 - kw * q.x) - hw) * inversesqrt(1. + kw * kw)));
}
float ${name}(vec4 p){
  float d = 1e5, b; vec4 q;
${gs.map((gr) => {
    const [c, h] = bound(gr);
    const parts = [
      ...(gr.slabs ?? []).map((s) => `gBox(p, ${v4s(s.lo.map((l, i) => (l + s.hi[i]) / 2))}, ${v4s(s.lo.map((l, i) => (s.hi[i] - l) / 2))})`),
      ...(gr.flights ?? []).map((f) => `${flightSrc(f)}.x`),
      ...(gr.ramps ?? []).map((r) => `gRamp(${at(r.foot, r.axis)}, ${[r.len, r.rise, r.width, r.th, r.w0, r.dw, r.hw].map(g).join(', ')})`),
    ];
    return `  b = gBox(p, ${v4s(c)}, ${v4s(h)});\n  if (b > 1.) d = min(d, b); else {\n${parts.map((s) => `    d = min(d, ${s});`).join('\n')}\n  }`;
  }).join('\n')}
  return d;
}
float gTread(vec4 p){
  float r = 1e5, best = .05; vec2 e; vec4 q;
${gs.flatMap((gr) => gr.flights ?? []).map((f) => `  e = ${flightSrc(f)}; if (e.x < best){ best = e.x; r = e.y; }`).join('\n')}
  return r;
}
`;
