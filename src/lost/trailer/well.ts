/** The Well (T2010): a stone shaft, its arcades, its stairs; one 4D field for the tests (`well`) and the eye (`WELL_GLSL`). */
import type { V4 } from '../../math4.ts';
import { type Group, type Flight, type Slab, ALLW, sdGroups, groupsGLSL } from '../stair.ts';

/** The shaft: half its width in x and z, its height, half its reach along w. */
export const HALF = 7, TOP = 44, WW = 8;
/** A tier of arcade, and its arches: pitch along the wall, half-width, sill, springing, arc radius, depth into the rock. */
export const TIER = 5.5, TIERS = 8, PITCH = 14 / 3, NHW = 1.55, SILL = 0.7, SPRING = 2.7, ARC = 1.55, DEPTH = 2.2;
/** The string course at each tier's foot, the pilasters between arches, the corner piers. */
const LEDGE = [0.22, 0.3], PIL = [0.3, 0.22], PIER = 6.3;

/** The walls: +x, -x, +z, -z. */
const WALLS: [number, number][] = [[0, 1], [0, -1], [2, 1], [2, -1]];
/** How far a tier's arches run along wall s for a step of w, and where they stand at w 0. */
export const lean = (tier: number, s: number): number => (tier === 5 && s === 0 ? 0 : (tier % 2 ? 0.55 : -0.4) * (s % 2 ? -1 : 1) * (s < 2 ? 1 : 0.8));
export const phase = (tier: number, s: number): number => (tier === 5 && s === 0 ? -1.1 : ((tier * 5 + s * 3) % 7) * 0.5);

/** Stairs with treads of their own in the hidden axis: tread i stands within hw + dhw (i + 0.5) of w0 + dw (i + 0.5); `taper`: it narrows to a line at its window's ends; `shear`: the whole flight moves in x and z a unit of w. */
export interface Steps {
  /** The middle of its first riser's base. */
  o: V4;
  /** Axis it climbs along (0 x, 2 z, 3 w) and which way; its across and hidden axes. */
  al: number; sign: number; ac: number; hid: number;
  /** Its own up: an axis and a sign (default y, +1); a flight on a wall or under a floor has another. */
  up?: number; us?: number;
  n: number; run: number; rise: number; width: number; th: number;
  w0: number; dw: number; hw: number; dhw?: number; taper?: number;
  shear?: [number, number];
}

const slab = (x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, w: [number, number] = ALLW): Slab => ({ lo: [x0, y0, z0, w[0]], hi: [x1, y1, z1, w[1]] });
const flight = (foot: [number, number, number], axis: Flight['axis'], n: number, width = 1.7, run = 0.8, rise = 0.5): Flight => ({ foot, axis, n: n * 2, run: run / 2, rise: rise / 2, width, th: 0.5, w0: 0, dw: 0, hw: 50 });
/** A corner landing: sx, sz its corner, top its height. */
const corner = (sx: number, sz: number, top: number): Slab => slab(...([sx > 0 ? 4.4 : -7, sx > 0 ? 7 : -4.4] as [number, number]), top - 0.5, top, ...([sz > 0 ? 4.4 : -7, sz > 0 ? 7 : -4.4] as [number, number]));

/** The middle landing he stands on, and the balcony the grown stair reaches. */
export const MID: Slab = slab(-5, -2.4, 21.4, 22, -2.6, 0.4);
export const BALCONY: Slab = slab(5.6, 7, 27.9, 28.4, -2, -0.2);

/** What stands on every w: the stair round the walls, its landings, the middle landing on its pier, walks and dead ends. */
export const STATIC: Group[] = [
  // the stair round the walls, a wall a tier, down from the north-east corner
  { flights: [flight([-4.4, 33, 6.15], 'x+', 11)], slabs: [corner(1, 1, 38.5), corner(-1, 1, 33)] },
  { flights: [flight([-6.15, 27.5, -4.4], 'z+', 11)], slabs: [corner(-1, -1, 27.5)] },
  { flights: [flight([4.4, 22, -6.15], 'x-', 11)], slabs: [corner(1, -1, 22)] },
  { flights: [flight([6.15, 16.5, 4.4], 'z-', 11)], slabs: [corner(1, 1, 16.5)] },
  { flights: [flight([-4.4, 11, 6.15], 'x+', 11)], slabs: [corner(-1, 1, 11)] },
  { flights: [flight([-6.15, 5.5, -4.4], 'z+', 11)], slabs: [corner(-1, -1, 5.5)] },
  { flights: [flight([4.4, 0, -6.15], 'x-', 11)] },
  // the middle landing, its pier, the walk to the south-east corner
  { slabs: [MID, slab(-4.3, -3.1, 0, 21.4, -1.7, -0.5), slab(-3.4, -2.4, 21.5, 22, -5.8, -2.6), slab(-2.4, 4.4, 21.5, 22, -5.8, -4.8), BALCONY] },
  // from the middle landing down to the west wall
  { flights: [flight([-7, 19, -1.9], 'x+', 4, 1.3, 0.5, 0.75)] },
  // high: a walk from the south-west corner, a landing, a flight to a second landing, a flight that ends at the north wall
  { slabs: [slab(-5.9, -4.5, 27, 27.5, -4.4, 1), slab(-6.2, -3.4, 27, 27.5, 1, 3.6), slab(2.2, 4.6, 30.5, 31, 1.1, 3.5)], flights: [flight([-3.4, 27.5, 2.3], 'x+', 7, 1.4), flight([3.4, 31, 3.5], 'z+', 4, 1.3, 0.85)] },
  // low: a landing on a pier, flights to the walls
  { slabs: [slab(1, 3.6, 10.5, 11, -1.2, 1.4), slab(1.8, 2.8, 0, 10.5, -0.4, 0.6)], flights: [flight([3.6, 11, 0.1], 'x+', 4, 1.3, 0.85, 0.5), flight([2.3, 6.5, -6.2], 'z+', 9, 1.3, 0.55)] },
];

/** Flights whose down is not the shaft's (Amendment 1): on the walls, their treads standing out into the void; under floors, hanging; some on a span of w only. */
const SIDE = { hid: 3, run: 0.45, rise: 0.3, width: 1.5, th: 0.4, w0: 0, dw: 0, hw: 50 };
export const OTHERWISE: Steps[] = [
  // down is east: along the east wall, and one that climbs the shaft
  { ...SIDE, o: [7, 35, -4.5, 0], up: 0, us: -1, al: 2, sign: 1, ac: 1, n: 16 },
  { ...SIDE, o: [7, 12.5, -2, 0], up: 0, us: -1, al: 1, sign: 1, ac: 2, n: 14 },
  // down is west
  { ...SIDE, o: [-7, 36, 4.5, 0], up: 0, us: 1, al: 2, sign: -1, ac: 1, n: 16 },
  { ...SIDE, o: [-7, 12, -3, 0], up: 0, us: 1, al: 2, sign: 1, ac: 1, n: 14, w0: -2.6, hw: 2.2, taper: 2.33 },
  // down is north; down is south, climbing the shaft
  { ...SIDE, o: [4.5, 9.5, 7, 0], up: 2, us: -1, al: 0, sign: -1, ac: 1, n: 14 },
  { ...SIDE, o: [-4, 37, 7, 0], up: 2, us: -1, al: 0, sign: 1, ac: 1, n: 14, w0: 3.2, hw: 2.6, taper: 2.33 },
  { ...SIDE, o: [-5.5, 29.5, 7, 0], up: 2, us: -1, al: 0, sign: 1, ac: 1, n: 14 },
  { ...SIDE, o: [3, 32, -7, 0], up: 2, us: 1, al: 1, sign: 1, ac: 0, n: 14 },
  // down is up: under the high landing, under the middle landing
  { ...SIDE, o: [2.2, 30.5, 2.3, 0], up: 1, us: -1, al: 0, sign: -1, ac: 2, n: 14 },
  { ...SIDE, o: [-2.4, 21.4, -1.1, 0], up: 1, us: -1, al: 0, sign: 1, ac: 2, n: 16 },
];
/** Where a walker stands k treads along a flight (k may lie between two). */
export const tread = (s: Steps, k: number): [number, number, number] => {
  const p = [s.o[0], s.o[1], s.o[2]] as [number, number, number], up = s.up ?? 1;
  p[s.al] += s.sign * s.run * (k + 0.5); p[up] += (s.us ?? 1) * s.rise * (Math.round(k) + 1);
  return p;
};

/** The stair that grows (shot 2) and ends (shot 4): from the middle landing up to the balcony; its lower half goes first, its upper half from the top down. */
const GROW = { o: [-2.4, 22, -1.1, 0] as V4, al: 0, sign: 1, ac: 2, hid: 3, run: 0.5, rise: 0.4, width: 1.4, th: 0.3, taper: 2.33 };
export const TWIST: Steps[] = [
  { ...GROW, n: 8, w0: 2.315, dw: 0.17, hw: 2.2 },
  // tread i of 8..15 comes at 0.2 + 0.17 i and goes at 7.2 - 0.2 (i - 8)
  { ...GROW, o: [1.6, 25.2, -1.1, 0], n: 8, w0: 4.3875, dw: -0.015, hw: 2.9125, dhw: -0.185 },
  // the bridge that crosses the void sideways as he slides (shot 3)
  { o: [-1.5, 12.5, 0, 0], al: 0, sign: 1, ac: 2, hid: 3, n: 9, run: 0.8, rise: 0.45, width: 1.3, th: 0.4, w0: 0, dw: 0, hw: 9, shear: [0, 1.3] },
  // stairs that climb along w: in his slice one slab at a time, whole only when the slice turns (shot 6)
  { o: [2.6, 13, 3.6, -7.5], al: 3, sign: 1, ac: 2, hid: 0, n: 16, run: 0.9, rise: 0.55, width: 1.4, th: 0.4, w0: 0.5, dw: 0, hw: 2.4 },
  { o: [-1.6, 34, -4.6, 7.5], al: 3, sign: -1, ac: 2, hid: 0, n: 16, run: 0.9, rise: 0.5, width: 1.4, th: 0.4, w0: 0.5, dw: 0, hw: 2.4 },
  ...OTHERWISE,
];

const box4 = (q: number[], c: number[], h: number[]): number => {
  let o = 0, m = -Infinity;
  for (let i = 0; i < 4; i++) { const a = Math.abs(q[i] - c[i]) - h[i]; o += Math.max(a, 0) ** 2; m = Math.max(m, a); }
  return Math.sqrt(o) + Math.min(m, 0);
};

/** Tread i's middle and half-width in the hidden axis. */
export const span = (s: Steps, i: number): [number, number] => [s.w0 + s.dw * (i + 0.5), s.hw + (s.dhw ?? 0) * (i + 0.5)];
/** How wide tread i stands across on the hidden coordinate h: 0 gone, 1 whole. */
export const whole = (s: Steps, i: number, h: number): number => {
  const [c, hw] = span(s, i), k = hw - Math.abs(h - c);
  return Math.max(0, Math.min(1, s.taper ? k * s.taper / (s.width / 2) : k > 0 ? 1 : 0));
};

/** Distance out of a flight of Steps: its three nearest treads, the rest by its leaning envelope. */
export function sdSteps(s: Steps, p: V4): number {
  const sh = s.shear ?? [0, 0], k = Math.hypot(1, sh[0], sh[1]);
  const pp = [p[0] - sh[0] * p[3], p[1], p[2] - sh[1] * p[3], p[3]];
  const up = s.up ?? 1;
  const q = [s.sign * (pp[s.al] - s.o[s.al]), (s.us ?? 1) * (pp[up] - s.o[up]), pp[s.ac] - s.o[s.ac], pp[s.hid]];
  const { n, run, rise, th, width } = s, hy = (th + rise) / 2, tp = s.taper ?? 0;
  const i = Math.max(1, Math.min(Math.max(n - 2, 1), Math.floor(q[0] / run)));
  let d = Infinity;
  for (let j = i - 1; j <= i + 1 && j < n; j++) {
    const [c, hw] = span(s, j);
    let e = box4(q, [(j + 0.5) * run, (j + 1) * rise - hy, 0, c], [run / 2, hy, width / 2, hw]);
    if (tp) e = Math.max(e, (Math.abs(q[2]) + tp * (Math.abs(q[3] - c) - hw)) / Math.hypot(1, tp));
    d = Math.min(d, e);
  }
  const kr = rise / run, kw = s.dw / run, hm = Math.max(span(s, 0)[1], span(s, n - 1)[1]);
  const env = Math.max(Math.abs(q[0] - n * run / 2) - n * run / 2, Math.abs(q[2]) - width / 2,
    (Math.abs(q[1] - kr * q[0] + th / 2) - rise - th / 2) / Math.hypot(1, kr), (Math.abs(q[3] - s.w0 - kw * q[0]) - hm - Math.abs(s.dw) / 2) / Math.hypot(1, kw));
  return Math.min(d, Math.max(env, run)) / k;
}

const mod = (a: number, m: number): number => a - m * Math.floor(a / m);
const tierOf = (y: number): number => Math.max(0, Math.min(TIERS - 1, Math.floor(y / TIER)));

/** Depth into the air of the shaft and its arches (positive), the string courses, pilasters and corner piers taken out. */
export function shell(p: V4): number {
  const [x, y, z, w] = p, ti = tierOf(y), v = y - ti * TIER, m = Math.max(Math.abs(x), Math.abs(z));
  let air = Math.max(Math.min(HALF - m, y, WW - Math.abs(w)), y - TOP), pil = Infinity;
  WALLS.forEach(([ax, sg], s) => {
    const r = sg * p[ax] - HALF, k = lean(ti, s), kn = Math.hypot(1, k), uu = p[ax ? 0 : 2] - k * w - phase(ti, s);
    const uc = Math.abs(mod(uu + PITCH / 2, PITCH) - PITCH / 2);
    const a = v > SPRING ? ARC - Math.hypot(uc + ARC - NHW, v - SPRING) : NHW - uc;
    air = Math.max(air, Math.min(Math.min(a, v - SILL) / kn, DEPTH - r, r + 1));
    pil = Math.min(pil, Math.max((PITCH / 2 - uc - PIL[0]) / kn, -r - PIL[1], LEDGE[0] - v, v - TIER + LEDGE[0], y - TOP));
  });
  const vm = Math.abs(mod(y + TIER / 2, TIER) - TIER / 2);
  const ledge = Math.max(vm - LEDGE[0], HALF - LEDGE[1] - m, y - TOP);
  const pier = Math.max(PIER - Math.abs(x), PIER - Math.abs(z), y - TOP);
  return Math.min(air, pil, ledge, pier);
}

/** Depth into the air of the well at p (positive), 0 on its stone. */
export function well(p: V4): number {
  let d = Math.min(shell(p), sdGroups(p, STATIC));
  for (const s of TWIST) d = Math.min(d, sdSteps(s, p));
  return d;
}

const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
const AX = 'xyzw';
const stepsSrc = (s: Steps): string => {
  const sh = s.shear, pp = sh ? `(p - vec4(${g(sh[0])}, 0., ${g(sh[1])}, 0.) * p.w)` : 'p';
  const up = s.up ?? 1, us = s.us ?? 1;
  const call = `wSteps((q = ${pp}, vec4(${s.sign < 0 ? '-' : ''}q.${AX[s.al]}, ${us < 0 ? '-' : ''}q.${AX[up]}, q.${AX[s.ac]}, q.${AX[s.hid]}) - vec4(${[s.sign * s.o[s.al], us * s.o[up], s.o[s.ac], 0].map(g).join(', ')})), ${[s.n, s.run, s.rise, s.width, s.th, s.w0, s.dw, s.hw, s.dhw ?? 0, s.taper ?? 0].map(g).join(', ')})`;
  return sh ? `${call} * ${g(1 / Math.hypot(1, sh[0], sh[1]))}` : call;
};
const wallSrc = ([ax, sg]: [number, number], s: number): string => {
  const c = AX[ax], u = AX[ax ? 0 : 2];
  return `  k = ti == 5. ? ${g(lean(5, s))} : odd ? ${g(lean(1, s))} : ${g(lean(0, s))}; kn = inversesqrt(1. + k * k);
  r = ${sg < 0 ? '-' : ''}p.${c} - ${g(HALF)}; uc = abs(mod(p.${u} - k * p.w - (ti == 5. ? ${g(phase(5, s))} : mod(ti * 5. + ${g(s * 3)}, 7.) * .5) + ${g(PITCH / 2)}, ${g(PITCH)}) - ${g(PITCH / 2)});
  a = v > ${g(SPRING)} ? ${g(ARC)} - length(vec2(uc + ${g(ARC - NHW)}, v - ${g(SPRING)})) : ${g(NHW)} - uc;
  air = max(air, min(min(min(a, v - ${g(SILL)}) * kn, ${g(DEPTH)} - r), r + 1.));
  pil = min(pil, max(max((${g(PITCH / 2 - PIL[0])} - uc) * kn, -r - ${g(PIL[1])}), max(max(${g(LEDGE[0])} - v, v - ${g(TIER - LEDGE[0])}), p.y - ${g(TOP)})));`;
};

/** The same in GLSL: `float well(vec4 p)`; gKind says what was nearest: 0 the shell, 1 the stairs on every w, 2 the stairs with a w of their own. */
export const WELL_GLSL = `${groupsGLSL(STATIC, 'matter')}// stairs with treads of their own in the hidden axis: a tread j, then a flight by its three nearest
float wT(vec4 q, float j, float run, float rise, float w0, float dw, float hw, float dhw, float tp, vec3 h){
  float c = w0 + dw * (j + .5), hh = hw + dhw * (j + .5);
  float b = gBox(q, vec4((j + .5) * run, (j + 1.) * rise - h.y, 0., c), vec4(h, hh));
  return tp > 0. ? max(b, (abs(q.z) + tp * (abs(q.w - c) - hh)) * inversesqrt(1. + tp * tp)) : b;
}
float wSteps(vec4 q, float n, float run, float rise, float wd, float th, float w0, float dw, float hw, float dhw, float tp){
  vec3 h = vec3(run * .5, (th + rise) * .5, wd * .5);
  float i = clamp(floor(q.x / run), 1., max(n - 2., 1.)), j2 = min(i + 1., n - 1.);
  float d = min(min(wT(q, i - 1., run, rise, w0, dw, hw, dhw, tp, h), wT(q, min(i, n - 1.), run, rise, w0, dw, hw, dhw, tp, h)), wT(q, j2, run, rise, w0, dw, hw, dhw, tp, h));
  float k = rise / run, kw = dw / run, hm = max(hw + dhw * .5, hw + dhw * (n - .5));
  float env = max(max(abs(q.x - n * run * .5) - n * run * .5, abs(q.z) - wd * .5), max((abs(q.y - k * q.x + th * .5) - rise - th * .5) * inversesqrt(1. + k * k), (abs(q.w - w0 - kw * q.x) - hm - abs(dw) * .5) * inversesqrt(1. + kw * kw)));
  return min(d, max(env, run));
}
float twist(vec4 p){
  float d = 1e5; vec4 q;
${TWIST.map((s) => `  d = min(d, ${stepsSrc(s)});`).join('\n')}
  return d;
}
// the shaft and its arches (air), less the string courses, pilasters and corner piers
float shell(vec4 p){
  float ti = clamp(floor(p.y / ${g(TIER)}), 0., ${g(TIERS - 1)}), v = p.y - ti * ${g(TIER)}, m = max(abs(p.x), abs(p.z));
  bool odd = mod(ti, 2.) > .5;
  float air = max(min(min(${g(HALF)} - m, p.y), ${g(WW)} - abs(p.w)), p.y - ${g(TOP)}), pil = 1e5, k, kn, r, uc, a;
${WALLS.map(wallSrc).join('\n')}
  float vm = abs(mod(p.y + ${g(TIER / 2)}, ${g(TIER)}) - ${g(TIER / 2)});
  float ledge = max(max(vm - ${g(LEDGE[0])}, ${g(HALF - LEDGE[1])} - m), p.y - ${g(TOP)});
  return min(min(air, pil), min(ledge, max(max(${g(PIER)} - abs(p.x), ${g(PIER)} - abs(p.z)), p.y - ${g(TOP)})));
}
float gKind;
float well(vec4 p){
  float a = shell(p), b = matter(p), c = twist(p);
  gKind = c < min(a, b) ? 2. : b < a ? 1. : 0.;
  return min(a, min(b, c));
}
`;
