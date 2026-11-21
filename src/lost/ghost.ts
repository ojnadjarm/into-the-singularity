/** Ghost slices: the slices beside his along w, drawn as faint lines while he slides or holds the look. No DOM. */
import { type V4, add, sub, scale, len } from '../math4.ts';
import { inSlice, sideOf } from './creature.ts';
import type { Frame } from './game.ts';

/** True: the ghosts never fade, even at rest. */
export const GHOST_ALWAYS = false;
/** True: the near ghosts hold the creature too, so its loose pieces are seen to join (the far ones only the level: the GPU's share). */
export const GHOST_CREATURE = true;
/** True: the far ghosts (two steps) are drawn too, fainter; off, only the nearest one each side. */
export const GHOST_FAR = false;
/** Ghosts lie at these steps along w: two ana (warm), two kata (cold), the far ones fainter. */
export const GHOST_STEP = 0.6;
export const STEPS = [GHOST_STEP, 2 * GHOST_STEP, -GHOST_STEP, -2 * GHOST_STEP];
/** Seconds to come in, and to go after he stops. */
export const GHOST_IN = 0.15, GHOST_OUT = 1;
/** The slide's axis: w itself, level or turned. */
export const W: V4 = [0, 0, 0, 1];

/** The ghosts' strength after dt: up fast while `on`, down over GHOST_OUT after. */
export function ghostEase(k: number, on: boolean, dt: number, always = GHOST_ALWAYS): number {
  if (always || on) return Math.min(1, k + dt / GHOST_IN);
  return Math.max(0, k - dt / GHOST_OUT);
}

/** Each side's strength after dt (ana, kata): sliding shows only the side he moves toward, the held look both. */
export function ghostSides(ana: number, kata: number, slide: number, turn: boolean, dt: number, always = GHOST_ALWAYS): [number, number] {
  const both = turn && slide === 0;
  return [ghostEase(ana, slide > 0 || both, dt, always), ghostEase(kata, slide < 0 || both, dt, always)];
}

/** Where ghost g's rays start: his eye moved by its step along w. */
export const ghostPos = (pos: V4, g: number): V4 => add(pos, scale(W, STEPS[g]));

/** The creature's bones that the four ghost slices hold: each bone once (as `inSlice` packs them), per ghost a mask of them (lo, hi) and a sphere round them (x y z w, radius). */
export interface GhostBones { n: number; a: number[]; p: number[]; e: number[]; s: number[]; u: number[]; v: number[]; q: number[]; mask: number[]; spheres: number[]; radii: number[]; side: V4 }

export function ghostBones(fr: Frame, creature = GHOST_CREATURE): GhostBones {
  const out: GhostBones = { n: 0, a: [], p: [], e: [], s: [], u: [], v: [], q: [], mask: [0, 0, 0, 0, 0, 0, 0, 0], spheres: Array(16).fill(0), radii: [0, 0, 0, 0], side: sideOf(fr.joints) };
  if (!creature) return out;
  const at = new Map<number, number>();
  STEPS.forEach((st, g) => {
    if (Math.abs(st) > GHOST_STEP) return;
    const sl = inSlice(fr.joints, ghostPos(fr.pos, g), fr.a);
    for (let i = 0; i < sl.n; i++) {
      const id = sl.p[4 * i + 3];
      let j = at.get(id);
      if (j === undefined) {
        j = out.n++;
        at.set(id, j);
        for (const key of ['a', 'p', 'e', 's', 'u', 'v', 'q'] as const) out[key].push(...sl[key].slice(4 * i, 4 * i + 4));
      }
      out.mask[2 * g + (j >> 5)] = (out.mask[2 * g + (j >> 5)] | (1 << (j & 31))) >>> 0;
    }
    // one sphere round its parts' spheres
    const ps = Array.from({ length: sl.parts }, (_, i) => sl.spheres.slice(5 * i, 5 * i + 5));
    if (!ps.length) return;
    const c = scale(ps.reduce<V4>((t, q) => add(t, q.slice(0, 4) as V4), [0, 0, 0, 0]), 1 / ps.length);
    out.spheres.splice(4 * g, 4, ...c);
    out.radii[g] = Math.max(...ps.map((q) => len(sub(q.slice(0, 4) as V4, c)) + q[4]));
  });
  return out;
}
