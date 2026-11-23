/** The shard (T1833): he holds a 4D thing, pushes it through his slice and turns it through w; each gate wants one of its cuts. */
import type { V4 } from '../../math4.ts';
import { type Box, type Room, BODY, box, free } from '../level.ts';
import { Game, type Frame, type Intent } from '../game.ts';
import type { Place } from '../shader.ts';
import type { Move } from '../bot.ts';
import type { Demo } from '../demos.ts';

/** The sketch's comb (x across, w the hidden way): three teeth of three lengths on a base. */
export const COMB: [number, number][] = [[-1.6, -1.2], [1.6, -1.2], [1.6, 0.1], [1, 0.1], [1, -0.4], [0.3, -0.4], [0.3, 0.6], [-0.3, 0.6],
  [-0.3, -0.4], [-1, -0.4], [-1, 1.2], [-1.6, 1.2]];
/** The same comb as four boxes (centre x w, half x w): the base and the three teeth. */
export const COMB_BOXES: [number, number, number, number][] = [[0, -0.8, 1.6, 0.4], [-1.3, 0.4, 0.3, 0.8], [0, 0.1, 0.3, 0.5], [1.3, -0.15, 0.3, 0.25]];
/** The three cuts the gates want, in the sketch's order: push only, turned on its side, turned a little. */
export const LOCKS = [{ ang: 0, push: -0.35 }, { ang: -Math.PI / 2, push: -1.3 }, { ang: Math.PI / 6, push: 0 }];

/** Where his slice (w = 0) cuts the comb turned by ang and pushed along w: the bars [from, to], left to right. */
export function cutPoly(poly: [number, number][], ang: number, push: number): [number, number][] {
  const c = Math.cos(ang), s = Math.sin(ang);
  const q = poly.map(([x, w]) => [x * c - w * s, x * s + w * c + push]);
  const xs: number[] = [];
  q.forEach((a, i) => {
    const b = q[(i + 1) % q.length];
    if ((a[1] > 0) !== (b[1] > 0)) xs.push(a[0] - a[1] * (b[0] - a[0]) / (b[1] - a[1]));
  });
  xs.sort((a, b) => a - b);
  const bars: [number, number][] = [];
  for (let i = 0; i + 1 < xs.length; i += 2) bars.push([xs[i], xs[i + 1]]);
  return bars;
}
/** Two cuts are the same key if they have the same bars within tol. */
export const sameCut = (a: [number, number][], b: [number, number][], tol = 0.12): boolean => a.length === b.length
  && a.every((bar, i) => Math.abs(bar[0] - b[i][0]) <= tol && Math.abs(bar[1] - b[i][1]) <= tol);
export const WANT = LOCKS.map((l) => cutPoly(COMB, l.ang, l.push));

/** The room's middle in x, the corridor's half-width, his w. */
export const XC = 12, HX = 1.3, W0 = 1;
/** World units a sketch unit; the slab's half-height and half-depth; where he holds it: below his eye, ahead. */
export const SC = 0.3, HY = 0.1, HZ = 0.04, HAND_Y = -0.15, HAND_Z = 0.8;
/** The gates across the corridor: z GATES[k] +- GT, GH high; the slots in each face sunk DEPTH, wider than a bar by SLACK. */
export const GATES = [4.5, 8.5, 12.5], GT = 0.2, GH = 3.9, DEPTH = 0.08, SLACK = 0.03;
/** Where a shut gate stops him: the thing he holds touches its face. */
export const stopZ = (k: number): number => GATES[k] - GT - HAND_Z - HZ - 0.02;
/** Sketch units a second pushed, radians a second turned; a held cut opens a gate within NEAR of its stop after HOLD s; it sinks over SINK s. */
export const PUSH = 0.8, SPIN = 0.9, NEAR = 1, HOLD = 0.4, SINK = 0.6;
export const START_PUSH = 0.8;
export const EXIT_Z = 15.5;
export const GOLD: V4 = [XC, 2.4, 16.4, W0];
export const BOXES: Box[] = [box(0, XC - HX, XC + HX, 2.6, 0, 17.5, W0 - 1.2, W0 + 1.2, 1.2, 'x')];

export const ROOMS: Room[] = [
  { name: 'One shard', line: 'Push it through your slice until its cut fills the bars in the gate.', start: [XC, 1.2, W0] },
  { name: 'Its side', line: 'Hold R and turn it through w, then push it until its cut fills the bar.', start: [XC, GATES[0] + 0.6, W0] },
  { name: 'Every key', line: 'Turn it back a little and push: one shard, every key.', start: [XC, GATES[1] + 0.6, W0] },
];
const roomAt = (p: V4): number => (p[2] < GATES[0] ? 0 : p[2] < GATES[1] ? 1 : 2);

/** The thing as he holds it: its middle, his right (x z), its turn and push. */
export interface Held { c: V4; r: [number, number]; ang: number; push: number }

const box2 = (x: number, w: number, [cx, cw, hx, hw]: number[]): number => {
  const qx = Math.abs(x - cx) - hx, qw = Math.abs(w - cw) - hw;
  return Math.hypot(Math.max(qx, 0), Math.max(qw, 0)) + Math.min(Math.max(qx, qw), 0);
};
/** Distance out of the thing: the comb in his right and w (turned, pushed), a slab in y and ahead; a 4D distance bound. */
export function field(p: V4, h: Held): number {
  const d = p.map((v, i) => v - h.c[i]), [rx, rz] = h.r, u = d[0] * rx + d[2] * rz, v = d[2] * rx - d[0] * rz;
  const c = Math.cos(h.ang), s = Math.sin(h.ang), X = u / SC, W = d[3] / SC - h.push;
  const lx = X * c + W * s, lw = -X * s + W * c;
  return Math.max(Math.min(...COMB_BOXES.map((b) => box2(lx, lw, b))) * SC, Math.abs(d[1]) - HY, Math.abs(v) - HZ);
}

const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(+x.toFixed(5)));
/** The slots in gate k's face: one box per bar of its cut, at the height he holds the thing. */
const slots = (k: number): string => WANT[k].map(([a, b]) => `max(max(abs(q.x - ${g(XC + SC * (a + b) / 2)}) - ${g(SC * (b - a) / 2 + SLACK)}, abs(q.y - ${g(1.6 + HAND_Y)}) - ${g(HY + SLACK)}), abs(q.z - ${g(GATES[k] - GT)}) - ${g(DEPTH)})`)
  .reduce((m, s) => `min(${m}, ${s})`);
/** The thing and the gates in GLSL; uM[0] its middle, uM[1] cos sin push fit, uM[2] the gates' sink, uM[3] his right. */
const SOLID = `// the shard: a comb in his right and w, a slab in y and ahead, turned and pushed through his slice; three gates with its cuts as slots
float box2(vec2 p, vec2 c, vec2 h){ vec2 q = abs(p - c) - h; return length(max(q, 0.)) + min(max(q.x, q.y), 0.); }
float shard(vec4 p){
  vec4 d = p - uM[0];
  float u = d.x * uM[3].x + d.z * uM[3].y, v = d.z * uM[3].x - d.x * uM[3].y, sl = max(abs(d.y) - ${g(HY)}, abs(v) - ${g(HZ)});
  float far = max(max(abs(u), abs(d.w - uM[1].z * ${g(SC)})) - ${g(2 * SC)}, sl);
  if (far > .1) return far;
  vec2 q = vec2(u, d.w) / ${g(SC)} - vec2(0., uM[1].z), l = vec2(q.x * uM[1].x + q.y * uM[1].y, q.y * uM[1].x - q.x * uM[1].y);
  float c = ${COMB_BOXES.map(([cx, cw, hx, hw]) => `box2(l, vec2(${g(cx)}, ${g(cw)}), vec2(${g(hx)}, ${g(hw)}))`).reduce((m, s) => `min(${m}, ${s})`)};
  return max(c * ${g(SC)}, sl);
}
${GATES.map((z, k) => `float slots${k}(vec4 q){ return ${slots(k)}; }`).join('\n')}
float gate(vec4 p, float z, float sl){ return max(max(max(abs(p.x - ${g(XC)}) - ${g(HX + 0.1)}, p.y - ${g(GH)}), abs(p.z - z) - ${g(GT)}), -sl); }
float slotsAll(vec4 p){
${GATES.map((z, k) => `  vec4 q${k} = p + vec4(0., ${g(GH)} * uM[2][${k}], 0., 0.);`).join('\n')}
  return min(min(slots0(q0), slots1(q1)), slots2(q2));
}
float solid(vec4 p){
  float d = shard(p);
${GATES.map((z, k) => `  { vec4 q = p + vec4(0., ${g(GH)} * uM[2][${k}], 0., 0.); d = min(d, gate(q, ${g(z)}, slots${k}(q))); }`).join('\n')}
  return d;
}
`;
const v4s = (a: V4): string => `vec4(${a.map(g).join(', ')})`;
export const PLACE: Place = { boxes: BOXES, over: [], solid: SOLID, flatW: true, m: true,
  // the thing brass, green while its cut is the next gate's; the slots pale; the light at the way out
  light: `  if (s.kind == 1) { float kt = 1. - smoothstep(.0, .015, shard(s.p)), ks = (1. - smoothstep(.0, .012, slotsAll(s.p))) * (1. - kt), lu = dot(col, vec3(.3, .5, .2));
    col = mix(col, vec3(.75, .6, .35) * (.5 + 1.5 * lu), ks); col = mix(col, mix(vec3(.9, .62, .22), vec3(.55, 1., .6), uM[1].w) * (.55 + 1.2 * lu), kt); }
  col += vec3(.8, .92, 1.) * 1.1 * halo(ro, rd, t, ${v4s(GOLD)}, 4.);`,
  exit: `smoothstep(${g(EXIT_Z - 1.2)}, ${g(EXIT_Z + 1)}, p.z) * smoothstep(.6, .2, abs(p.w - ${g(W0)}))` };

const clamp = (x: number, a: number, b: number): number => Math.max(a, Math.min(b, x));

export class ShardGame extends Game {
  ang = 0;
  push = START_PUSH;
  /** Each gate opened, and its sink 0..1. */
  open = [false, false, false];
  sink = [0, 0, 0];
  /** His cut is the next shut gate's. */
  fit = false;
  private hold = 0;

  constructor(room = 0) {
    super(room, { rooms: ROOMS, free: () => true, roomAt, exitZ: EXIT_Z, creature: false });
    // a shut gate stops the thing in his hands at its face
    this.world.free = (x, z, w) => free(x, z, w, BOXES) && GATES.every((G, k) => this.sink[k] >= 1 || z < stopZ(k) || z > G + GT + BODY);
    // again: the fields above are set after super() placed him
    this.place(room);
  }

  place(room: number): void {
    super.place(room);
    this.ang = 0; this.push = START_PUSH; this.hold = 0; this.fit = false;
    this.open = GATES.map((_, k) => k < room);
    this.sink = this.open.map(Number);
  }

  step(i: Intent, dt: number): void {
    // Q E push it kata or ana; with R held they turn it through w; he stays on his w and level
    if (!this.out) {
      if (i.turn) this.ang = clamp(this.ang + i.slide * SPIN * dt, -Math.PI / 2, Math.PI / 2);
      else this.push = clamp(this.push + i.slide * PUSH * dt, -1.5, 1.5);
    }
    super.step({ ...i, slide: 0, turn: false }, dt);
    const k = this.open.indexOf(false);
    this.fit = k >= 0 && sameCut(cutPoly(COMB, this.ang, this.push), WANT[k]);
    this.hold = this.fit && this.cam.pos[2] > stopZ(k) - NEAR ? this.hold + dt : 0;
    if (this.hold >= HOLD) { this.open[k] = true; this.hold = 0; this.events.push('room'); }
    this.sink = this.sink.map((s, j) => (this.open[j] ? Math.min(1, s + dt / SINK) : s));
  }

  /** The thing as he holds it now. */
  held(): Held {
    const { pos: p, R, F } = this.cam;
    return { c: [p[0] + F[0] * HAND_Z, p[1] + HAND_Y, p[2] + F[2] * HAND_Z, p[3]], r: [R[0], R[2]], ang: this.ang, push: this.push };
  }

  frame(): Frame {
    const fr = super.frame(), h = this.held(), p = this.cam.pos, k = Math.max(0, this.open.indexOf(false));
    // a lamp over his head lights the thing and the gate before it; one over the next gate and the one after
    const jet = (j: number): V4 => [XC + 1, 2.3, GATES[Math.min(j, 2)] - 0.8, W0];
    return { ...fr,
      m: [...h.c, Math.cos(h.ang), Math.sin(h.ang), h.push, +this.fit, ...this.sink, 0, h.r[0], h.r[1], 0, 0],
      lamps: [[p[0] - 0.2 * this.cam.F[0], p[1] + 0.5, p[2] - 0.2 * this.cam.F[2], p[3]], GOLD, jet(k), jet(k + 1)], lampK: [0.35, 2, 0.5, 0.25] };
  }
}

/** Held seconds to move from a to b at a rate. */
const secs = (a: number, b: number, rate: number): number => Math.abs(b - a) / rate;
/** The bot: push to the first cut; walk on turning it on its side, push to the second; walk on turning it back, push to the third; out. */
export const PATH: Move[] = [
  [1, { fwd: 1 }], [secs(START_PUSH, LOCKS[0].push, PUSH), { slide: -1 }], [HOLD + 0.05, {}],
  [SINK + 0.1, { fwd: 1 }], [secs(0, LOCKS[1].ang, SPIN) + 0.1, { fwd: 1, turn: true, slide: -1 }],
  [secs(LOCKS[0].push, LOCKS[1].push, PUSH), { fwd: 1, slide: -1 }], [HOLD + 0.05, {}],
  [SINK + 0.1, { fwd: 1 }], [secs(-Math.PI / 2, LOCKS[2].ang, SPIN), { fwd: 1, turn: true, slide: 1 }],
  [secs(LOCKS[1].push, LOCKS[2].push, PUSH), { fwd: 1, slide: 1 }], [HOLD + 0.05, {}],
  [SINK + 1.8, { fwd: 1 }],
];

export const SHARD: Demo = {
  id: 'shard', name: 'The shard', d1: 'keeps', built: true,
  does: 'Holds a 4D thing, pushes and turns it through his slice; each lock wants one cut.',
  keys: { slide: 'push', turn: 'hold: turn it' },
  make: () => new ShardGame(), place: PLACE, path: PATH,
};
