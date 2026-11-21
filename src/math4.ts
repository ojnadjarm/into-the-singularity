/** 4D vectors, plane rotations and signed distances. */
export type V4 = [number, number, number, number];

export const v4 = (x = 0, y = 0, z = 0, w = 0): V4 => [x, y, z, w];
export const add = (a: V4, b: V4): V4 => [a[0] + b[0], a[1] + b[1], a[2] + b[2], a[3] + b[3]];
export const sub = (a: V4, b: V4): V4 => [a[0] - b[0], a[1] - b[1], a[2] - b[2], a[3] - b[3]];
export const scale = (a: V4, s: number): V4 => [a[0] * s, a[1] * s, a[2] * s, a[3] * s];
export const dot = (a: V4, b: V4): number => a[0] * b[0] + a[1] * b[1] + a[2] * b[2] + a[3] * b[3];
export const len = (a: V4): number => Math.sqrt(dot(a, a));
export const norm = (a: V4): V4 => scale(a, 1 / len(a));

/** Rotate x by phi in the plane of orthonormal u, v (u turns toward v). */
export function rotatePlane(x: V4, u: V4, v: V4, phi: number): V4 {
  const xu = dot(x, u), xv = dot(x, v);
  const c = Math.cos(phi) - 1, s = Math.sin(phi);
  return add(x, add(scale(u, c * xu - s * xv), scale(v, c * xv + s * xu)));
}

/** Gram-Schmidt: make the vectors orthonormal, keeping the first one's direction. */
export function orthonormalize(vs: V4[]): V4[] {
  const out: V4[] = [];
  for (let v of vs) {
    for (const o of out) v = sub(v, scale(o, dot(v, o)));
    out.push(norm(v));
  }
  return out;
}

/** Radius of the ball a hypersphere of radius r shows in a slice at distance d from its centre. */
export function sliceRadius(r: number, d: number): number {
  return Math.abs(d) >= r ? 0 : Math.sqrt(r * r - d * d);
}

export const sdSphere4 = (p: V4, r: number): number => len(p) - r;

export function sdBox4(p: V4, h: V4): number {
  const q = p.map((c, i) => Math.abs(c) - h[i]) as V4;
  const out = len(q.map((c) => Math.max(c, 0)) as V4);
  return out + Math.min(Math.max(...q), 0);
}

/** A hollow xyz box (wall thickness 2t) extruded over |w| < hw: sealed in 3D, open along w. */
export function sdVault(p: V4, h: [number, number, number], t: number, hw: number): number {
  const shell = Math.abs(sdBox4([p[0], p[1], p[2], 0], [h[0], h[1], h[2], 1e9])) - t;
  return Math.max(shell, Math.abs(p[3]) - hw);
}

/** 16-cell (the 4D octahedron) with vertices at distance s on each axis. */
export const sd16cell = (p: V4, s: number): number =>
  (Math.abs(p[0]) + Math.abs(p[1]) + Math.abs(p[2]) + Math.abs(p[3]) - s) * 0.5;

/** 4x4 determinant: nonzero when four constraints pin a single point. */
export function det4(m: V4[]): number {
  const a = m.map((r) => [...r]);
  let d = 1;
  for (let i = 0; i < 4; i++) {
    let p = i;
    for (let r = i + 1; r < 4; r++) if (Math.abs(a[r][i]) > Math.abs(a[p][i])) p = r;
    if (Math.abs(a[p][i]) < 1e-12) return 0;
    if (p !== i) { [a[p], a[i]] = [a[i], a[p]]; d = -d; }
    d *= a[i][i];
    for (let r = i + 1; r < 4; r++) {
      const f = a[r][i] / a[i][i];
      for (let c = i; c < 4; c++) a[r][c] -= f * a[i][c];
    }
  }
  return d;
}
