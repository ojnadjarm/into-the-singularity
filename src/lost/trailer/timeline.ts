/** The trailer's timeline (T2010): every frame a pure function of its time; no input, no clock, no state. */
import { type V4, sub, norm, rotatePlane, orthonormalize } from '../../math4.ts';
import { SETTLE } from '../paint.ts';
import { TWIST, OTHERWISE, whole, tread, type Steps } from './well.ts';

export const FPS = 30;
export const TITLE = 'The Well', TAGLINE = 'There is another way down.';
export const CREDITS = ['Directed by Oscar Nadjar', 'Made by Claude', 'Concept art: Google image model'];

type V3 = [number, number, number];
/** A camera: where it stands, what it looks at, the way up on the picture, its lens (1.3 the engine's). */
interface Cam { eye: V3; at: V3; up: V3; zoom: number }
/** A bearer of a lantern: feet, w, heading, how far he has walked (his gait). */
interface Fig { feet: V3; w: number; face: number; gait: number; up?: [number, number]; all?: boolean; k?: number }
/** A shot: its seconds, fades in and out, and at u seconds into it the camera, his w, the slice's turn of x into w, the bearers. */
export interface Shot {
  id: string; t0: number; t1: number; in: number; out: number;
  cam?: (u: number) => Cam;
  w?: (u: number) => number;
  turn?: (u: number) => number;
  /** The first is him, on the camera's w whatever it says. */
  figs?: (u: number) => Fig[];
  /** Words on black. */
  card?: string[];
}

const clamp = (x: number, a = 0, b = 1): number => Math.max(a, Math.min(b, x));
/** 0 before a, 1 after b, eased between. */
const ease = (a: number, b: number, x: number): number => { const k = clamp((x - a) / (b - a)); return k * k * k * (k * (6 * k - 15) + 10); };
const mix = (a: number, b: number, k: number): number => a + (b - a) * k;
const mix3 = (a: V3, b: V3, k: number): V3 => [mix(a[0], b[0], k), mix(a[1], b[1], k), mix(a[2], b[2], k)];

/** Where he stands k treads up the stair that grows (k may lie between two). */
const G = TWIST[0];
export const onStair = (k: number): V3 => [G.o[0] + G.run * (k + 0.5), G.o[1] + G.rise * (Math.round(k) + 1), G.o[2]];
/** Still on the middle landing. */
const still = (x: number, z: number, face: number): Fig => ({ feet: [x, 22, z], w: 0, face, gait: 0 });
/** The other one: on the north-east landing, on a w of his own. */
export const OTHER: Fig = { feet: [5.5, 16.5, 5.4], w: -3, face: -2.3, gait: 0 };

/** A bearer's own frame for an up (axis, sign): rows across, up, along. */
export const frameOf = ([a, s]: [number, number] = [1, 1]): V3[] => (a === 0 ? [[0, 1, 0], [s, 0, 0], [0, 0, 1]] : a === 2 ? [[1, 0, 0], [0, 0, s], [0, 1, 0]] : [[1, 0, 0], [0, s, 0], [0, 0, 1]]);
/** One who walks flight s by its own down, k treads along, on every w, his lantern lower. */
const walker = (s: Steps, k: number, dir: number): Fig => {
  const up: [number, number] = [s.up ?? 1, s.us ?? 1], m = frameOf(up), d = dir * s.sign;
  return { feet: tread(s, k), w: 0, face: Math.atan2(m[2][s.al] * d, m[0][s.al] * d), gait: k * 2, up, all: true, k: 0.6 };
};
/** The others, each upright to his own gravity. */
const others = (u: number): Fig[] => [walker(OTHERWISE[0], 3 + 0.5 * u, 1), walker(OTHERWISE[8], 10 - 0.45 * u, -1), walker(OTHERWISE[7], 3 + 0.4 * u, 1), walker(OTHERWISE[4], 9 - 0.4 * u, -1)];

export const SHOTS: Shot[] = [
  { id: 'vertigo', t0: 0, t1: 13, in: 3, out: 0.6,
    cam: (u) => ({ eye: [3.4, mix(43.5, 40.5, ease(0, 14, u)), 3.6], at: [-2.6, 18, -1.2], up: [Math.sin(0.5 - 0.25 * ease(0, 13, u)), 1, Math.cos(0.5 - 0.25 * ease(0, 13, u))], zoom: 1.15 }),
    figs: (u) => { const k = ease(1, 9, u); return [{ feet: [mix(-4.5, -3, k), 22, mix(-2.1, -1.1, k)], w: 0, face: 0.55, gait: 1.8 * k * 3 }, OTHER]; } },
  { id: 'grow', t0: 13, t1: 24, in: 0.6, out: 0.8,
    cam: (u) => ({ eye: mix3([4.6, 28.2, 5.2], [3.4, 27.2, 4.2], ease(0, 11, u)), at: [-0.6, 23.6, -1.1], up: [0, 1, 0], zoom: 1.45 }),
    w: (u) => 3.1 * ease(1.2, 8.6, u),
    figs: (u) => { const k = 4 * ease(7.4, 11.5, u) - 0.75; return [k < -0.7 ? still(-2.78, -1.1, 0) : { feet: onStair(k), w: 0, face: 0, gait: k * 2 }, OTHER]; } },
  { id: 'card1', t0: 24, t1: 27, in: 0.7, out: 0.7, card: ['Every stair is already there.'] },
  { id: 'shear', t0: 27, t1: 38, in: 0.6, out: 0.8,
    cam: (u) => ({ eye: [0.3, mix(42.5, 41, ease(0, 11, u)), 0.2], at: [0, 0, -0.3], up: [Math.sin(-0.9 + 0.3 * ease(0, 11, u)), 0, Math.cos(-0.9 + 0.3 * ease(0, 11, u))], zoom: 1.55 }),
    w: (u) => mix(3.1, -2.6, ease(1, 10, u)),
    figs: () => [still(-3.6, -1.1, 0.9), OTHER] },
  { id: 'end', t0: 38, t1: 48, in: 0.6, out: 1.2,
    cam: (u) => ({ eye: [mix(0.2, 1.4, ease(0, 10, u)), mix(25.2, 26.4, ease(0, 10, u)), -5.9], at: [mix(0.4, 1.6, ease(0, 10, u)), mix(25.3, 26.2, ease(0, 10, u)), -1.1], up: [0, 1, 0], zoom: 1.25 }),
    w: (u) => mix(3.1, 6.58, ease(0.8, 8.2, u)),
    figs: (u) => { const k = mix(4, 9, ease(0, 6.4, u)); return [{ feet: onStair(k), w: 0, face: 0, gait: k * 2 }, OTHER]; } },
  { id: 'card2', t0: 48, t1: 51, in: 0.7, out: 0.7, card: ['You are only ever in a slice of it.'] },
  { id: 'other', t0: 51, t1: 62, in: 0.8, out: 0.5,
    cam: (u) => ({ eye: mix3([0.6, 18.6, 1.2], [1.3, 18.3, 1.8], ease(0, 11, u)), at: [5.3, 17.5, 5.3], up: [0.42, 1, -0.1], zoom: 1.5 }),
    w: (u) => -3 * ease(1.2, 9, u),
    figs: () => [still(-3.6, -1.1, 0.9), OTHER] },
  { id: 'turn', t0: 62, t1: 73, in: 0.6, out: 0.08,
    cam: (u) => ({ eye: [0.8, mix(41.5, 40.5, ease(0, 11, u)), -0.6], at: [0.5, 0, -0.9], up: [Math.sin(0.25), 0, Math.cos(0.25)], zoom: 1.3 }),
    turn: (u) => 0.95 * ease(1.4, 10.6, u),
    figs: () => [still(-3, -1.1, 0.55), OTHER] },
  { id: 'title', t0: 73, t1: 79, in: 1.2, out: 1, card: [TITLE, TAGLINE] },
  { id: 'credits', t0: 79, t1: 86, in: 1, out: 1.4, card: CREDITS },
];
export const DURATION = SHOTS[SHOTS.length - 1].t1;
export const FRAMES = DURATION * FPS;

/** A frame of the trailer. */
export interface State {
  t: number;
  /** Its shot in SHOTS. */
  shot: number;
  /** The slice: its eye, its frame, the axis it cannot see; its lens. */
  pos: V4; r: V4; u: V4; f: V4; a: V4; zoom: number;
  /** The slice SETTLE ago (a point of it, its hidden axis), and how far it has moved since. */
  posL: V4; aL: V4; lag: number;
  turn: number;
  /** The bearers' feet, heading and gait, their own frames (rows, 9 numbers); their lanterns and how bright. */
  figs: V4[]; face: number[]; gait: number[]; fm: number[][];
  lamps: V4[]; lampK: number[];
  /** 1 black. */
  fade: number;
  card: string[];
}

const X: V4 = [1, 0, 0, 0], Y: V4 = [0, 1, 0, 0], W: V4 = [0, 0, 0, 1];
const cross = (a: V4, b: V4): V4 => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0], 0];

/** The slice of shot s at u: eye, frame, hidden axis. */
function slice(s: Shot, u: number): { pos: V4; r: V4; up: V4; f: V4; a: V4; zoom: number; turn: number } {
  const c = s.cam!(u), w = s.w?.(u) ?? 0, th = s.turn?.(u) ?? 0;
  const f = norm(sub([...c.at, 0], [...c.eye, 0])), [, up] = orthonormalize([f, [...c.up, 0]]), r = cross(up, f);
  const t = (v: V4): V4 => rotatePlane(v, X, W, th);
  return { pos: [...c.eye, w], r: t(r), up: t(up), f: t(f), a: t(W), zoom: c.zoom, turn: th };
}

/** A lantern's flame beside its bearer, and how bright it burns at t (a slow flutter). */
const lantern = (g: Fig, w: number): V4 => {
  const m = frameOf(g.up), l = [-0.3 * Math.sin(g.face) + 0.22 * Math.cos(g.face), 1.02, 0.3 * Math.cos(g.face) + 0.22 * Math.sin(g.face)];
  return [0, 1, 2].map((i) => g.feet[i] + m[0][i] * l[0] + m[1][i] * l[1] + m[2][i] * l[2]).concat(w) as V4;
};
const flutter = (t: number, k: number): number => 1 + 0.05 * Math.sin(t * 7.3 + k) + 0.04 * Math.sin(t * 12.7 + 2 * k) + 0.03 * Math.sin(t * 23.1 + 3 * k);

export const shotAt = (t: number): number => Math.max(0, SHOTS.findIndex((s) => t < s.t1));

/** The frame at t seconds. */
export function at(t: number): State {
  const i = shotAt(t), s = SHOTS[i], u = t - s.t0;
  const fade = 1 - Math.min(ease(0, s.in, u), 1 - ease(s.t1 - s.t0 - s.out, s.t1 - s.t0, u));
  if (!s.cam) {
    return { t, shot: i, pos: [0, 40, 0, 0], r: X, u: [0, 0, 1, 0], f: [0, -1, 0, 0], a: W, zoom: 1.3, posL: [0, 40, 0, 0], aL: W, lag: 0, turn: 0,
      figs: [], face: [], gait: [], fm: [], lamps: [], lampK: [], fade, card: s.card ?? [] };
  }
  const now = slice(s, u), was = slice(s, Math.max(u - SETTLE, 0)), fs = [...(s.figs?.(u) ?? []), ...others(u)];
  const ws = fs.map((g, k) => (k && !g.all ? g.w : now.pos[3]));
  return {
    t, shot: i, pos: now.pos, r: now.r, u: now.up, f: now.f, a: now.a, zoom: now.zoom, turn: now.turn,
    posL: was.pos, aL: was.a, lag: Math.abs(now.pos[3] - was.pos[3]) + 5 * Math.abs(now.turn - was.turn),
    figs: fs.map((g, k) => [...g.feet, ws[k]] as V4), face: fs.map((g) => g.face), gait: fs.map((g) => g.gait),
    fm: fs.map((g) => frameOf(g.up).flat()),
    lamps: fs.map((g, k) => lantern(g, ws[k])), lampK: fs.map((g, k) => (g.k ?? 1) * flutter(t, k * 1.7)),
    fade, card: [],
  };
}
export const frame = (n: number): State => at(n / FPS);

/** What the sound is told of: a tread of the growing stair comes (`knock`) or goes (`drop`), by its place left to right; a shot cuts in. */
export interface Cue { t: number; name: string; pan: number; gain: number }
export const CUES: Cue[] = (() => {
  const out: Cue[] = [], dt = 1 / 240;
  for (const s of SHOTS) {
    out.push({ t: s.t0, name: s.card ? (s.id === 'title' ? 'title' : 'card') : 'cut', pan: 0, gain: 1 });
    if (!s.w || !s.cam) continue;
    for (let u = dt; u < s.t1 - s.t0; u += dt) {
      const w0 = s.w(u - dt), w1 = s.w(u);
      TWIST.slice(0, 2).forEach((st, h) => { for (let i = 0; i < st.n; i++) {
        const a = whole(st, i, w0) > 0.5, b = whole(st, i, w1) > 0.5;
        if (a !== b) out.push({ t: s.t0 + u, name: b ? 'knock' : 'drop', pan: ((h * 8 + i) / 15 - 0.5) * 1.2, gain: 1 });
      } });
    }
  }
  return out.sort((a, b) => a.t - b.t);
})();
