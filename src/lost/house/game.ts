/** The house's rules (T1856, the bowl T1857): the slide, the stake, the bowl, one gravity, his station and the put-back. */
import type { V4 } from '../../math4.ts';
import { EYE } from '../../camera.ts';
import { Game, SLIDE, type Intent } from '../game.ts';
import { type Bent, tent, bowl, slope, flat } from '../bend.ts';
import { sdGroups, ground, clear } from '../stair.ts';
import { Trail, type PaintFrame } from '../paint.ts';
import type { Part, Station } from './part.ts';
import { PARTS } from './index.ts';
import { R, STAKE_K, BOWL_K, DROP, START } from './plan.ts';
import { POST } from './look.ts';

/** How fast a pulled stake's two ends ease to his w, a second. */
const PULL = 4;
/** How fast Q or E tips the held bowl, and it eases level once let go, a second (the bowl's demo). */
const TIP = 0.4, EASE = 0.6;
/** Slides move the rest of his reality in steps this small, as far as his body stays clear. */
const H = 0.02;
/** Feet at or under it: the sea. */
const SEA = -1;
/** A fall ending this far under his station's feet puts him back there. */
const DEEP = 3;
const OFF: V4 = [0, -99, 0, 0];

const clamp = (x: number, a: number, b: number): number => Math.max(a, Math.min(b, x));

export class HouseGame extends Game {
  /** Where the stake is driven (x, his feet, z, w), or null. */
  stake: V4 | null = null;
  /** The w of the rest of his reality, past the stake's reach. */
  wb = 0;
  /** The bowl's slope far out: ana above 0, kata below; it never carries him. */
  k = 0;
  /** The painted look's transition, keys 1 2 3. */
  mode = 0;
  /** On his bend walking carries him along w; false: the stake only shows. */
  ride = true;
  /** The w he stood on SETTLE ago. */
  wl = 0;
  private pull: number | null = null;
  private held = false;
  private goal: Part['goal'];
  private trails: Trail[] = [];
  /** Distance out of the house's matter. */
  private air: (p: V4) => number = () => 1;
  /** The stake's w, the rest's w and the slope SETTLE ago. */
  private old = [0, 0, 0];

  constructor(parts: Part[] = PARTS) {
    const gs = parts.flatMap((p) => p.groups), stations = parts.flatMap((p) => p.stations);
    super(0, {
      rooms: stations, free: () => true, exitZ: 1e9, creature: false, drop: DROP, sea: SEA,
      // the last station that holds him: a later part's station is the nearer one
      roomAt: (p) => stations.reduce((r, s, k) => (s.in([p[0], p[1] - 1, p[2], p[3]]) ? k : r), -1),
      ground: (x, z, w, feet) => ground(gs, x, z, w, feet),
    });
    const air = (p: V4): number => sdGroups(p, gs);
    this.air = air;
    this.world.free = (x, z, w, y = 0) => clear(air, this.ride && this.stake ? this.slice() : flat(w), x, z, y);
    this.goal = [...parts].reverse().find((p) => p.goal)?.goal;
    this.place(0);
  }

  /** At his station's start on its feet, level, no stake; at the first, the start pose. */
  place(room: number): void {
    super.place(room);
    const st = this.world.rooms[room] as Station, w = this.cam.pos[3];
    this.feet = st.feet;
    this.cam.pos[1] = st.feet + EYE;
    if (room === 0) this.cam.pitch = START.pitch;
    this.stake = null;
    this.pull = null;
    this.k = 0;
    this.wb = w;
    this.wl = w;
    this.trails = [new Trail(w), new Trail(w), new Trail(w), new Trail(this.k)];
    this.old = [w, w, this.k];
  }

  /** The slice now: the tent about the stake (exact at it), else the bowl about him (level at slope 0). */
  slice(wb = this.wb): Bent {
    const s = this.stake, p = this.cam.pos;
    return s ? tent(wb, s[0], s[2], s[3], R) : this.k ? bowl(p[0], p[2], p[3], this.k) : flat(p[3]);
  }

  protected land(q: V4): V4 { return this.ride && this.stake ? [q[0], q[1], q[2], this.slice()(q[0], q[2])] : q; }

  step(i: Intent, dt: number): void {
    const p = this.cam.pos;
    if (i.use && !this.held && !this.out) {
      if (!this.stake) { this.stake = [p[0], this.feet, p[2], p[3]]; this.wb = p[3]; } else this.pull ??= p[3];
    }
    this.held = !!i.use;
    let slide = i.slide, s = 1;
    const st = this.stake;
    // R held, no stake: Q or E tip the bowl about him instead of sliding; else it eases level
    if (i.turn && !st) { this.k = clamp(this.k + slide * TIP * dt, -BOWL_K, BOWL_K); slide = 0; }
    else this.k -= Math.sign(this.k) * Math.min(Math.abs(this.k), EASE * dt);
    if (st) {
      if (this.pull !== null) {
        // both ends ease to his w, then the stake is free: nothing jumps, and nothing eases into his body
        const to = this.pull, e = PULL * dt, sw = st[3] + clamp(to - st[3], -e, e), wb = this.wb + clamp(to - this.wb, -e, e);
        if (!this.ride || clear(this.air, tent(wb, st[0], st[2], sw, R), p[0], p[2], this.feet)) { st[3] = sw; this.wb = wb; }
        if (st[3] === to && this.wb === to) { this.stake = null; this.pull = null; p[3] = to; }
      } else if (slide) {
        // Q or E slide the rest of his reality, up to a bend of slope STAKE_K, as far as his body stays clear
        const dir = Math.sign(slide), lo = st[3] - R * STAKE_K, hi = st[3] + R * STAKE_K;
        for (let left = Math.abs(slide) * SLIDE * dt; left > 1e-9; left -= H) {
          const wb = clamp(this.wb + dir * Math.min(H, left), lo, hi);
          if (wb === this.wb || (this.ride && !clear(this.air, this.slice(wb), p[0], p[2], this.feet))) break;
          this.wb = wb;
        }
      }
      if (this.stake && this.ride) {
        p[3] = this.slice()(p[0], p[2]);
        s = 1 / Math.hypot(1, slope(this.slice(), p[0], p[2]));
      }
      slide = 0;
    }
    const feet = this.feet, eye = this.cam.pos[1];
    super.step({ ...i, turn: false, slide, fwd: i.fwd * s, strafe: i.strafe * s }, dt);
    // the last short step of a fall never sets his body into an edge he leans over: he stays above it until he is clear of it
    const q = this.cam.pos;
    if (this.feet < feet && !this.world.free(q[0], q[2], q[3], this.feet) && this.world.free(q[0], q[2], q[3], feet)) { this.feet = feet; q[1] = eye; }
    const here = this.world.rooms[this.room] as Station;
    if (this.feet < here.feet - DEEP) { this.fell++; this.events.push('fell'); this.place(this.room); }
    if (!this.out && this.goal?.(this.cam.pos, this.feet, !!this.stake || this.k !== 0)) { this.out = true; this.events.push('out'); }
    const w = this.cam.pos[3], sw = this.stake ? this.stake[3] : w, wb = this.stake ? this.wb : w;
    this.wl = this.trails[0].step(w, dt);
    this.old = [this.trails[1].step(sw, dt), this.trails[2].step(wb, dt), this.trails[3].step(this.k, dt)];
  }

  frame(): PaintFrame & { lag: number } {
    const fr = super.frame(), p = this.cam.pos, st = this.stake, here = this.world.rooms[this.room] as Station;
    const sw = st ? st[3] : p[3], wb = st ? this.wb : p[3];
    const light: V4 = st ? [st[0], st[1] + POST + 0.1, st[2], st[3]] : OFF;
    return {
      ...fr, lamps: [light, OFF, OFF, OFF], lampK: [st ? 0.5 : 0, 0, 0, 0],
      m: [...(st ?? [p[0], this.feet, p[2], p[3]]), wb, st ? 1 : 0, this.k, 0, ...this.old, this.wl, ...here.guide],
      wl: this.wl, mode: this.mode, lag: Math.max(Math.abs(sw - this.old[0]), Math.abs(wb - this.old[1]), Math.abs(p[3] - this.wl)),
    };
  }
}
