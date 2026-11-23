/** Its cut (T1834): an eye at another w whose flat slice turns in z-w; where it crosses his, a band of cold light, it has him; rock beside him along w hides him. */
import type { V4 } from '../../math4.ts';
import { type Box, type Room, BODY, box, free as freeIn, air } from '../level.ts';
import { Game, type World, type Frame, type Intent } from '../game.ts';
import type { Place } from '../shader.ts';
import type { Move } from '../bot.ts';
import type { Demo } from '../demos.ts';
import { XC } from '../slant.ts';

export { XC };
/** The sketch's `GAZE`, its x as z: one hall open on every w, HX half-wide. */
export const HX = 2.4;
export const HBOXES: Box[] = [box(0, XC - HX, XC + HX, 2.6, 0, 13, 0.5, 5.5, 1.6, 'x')];
/** Its eye, at a higher w than his; it sees him within NEAR of its slice. */
export const EYE: V4 = [XC, 2, 6, 4.3];
export const NEAR = 0.3;
/** Its slice's angle in z-w at time 0 and its turn, radians a second: half a turn in 9 s. */
export const TH0 = 35 * Math.PI / 180, SPIN = Math.PI / 9;
/** Two rocks, x0 x1 z0 z1 w0 w1, on the slices between his and its, standing from below the floor to above the vault; RX less than the hall's half-width. */
export const RX = 0.6, RY0 = -1, RY1 = 9;
export const ROCKS: [number, number, number, number, number, number][] = [
  [XC - RX, XC + RX, 3, 4.2, 2.4, 3.2],
  [XC - RX, XC + RX, 7.6, 8.8, 2.4, 3.2],
];
/** The light at the way out, on his w; past EXIT_Z he is out. */
export const GUIDE: V4 = [XC, 2.2, 12.3, 1.5];
export const EXIT_Z = 11.5;
/** Where the rocks' shadows on his slice end, at x XC, w 1.5: the line from its eye past each rock's inner lower corner. */
const F = (EYE[3] - ROCKS[0][4]) / (EYE[3] - 1.5);
export const SHADE: [number, number] = [EYE[2] - (EYE[2] - ROCKS[0][3]) / F, EYE[2] + (ROCKS[1][2] - EYE[2]) / F];

export const CROOMS: Room[] = [
  { name: 'The shade', line: 'Where its cold band finds you, it has you. The band breaks where rock you cannot see hides you: wait there.', start: [XC, 1, 1.5] },
  { name: 'The open floor', line: 'No rock here. Cross behind the band before it comes round.', start: [XC, SHADE[0] + 0.3, 1.5] },
  { name: 'The far shade', line: 'Rock beside you again. Walk to the light.', start: [XC, SHADE[1] + 0.3, 1.5] },
];

/** Signed distance from p to its slice at angle th: the slice holds x, y and (cos th, sin th) in z-w through the eye. */
export const sliceD = (p: V4, th: number): number => (p[3] - EYE[3]) * Math.cos(th) - (p[2] - EYE[2]) * Math.sin(th);
/** Where its slice at th crosses the level slice w: one z. */
export const crossing = (e: V4, th: number, w: number): number => e[2] + (w - e[3]) / Math.tan(th);

/** The segment from a to b meets a rock (slab test in x y z w). */
export function shaded(a: V4, b: V4): boolean {
  return ROCKS.some(([x0, x1, z0, z1, w0, w1]) => {
    const lo = [x0, RY0, z0, w0], hi = [x1, RY1, z1, w1];
    let tn = 0, tf = 1;
    for (let k = 0; k < 4; k++) {
      const d = b[k] - a[k] || 1e-9, t0 = (lo[k] - a[k]) / d, t1 = (hi[k] - a[k]) / d;
      tn = Math.max(tn, Math.min(t0, t1));
      tf = Math.min(tf, Math.max(t0, t1));
    }
    return tn < tf;
  });
}

/** It sees p: p lies within NEAR of its slice and no rock stands between p and its eye. */
export const seen = (p: V4, th: number): boolean => Math.abs(sliceD(p, th)) < NEAR && !shaded(EYE, p);

/** Distance out of the rocks (positive in the air), a box each. */
const rock = (p: V4): number => Math.min(...ROCKS.map(([x0, x1, z0, z1, w0, w1]) =>
  Math.max(Math.abs(p[0] - (x0 + x1) / 2) - (x1 - x0) / 2, Math.abs(p[1] - (RY0 + RY1) / 2) - (RY1 - RY0) / 2, Math.abs(p[2] - (z0 + z1) / 2) - (z1 - z0) / 2, Math.abs(p[3] - (w0 + w1) / 2) - (w1 - w0) / 2)));

/** He stands where the hall holds his body and the rocks leave him BODY. */
export const cutFree = (x: number, z: number, w: number): boolean => freeIn(x, z, w, HBOXES) && rock([x, 1, z, w]) >= BODY;

/** The beat by z: the near shade, the open floor, the far shade; -1 in the rock. */
const roomAt = (p: V4): number => (air(p, HBOXES) < 0 || rock(p) < 0 ? -1 : p[2] < SHADE[0] ? 0 : p[2] < SHADE[1] ? 1 : 2);

const WORLD: World = { rooms: CROOMS, free: cutFree, roomAt, exitZ: EXIT_Z, creature: false };

/** The lamp in his hand: right of him, below his eye, ahead, on his own w. */
const HAND: [number, number, number] = [0.3, -0.3, 0.6];

export class CutGame extends Game {
  constructor(room = 0) { super(room, WORLD); }

  /** Its slice's angle now: it turns on a fixed beat, whatever he does. */
  angle(): number { return TH0 + SPIN * this.time; }

  step(i: Intent, dt: number): void {
    super.step(i, dt);
    const p = this.cam.pos;
    if (this.out || !seen([p[0], 1, p[2], p[3]], this.angle())) return;
    // the pilot's gentle fail: fade, back to the start
    this.caught++;
    this.fade = 1;
    this.events.push('caught');
    this.place(0);
  }

  frame(): Frame {
    const fr = super.frame(), p = this.cam.pos, { R, F } = this.cam, th = this.angle();
    const hand: V4 = [p[0] + R[0] * HAND[0] + F[0] * HAND[2], p[1] + HAND[1], p[2] + R[2] * HAND[0] + F[2] * HAND[2], p[3]];
    return { ...fr, lamps: [hand, GUIDE, EYE], lampK: [0.25, 1, 1.5], m: [...EYE, Math.cos(th), Math.sin(th), 0, 0, ...Array(8).fill(0)] };
  }
}

const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
const v4s = (a: V4): string => `vec4(${a.map(g).join(', ')})`;
const rockBox = ([x0, x1, z0, z1, w0, w1]: number[]): string => `max(max(abs(p.x - ${g((x0 + x1) / 2)}) - ${g((x1 - x0) / 2)}, abs(p.y - ${g((RY0 + RY1) / 2)}) - ${g((RY1 - RY0) / 2)}), max(abs(p.z - ${g((z0 + z1) / 2)}) - ${g((z1 - z0) / 2)}, abs(p.w - ${g((w0 + w1) / 2)}) - ${g((w1 - w0) / 2)}))`;
const slab = ([x0, x1, z0, z1, w0, w1]: number[]): string => `slab(a, d, vec4(${g(x0)}, ${g(RY0)}, ${g(z0)}, ${g(w0)}), vec4(${g(x1)}, ${g(RY1)}, ${g(z1)}, ${g(w1)}))`;
/** The rocks in GLSL, and its band: uM[0] its eye, uM[1].xy its slice's cos and sin. */
const SOLID = `// its cut: two rocks beside his slice; its slice, turning in z-w through its eye
float solid(vec4 p){ return min(${ROCKS.map(rockBox).join(', ')}); }
// the segment a + d s, s in 0..1, meets the box lo..hi
bool slab(vec4 a, vec4 d, vec4 lo, vec4 hi){
  vec4 iv = 1. / (d + 1e-9), t0 = (lo - a) * iv, t1 = (hi - a) * iv, mn = min(t0, t1), mx = max(t0, t1);
  return max(max(max(mn.x, mn.y), max(mn.z, mn.w)), 0.) < min(min(min(mx.x, mx.y), min(mx.z, mx.w)), 1.);
}
// its band at p: within NEAR of its slice, and no rock between p and its eye
float band(vec4 p){
  float b = 1. - smoothstep(${g(NEAR * 0.7)}, ${g(NEAR)}, abs((p.w - uM[0].w) * uM[1].x - (p.z - uM[0].z) * uM[1].y));
  vec4 a = uM[0], d = p - a;
  return b > 0. && (${ROCKS.map(slab).join(' || ')}) ? 0. : b;
}
`;
export const CPLACE: Place = { boxes: HBOXES, over: [], solid: SOLID, flatW: true, m: true,
  // the band, cold, on floor, walls and vault; its eye a faint cold glow; the guide; the lamp's flame in his hand
  light: `  if (s.kind == 1) col += vec3(.45, .7, 1.) * 1.6 * band(p);
  col += vec3(.6, .85, 1.) * (2. * halo(ro, rd, t, uM[0], 6.) + 1.1 * halo(ro, rd, t, ${v4s(GUIDE)}, 4.)) + TO * 5. * halo(ro, rd, t, uLamp[0], 300.);`,
  exit: `smoothstep(${g(EXIT_Z - 1.2)}, ${g(EXIT_Z + 1)}, p.z) * smoothstep(.6, .2, abs(p.w - ${g(GUIDE[3])}))` };

const HALF = Math.PI / 30;
/** The bot: watches the band, looks along w (the rock as ghost lines), steps to the shadow's edge, waits for the band to pass, dashes behind it into the far shadow, turns to watch the band come round and break as it reaches his shadow, backs out. */
export const CPATH: Move[] = [
  [1, {}], [1.3, { turn: true }], [1.3, {}], [0.8, { fwd: 1 }], [1.2, {}], [2.75, { fwd: 1 }],
  [1, { yaw: HALF }], [4.45, {}], [1, { fwd: -1 }], [0.3, {}],
];

export const CUT: Demo = {
  id: 'cut', name: 'Its cut', d1: 'keeps', built: true,
  does: 'Is hunted by a thing with its own slice, which turns; where it crosses his, it has him; rock beside him along w hides him.',
  keys: { slide: 'slide', turn: 'turn' },
  make: () => new CutGame(), place: CPLACE, path: CPATH,
};
