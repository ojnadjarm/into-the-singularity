/** The sealed place: air carved out of rock as 4D boxes, and the five rooms. */
import type { V4 } from '../math4.ts';

/** Half-size of the walker in x, z and w. */
export const BODY = 0.25;
/** The hall the presence keeps. */
export const HALL = 3;

export interface Box { room: number; c: V4; h: V4 }

const box = (room: number, x0: number, x1: number, y1: number, z0: number, z1: number, w0: number, w1: number): Box => ({
  room,
  c: [(x0 + x1) / 2, y1 / 2, (z0 + z1) / 2, (w0 + w1) / 2],
  h: [(x1 - x0) / 2, y1 / 2, (z1 - z0) / 2, (w1 - w0) / 2],
});

/** Air. Joined boxes overlap by 0.8 so the ray march passes; rock between two is 0.6 or more. */
export const BOXES: Box[] = [
  // 0 the cell: a wall across it at z 5..5.6 that ends at w 1.5
  box(0, -2, 2, 3.2, 0, 5, 0, 2.4),
  box(0, -2, 2, 3.2, 4.6, 6, 1.5, 2.4),
  box(0, -2, 2, 3.2, 5.6, 8.5, 0, 2.4),
  // 1 the fold: a 2 x 2 cell that is a corridor along w
  box(1, -0.7, 0.7, 2.3, 7.7, 9.8, 0, 2.4),
  box(1, -1, 1, 2.6, 9, 11, 0, 6.2),
  // 2 two rooms on one spot: A above w 5, B (strip, corridor) below
  box(2, -0.7, 0.7, 2.3, 10.2, 12.8, 5.2, 6.2),
  box(2, -2, 2, 3.2, 12, 17, 5, 6.2),
  box(2, -2, 2, 3.2, 15, 17, 3.2, 5.8),
  box(2, -0.7, 0.7, 2.3, 12, 15.8, 3.2, 4),
  // 3 the hall
  box(HALL, -4.8, 0.1, 2.3, 12, 13.4, 3.2, 4),
  box(HALL, -7, -4, 6, 10, 26, 0.6, 7),
  // 4 the way out: corridor along w, a wall that ends in w, a door on another w
  box(4, -6.2, -4.8, 2.3, 25.2, 28, 5, 6.2),
  box(4, -6.5, -4.5, 2.6, 27.2, 29.2, 0, 6.2),
  box(4, -6.2, -4.8, 2.3, 28.4, 30.6, 0, 1),
  box(4, -7.5, -3.5, 3.2, 29.8, 33, 0, 2.4),
  box(4, -7.5, -3.5, 3.2, 32.6, 34, 1.5, 2.4),
  box(4, -7.5, -3.5, 3.2, 33.6, 37, 0, 2.4),
  box(4, -6.2, -4.8, 2.6, 36.2, 39.5, 0, 0.9),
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
  { name: 'The hall', line: 'It is beside you, where you cannot look. Do not be in its slice.', start: [-4.2, 12.7, 3.6] },
  { name: 'The way out', line: 'Everything you know. The door is on the w you began in.', start: [-5.5, 27.9, 5.6] },
];

/** Depth into the air (positive) or into the rock (negative). */
export function air(p: V4): number {
  let d = 1e5;
  for (const b of BOXES)
    d = Math.min(d, Math.max(
      Math.abs(p[0] - b.c[0]) - b.h[0], Math.abs(p[1] - b.c[1]) - b.h[1],
      Math.abs(p[2] - b.c[2]) - b.h[2], Math.abs(p[3] - b.c[3]) - b.h[3]));
  return -d;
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
