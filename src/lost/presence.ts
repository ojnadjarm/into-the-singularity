/** The presence: one 4D body with ten limbs, six of them along w, met only as cross-sections. */
import { type V4, v4, sub, scale, dot, len } from '../math4.ts';

/** Body radius. */
export const PR = 1.15;
/** How far the limbs run along w. */
export const PL = 1.6;
/** Beyond this distance along the hidden axis his slice holds none of it. */
export const REACH = PL + 0.2;
/** Where it waits: x, y, z, w. */
export const HOME: V4 = [-5.5, 1.5, 19, 1];
/** The stretch of hall it follows him along. */
export const ZONE: [number, number] = [15.5, 22.5];
export const W_SPEED = 0.25;
export const Z_SPEED = 0.8;
/** It has him when this close. */
export const TOUCH = 0.25;

const smin = (a: number, b: number, k: number): number => {
  const h = Math.max(k - Math.abs(a - b), 0) / k;
  return Math.min(a, b) - h * h * k * 0.25;
};

/** Limbs. */
export const LIMBS = 10;

/** Limb tips from its centre: three toward ana, three toward kata, four that writhe in its own slice. */
export function tips(time: number): V4[] {
  return Array.from({ length: LIMBS }, (_, i) => {
    if (i < 6) {
      const phi = i * Math.PI / 3 + 0.25 * Math.sin(0.5 * time + 2 * i);
      return v4(1.25 * Math.cos(phi), i % 2 ? 0.5 : -0.5, 1.25 * Math.sin(phi), i % 2 ? PL : -PL);
    }
    const phi = (i - 5.5) * Math.PI / 2 + 0.5 * Math.sin(0.37 * time + 1.7 * i), up = 0.9 * Math.sin(0.43 * time + 2.3 * i);
    return v4(1.1 * Math.cos(phi), up, 2.2 * Math.sin(phi), i % 2 ? 0.35 : -0.35);
  });
}

/** Signed distance to it; mirrors `pres` in the shader. */
export function sdPresence(p: V4, c: V4, tip: V4[]): number {
  const q = sub(p, c);
  let d = len(q) - PR;
  for (const t of tip) {
    const h = Math.max(0, Math.min(1, dot(q, t) / dot(t, t)));
    d = smin(d, len(sub(q, scale(t, h))) - (0.34 - 0.18 * h), 0.45);
  }
  return d;
}

/** How loud it is at dw along the hidden axis: heard well before its first limb shows, loudest at its centre. */
export const presGain = (dw: number): number => 1 / (1 + (dw / 2.2) ** 2);
