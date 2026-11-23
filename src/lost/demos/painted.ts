/** The stake, the bowl and the open air in the living painting (T1855, hidden): the strokes know a bent slice, read against the slice it had SETTLE ago. */
import type { V4 } from '../../math4.ts';
import type { Intent } from '../game.ts';
import type { Place } from '../shader.ts';
import type { Demo } from '../demos.ts';
import { type Bent, tent, bowl } from '../bend.ts';
import { Trail, anchorSrc, type PaintFrame } from '../paint.ts';
import { STAKE, StakeGame, XPLACE, R } from './stake.ts';
import { BOWL, BowlGame, BPLACE } from './bowl.ts';
import { OPEN, OpenGame, OPLACE } from './open.ts';

/** A pulled stake's bend eases level this fast, w a second. */
const LEVEL = 4;
/** The far part of a bowl, for its lag: as far as the stake reaches. */
const FAR = R;

/** A Trail per number of a slice: the numbers it had SETTLE ago. */
class Was {
  private ts: Trail[] | null = null;
  old: number[] = [];
  step(now: number[], dt: number): void {
    this.ts ??= now.map((x) => new Trail(x));
    this.old = this.ts.map((t, k) => t.step(now[k], dt));
  }
  /** The old numbers, the numbers now before the first step. */
  of(now: number[]): number[] { return this.ts ? this.old : now; }
}
const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
const lagOf = (now: number[], old: number[]): number => Math.max(...now.map((x, k) => Math.abs(x - old[k])));

/** The stake painted: uM[2].xy the old slice's stake w and rest's w; a pulled stake's bend eases level. */
export const XPPLACE: Place = { ...XPLACE, light: undefined,
  bend: { ...XPLACE.bend!, was: `tentW(p, uM[2].y, vec4(uM[0].xyz, uM[2].x), ${g(R)})` },
  paint: { anchor: anchorSrc([]),
    glow: 'vec2(5. * halo(BRO(uLamp[0]), rd, t, uLamp[0], 300.) + uM[1].y * 2. * halo(BRO(uLamp[1]), rd, t, uLamp[1], 200.), 1.1 * halo(BRO(uLamp[2]), rd, t, uLamp[2], 4.))' } };

export class StakepGame extends StakeGame {
  mode: number;
  wl = 0;
  private old = new Was();
  /** A pulled stake: where it stood, the rest's w then, his w, and how much of the bend is left (1 to 0). */
  private pull: { s: V4; wb: number; w: number; e: number } | null = null;

  constructor(room = 0, mode = 0) { super(room); this.mode = mode; }

  place(room: number): void { super.place(room); this.pull = null; this.old = new Was(); }

  /** The slice drawn: the stake's x z, its w, the rest's w; a pulled one easing to his w. */
  private nums(): [number, number, number, number] {
    const p = this.cam.pos, s = this.stake, u = this.pull;
    if (s) return [s[0], s[2], s[3], this.wb];
    if (u) return [u.s[0], u.s[2], u.w + u.e * (u.s[3] - u.w), u.w + u.e * (u.wb - u.w)];
    return [p[0], p[2], p[3], p[3]];
  }

  /** The slice he came from: SETTLE ago, about the stake as it stands now. */
  was(): Bent { const [x, z, sw, wb] = this.nums(), [ow, ob] = this.old.of([sw, wb]); return tent(ob, x, z, ow, R); }

  step(i: Intent, dt: number): void {
    const s = this.stake, wb = this.wb;
    super.step(i, dt);
    if (s && !this.stake) this.pull = { s, wb, w: this.cam.pos[3], e: 1 };
    const u = this.pull;
    if (u) {
      u.e = Math.max(0, u.e - LEVEL * dt / Math.max(Math.abs(u.s[3] - u.w), Math.abs(u.wb - u.w), 1e-9));
      if (u.e === 0 || this.stake) this.pull = null;
    }
    this.wl = this.cam.pos[3];
    this.old.step(this.nums().slice(2), dt);
  }

  frame(): PaintFrame {
    const fr = super.frame(), [x, z, sw, wb] = this.nums(), old = this.old.of([sw, wb]), m = [...fr.m!];
    [m[0], m[2], m[3], m[4], m[8], m[9]] = [x, z, sw, wb, old[0], old[1]];
    return { ...fr, time: 0, m, wl: this.wl, mode: this.mode, lag: lagOf([sw, wb], old) };
  }
}

/** The bowl painted: uM[2].xy the old slice's middle w and slope. */
export const BPPLACE: Place = { ...BPLACE, solid: 'float solid(vec4 p){ return 1e5; }\n',
  bend: { ...BPLACE.bend!, was: 'bowlW(p, vec4(uM[0].xyz, uM[2].x), uM[2].y)' },
  paint: { anchor: anchorSrc([]),
    glow: 'vec2(5. * halo(BRO(uLamp[0]), rd, t, uLamp[0], 300.) + 3. * halo(BRO(uLamp[1]), rd, t, uLamp[1], 30.), 3. * halo(BRO(uLamp[2]), rd, t, uLamp[2], 30.))' } };

export class BowlpGame extends BowlGame {
  mode: number;
  wl = 0;
  private old = new Was();

  constructor(room = 0, mode = 0) { super(room); this.mode = mode; }

  place(room: number): void { super.place(room); this.old = new Was(); }

  /** The bowl's middle, its w and slope. */
  private nums(): [V4, number, number] { const c = this.stay ? this.c : this.cam.pos; return [c, c[3], this.k]; }

  /** The slice he came from: SETTLE ago, about the bowl's middle now. */
  was(): Bent { const [c, cw, k] = this.nums(), [ow, ok] = this.old.of([cw, k]); return bowl(c[0], c[2], ow, ok); }

  step(i: Intent, dt: number): void {
    super.step(i, dt);
    const [, cw, k] = this.nums();
    this.wl = this.cam.pos[3];
    this.old.step([cw, k], dt);
  }

  frame(): PaintFrame {
    const fr = super.frame(), [, cw, k] = this.nums(), [ow, ok] = this.old.of([cw, k]), m = [...fr.m!];
    [m[8], m[9]] = [ow, ok];
    return { ...fr, time: 0, m, wl: this.wl, mode: this.mode, lag: Math.max(Math.abs(cw - ow), Math.abs(cw - ow + (k - ok) * FAR)) };
  }
}

/** The open proof painted: its sky laid in level strokes along the horizon. */
export const OPPLACE: Place = { ...OPLACE, open: { ...OPLACE.open!, skyAnchor: 'vec2(rd.y * 6., atan(rd.x, rd.z) * 2.)' },
  paint: { anchor: anchorSrc([]), glow: 'vec2(0.)' } };

export class OpenpGame extends OpenGame {
  mode: number;
  wl: number;
  private trail: Trail;

  constructor(mode = 0) { super(); this.mode = mode; this.wl = this.cam.pos[3]; this.trail = new Trail(this.wl); }

  step(i: Intent, dt: number): void {
    super.step(i, dt);
    this.wl = this.trail.step(this.cam.pos[3], dt);
  }

  frame(): PaintFrame { return { ...super.frame(), time: 0, wl: this.wl, mode: this.mode }; }
}

export const STAKEP: Demo = { ...STAKE, id: 'stakep', name: 'The stake, painted', hidden: true, make: () => new StakepGame(), place: XPPLACE };
export const BOWLP: Demo = { ...BOWL, id: 'bowlp', name: 'The bowl, painted', hidden: true, make: () => new BowlpGame(), place: BPPLACE };
export const OPENP: Demo = { ...OPEN, id: 'openp', name: 'Open air, painted', make: () => new OpenpGame(), place: OPPLACE };
