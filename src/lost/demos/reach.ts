/** The reach (T1832): his body stretches along w, so he stands in two slices at once; each presses and each stops him. */
import type { V4 } from '../../math4.ts';
import { type Box, type Room, BODY, box, free } from '../level.ts';
import { Game, type Frame, type Intent } from '../game.ts';
import type { Place } from '../shader.ts';
import type { Demo } from '../demos.ts';

/** The room's middle in x, the corridor's half-width, the high hall's (wider, so its slice reads apart from his). */
export const XC = 12, HX = 1.3, HH = 2.2;
/** The sketch's `REACH`, its x as z: a corridor on a low w, a shaft along w at SHAFT_Z, a corridor on a high w past it. */
export const SHAFT_Z = 5.5;
export const RBOXES: Box[] = [
  box(0, XC - HX, XC + HX, 2.6, 0, 7, 1, 2, 1.2, 'x'),
  box(1, XC - HX, XC + HX, 2.6, 5, 6, 1, 4.6, 1.2, 'x'),
  box(2, XC - HH, XC + HH, 3.4, 5, 13, 3.6, 4.6, 1.6, 'x'),
];
/** Where he can stand at the shaft's two ends (his body keeps BODY from the rock). */
export const LOW = 1 + BODY, HIGH = 4.6 - BODY;
/** The plates on the shaft's floor: PX x PZ half-wide about (XC, SHAFT_Z), PY high, each over a run of w. */
export const PX = 0.9, PZ = 0.4, PY = 0.05;
export const PLATES: [number, number][] = [[1, 1.95], [3.65, 4.6]];
/** The gate across the high corridor: GZ +- GT in z, GY high, over w GW0..GW1; it sinks over SINK seconds. */
export const GZ = 8.2, GT = 0.2, GY = 2.8, GW0 = 3.4, GW1 = 4.8, SINK = 0.8;
/** The light at the way out, on the high corridor's w; past EXIT_Z he is out. */
export const GOLD: V4 = [XC, 2.4, 12.3, 4.1];
export const EXIT_Z = 11.5;

/** Which plates a body at x z spanning w0..w1 presses: its 4D box meets the plate's. */
export function pressed(x: number, z: number, w0: number, w1: number): [boolean, boolean] {
  const lo = Math.min(w0, w1) - BODY, hi = Math.max(w0, w1) + BODY, on = Math.abs(x - XC) < PX + BODY && Math.abs(z - SHAFT_Z) < PZ + BODY;
  return PLATES.map(([a, b]) => on && lo < b && hi > a) as [boolean, boolean];
}

/** The shut gate meets a body at x z spanning w0..w1. */
const gated = (x: number, z: number, w0: number, w1: number): boolean =>
  Math.abs(z - GZ) < GT + BODY && Math.abs(x - XC) < HH + BODY && Math.min(w0, w1) - BODY < GW1 && Math.max(w0, w1) + BODY > GW0;

/** A body from w0 to w1 at x z fits if he could stand on every slice it spans. */
export function fits(x: number, z: number, w0: number, w1: number, open: boolean): boolean {
  if (!open && gated(x, z, w0, w1)) return false;
  const n = Math.max(1, Math.ceil(Math.abs(w1 - w0) / BODY));
  for (let i = 0; i <= n; i++) if (!free(x, z, w0 + (w1 - w0) * i / n, RBOXES)) return false;
  return true;
}

export const RROOMS: Room[] = [
  { name: 'The low way', line: 'Walk to the shaft ahead, then stretch up it.', start: [XC, 1.5, 1.5] },
  { name: 'The shaft', line: 'Stretch until both plates light, then gather to the far end.', start: [XC, SHAFT_Z, 1.5] },
  { name: 'The high way', line: 'Both plates at once open the gate. Then walk to the light.', start: [XC, SHAFT_Z, 4.1] },
];

/** The beat his own end is in: the high way, the shaft, or the low way. */
const roomAt = (p: V4): number => (p[3] > 3 ? 2 : p[2] > 4.6 ? 1 : 0);

const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
const plate = (k: number): string => `max(max(abs(p.x - ${g(XC)}) - ${g(PX)}, p.y - ${g(PY)}), max(abs(p.z - ${g(SHAFT_Z)}) - ${g(PZ)}, abs(p.w - ${g((PLATES[k][0] + PLATES[k][1]) / 2)}) - ${g((PLATES[k][1] - PLATES[k][0]) / 2)}))`;
/** The plates and the gate in GLSL; uM[0]: the gate's sink 0..1, each plate lit 0..1, his length. */
const SOLID = `// the reach: two plates on the shaft's floor, a gate across the high corridor that sinks into it
float plateA(vec4 p){ return ${plate(0)}; }
float plateB(vec4 p){ return ${plate(1)}; }
float solid(vec4 p){
  float gate = max(max(abs(p.x - ${g(XC)}) - ${g(HH + 0.1)}, p.y - ${g(GY)} * (1. - uM[0].x)), max(abs(p.z - ${g(GZ)}) - ${g(GT)}, abs(p.w - ${g((GW0 + GW1) / 2)}) - ${g((GW1 - GW0) / 2)}));
  return min(gate, min(plateA(p), plateB(p)));
}
`;
const v4s = (a: V4): string => `vec4(${a.map(g).join(', ')})`;
export const RPLACE: Place = { boxes: RBOXES, over: [], solid: SOLID, flatW: true, m: true,
  // the plates dull brass, lit green while pressed; the light at the way out; the lamp's flame in his hand
  light: `  if (s.kind == 1) { float pa = plateA(s.p), pb = plateB(s.p), ka = 1. - smoothstep(.0, .03, pa), kb = 1. - smoothstep(.0, .03, pb);
    col = mix(col, mix(vec3(.3, .22, .08), vec3(.55, 1., .6), uM[0].y), ka); col = mix(col, mix(vec3(.3, .22, .08), vec3(.55, 1., .6), uM[0].z), kb); }
  col += vec3(.8, .92, 1.) * 1.1 * halo(ro, rd, t, ${v4s(GOLD)}, 4.) + TO * 5. * halo(ro, rd, t, uLamp[0], 300.);`,
  exit: `smoothstep(${g(EXIT_Z - 1.2)}, ${g(EXIT_Z + 1)}, p.z) * smoothstep(.6, .2, abs(p.w - ${g(GOLD[3])}))` };

/** The lamp in his hand: right of him, below his eye, ahead, on his own w. */
const HAND: [number, number, number] = [0.3, -0.3, 0.6];
/** Lamps over the shaft's two ends. */
const JETS: V4[] = [[XC + 1, 2.1, SHAFT_Z, 1.5], [XC - 1, 2.1, SHAFT_Z, 4.1]];
const STRETCH = 1.2;

export class ReachGame extends Game {
  /** His length along w: the far end is at his w + len. */
  len = 0;
  lit: [boolean, boolean] = [false, false];
  open = false;
  /** The gate's sink, 0..1. */
  sink = 0;
  private held = false;

  constructor(room = 0) {
    super(room, { rooms: RROOMS, free: () => true, roomAt, exitZ: EXIT_Z, creature: false });
    // his whole body: every slice from his w to the far end's, and the gate while it stands
    this.world.free = (x, z, w) => fits(x, z, w, w + this.len, this.sink >= 1);
  }

  place(room: number): void { super.place(room); this.len = 0; this.lit = [false, false]; this.open = false; this.sink = 0; }

  step(i: Intent, dt: number): void {
    // Q E stretch his far end, F gathers him to it, G draws it back; the look stays level
    const p = this.cam.pos;
    if (!this.out) {
      const d = i.slide * STRETCH * dt, n = Math.ceil(Math.abs(d) / 0.01);
      for (let k = 0; k < n && fits(p[0], p[2], p[3], p[3] + this.len + d / n, this.sink >= 1); k++) this.len += d / n;
      if (i.use && !this.held && this.len !== 0) { this.cam.pos = [p[0], p[1], p[2], p[3] + this.len]; this.len = 0; }
      if (i.alt) this.len = 0;
    }
    this.held = !!i.use;
    super.step({ ...i, slide: 0, turn: false }, dt);
    const q = this.cam.pos;
    this.lit = pressed(q[0], q[2], q[3], q[3] + this.len);
    if (this.lit[0] && this.lit[1] && !this.open) { this.open = true; this.events.push('room'); }
    if (this.open) this.sink = Math.min(1, this.sink + dt / SINK);
  }

  frame(): Frame {
    const fr = super.frame(), p = this.cam.pos, { R, F } = this.cam, s = Math.min(1, Math.abs(this.len) / 0.2);
    const hand: V4 = [p[0] + R[0] * HAND[0] + F[0] * HAND[2], p[1] + HAND[1], p[2] + R[2] * HAND[0] + F[2] * HAND[2], p[3]];
    return { ...fr,
      // the far end's slice as the ghost lines, full strength: warm ana, cold kata
      ana: this.len > 0 ? s : 0, kata: this.len < 0 ? s : 0, ghost: s, steps: [this.len, this.len, this.len, this.len],
      m: [this.sink, +this.lit[0], +this.lit[1], this.len, ...Array(12).fill(0)],
      lamps: [hand, GOLD, ...JETS], lampK: [0.25, 2, 0.1, 0.1] };
  }
}

/** The bot: to the shaft, a look at the lit plate, stretch, stopped beside it, stretch on until both plates light, gather, through the gate, out. */
export const RPATH: [number, Partial<Intent>][] = [
  [1.7, { fwd: 1 }], [0.6, { pitch: -0.05 }], [0.5, {}], [0.6, { pitch: 0.05 }], [0.9, { slide: 1 }], [0.8, { fwd: 1 }],
  [1.8, { slide: 1 }], [1, {}], [0.1, { use: true }], [0.5, {}], [3, { fwd: 1 }],
];

export const REACH: Demo = {
  id: 'reach', name: 'The reach', d1: 'keeps', built: true,
  does: 'Stretches his body along w: in two slices at once, pressed and stopped by both; gathers to the far end.',
  keys: { slide: 'stretch', use: 'gather', alt: 'draw back' },
  make: () => new ReachGame(), place: RPLACE, path: RPATH,
};
