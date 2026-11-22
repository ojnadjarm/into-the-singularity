/** The slant room (T1807): one room built only of shapes slanted or round in w, so a slide moves the place instead of swapping it. */
import { type V4, len, sub } from '../math4.ts';
import { type Box, type Room, BODY, box, free as freeIn, air } from './level.ts';
import { Game, type World, type Frame, type Intent } from './game.ts';
import { frag, ghostFrag, type Place } from './shader.ts';
import type { Move } from './bot.ts';

/** The room's middle in x: far from the pilot's hall, whose glass and torn vault are fields of place. */
export const XC = 12;
/** The room: a vaulted box, its w from -0.6 to 2.65 (he keeps BODY inside), no ribs (they are flat in w). */
export const SBOXES: Box[] = [box(0, XC - 2.6, XC + 2.6, 5, 0, 18, -0.6, 2.65, 4.5, 'xw')];

/** a. The leaning wall: z A_Z +- A_T, A_Y high, rock where x >= its edge, an edge that travels KA in x a unit of w. */
export const A_Z = 4.3, A_T = 0.3, A_Y = 1.8, XA = -3.45, KA = 1;
export const edgeA = (w: number): number => XC + XA + KA * w;
/** b. Eight pillars round in x z w (balls of radius RING_R about w RING_W, drawn up to RING_Y) on a ring of RING about RING_Z. */
export const RING = 2.2, RING_Z = 9, RING_R = 0.95, RING_W = 1.85, RING_Y = 2.4;
export const PILLARS: [number, number][] = Array.from({ length: 8 }, (_, k) => [XC + RING * Math.sin(k * Math.PI / 4), RING_Z + RING * Math.cos(k * Math.PI / 4)]);
/** c. The lamp on its pedestal (round in w, radius PED_R, PED_Y high); he takes it within TAKE of it in x z w. */
export const LAMP: V4 = [XC, 1.15, 13.6, 0.9];
export const PED_R = 0.4, PED_Y = 0.9, TAKE = 0.9;
/** The screen across the room (z S_Z +- S_T, S_Y high) and its two bores, BORE_H half-wide, BORE_Y high: the first leans in x-w (KC), the second is straight. */
export const S_Z = 15.1, S_T = 0.8, S_Y = 2.6, BORE_H = 0.5, BORE_Y = 2.2, KC = 1.5, WS = 2.3;
export const B1: [number, number] = [14.675, 0.475], B2: [number, number] = [15.525, 0.475];
export const boreX = (w: number): number => XC + KC * (w - WS);
/** d. The guide: a point of light at the way out, on the w where the bores line up. */
export const GUIDE: V4 = [XC, 4.2, 17.2, WS];
/** How much it lights the stone, and how wide its own halo is: sharp and bright on its w, a wide faint glow two units of w away. */
export const GUIDE_K = 2, GUIDE_HALO = 4;
/** Two gas jets, points in 4D: they dim as he slides away, the lamp he carries does not. */
export const JETS: V4[] = [[XC - 2.3, 2.3, 2, 0.3], [XC + 2.3, 2.3, 7.5, 1.6]];
export const SEXIT_Z = 16.5;

export const SROOMS: Room[] = [
  { name: 'The leaning wall', line: 'It leans in w. Slide, and watch it move.', start: [XC, 1.2, 0.3] },
  { name: 'The ring', line: 'Round in w. Slide, and they shrink.', start: [XC - 2.2, 5.1, 1.6] },
  { name: 'The lamp', line: 'Take the light. Slide until the way runs through.', start: [XC, 12.9, 0.9] },
];

const n = (k: number): number => 1 / Math.hypot(1, k);
/** A ball in x z w of radius r: its 4D distance, or in his slice (`cut`) the distance to its circle of radius sqrt(r^2 - dw^2). */
const ball = (dx: number, dz: number, dw: number, r: number, cut: boolean): number =>
  cut ? (Math.abs(dw) >= r ? Infinity : Math.hypot(dx, dz) - Math.sqrt(r * r - dw * dw)) : Math.hypot(dx, dz, dw) - r;

/** Distance out of the wall, the pillars and the pedestal (positive in the air): a true 4D distance bound, or with `cut` the distance within his slice along x and z. Zero on the same surface either way. */
export function shapes(p: V4, cut = false): number {
  const [x, y, z, w] = p;
  const d = Math.max(Math.abs(z - A_Z) - A_T, y - A_Y, (edgeA(w) - x) * (cut ? 1 : n(KA)));
  let pl = Infinity;
  for (const [px, pz] of PILLARS) pl = Math.min(pl, ball(x - px, z - pz, w - RING_W, RING_R, cut));
  return Math.min(d, Math.max(pl, y - RING_Y), Math.max(ball(x - LAMP[0], z - LAMP[2], w - LAMP[3], PED_R, cut), y - PED_Y));
}

/** The screen less its two bores, the same way. */
export function screen(p: V4, cut = false): number {
  const [x, y, z, w] = p;
  const b1 = Math.max(Math.abs(z - B1[0]) - B1[1], y - BORE_Y, (Math.abs(x - boreX(w)) - BORE_H) * (cut ? 1 : n(KC)));
  const b2 = Math.max(Math.abs(z - B2[0]) - B2[1], y - BORE_Y, Math.abs(x - XC) - BORE_H);
  return Math.max(Math.abs(z - S_Z) - S_T, y - S_Y, -b1, -b2);
}

export const solid = (p: V4, cut = false): number => Math.min(shapes(p, cut), screen(p, cut));

/** The room's air: the box, less the shapes. */
export const sair = (p: V4): number => Math.min(air(p, SBOXES), solid(p));

/** His body in his own slice: a square BODY each way, read on a 5 x 5 grid against the screen (its bores join, so no one distance holds it). */
const GRID = [-1, -0.5, 0, 0.5, 1].map((k) => k * BODY);
/** He stands where the box holds his body and, in his own slice, the shapes leave him room: what he sees is what stops him. */
export const sfree = (x: number, z: number, w: number): boolean => freeIn(x, z, w, SBOXES) && shapes([x, 1, z, w], true) >= BODY
  && GRID.every((a) => GRID.every((b) => screen([x + a, 1, z + b, w], true) >= 0));

/** The beat a point is in, by z; -1 in the rock. */
export function sroomAt(p: V4): number {
  if (air(p, SBOXES) < 0) return -1;
  return p[2] < A_Z + 0.4 ? 0 : p[2] < 12.6 ? 1 : 2;
}

export const SLANT: World = { rooms: SROOMS, free: sfree, roomAt: sroomAt, exitZ: SEXIT_Z, creature: false };

const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
const v4s = (a: V4): string => `vec4(${a.map(g).join(', ')})`;
/** The same shapes in GLSL, for the view and the ghosts. */
const SOLID = `// the slant room: a wall leaning in x-w, pillars round in x z w, a pedestal, a screen with a bore leaning in x-w
float solid(vec4 p){
  float d = max(max(abs(p.z - ${g(A_Z)}) - ${g(A_T)}, p.y - ${g(A_Y)}), (${g(XC + XA)} + ${g(KA)} * p.w - p.x) * ${g(n(KA))});
  float pl = 1e5;
${PILLARS.map(([px, pz]) => `  pl = min(pl, length(vec3(p.x - ${g(px)}, p.z - ${g(pz)}, p.w - ${g(RING_W)})));`).join('\n')}
  d = min(d, max(pl - ${g(RING_R)}, p.y - ${g(RING_Y)}));
  d = min(d, max(length(vec3(p.x - ${g(LAMP[0])}, p.z - ${g(LAMP[2])}, p.w - ${g(LAMP[3])})) - ${g(PED_R)}, p.y - ${g(PED_Y)}));
  float b1 = max(max(abs(p.z - ${g(B1[0])}) - ${g(B1[1])}, p.y - ${g(BORE_Y)}), (abs(p.x - ${g(XC)} - ${g(KC)} * (p.w - ${g(WS)})) - ${g(BORE_H)}) * ${g(n(KC))});
  float b2 = max(max(abs(p.z - ${g(B2[0])}) - ${g(B2[1])}, p.y - ${g(BORE_Y)}), abs(p.x - ${g(XC)}) - ${g(BORE_H)});
  return min(d, max(max(abs(p.z - ${g(S_Z)}) - ${g(S_T)}, p.y - ${g(S_Y)}), max(-b1, -b2)));
}
`;
export const SPLACE: Place = { boxes: SBOXES, over: [], solid: SOLID, flatW: true,
  // the guide's own halo, then the lamp's flame (the first light the room gives the shader)
  light: `  col += vec3(.8, .92, 1.) * 1.1 * halo(ro, rd, t, ${v4s(GUIDE)}, ${g(GUIDE_HALO)}) + TO * 5. * halo(ro, rd, t, uLamp[0], 300.);`,
  exit: `smoothstep(${g(SEXIT_Z - 1.2)}, ${g(SEXIT_Z + 1)}, p.z) * smoothstep(.6, .2, abs(p.w - ${g(WS)}))` };
export const slantShaders = (): [string, string] => [frag(SPLACE), ghostFrag(SPLACE)];

/** The lamp in his hand: right of him, below his eye, ahead; always on his own w. */
export const HAND: [number, number, number] = [0.3, -0.3, 0.6];
/** The lamp's strength: it lights the stone beside him without washing it out. */
export const LAMP_K = 0.35;

export class SlantGame extends Game {
  carried = false;

  constructor(room = 0) { super(room, SLANT); }

  place(room: number): void { super.place(room); this.carried = false; }

  step(i: Intent, dt: number): void {
    super.step(i, dt);
    const p = this.cam.pos;
    if (!this.carried && Math.hypot(p[0] - LAMP[0], p[2] - LAMP[2], p[3] - LAMP[3]) < TAKE) { this.carried = true; this.events.push('room'); }
  }

  /** Where the lamp is: on its pedestal, or in his hand on his w. */
  lamp(): V4 {
    if (!this.carried) return LAMP;
    const { pos: p, R, F } = this.cam;
    return [p[0] + R[0] * HAND[0] + F[0] * HAND[2], p[1] + HAND[1], p[2] + R[2] * HAND[0] + F[2] * HAND[2], p[3]];
  }

  frame(): Frame {
    const fr = super.frame(), l = this.lamp();
    // the lamp first, then the guide, brighter; the jets by the same law as the pilot's, so they fade with 4D distance
    return { ...fr, lamps: [l, GUIDE, ...JETS], lampK: [LAMP_K, GUIDE_K, ...JETS.map((j) => Math.max(0, Math.min(1, (11 - len(sub(j, fr.pos))) / 3)))] };
  }
}

/** The bot's way through: open the wall, back kata through the ring, take the lamp, slide to the guide's w, out. */
export const SPATH: Move[] = [
  [1.08, { slide: 1 }], [1, { strafe: -1 }], [1.55, { fwd: 1 }], [0.6, { slide: -1 }],
  [1, { strafe: 1 }], [3.4, { fwd: 1 }], [1.2, { slide: 1 }], [1.8, { fwd: 1 }],
];
