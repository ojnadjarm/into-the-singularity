/** The sealed place: air carved out of rock as 4D boxes under pointed vaults, and the five rooms. */
import type { V4 } from '../math4.ts';

/** Half-size of the walker in x, z and w. */
export const BODY = 0.25;
/** The hall the creature keeps. */
export const HALL = 3;

/** Air: a 4D box under a pointed vault. `ys` is the springing; `e` the pointedness over x, z, w (-1: no vault on that axis). */
export interface Box { room: number; c: V4; h: V4; ys: number; e: [number, number, number]; rib: boolean }

/** Ribs: how far they stand out of the vault, their half-width, and the bay (they sit on odd z and odd w). */
export const RIB = 0.12;
export const RIB_W = 0.09;
export const BAY = 2;
/** Ribs start this far under the springing: always above his head. */
export const CORBEL = 0.4;

/** x0 x1, springing, z0 z1, w0 w1, rise of the vault, the ground axes it spans, ribs. */
const box = (room: number, x0: number, x1: number, ys: number, z0: number, z1: number, w0: number, w1: number,
  rise: number, span: string, rib = false): Box => {
  const g = [(x1 - x0) / 2, (z1 - z0) / 2, (w1 - w0) / 2], top = ys + rise;
  return {
    room, ys, rib,
    c: [(x0 + x1) / 2, top / 2, (z0 + z1) / 2, (w0 + w1) / 2],
    h: [g[0], top / 2, g[1], g[2]],
    // two arcs of radius (1 + e) h that meet `rise` above the springing
    e: ['x', 'z', 'w'].map((a, i) => (span.includes(a) ? Math.max(0, ((rise / g[i]) ** 2 - 1) / 2) : -1)) as [number, number, number],
  };
};

/** Air. Joined boxes overlap so the ray march passes; rock between two is 0.6 or more. */
export const BOXES: Box[] = [
  // 0 the cell: a wall across it at z 5..5.6 that ends at w 1.5
  box(0, -2, 2, 3.2, 0, 5, 0, 2.4, 3, 'xw', true),
  box(0, -2, 2, 3.2, 4.6, 6, 1.5, 2.4, 3, 'x'),
  box(0, -2, 2, 3.2, 5.6, 8.5, 0, 2.4, 3, 'xw', true),
  // 1 the fold: a 2 x 2 cell that is a corridor along w
  box(1, -0.7, 0.7, 1.7, 7.7, 9.8, 0, 2.4, 1.1, 'x'),
  box(1, -1, 1, 2.3, 9, 11, 0, 6.2, 1.5, 'xz', true),
  // 2 two rooms on one spot: A above w 5, B (strip, corridor) below
  box(2, -0.7, 0.7, 1.7, 10.2, 12.8, 5.2, 6.2, 1.1, 'x'),
  box(2, -2, 2, 3.2, 12, 17, 5, 6.2, 3, 'x', true),
  box(2, -2, 2, 3.2, 15, 17, 3.2, 5.8, 3, 'x', true),
  box(2, -0.7, 0.7, 1.7, 12, 15.8, 3.2, 4, 1.1, 'x'),
  // 3 the hall: the door, the gallery, the arch in the screen, the nave
  box(HALL, -4.8, 0.1, 1.7, 12, 13.4, 3.2, 4, 1.1, 'z'),
  box(HALL, -7, -4, 3.6, 10, 13.8, 0.6, 7, 3.4, 'xw', true),
  box(HALL, -6.5, -4.5, 2.4, 13.4, 14.8, 0.6, 7, 1.6, 'x'),
  box(HALL, -7, -4, 3.6, 14.4, 26, 0.6, 7, 3.4, 'xw', true),
  // 4 the way out: corridor along w, a wall that ends in w, a door on another w
  box(4, -6.2, -4.8, 1.7, 25.2, 28, 5, 6.2, 1.1, 'x'),
  box(4, -6.5, -4.5, 2.3, 27.2, 29.2, 0, 6.2, 1.5, 'xz', true),
  box(4, -6.2, -4.8, 1.7, 28.4, 30.6, 0, 1, 1.1, 'x'),
  box(4, -7.5, -3.5, 3.2, 29.8, 33, 0, 2.4, 3, 'xw', true),
  box(4, -7.5, -3.5, 3.2, 32.6, 34, 1.5, 2.4, 3, 'x'),
  box(4, -7.5, -3.5, 3.2, 33.6, 37, 0, 2.4, 3, 'xw', true),
  box(4, -6.2, -4.8, 1.9, 36.2, 39.5, 0, 0.9, 1.1, 'x'),
];

/** The gallery: the hall south of the screen, where it cannot reach. */
export const GALLERY_Z = 13.8;

/** Gas jets: points of light in 4D, so each dims as he slides away from its w. */
export const LAMPS: V4[] = [
  [-1.7, 2.3, 2, 0.6], [1.7, 2.3, 7, 1.8],
  [0, 2.5, 10, 3.1],
  [1.7, 2.3, 14, 5.6], [-1.7, 2.3, 16, 4.2],
  [-5.5, 3.1, 11.2, 3.6], [-6.7, 2.6, 17, 2], [-4.3, 2.6, 20, 4.4], [-6.7, 2.6, 23, 6],
  [-5.5, 2.5, 28.2, 3], [-7.2, 2.3, 31.4, 0.6], [-3.8, 2.3, 35.3, 1.6],
];

/** Past this z he is out. */
export const EXIT_Z = 38.3;

export interface Room {
  name: string;
  line: string;
  /** Where he starts, and where a gentle fail puts him back: x, z, w. */
  start: [number, number, number];
}

export const ROOMS: Room[] = [
  { name: 'The cell', line: 'Sealed. The far wall does not go all the way: slide past it.', start: [0, 1.2, 0.5] },
  { name: 'The fold', line: 'A cell. Turn, and it is a corridor.', start: [0, 9.6, 0.5] },
  { name: 'Two rooms', line: 'Slide where the floor glows, come back to this spot. Count the marks.', start: [0, 12.9, 5.6] },
  { name: 'The hall', line: 'The gallery is safe: watch it come, turn the slice to see all of it. Then cross, out of its slice.', start: [-4.2, 12.7, 3.6] },
  { name: 'The way out', line: 'Everything you know. The door is on the w you began in.', start: [-5.5, 27.9, 5.6] },
];

const fold = (x: number): number => Math.abs(((x % BAY) + BAY) % BAY - 1);
/** Distance out of the nearest rib's slab (negative inside one). */
export const ribs = (p: V4): number => Math.min(fold(p[2]), fold(p[3])) - RIB_W;

/** Depth into the air (positive) or into the rock (negative). */
export function air(p: V4): number {
  let d = -1e5;
  const rs = ribs(p);
  for (const b of BOXES) {
    const qx = Math.abs(p[0] - b.c[0]) - b.h[0], qy = Math.abs(p[1] - b.c[1]) - b.h[1];
    const qz = Math.abs(p[2] - b.c[2]) - b.h[2], qw = Math.abs(p[3] - b.c[3]) - b.h[3];
    const up = Math.max(p[1] - b.ys, 0);
    // walls, then one pointed arch for each axis the vault spans
    let v = -Math.max(qx, qz, qw);
    if (b.e[0] >= 0) { const r = (1 + b.e[0]) * b.h[0]; v = Math.min(v, r - Math.hypot(qx + r, up)); }
    if (b.e[1] >= 0) { const r = (1 + b.e[1]) * b.h[2]; v = Math.min(v, r - Math.hypot(qz + r, up)); }
    if (b.e[2] >= 0) { const r = (1 + b.e[2]) * b.h[3]; v = Math.min(v, r - Math.hypot(qw + r, up)); }
    let k = Math.min(v, -qy);
    if (b.rib) k = Math.min(k, Math.max(v - RIB, rs, b.ys - CORBEL - p[1]));
    d = Math.max(d, k);
  }
  return d;
}

/** Can the walker stand at x, z, w? His whole body must be in the air. */
export function free(x: number, z: number, w: number): boolean {
  if (air([x, 1, z, w]) < 0) return false;
  for (let k = 0; k < 8; k++)
    if (air([x + (k & 1 ? BODY : -BODY), 1, z + (k & 2 ? BODY : -BODY), w + (k & 4 ? BODY : -BODY)]) < 0) return false;
  return true;
}

/** The room that holds a point (the first box that does), or -1 in the rock. */
export function roomAt(p: V4): number {
  for (const b of BOXES)
    if (b.c.every((c, i) => Math.abs(p[i] - c) <= b.h[i])) return b.room;
  return -1;
}

/** Strokes cut in every wall: one more for each unit of w, so he can read w. */
export const marks = (w: number): number => Math.max(1, Math.min(7, Math.floor(w) + 1));
