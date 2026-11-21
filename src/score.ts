/** The score: the frame the renderer draws, turned into synth parameters and one-shots. */
import { type V4, v4, sub, scale, dot, len, sliceRadius } from './math4.ts';
import type { Frame } from './render.ts';
import { VAULT_Z, GARDEN_VAULT_Z, insideVault } from './world.ts';
import { P, NP, BODY, type Ping } from './synth.ts';

export interface Msg { p: number[]; pings: Ping[]; cues: string[] }

/** Pitch of the w voice: a major third per unit of w, in tune with the bed at w = 0. */
export const wPitch = (root: number, w: number): number => 4 * root * 2 ** (w / 3);
/** Bed low-pass: dark kata, bright ana. */
export const wCutoff = (w: number): number => 800 * 2 ** (3.5 * Math.tanh(w / 3));
/** Overtone of the root the lever sings, by lift 0..1. */
export const leverPartial = (lift: number): number => 2 + 10 * lift;
/** Loudness of a body of radius r whose centre is dw out of the slice: heard before it crosses, 1 at the centre. */
export const bodyGain = (r: number, dw: number): number =>
  Math.abs(dw) < r ? 0.45 + 0.55 * sliceRadius(r, dw) / r : 0.45 * Math.exp(-(Math.abs(dw) - r) / 0.8);
/** A body ana of the slice sounds sharp, kata flat, in tune as it crosses. */
export const bodyPitch = (f: number, dw: number): number => f * 2 ** (dw / 6);

interface Body { c?: V4; r: number; f: number; fm: number; trem: number; gem?: boolean }
const VISITOR = (r: number): Body => ({ r, f: 4, fm: 1, trem: 0 });
const GEM = (z: number): Body => ({ c: v4(0, 1.15, z, 0), r: 0.42, f: 12, fm: 2.01, trem: 0.48, gem: true });

/** Per act: bed root (Hz), chord (ratios), level trim, reverb, bodies (mirrors `map` in the shader). */
const ACT: { root: number; chord: number[]; trim: number; space: number; bodies: Body[] }[] = [
  { root: 73.42, chord: [1, 1.5, 2, 3, 4, 6], trim: 1, space: 0.2, bodies: [VISITOR(1.6)] },
  { root: 73.42, chord: [1, 1.5, 2, 2.5, 3, 4.5], trim: 1, space: 0.5, bodies: [VISITOR(1.3)] },
  { root: 61.74, chord: [1, 1.5, 2, 2.4, 3, 3.6], trim: 1, space: 0.6, bodies: [GEM(VAULT_Z)] },
  { root: 82.41, chord: [1, 2, 3, 4, 6, 8], trim: 1, space: 0.5, bodies: [] },
  {
    root: 98, chord: [1, 1.5, 2, 2.5, 2.8125, 3.75], trim: 1, space: 0.7, bodies: [
      VISITOR(1.3),
      { c: v4(-4.5, 1.7, 6, 0), r: 1.2, f: 3, fm: 2, trem: 0.25 },
      { c: v4(4.5, 1.7, 6, 0), r: 1.23, f: 5, fm: 1.5, trem: 0.2 },
      { c: v4(0, 1.9, 11, 0), r: 1.7, f: 2, fm: 3.5, trem: 0.45 },
      GEM(GARDEN_VAULT_Z),
    ],
  },
];

/** One-shots; tonal f is a multiple of the act's root, noise f is Hz. */
export const EVENTS: Record<string, Ping[]> = {
  tick: [{ f: 16, t: 0.03, g: 0.09 }, { n: 1, f: 3200, t: 0.012, g: 0.07 }],
  step: [{ n: 1, f: 170, f2: 90, t: 0.05, g: 0.16 }],
  slide: [{ n: 1, f: 1400, t: 0.04, g: 0.05 }],
  act: [
    { n: 1, f: 300, f2: 2600, a: 0.5, t: 0.25, g: 0.1 },
    { f: 4, a: 0.3, t: 0.9, g: 0.1, pan: -0.4 }, { d: 0.12, f: 6, a: 0.3, t: 1.1, g: 0.08, pan: 0.4 },
  ],
  enter: [{ f: 8, a: 0.004, t: 0.8, g: 0.2, r: 2, i: 1.2 }, { f: 4, f2: 8, a: 0.02, t: 0.35, g: 0.1 }],
  leave: [{ f: 8, f2: 4, a: 0.01, t: 0.6, g: 0.14, r: 2, i: 0.6 }, { n: 1, f: 1800, f2: 500, a: 0.05, t: 0.3, g: 0.05 }],
  open: [
    { n: 1, f: 2800, f2: 350, a: 0.03, t: 0.5, g: 0.14 },
    { f: 12, t: 0.5, g: 0.09, r: 3.01, i: 1, pan: -0.5 }, { d: 0.09, f: 10, t: 0.5, g: 0.09, r: 3.01, i: 1, pan: 0.5 },
    { d: 0.18, f: 8, t: 0.8, g: 0.09, r: 3.01, i: 1 },
  ],
  inside: [
    { f: 4, a: 0.02, t: 1.6, g: 0.14, i: 0.5 }, { d: 0.12, f: 6, a: 0.02, t: 1.6, g: 0.12, i: 0.5, pan: -0.4 },
    { d: 0.24, f: 8, a: 0.02, t: 1.6, g: 0.12, i: 0.5, pan: 0.4 }, { d: 0.36, f: 9.6, a: 0.02, t: 1.8, g: 0.1, i: 0.5, pan: -0.2 },
    { d: 0.5, f: 12, a: 0.02, t: 2.2, g: 0.1, i: 0.5, pan: 0.2 },
  ],
  meet: [
    { f: 3, f2: 4, a: 0.05, t: 0.9, g: 0.14, pan: -0.7 }, { f: 5, f2: 4, a: 0.05, t: 0.9, g: 0.14, pan: 0.7 },
    { d: 0.6, f: 8, a: 0.002, t: 2.4, g: 0.2, r: 3.5, i: 1.4 }, { d: 0.6, f: 4, t: 2.8, g: 0.14 },
  ],
  done: [{ f: 6, a: 0.01, t: 1.1, g: 0.13, i: 0.4, pan: -0.3 }, { d: 0.2, f: 8, a: 0.01, t: 1.5, g: 0.13, i: 0.4, pan: 0.3 }],
};

const clamp = (x: number, a = 0, b = 1): number => Math.max(a, Math.min(b, x));
const Y: V4 = [0, 1, 0, 0];

export class Score {
  private act = -1;
  private pos: V4 = v4();
  private lift = 0;
  private liftSpeed = 0;
  private walked = 0;
  private foot = 1;
  private done = false;
  private inside = false;
  private sealed = true;
  private out: boolean[] = [];
  private pings: Ping[] = [];
  private cues: string[] = [];

  /** Queue a one-shot by name, tuned to the current act. */
  cue(name: string, pan = 0): void {
    const root = ACT[Math.max(0, this.act)].root;
    this.cues.push(name);
    for (const e of EVENTS[name])
      this.pings.push(e.n ? { ...e, pan: e.pan ?? pan } : { ...e, f: e.f * root, f2: (e.f2 ?? e.f) * root, pan: e.pan ?? pan });
  }

  /** One frame in, the synth's targets and the one-shots it set off out. */
  step(fr: Frame, done: boolean, dt: number): Msg {
    const A = ACT[fr.act], p = new Array<number>(NP).fill(0);
    const fresh = fr.act !== this.act;
    if (fresh) {
      this.act = fr.act;
      this.pos = fr.pos;
      this.lift = fr.lift;
      this.done = done;
      this.inside = false;
      this.sealed = true;
      this.out = [];
      this.cue('act');
    }
    const w = fr.pos[3], flat = fr.act === 0;

    // bed and the w voice
    p[P.root] = A.root;
    A.chord.forEach((c, j) => { p[P.chord + j] = c; });
    p[P.bed] = 0.1 * A.trim;
    p[P.bright] = 0.25 + 0.5 * fr.lift + 0.12 * Math.abs(w);
    p[P.cut] = wCutoff(w);
    p[P.width] = flat ? 0.7 * fr.lift : 0.5 + 0.5 * fr.lift;
    p[P.wFreq] = wPitch(A.root, w);
    p[P.wGain] = flat ? 0 : 0.025 + 0.055 * clamp(Math.abs(w) / 2);
    p[P.wBeat] = 0.4 + 1.5 * Math.abs(w);
    p[P.space] = A.space;

    // lever: the tone holds while tilted, the bow sounds while it moves
    if (dt > 0) this.liftSpeed += (Math.abs(fr.lift - this.lift) / dt - this.liftSpeed) * clamp(dt / 0.12);
    this.lift = fr.lift;
    const moving = clamp(this.liftSpeed * 2.5);
    p[P.levN] = leverPartial(fr.lift);
    p[P.lev] = 0.03 * Math.sqrt(fr.lift) + 0.035 * moving;
    p[P.bow] = 0.03 * moving;

    // bodies: how far out of his slice, and where in it
    const hidden = flat ? Y : fr.a;
    A.bodies.forEach((b, k) => {
      const d = sub(b.c ?? fr.vis, fr.pos), dw = dot(d, hidden);
      const s = sub(d, scale(hidden, dw)), ds = len(s), q = P.body + k * BODY;
      const g = bodyGain(b.r, dw) / (1 + (ds / 7) ** 2);
      p[q] = bodyPitch(b.f * A.root, dw);
      p[q + 1] = 0.24 * g * (b.gem ? 0.4 : b.c ? 0.6 : 1);
      p[q + 2] = clamp(dot(s, fr.r) / Math.max(ds, 0.5), -1, 1) * 0.8;
      p[q + 3] = 0.2 + 1.6 * sliceRadius(b.r, dw) / b.r;
      p[q + 4] = b.fm;
      p[q + 6] = b.trem;
      if (!b.c) {
        const out = Math.abs(dw) >= b.r;
        if (!fresh && out !== this.out[k]) this.cue(out ? 'leave' : 'enter', p[q + 2]);
        this.out[k] = out;
      }
    });

    // vault: the wall is only there near w = 0
    const vz = fr.act === 2 ? VAULT_Z : fr.act === 4 ? GARDEN_VAULT_Z : null;
    if (vz !== null) {
      const near = 1 / (1 + (Math.max(0, Math.hypot(fr.pos[0], fr.pos[2] - vz) - 2) / 4) ** 2);
      const wall = clamp((1.3 - Math.abs(w)) / 0.6), inside = insideVault(fr.pos, vz);
      p[P.wall] = 0.5 * near * wall ** 0.7 * (inside ? 0.3 : 1);
      p[P.wallCut] = 220 * 2 ** (3 * (1 - wall));
      const gem = P.body + (A.bodies.length - 1) * BODY;
      if (!inside) { p[gem + 1] *= 1 - 0.85 * wall; p[gem + 3] *= 1 - wall; }
      if (inside) p[P.space] = 0.95;
      if (wall === 0 && this.sealed && near > 0.3) this.cue('open');
      this.sealed = wall === 0 ? false : wall > 0.5 ? true : this.sealed;
      if (inside && !this.inside) this.cue('inside');
      this.inside = inside;
    }

    // two sheets: the one he sees as a wall is wide, the one he sees as a rod is thin
    if (fr.act === 3) {
      const th = fr.lift * Math.PI / 2;
      [[3, Math.cos(th), -0.5], [5, Math.sin(th), 0.5], [8, 0, 0]].forEach(([f, wide, pan], k) => {
        const q = P.body + k * BODY;
        p[q] = f * A.root;
        p[q + 1] = k === 2 ? 0.02 : 0.05;
        p[q + 2] = pan;
        p[q + 3] = 0.2 + wide;
        p[q + 4] = k === 2 ? 2.01 : 1;
        p[q + 5] = wide;
        p[q + 6] = k === 2 ? 0.48 : 0;
      });
    }

    // goals
    if (done && !this.done && fr.act !== 2) this.cue(fr.act === 3 ? 'meet' : 'done');
    this.done = done;

    // his own movement
    const moved = len(sub(fr.pos, this.pos));
    this.pos = fr.pos;
    p[P.air] = dt > 0 ? 0.17 * clamp(moved / dt / 2.4) : 0;
    p[P.airCut] = flat ? 1800 : 500;
    this.walked += moved;
    if (this.walked > 1.5) {
      this.walked = 0;
      this.foot = -this.foot;
      this.cue(flat ? 'slide' : 'step', 0.25 * this.foot);
    }

    const pings = this.pings, cues = this.cues;
    this.pings = [];
    this.cues = [];
    return { p, pings, cues };
  }
}
