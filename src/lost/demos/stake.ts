/** The stake (T1836): he nails his reality where he stands and slides the rest; it bends in between, and he walks the bend. */
import type { V4 } from '../../math4.ts';
import { type Box, type Room, box, free as freeIn, air } from '../level.ts';
import { Game, SLIDE, type Frame, type Intent } from '../game.ts';
import type { Place } from '../shader.ts';
import type { Move } from '../bot.ts';
import type { Demo } from '../demos.ts';
import { type Bent, flat, slope, stands } from '../bend.ts';

/** The room's middle in x. */
export const XC = 12;
/** The sketch's `STAKE`, its x as z: two chambers open along w from 0.5 to 5.5, a wall from WALL_Z0 to WALL_Z1 between them. */
export const WALL_Z0 = 3, WALL_Z1 = 9;
/** The bore through the wall: BORE_H half-wide, BORE_Y high, its w MOUTH_W at the near face, climbing K a unit of z, BORE_HW about that. */
export const MOUTH_W = 1.5, K = 0.5, BORE_HW = 0.35, BORE_H = 0.5, BORE_Y = 2.2;
/** The bore's w at the far face. */
export const FAR_W = MOUTH_W + K * (WALL_Z1 - WALL_Z0);
/** The stake's reach, and the steepest bend a slide makes. */
export const R = 6, KMAX = 1;
/** Past this z he is out: a door in the second chamber's far wall, open on every w. */
export const EXIT_Z = 13;
export const XBOXES: Box[] = [
  box(0, XC - 2, XC + 2, 2.8, 0, 12, 0.5, 5.5, 1.4, 'x'),
  box(1, XC - 0.7, XC + 0.7, 1.7, 11.4, 14.5, 0.5, 5.5, 1.1, 'x'),
];
export const START: [number, number, number] = [XC, 1.5, MOUTH_W];
/** The post he drives: its radius and height. */
const POST_R = 0.05, POST_Y = 0.9;
/** Slides move the rest of his reality in steps this small, as far as he still stands. */
const H = 0.02;

const n = 1 / Math.hypot(1, K);
/** The wall less its bore (positive in the air): a true 4D distance bound. */
export function wall(p: V4): number {
  const [x, y, z, w] = p;
  const bore = Math.max(Math.abs(x - XC) - BORE_H, y - BORE_Y, (Math.abs(w - MOUTH_W - K * (z - WALL_Z0)) - BORE_HW) * n);
  return Math.max(Math.abs(z - (WALL_Z0 + WALL_Z1) / 2) - (WALL_Z1 - WALL_Z0) / 2, -bore);
}
/** The room's air: the boxes, less the wall. */
export const sair = (p: V4): number => Math.min(air(p, XBOXES), wall(p));

export const XROOMS: Room[] = [
  { name: 'The crack', line: 'A crack. Drive a stake here, then slide.', start: START },
  { name: 'The bend', line: 'Walk the bend. Broken? Slide the other way.', start: [XC, WALL_Z0 + 0.2, MOUTH_W] },
  { name: 'Through', line: 'Through. The way out is ahead.', start: [XC, WALL_Z1 + 1, FAR_W] },
];

/** The beat a point is in, by z; -1 in the rock. */
const roomAt = (p: V4): number => (sair(p) < 0 ? -1 : p[2] < WALL_Z0 ? 0 : p[2] < WALL_Z1 ? 1 : 2);

const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
const v4s = (a: V4): string => `vec4(${a.map(g).join(', ')})`;
/** The light at the way out, on the far end's w. */
const GUIDE: V4 = [XC, 2.4, EXIT_Z + 0.5, FAR_W];
/** The wall and the stake in GLSL; uM[0]: the stake, uM[1].x the rest's w, uM[1].y 1 while it is driven. */
const SOLID = `// the stake: a wall with one bore leaning in z-w, and the post he drives
float solid(vec4 p){
  float bore = max(max(abs(p.x - ${g(XC)}) - ${g(BORE_H)}, p.y - ${g(BORE_Y)}), (abs(p.w - ${g(MOUTH_W)} - ${g(K)} * (p.z - ${g(WALL_Z0)})) - ${g(BORE_HW)}) * ${g(n)});
  float d = max(abs(p.z - ${g((WALL_Z0 + WALL_Z1) / 2)}) - ${g((WALL_Z1 - WALL_Z0) / 2)}, -bore);
  float post = max(max(length(p.xz - uM[0].xz) - ${g(POST_R)}, p.y - ${g(POST_Y)}), abs(p.w - uM[0].w) - .3);
  return uM[1].y > .5 ? min(d, post) : d;
}
`;
export const XPLACE: Place = { boxes: XBOXES, over: [], solid: SOLID, flatW: true, m: true,
  bend: { w: `tentW(p, uM[1].x, uM[0], ${g(R)})`, k: `abs(uM[0].w - uM[1].x) / ${g(R)}` },
  // the flame in his hand, the stake's small light, the guide: each seen on the slice's w where it stands
  light: `  col += TO * 5. * halo(BRO(uLamp[0]), rd, t, uLamp[0], 300.) + uM[1].y * vec3(1., .85, .6) * 2. * halo(BRO(uLamp[1]), rd, t, uLamp[1], 200.)
    + vec3(.8, .92, 1.) * 1.1 * halo(BRO(${v4s(GUIDE)}), rd, t, ${v4s(GUIDE)}, 4.);`,
  exit: `smoothstep(${g(EXIT_Z - 1.2)}, ${g(EXIT_Z + 1)}, p.z)` };

/** The lamp in his hand: right of him, below his eye, ahead, on his own w. */
const HAND: [number, number, number] = [0.3, -0.3, 0.6];
/** A dim lamp over the first chamber. */
const JET: V4 = [XC, 2.6, 1.5, MOUTH_W];

export class StakeGame extends Game {
  /** Where the stake is driven, or null. */
  stake: V4 | null = null;
  /** The w of the rest of his reality, past the stake's reach. */
  wb = 0;
  private held = false;

  constructor(room = 0) {
    super(room, { rooms: XROOMS, free: () => true, roomAt, exitZ: EXIT_Z, creature: false });
    // level he stands in his own slice; staked, on the bend
    this.world.free = (x, z, w) => (this.stake ? stands(sair, this.slice(), x, z) : freeIn(x, z, w, XBOXES) && stands(sair, flat(w), x, z));
  }

  place(room: number): void { super.place(room); this.stake = null; this.wb = this.cam.pos[3]; }

  /** The slice now: level on his w, or the tent about the stake (exact at the stake). */
  slice(wb = this.wb): Bent {
    const s = this.stake;
    if (!s) return flat(this.cam.pos[3]);
    return (x, z) => s[3] + (wb - s[3]) * Math.min(1, Math.hypot(x - s[0], z - s[2]) / R);
  }

  protected land(q: V4): V4 { return this.stake ? [q[0], q[1], q[2], this.slice()(q[0], q[2])] : q; }

  step(i: Intent, dt: number): void {
    const p = this.cam.pos;
    if (i.use && !this.held && !this.out) {
      if (this.stake) this.stake = null;
      else { this.stake = [...p]; this.wb = p[3]; }
    }
    this.held = !!i.use;
    let slide = i.slide, s = 1;
    if (this.stake) {
      // Q or E slide the rest of his reality, up to a bend of slope KMAX
      const dir = Math.sign(slide), lo = this.stake[3] - R * KMAX, hi = this.stake[3] + R * KMAX;
      for (let left = Math.abs(slide) * SLIDE * dt; dir && left > 1e-9; left -= H) {
        const wb = Math.max(lo, Math.min(hi, this.wb + dir * Math.min(H, left)));
        if (wb === this.wb || !stands(sair, this.slice(wb), p[0], p[2])) break;
        this.wb = wb;
      }
      this.cam.pos = [p[0], p[1], p[2], this.slice()(p[0], p[2])];
      slide = 0;
      s = 1 / Math.hypot(1, slope(this.slice(), p[0], p[2]));
    }
    super.step({ ...i, turn: false, slide, fwd: i.fwd * s, strafe: i.strafe * s }, dt);
  }

  frame(): Frame {
    const fr = super.frame(), p = this.cam.pos, { R: r, F } = this.cam, st = this.stake ?? p;
    const hand: V4 = [p[0] + r[0] * HAND[0] + F[0] * HAND[2], p[1] + HAND[1], p[2] + r[2] * HAND[0] + F[2] * HAND[2], p[3]];
    const light: V4 = [st[0], POST_Y + 0.1, st[2], st[3]];
    return { ...fr, m: [...st, this.stake ? this.wb : p[3], this.stake ? 1 : 0, ...Array(10).fill(0)],
      lamps: [hand, light, GUIDE, JET], lampK: [0.35, this.stake ? 0.5 : 0, 1, 0.15] };
  }
}

/** The bot: to the crack, drive the stake, slide the rest ana to the far end's w, walk the bend through and out. */
export const XPATH: Move[] = [[0.7, { fwd: 1 }], [0.1, { use: true }], [0.5, {}], [2.5, { slide: 1 }], [0.6, {}], [6, { fwd: 1 }]];

export const STAKE: Demo = {
  id: 'stake', name: 'The stake', d1: 'bends', built: true,
  does: 'Drives a stake where he stands and slides: his reality stays nailed there and bends in between; he walks the bend.',
  keys: { slide: 'slide', use: 'drive / pull the stake' },
  make: () => new StakeGame(), place: XPLACE, path: XPATH,
};
