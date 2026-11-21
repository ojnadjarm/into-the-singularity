/** The pilot's sound: low, warm, slow. A frame in, the synth's targets and one-shots out. */
import { dot, sub, scale, len } from '../math4.ts';
import { P, NP, BODY, type Ping } from '../synth.ts';
import type { Msg } from '../score.ts';
import type { Frame } from './game.ts';
import { HALL, EXIT_Z } from './level.ts';
import { presGain } from './creature.ts';

/** Per room: bed root (Hz), chord (ratios of it), bed level, reverb. Every tone stays under 400 Hz. */
export const TONE: { root: number; chord: number[]; bed: number; space: number }[] = [
  { root: 55, chord: [1, 1.5, 2, 3, 4, 5], bed: 0.08, space: 0.5 },
  { root: 49, chord: [1, 1.5, 2, 3, 4, 6], bed: 0.07, space: 0.7 },
  { root: 46.25, chord: [1, 2, 3, 4, 4.5, 6], bed: 0.02, space: 0.8 },
  { root: 41.2, chord: [1, 1.5, 2, 3, 4, 4.8], bed: 0.06, space: 0.92 },
  { root: 55, chord: [1, 1.5, 2, 2.5, 3, 4], bed: 0.08, space: 0.75 },
];

/** One-shots; tonal f is a multiple of the room's root, noise f is Hz. */
export const EVENTS: Record<string, Ping[]> = {
  tick: [{ f: 4, a: 0.006, t: 0.05, g: 0.06, i: 0.2 }],
  step: [{ n: 1, f: 150, f2: 80, a: 0.006, t: 0.05, g: 0.13 }],
  blocked: [{ f: 1, a: 0.01, t: 0.18, g: 0.2 }, { n: 1, f: 110, f2: 60, a: 0.01, t: 0.09, g: 0.12 }],
  room: [{ f: 2, a: 0.4, t: 1.6, g: 0.1, i: 0.3, pan: -0.3 }, { d: 0.5, f: 3, a: 0.4, t: 1.8, g: 0.08, i: 0.3, pan: 0.3 }],
  enter: [{ f: 1, a: 0.25, t: 1.4, g: 0.2, r: 0.5, i: 0.8 }, { n: 1, f: 90, f2: 50, a: 0.3, t: 0.8, g: 0.14 }],
  leave: [{ f: 2, a: 0.3, t: 1.2, g: 0.08, i: 0.3 }, { n: 1, f: 200, f2: 90, a: 0.2, t: 0.5, g: 0.05 }],
  // the creature: a two-note call and the taps of its feet, both by how near it is along w; no pitch slides
  voice: [{ f: 3, a: 0.12, t: 0.7, g: 0.2, r: 0.5, i: 1.2 }, { d: 0.55, f: 2, a: 0.15, t: 1.5, g: 0.26, r: 0.5, i: 1.4 },
    { d: 0.5, n: 1, f: 170, f2: 170, a: 0.25, t: 1.1, g: 0.05 }],
  foot: [{ n: 1, f: 75, f2: 75, a: 0.004, t: 0.08, g: 0.14 }, { f: 1, a: 0.004, t: 0.1, g: 0.08 }],
  // short and dry, fixed bands: it listens, a joint cracks, the mandibles part
  breath: [{ n: 1, f: 190, f2: 190, a: 0.5, t: 1.3, g: 0.07 }],
  click: [{ n: 1, f: 330, f2: 330, a: 0.002, t: 0.03, g: 0.12 }, { d: 0.09, n: 1, f: 330, f2: 330, a: 0.002, t: 0.03, g: 0.09 },
    { d: 0.21, n: 1, f: 290, f2: 290, a: 0.002, t: 0.04, g: 0.11 }],
  wet: [{ n: 1, f: 120, f2: 120, a: 0.03, t: 0.16, g: 0.12 }, { d: 0.13, n: 1, f: 150, f2: 150, a: 0.02, t: 0.22, g: 0.1 }],
  caught: [{ f: 1, a: 0.03, t: 2.2, g: 0.4, r: 0.5, i: 1.2 }, { n: 1, f: 140, f2: 45, a: 0.02, t: 1.2, g: 0.3 }],
  out: [
    { f: 2, a: 0.6, t: 3.5, g: 0.14, i: 0.3 }, { d: 0.4, f: 3, a: 0.6, t: 3.5, g: 0.12, i: 0.3, pan: -0.4 },
    { d: 0.8, f: 4, a: 0.6, t: 3.5, g: 0.1, i: 0.3, pan: 0.4 }, { d: 1.2, f: 5, a: 0.6, t: 4, g: 0.08, i: 0.3 },
  ],
};

/** Its own sounds: scaled by how near it is along w. */
const ITS = ['voice', 'foot', 'breath', 'click', 'wet'];

const clamp = (x: number, a = 0, b = 1): number => Math.max(a, Math.min(b, x));

export class Score {
  private room = 0;
  private lift = 0;
  private liftSpeed = 0;
  private walked = 0;
  private foot = 1;
  private pings: Ping[] = [];
  private cues: string[] = [];

  /** Queue a one-shot by name, tuned to the room. */
  cue(name: string, pan = 0, gain = 1): void {
    const root = TONE[this.room].root;
    this.cues.push(name);
    for (const e of EVENTS[name]) {
      const k = e.n ? 1 : root;
      this.pings.push({ ...e, f: e.f * k, f2: (e.f2 ?? e.f) * k, g: e.g * gain, pan: e.pan ?? pan });
    }
  }

  step(fr: Frame, _done: boolean, dt: number): Msg {
    this.room = fr.room;
    const T = TONE[fr.room], p = new Array<number>(NP).fill(0);
    const w = fr.pos[3], hall = fr.room === HALL;
    const side = sub(sub(fr.pres, fr.pos), scale(fr.a, fr.dw));
    const pan = clamp(dot(side, fr.r) / Math.max(len(side), 0.5), -1, 1) * 0.7;
    // how present it is: by the hidden axis first, then by distance in the slice
    const it = hall ? presGain(fr.dw) / (1 + (fr.ds / 9) ** 2) : 0;
    const hush = fr.out > 0 ? clamp(1 - fr.out / 3) : 1;

    // bed: fixed chord per room; it thins to near silence as the creature closes in
    p[P.root] = T.root;
    T.chord.forEach((c, j) => { p[P.chord + j] = c; });
    p[P.bed] = T.bed * (1 - 0.85 * it) * hush;
    p[P.bright] = 0.12 + 0.2 * fr.lift;
    p[P.cut] = 260 + 60 * clamp(w / 6) + 120 * fr.lift;
    p[P.width] = 0.5 + 0.5 * fr.lift;
    p[P.wFreq] = 3 * T.root;
    p[P.wGain] = 0.008 * hush;
    p[P.wPan] = 0.7 * (clamp(w / 6) * 2 - 1);
    p[P.space] = T.space;

    // the slice turning: a low breath, no tone
    if (dt > 0) this.liftSpeed += (Math.abs(fr.lift - this.lift) / dt - this.liftSpeed) * clamp(dt / 0.12);
    this.lift = fr.lift;
    p[P.levN] = 2;
    p[P.bow] = 0.012 * clamp(this.liftSpeed * 2.5);

    // the creature: two fixed low tones and a sub rumble, by how near it is
    const q = P.body;
    p[q] = T.root; p[q + 1] = 0.3 * it; p[q + 2] = pan; p[q + 3] = 0.15 + 0.5 * it; p[q + 4] = 0.5; p[q + 6] = 0.6;
    p[q + BODY] = 1.5 * T.root; p[q + BODY + 1] = 0.12 * it * it; p[q + BODY + 2] = -pan; p[q + BODY + 3] = 0.2;
    p[q + BODY + 4] = 1; p[q + BODY + 6] = 0.37;
    p[P.wall] = 0.35 * it * it;
    p[P.wallCut] = 70;

    // the way out: one warm tone that grows toward the door
    p[q + 2 * BODY] = 3 * T.root;
    p[q + 2 * BODY + 1] = fr.room === 4 ? 0.05 * clamp((fr.pos[2] - 30) / (EXIT_Z - 30)) : 0;
    p[q + 2 * BODY + 3] = 0.15;
    p[q + 2 * BODY + 4] = 1;

    // his own movement
    p[P.air] = 0.07 * clamp(fr.speed / 2.4);
    p[P.airCut] = 300;
    this.walked += fr.speed * dt;
    if (this.walked > 1.6) {
      this.walked = 0;
      this.foot = -this.foot;
      this.cue('step', 0.25 * this.foot);
    }
    for (const e of fr.events) {
      // its voice and feet come through w: heard while his slice is still empty
      if (ITS.includes(e)) { if (it > 0.02) this.cue(e, pan, it); } else if (EVENTS[e]) this.cue(e, e === 'enter' || e === 'leave' ? pan : 0);
    }

    const pings = this.pings, cues = this.cues;
    this.pings = [];
    this.cues = [];
    return { p, pings, cues };
  }
}
