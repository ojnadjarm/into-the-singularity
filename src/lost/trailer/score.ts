/** The trailer's sound (T2010): low, slow, no tune. A time in, the synth's targets and one-shots out; pure. */
import { sub, len } from '../../math4.ts';
import { P, NP, BODY, type Ping } from '../../synth.ts';
import type { Msg } from '../../score.ts';
import { at, CUES, SHOTS, DURATION, type State } from './timeline.ts';

/** The held chord: every tone under 200 Hz. */
export const ROOT = 41.2, CHORD = [1, 1.5, 2, 3, 4, 4.5];

/** One-shots; a tone's f is a multiple of the root, noise f is Hz. No pitch slides on a tone. */
export const EVENTS: Record<string, Ping[]> = {
  // a tread of stone comes to rest; one goes
  knock: [{ n: 1, f: 150, f2: 70, a: 0.003, t: 0.11, g: 0.5 }, { f: 2, a: 0.004, t: 0.3, g: 0.2, r: 0.5, i: 0.8 }],
  drop: [{ n: 1, f: 95, f2: 45, a: 0.02, t: 0.22, g: 0.36 }, { f: 1.5, a: 0.03, t: 0.4, g: 0.13 }],
  step: [{ n: 1, f: 170, f2: 90, a: 0.004, t: 0.06, g: 0.2 }],
  cut: [{ n: 1, f: 70, f2: 40, a: 0.01, t: 0.5, g: 0.16 }],
  card: [{ f: 1, a: 0.5, t: 1.6, g: 0.1 }],
  whole: [{ n: 1, f: 120, f2: 50, a: 0.004, t: 0.5, g: 0.5 }, { f: 1, a: 0.01, t: 1.8, g: 0.3, r: 0.5, i: 1 }],
  title: [{ f: 1, a: 0.01, t: 3.2, g: 0.6, r: 0.5, i: 1.3 }, { n: 1, f: 130, f2: 40, a: 0.006, t: 1.3, g: 0.6 }, { d: 0.02, f: 0.5, a: 0.02, t: 3.5, g: 0.4 }],
};

const clamp = (x: number, a = 0, b = 1): number => Math.max(a, Math.min(b, x));
const pings = (name: string, pan: number, gain: number): Ping[] => EVENTS[name].map((e) => ({ ...e, f: e.f * (e.n ? 1 : ROOT), f2: (e.f2 ?? e.f) * (e.n ? 1 : ROOT), g: e.g * gain, pan }));

/** How near the other one's w lies to the slice: 0 far, 1 on it. */
export const nearOther = (st: State): number => (st.figs.length > 1 ? clamp(1 - Math.abs(st.figs[1][3] - st.pos[3]) / 3) : 0);

/** The sound of the dt seconds that end at t. */
export function score(t: number, dt: number): Msg {
  const st = at(Math.min(t, DURATION - 1e-6)), was = at(Math.max(t - Math.max(dt, 1 / 60), 0)), p = new Array<number>(NP).fill(0);
  const same = st.shot === was.shot && st.figs.length > 0, h = Math.max(dt, 1 / 60);
  const picture = st.figs.length ? 1 - st.fade : 0, id = SHOTS[st.shot].id;
  // how fast the slice slides and turns
  const slide = same ? Math.abs(st.pos[3] - was.pos[3]) / h : 0, turn = same ? Math.abs(st.turn - was.turn) / h : 0;
  const end = clamp((DURATION - t) / 2.5);

  // the bed: one held chord, darker on the cards
  p[P.root] = ROOT;
  CHORD.forEach((c, j) => { p[P.chord + j] = c; });
  p[P.bed] = (0.05 + 0.05 * picture + 0.12 * clamp(turn / 0.2)) * end;
  p[P.bright] = 0.1 + 0.25 * clamp(turn / 0.2);
  p[P.cut] = 150 + 110 * picture + 260 * clamp(turn / 0.2);
  p[P.width] = 0.7;
  p[P.space] = 0.93;
  p[P.wFreq] = 3 * ROOT;
  // the air of the shaft, and the slide's breath over it
  p[P.air] = (0.05 + 0.03 * picture + 0.3 * clamp(slide / 0.7)) * end;
  p[P.airCut] = 210 + 160 * clamp(slide / 0.7);
  // stone on stone: the arcades running along their walls, the whole place turning
  p[P.wall] = (id === 'shear' ? 1.3 * clamp(slide / 0.7) : 0) + 1.6 * clamp(turn / 0.2);
  p[P.wallCut] = 62 + 30 * clamp(turn / 0.2);
  p[P.levN] = 2;
  p[P.bow] = 0.09 * clamp(turn / 0.2);
  // his lantern: a low hum, louder the nearer the eye is to it
  const q = P.body, near = st.lamps.length ? 1 / (1 + (len(sub(st.lamps[0], st.pos)) / 9) ** 2) : 0;
  p[q] = 3 * ROOT; p[q + 1] = 0.035 * near * picture; p[q + 3] = 0.3; p[q + 4] = 0.5; p[q + 6] = 0.9;
  // the other one: a second tone under it, by how near his w lies
  const o = nearOther(st) * (id === 'other' ? 1 : 0.25) * picture;
  p[q + BODY] = 1.25 * ROOT; p[q + BODY + 1] = 0.3 * o * o; p[q + BODY + 2] = 0.3; p[q + BODY + 3] = 0.5 + 0.5 * o; p[q + BODY + 4] = 0.5; p[q + BODY + 5] = 0.4; p[q + BODY + 6] = 0.31;

  const out: Ping[] = [];
  for (const c of CUES) if (c.t > t - dt && c.t <= t) out.push(...pings(c.name, c.pan, c.gain));
  // his steps, by his gait; the other one made whole
  if (same && Math.floor(st.gait[0]) !== Math.floor(was.gait[0])) out.push(...pings('step', 0, 0.4 + 0.6 * near));
  if (same && st.figs.length > 1 && id === 'other' && nearOther(st) > 0.97 && nearOther(was) <= 0.97) out.push(...pings('whole', 0.3, 1));
  return { p, pings: out, cues: [] };
}

/** The same for the page: frames in, in order. */
export class TrailerScore {
  step(st: State, _done: boolean, dt: number): Msg { return score(st.t, dt); }
  cue(): void { /* no interface sounds */ }
}
