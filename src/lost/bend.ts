/** Bent slices (T1830): his reality as a graph w = s(x, z) over the floor plan, for his body here and for his eye in `BEND_GLSL`. */
import type { V4 } from '../math4.ts';
import { BODY } from './level.ts';

/** The slice's w over the floor plan. */
export type Bent = (x: number, z: number) => number;

export const flat = (w: number): Bent => () => w;
/** A sheet nailed at (sx, sz, sw), level wb from R on. */
export const tent = (wb: number, sx: number, sz: number, sw: number, R: number): Bent =>
  (x, z) => wb + (sw - wb) * Math.max(0, 1 - Math.hypot(x - sx, z - sz) / R);
/** A bowl about (cx, cz) at cw, its slope k far out, round within a. */
export const bowl = (cx: number, cz: number, cw: number, k: number, a = 0.5): Bent =>
  (x, z) => cw + k * (Math.hypot(Math.hypot(x - cx, z - cz), a) - a);

/** How steep the slice is at x z. */
export const slope = (s: Bent, x: number, z: number, e = 1e-4): number =>
  Math.hypot(s(x + e, z) - s(x - e, z), s(x, z + e) - s(x, z - e)) / (2 * e);

const GRID = [-1, -0.5, 0, 0.5, 1].map((k) => k * BODY);
/** He stands at x z: his body, a 5 x 5 grid of BODY at y (1 when left out), is air on the slice. */
export const stands = (air: (p: V4) => number, s: Bent, x: number, z: number, y = 1): boolean =>
  GRID.every((a) => GRID.every((b) => air([x + a, y, z + b, s(x + a, z + b)]) >= 0));

/** The straight way a -> b over the floor plan, on the slice, is air. */
export function joined(air: (p: V4) => number, s: Bent, a: [number, number], b: [number, number], n = 400): boolean {
  for (let i = 0; i <= n; i++) {
    const x = a[0] + (b[0] - a[0]) * i / n, z = a[1] + (b[1] - a[1]) * i / n;
    if (air([x, 1, z, s(x, z)]) < 0) return false;
  }
  return true;
}

/** The view's march in TS: a ray straight over the floor plan, its w on the slice, a step d / sqrt(1 + k^2); the t of its hit, or far. */
export function march(field: (p: V4) => number, s: Bent, k: number, ro: V4, dir: [number, number, number], far = 30): number {
  const ks = 1 / Math.hypot(1, k);
  const at = (t: number): V4 => { const x = ro[0] + dir[0] * t, z = ro[2] + dir[2] * t; return [x, ro[1] + dir[1] * t, z, s(x, z)]; };
  // a bent slice keeps far hits within 0.01 of the surface; a level one is as before
  let t = 0.02, last = 1e5, lastT = 1;
  const cap = k > 0 ? 0.01 : Infinity;
  for (let i = 0; i < 80; i++) {
    const d = field(at(t));
    if (d < Math.min(0.001 + 0.0012 * t, cap) * ks) return d < 0 ? lastT + (t - lastT) * last / (last - d) : t;
    last = d; lastT = t;
    t += d * ks;
    if (t > far) break;
  }
  return far;
}

/** The same slices in GLSL. */
export const BEND_GLSL = `// bent slices (T1830): a sheet nailed at s, level wb from R on; a bowl about c, its slope k far out
float tentW(vec4 p, float wb, vec4 s, float R){ return wb + (s.w - wb) * max(0., 1. - length(p.xz - s.xz) / R); }
float bowlW(vec4 p, vec4 c, float k){ return c.w + k * (length(vec2(length(p.xz - c.xz), .5)) - .5); }
`;
