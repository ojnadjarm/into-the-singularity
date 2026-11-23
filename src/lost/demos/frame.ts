/** The frame (T1837): he holds a frame an arm ahead; past it his slice is his w plus the dial; where the way between is air, he steps through. */
import type { V4 } from '../../math4.ts';
import { type Box, type Room, box, free as freeIn, air } from '../level.ts';
import { Game, SLIDE, type Frame, type Intent } from '../game.ts';
import type { Place } from '../shader.ts';
import type { Move } from '../bot.ts';
import type { Demo } from '../demos.ts';
import { XC } from '../slant.ts';

/** The rooms' half-width in x, their springing and rise. */
const XH = 1.2, YS = 2.2, RISE = 1;
const tube = (r: number, z0: number, z1: number, w0: number, w1: number): Box => box(r, XC - XH, XC + XH, YS, z0, z1, w0, w1, RISE, 'x');
/** The sketch's `FRAME`, its x as z: a corridor on a low w, one on a high w, one shaft along w between them. */
export const LOW_W = [1, 2], HIGH_W = [3.6, 4.6], SHAFT_Z = [4.2, 5], END_Z = 11.5;
export const FBOXES: Box[] = [
  tube(0, 0, END_Z, LOW_W[0], LOW_W[1]),
  tube(1, SHAFT_Z[0], SHAFT_Z[1], LOW_W[0], HIGH_W[1]),
  tube(2, 3, END_Z, HIGH_W[0], HIGH_W[1]),
];
export const fair = (p: V4): number => air(p, FBOXES);
export const ffree = (x: number, z: number, w: number): boolean => freeIn(x, z, w, FBOXES);
export const START: [number, number, number] = [XC, 1.5, 1.5];
/** The gold, a warm lamp on the high way; the cold eye, a lamp on the low way; past IN_Z he meets either. */
export const GOLD: V4 = [XC, 1.4, 10.5, 4.1];
export const EYE: V4 = [XC, 1.4, 10.5, 1.5];
export const IN_Z = 9.5;
/** The frame: an arm ahead, its half-width and half-height; the dial reaches DIAL_MAX each way and turns at DIAL a second. */
export const ARM = 1, FW = 0.45, FH = 0.35, DIAL_MAX = 3, DIAL = SLIDE;
/** The way along w is tried in steps this small; a dial under STEP_MIN (more than a corridor's room in w) shows his own corridor, no step. */
const H = 0.02, STEP_MIN = 0.6;

export const FROOMS: Room[] = [
  { name: 'The low way', line: 'A cold light ahead. F raises a frame; Q or E dial how far along w you see through it.', start: START },
  { name: 'The shaft', line: 'Where the rim lights, the way between is air: G steps through. The cold light takes you back.', start: [XC, 3.5, 1.5] },
  { name: 'The high way', line: 'The warm light is the way out.', start: [XC, 4.6, GOLD[3]] },
];

/** The beat a point is in; -1 in the rock. */
const roomAt = (p: V4): number => (fair(p) < 0 ? -1 : p[3] > LOW_W[1] + 1 ? 2 : p[2] < 3 ? 0 : 1);

/** The frame held at x z w, facing f, its dial d, is a way through: he can walk to it, and along w there all is air to w + d. */
export function frameOpen(x: number, z: number, w: number, f: [number, number], d: number): boolean {
  const xf = x + f[0] * ARM, zf = z + f[1] * ARM;
  if (Math.abs(d) < STEP_MIN || !ffree(xf, zf, w + d)) return false;
  for (let i = 0; i <= 50; i++) if (!ffree(x + (xf - x) * i / 50, z + (zf - z) * i / 50, w)) return false;
  for (let s = 0; s < Math.abs(d); s += H) if (!ffree(xf, zf, w + Math.sign(d) * s)) return false;
  return true;
}

export class FrameGame extends Game {
  raised = false;
  /** How far along w the slice past the frame lies from his. */
  dial = 0;
  private held = { use: false, alt: false };

  constructor(room = 0) { super(room, { rooms: FROOMS, free: ffree, roomAt, exitZ: Infinity, creature: false }); }

  place(room: number): void { super.place(room); this.raised = false; this.dial = 0; }

  /** The step through is open now. */
  open(): boolean {
    const p = this.cam.pos, F = this.cam.F;
    return this.raised && frameOpen(p[0], p[2], p[3], [F[0], F[2]], this.dial);
  }

  step(i: Intent, dt: number): void {
    const raise = !!i.use && !this.held.use && !this.out, go = !!i.alt && !this.held.alt;
    this.held = { use: !!i.use, alt: !!i.alt };
    if (raise) this.raised = !this.raised;
    let slide = i.slide;
    if (this.raised) {
      // raised, Q and E turn its dial, so he does not slide
      this.dial = Math.max(-DIAL_MAX, Math.min(DIAL_MAX, this.dial + slide * DIAL * dt));
      slide = 0;
    }
    super.step({ ...i, turn: false, slide }, dt);
    if (go && !this.out && this.open()) {
      const p = this.cam.pos, F = this.cam.F;
      this.cam.pos = [p[0] + F[0] * ARM, p[1], p[2] + F[2] * ARM, p[3] + this.dial];
      this.raised = false;
      this.dial = 0;
    }
    const q = this.cam.pos;
    if (this.out || q[2] < IN_Z) return;
    if (q[3] > LOW_W[1] + 1) { this.out = true; this.events.push('out'); } else {
      // gentle fail: back to the start
      this.caught++;
      this.fade = 1;
      this.events.push('caught');
      this.place(0);
    }
  }

  frame(): Frame {
    const fr = super.frame(), p = this.cam.pos, { R, F } = this.cam;
    const hand: V4 = [p[0] + R[0] * HAND[0] + F[0] * HAND[2], p[1] + HAND[1], p[2] + R[2] * HAND[0] + F[2] * HAND[2], p[3]];
    const r = this.raised ? 1 : 0;
    return { ...fr, m: [ARM, FW, FH, this.open() ? 1 : 0, r * this.dial, r, ...Array(10).fill(0)], lamps: [hand, GOLD, EYE, JET], lampK: [0.35, 1, 1, 0.15] };
  }
}

/** The lamp in his hand: right of him, below his eye, ahead, on his own w. */
const HAND: [number, number, number] = [0.3, -0.3, 0.6];
/** A dim lamp over the start. */
const JET: V4 = [XC, 2.6, 2, START[2]];

const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
const v4s = (a: V4): string => `vec4(${a.map(g).join(', ')})`;
// uM[0]: arm, half-width, half-height, open; uM[1]: the dial (0 lowered), raised
const Q = 'dot(p - uPos, uF)';
export const FPLACE: Place = { boxes: FBOXES, over: [], solid: '', flatW: true, m: true,
  // past the frame and seen through it, his w plus the dial; the march lands on the frame's plane
  bend: { w: `uPos.w + uM[1].x * step(uM[0].x, ${Q}) * step(max(abs(dot(p - uPos, uR)) / uM[0].y, abs(dot(p - uPos, uU)) / uM[0].z) * uM[0].x, ${Q})`, k: '0.',
    cut: '(uM[1].y > .5 && dot(rd, uF) > 1e-3 && max(abs(dot(rd, uR)) / uM[0].y, abs(dot(rd, uU)) / uM[0].z) * uM[0].x <= dot(rd, uF) ? uM[0].x / dot(rd, uF) : 1e5)' },
  // the flame in his hand, the gold warm, the eye cold; the frame's rim, lit where the step is open
  light: `  col += TO * 5. * halo(BRO(uLamp[0]), rd, t, uLamp[0], 300.) + TO * 3. * halo(BRO(${v4s(GOLD)}), rd, t, ${v4s(GOLD)}, 30.)
    + vec3(.45, .75, 1.) * 3. * halo(BRO(${v4s(EYE)}), rd, t, ${v4s(EYE)}, 30.);
  { float fd = dot(rd, uF), ft = uM[0].x / max(fd, 1e-3), fe = max(abs(dot(rd, uR)) * ft - uM[0].y, abs(dot(rd, uU)) * ft - uM[0].z);
    float rim = uM[1].y * step(0., fd) * step(ft, t) * (1. - smoothstep(.012, .02, abs(fe + .02)));
    col = mix(col, mix(vec3(.6, .48, .3), vec3(.7, 1.6, .9), uM[0].w), rim); }`,
  exit: `smoothstep(${g(IN_Z - 0.3)}, ${g(END_Z)}, p.z) * smoothstep(.6, .2, abs(p.w - ${g(GOLD[3])}))` };

/** The bot: raise the frame, dial ana to the high way, carry it to the shaft, step through, walk to the gold. */
export const FPATH: Move[] = [
  [0.5, {}], [0.1, { use: true }], [0.4, {}], [2.15, { slide: 1 }], [0.9, { fwd: 1 }], [0.8, {}], [0.1, { alt: true }], [0.5, {}], [3, { fwd: 1 }],
];

export const FRAME: Demo = {
  id: 'frame', name: 'The frame', d1: 'bends', built: true,
  does: 'Holds a frame with a dial: through it, the slice that far along w; steps through where the way between is air.',
  keys: { slide: 'slide / dial', use: 'frame', alt: 'step' },
  make: () => new FrameGame(), place: FPLACE, path: FPATH,
};
