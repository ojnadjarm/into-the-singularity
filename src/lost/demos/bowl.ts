/** The bowl (T1835): he holds a bend, his reality rises or drops with distance from him; he looks before he slides. */
import type { V4 } from '../../math4.ts';
import { type Box, type Room, box, free as freeIn, air } from '../level.ts';
import { Game, SLIDE, type Frame, type Intent } from '../game.ts';
import type { Place } from '../shader.ts';
import type { Move } from '../bot.ts';
import type { Demo } from '../demos.ts';
import { type Bent, bowl, slope, stands } from '../bend.ts';

/** The room's middle in x. */
export const XC = 12;
/** The sketch's `BOWL`, its x as z: a hall open along w from 0.5 to 5.5, three alcoves at its far end on three w (wider in w than the sketch's, so a bend shows a whole mouth). */
export const HALL_Z = 9, ALCOVE_Z = 11, ALCOVE_W = [1, 3, 5], ALCOVE_H = 0.6;
export const BBOXES: Box[] = [
  box(0, XC - 2, XC + 2, 2.8, 0, HALL_Z, 0.5, 5.5, 1.4, 'x'),
  ...ALCOVE_W.map((w) => box(2, XC - 0.9, XC + 0.9, 2.2, HALL_Z - 0.4, ALCOVE_Z, w - ALCOVE_H, w + ALCOVE_H, 0.5, 'x')),
];
export const bair = (p: V4): number => air(p, BBOXES);
/** He starts on the empty alcove's w. */
export const START: [number, number, number] = [XC, 1.5, ALCOVE_W[1]];
/** The gold, a warm lamp ana; the cold eye, a lamp kata. */
export const GOLD: V4 = [XC, 1.4, 10.3, ALCOVE_W[2]];
export const EYE: V4 = [XC, 1.4, 10.3, ALCOVE_W[0]];
/** Past this z he is in an alcove: the gold's lets him out, the eye's takes him back. */
export const IN_Z = 9.5;
/** The bowl's slope far out, at most; how fast Q or E tips it and it eases level, a second. */
export const KMAX = 0.4, TIP = 0.4, EASE = 0.6;
/** The left bowl moves along w in steps this small, as far as he still stands on it. */
const H = 0.02;

export const BROOMS: Room[] = [
  { name: 'The hall', line: 'Hold R and tip it with Q or E: the far end bends into w. Find the gold first.', start: START },
  { name: 'The far end', line: 'Let go, slide to the gold\'s side and walk in. Or G: leave the bend and walk up it.', start: [XC, 6, ALCOVE_W[1]] },
  { name: 'The alcoves', line: 'The warm light is the way out. The cold one takes you back.', start: [XC, 9, ALCOVE_W[1]] },
];

/** The beat a point is in, by z; -1 in the rock. */
const roomAt = (p: V4): number => (bair(p) < 0 ? -1 : p[2] < 5 ? 0 : p[2] < HALL_Z ? 1 : 2);

const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
const v4s = (a: V4): string => `vec4(${a.map(g).join(', ')})`;
export const BPLACE: Place = { boxes: BBOXES, over: [], solid: '', flatW: true, m: true,
  // uM[0]: the bowl's middle; uM[1].x its slope far out
  bend: { w: 'bowlW(p, uM[0], uM[1].x)', k: 'abs(uM[1].x)' },
  // the flame in his hand, the gold warm, the eye cold: each seen on the slice's w where it stands
  light: `  col += TO * 5. * halo(BRO(uLamp[0]), rd, t, uLamp[0], 300.) + TO * 3. * halo(BRO(${v4s(GOLD)}), rd, t, ${v4s(GOLD)}, 30.)
    + vec3(.45, .75, 1.) * 3. * halo(BRO(${v4s(EYE)}), rd, t, ${v4s(EYE)}, 30.);`,
  exit: `smoothstep(${g(IN_Z - 0.3)}, ${g(ALCOVE_Z)}, p.z) * smoothstep(.6, .2, abs(p.w - ${g(GOLD[3])}))` };

/** The lamp in his hand: right of him, below his eye, ahead, on his own w. */
const HAND: [number, number, number] = [0.3, -0.3, 0.6];
/** A dim lamp over the hall's middle. */
const JET: V4 = [XC, 2.6, 5, ALCOVE_W[1]];

export class BowlGame extends Game {
  /** The bowl's slope far out: ana above 0, kata below. */
  k = 0;
  /** Left in place (G): its middle stays at c, and walking rides it. */
  stay = false;
  c: V4 = [0, 0, 0, 0];
  private held = false;

  constructor(room = 0) {
    super(room, { rooms: BROOMS, free: () => true, roomAt, exitZ: Infinity, creature: false });
    // held or level he stands in his own level slice; left, on the bowl
    this.world.free = (x, z, w) => (this.stay ? stands(bair, this.slice(), x, z) : freeIn(x, z, w, BBOXES));
  }

  place(room: number): void { super.place(room); this.k = 0; this.stay = false; this.c = [...this.cam.pos]; }

  /** The slice now: the bowl about its middle, which is him unless it was left. */
  slice(): Bent {
    const c = this.stay ? this.c : this.cam.pos;
    return bowl(c[0], c[2], c[3], this.k);
  }

  protected land(q: V4): V4 { return this.stay ? [q[0], q[1], q[2], this.slice()(q[0], q[2])] : q; }

  step(i: Intent, dt: number): void {
    const p = this.cam.pos;
    if (i.alt && !this.held && !this.out && (this.stay || this.k !== 0)) {
      this.stay = !this.stay;
      this.c = [...p];
    }
    this.held = !!i.alt;
    let slide = i.slide, s = 1;
    if (this.stay) {
      // Q or E move the left bowl, and him on it, along w
      const dir = Math.sign(slide);
      for (let left = Math.abs(slide) * SLIDE * dt; dir && left > 1e-9; left -= H) {
        const cw = this.c[3] + dir * Math.min(H, left);
        if (!stands(bair, bowl(this.c[0], this.c[2], cw, this.k), p[0], p[2])) break;
        this.c[3] = cw;
      }
      this.cam.pos = [p[0], p[1], p[2], this.slice()(p[0], p[2])];
      slide = 0;
      s = 1 / Math.hypot(1, slope(this.slice(), p[0], p[2]));
    } else if (i.turn) {
      // R held: Q or E tip the bowl, so he does not slide
      this.k = Math.max(-KMAX, Math.min(KMAX, this.k + slide * TIP * dt));
      slide = 0;
    } else this.k -= Math.sign(this.k) * Math.min(Math.abs(this.k), EASE * dt);
    super.step({ ...i, turn: false, slide, fwd: i.fwd * s, strafe: i.strafe * s }, dt);
    const q = this.cam.pos;
    if (this.out || q[2] < IN_Z) return;
    if (q[3] > ALCOVE_W[2] - 1) { this.out = true; this.events.push('out'); } else if (q[3] < ALCOVE_W[0] + 1) {
      // gentle fail: back to the start
      this.caught++;
      this.fade = 1;
      this.events.push('caught');
      this.place(0);
    }
  }

  frame(): Frame {
    const fr = super.frame(), p = this.cam.pos, { R, F } = this.cam, c = this.stay ? this.c : p;
    const hand: V4 = [p[0] + R[0] * HAND[0] + F[0] * HAND[2], p[1] + HAND[1], p[2] + R[2] * HAND[0] + F[2] * HAND[2], p[3]];
    return { ...fr, m: [...c, this.k, ...Array(11).fill(0)], lamps: [hand, GOLD, EYE, JET], lampK: [0.35, 1, 1, 0.15] };
  }
}

/** The bot: bend kata, the cold eye; tip it ana, the gold; let go, slide ana to the gold's w, walk in. */
export const BPATH: Move[] = [
  [0.6, { turn: true, slide: -1 }], [1.2, { turn: true }], [1.2, { turn: true, slide: 1 }], [1.4, { turn: true }],
  [1, {}], [1.65, { slide: 1 }], [4, { fwd: 1 }],
];

export const BOWL: Demo = {
  id: 'bowl', name: 'The bowl', d1: 'keeps', built: true,
  does: 'Holds a bend: his reality rises or drops with distance from him; lets go, it is level.',
  keys: { slide: 'slide', turn: 'hold: bend', alt: 'leave the bend' },
  make: () => new BowlGame(), place: BPLACE, path: BPATH,
};
