/** Cast and reel (T1831): he holds the look, casts a line along w and reels; a loose key comes to him, rock pulls him to it. */
import type { V4 } from '../../math4.ts';
import { type Box, type Room, BODY, box, free as freeIn, air } from '../level.ts';
import { Game, type World, type Frame, type Intent } from '../game.ts';
import type { Place } from '../shader.ts';
import type { Move } from '../bot.ts';
import type { Demo } from '../demos.ts';
import { XC } from '../slant.ts';

/** The rooms' half-width in x, their springing and rise. */
const XH = 1.2, YS = 2.2, RISE = 1;
const tube = (r: number, z0: number, z1: number, w0: number, w1: number): Box => box(r, XC - XH, XC + XH, YS, z0, z1, w0, w1, RISE, 'x');
/** The corridor's w (1 to 2), and the upper corridor's from UP_W to UP_W + 1. */
export const UP_W = 3;
/** The crack: too low for him (its floor at SILL_Y, its roof at CRACK_Y), its z CRACK_Z +- CRACK_H, from w CRACK_W up. */
export const CRACK_Z = 4.4, CRACK_H = 0.6, CRACK_W = 2, CRACK_Y = 1.6, SILL_Y = 1.1;
/** The plug: rock across the corridor from PLUG_Z0 to PLUG_Z1; the way over it, a shaft up at z 6 to 9 and one down at z 10.5 to 13.5. */
export const PLUG_Z0 = 9, PLUG_Z1 = 10.5;
/** The gate: z GATE_Z +- GATE_T, raised GATE_Y when open; past CEXIT_Z he is out. */
export const GATE_Z = 14.8, GATE_T = 0.15, GATE_Y = 3.5, CEXIT_Z = 16.3;

export const CBOXES: Box[] = [
  tube(0, 0, PLUG_Z0, 1, 2),
  box(0, XC - XH, XC + XH, CRACK_Y, CRACK_Z - CRACK_H, CRACK_Z + CRACK_H, 1.6, 4, 0, ''),
  tube(1, 6, PLUG_Z0, 1, UP_W + 1),
  tube(1, 6, 13.5, UP_W, UP_W + 1),
  tube(1, PLUG_Z1, 13.5, 1, UP_W + 1),
  tube(2, PLUG_Z1, 18, 1, 2),
];

/** The key at the top of the crack, at the line's height; the line takes it within KEY_R in z. */
export const KEY: V4 = [XC, 1.3, CRACK_Z, 3.6];
export const KEY_R = 0.5;
/** Within this of the key in x z w, it is in his hand. */
export const TAKE = 0.7;
/** The line falls this far ahead of him, at his hand's height, and runs along w from there. */
export const AHEAD = 2, LINE_Y = 1.3;
/** The line runs out at THROW a second; F reels a key at REEL_K, him at REEL. */
export const THROW = 8, REEL_K = 3, REEL = 2.4;
/** The key in his hand: right of him, below his eye, ahead (the slant room's lamp). */
const HAND: [number, number, number] = [0.3, -0.3, 0.6];
/** A point of light past the gate, on the corridor's w. */
export const GUIDE: V4 = [XC, 2.2, 17.2, 1.5];

export const CROOMS: Room[] = [
  { name: 'The key', line: 'Hold R to look along w: the key lies up a crack too thin for you. Cast with E, reel with F.', start: [XC, 1.2, 1.5] },
  { name: 'The plug', line: 'Rock plugs the way. Look, cast up, reel; walk over the plug, cast down, reel.', start: [XC, 6.5, 1.5] },
  { name: 'The gate', line: 'Bring the key to the gate.', start: [XC, 14.2, 1.5] },
];

/** The crack's sill and the gate (positive in the air); the gate's bottom at open * GATE_Y. */
export const solid = (p: V4, open: number): number =>
  Math.min(Math.max(Math.abs(p[2] - CRACK_Z) - CRACK_H, CRACK_W - p[3], p[1] - SILL_Y), Math.max(Math.abs(p[2] - GATE_Z) - GATE_T, open * GATE_Y - p[1]));

/** He stands where the boxes hold his body and the sill and gate leave him room. */
export const cfree = (x: number, z: number, w: number, open: number): boolean => freeIn(x, z, w, CBOXES) && solid([x, 1, z, w], open) >= BODY;
/** The line, thin, passes where its point is air. */
const clear = (x: number, z: number, w: number, open: number): boolean => { const p: V4 = [x, LINE_Y, z, w]; return air(p, CBOXES) > 0.02 && solid(p, open) > 0.02; };

export interface Cast {
  /** +1 ana, -1 kata; the w it was cast from. */
  dir: number;
  w0: number;
  /** Where it stops, whether on the key, and the w a reel takes him to. */
  end: number;
  hit: boolean;
  to: number;
}

/** A line cast from him along w, AHEAD of him on his heading f: the key if it meets it, else rock; `to` is the last w he could stand on before that rock. */
export function cast(x: number, z: number, w: number, dir: number, key: V4 | null, open = 0, f: [number, number] = [0, 1]): Cast {
  const xt = x + f[0] * AHEAD, zt = z + f[1] * AHEAD, h = 0.01;
  let end = w;
  for (;;) {
    const nw = end + dir * h;
    if (key && Math.abs(zt - key[2]) <= KEY_R && (key[3] - end) * dir >= 0 && (key[3] - nw) * dir <= 0) return { dir, w0: w, end: key[3], hit: true, to: w };
    if (!clear(xt, zt, nw, open) || Math.abs(nw - w) > 8) break;
    end = nw;
  }
  let to = w;
  while ((to + dir * h - end) * dir <= 0 && cfree(x, z, to + dir * h, open)) to += dir * h;
  return { dir, w0: w, end, hit: false, to };
}

/** The beat a point is in, by z; -1 in the rock. */
const roomAt = (p: V4): number => (air(p, CBOXES) < 0 ? -1 : p[2] < 5.5 ? 0 : p[2] < 14 ? 1 : 2);

const WORLD: World = { rooms: CROOMS, free: (x, z, w) => cfree(x, z, w, 0), roomAt, exitZ: CEXIT_Z, creature: false };

export class CastGame extends Game {
  carried = false;
  /** The gate, 0 shut to 1 open. */
  open = 0;
  /** The line out, how far it has run along w (below 0: the key on its way from the line's foot to his hand), whether it has run all the way. */
  line: (Cast & { out: number; full: boolean }) | null = null;
  private held = false;

  constructor(room = 0) {
    super(room, WORLD);
    this.world = { ...WORLD, free: (x, z, w) => cfree(x, z, w, this.open) };
  }

  place(room: number): void { super.place(room); this.carried = false; this.open = 0; this.line = null; this.held = false; }

  step(i: Intent, dt: number): void {
    // a walk, a slide or G lets go; with the look held, Q and E cast instead of sliding
    if (this.line && (i.fwd || i.strafe || (i.slide && !i.turn) || i.alt)) this.line = null;
    super.step({ ...i, slide: i.turn ? 0 : i.slide }, dt);
    const p = this.cam.pos, want = i.turn && i.slide !== 0;
    if (want && !this.held && this.cam.lift > 0.9 && !this.out)
      this.line = { ...cast(p[0], p[2], p[3], Math.sign(i.slide), this.carried ? null : KEY, this.open, [this.cam.F[0], this.cam.F[2]]), out: 0, full: false };
    this.held = want;
    const l = this.line;
    if (l) {
      const span = Math.abs(l.end - l.w0);
      if (!l.full) { l.out = Math.min(span, l.out + THROW * dt); l.full = l.out === span; }
      else if (i.use && l.hit) {
        l.out -= REEL_K * dt;
        if (l.out <= -(AHEAD - HAND[2])) { this.carried = true; this.line = null; }
      } else if (i.use) {
        const nw = p[3] + l.dir * Math.min(REEL * dt, Math.abs(l.to - p[3]));
        if (cfree(p[0], p[2], nw, this.open)) this.cam.pos = [p[0], p[1], p[2], nw];
        if (Math.abs(nw - l.to) < 1e-9 || !cfree(p[0], p[2], nw, this.open)) this.line = null;
      }
    }
    // he brings the key to the gate: it rises
    const q = this.cam.pos;
    if (this.open > 0 || (this.carried && q[2] > GATE_Z - 2.5 && q[2] < GATE_Z && Math.abs(q[3] - 1.5) < 0.5)) this.open = Math.min(1, this.open + dt);
  }

  /** His hand: right of him, below his eye, ahead, on his w. */
  hand(): V4 {
    const { pos: p, R, F } = this.cam;
    return [p[0] + R[0] * HAND[0] + F[0] * HAND[2], p[1] + HAND[1], p[2] + R[2] * HAND[0] + F[2] * HAND[2], p[3]];
  }

  /** Where the line falls: AHEAD of him on his heading, on his w. */
  foot(): V4 {
    const { pos: p, F } = this.cam;
    return [p[0] + F[0] * AHEAD, LINE_Y, p[2] + F[2] * AHEAD, p[3]];
  }

  /** The line's tip: as far as it has run. */
  tip(): V4 {
    const t = this.foot(), l = this.line;
    return l ? [t[0], t[1], t[2], l.w0 + l.dir * Math.max(0, l.out)] : t;
  }

  /** Where the key is: in its crack, coming down the line, or in his hand. */
  key(): V4 {
    const l = this.line;
    if (this.carried) return this.hand();
    if (!l?.hit) return KEY;
    if (l.out >= 0) return this.tip();
    const a = this.foot(), b = this.hand(), k = -l.out / (AHEAD - HAND[2]);
    return a.map((c, j) => c + (b[j] - c) * k) as V4;
  }

  frame(): Frame {
    const fr = super.frame(), l = this.line, aim = l ? 1 : 0.3 * Math.max(0, this.cam.lift - 0.5);
    return {
      ...fr,
      // the key, the line's tip (or, while he looks, where it would fall), the light past the gate, a dim one at the start
      lamps: [this.key(), this.tip(), GUIDE, [XC - 1, 2.4, 0.8, 1.5]],
      lampK: [0.5, aim, 1.5, 0.6],
      m: [...this.hand(), ...this.foot(), ...this.tip(), this.open, l ? 1 : 0, 0, 0],
    };
  }
}

const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
const v4s = (a: V4): string => `vec4(${a.map(g).join(', ')})`;
/** The sill and the gate in GLSL (uM[3].x: the gate open), and the line's light. */
const SOLID = `// cast and reel: the crack's sill, the gate
float solid(vec4 p){
  float sill = max(max(abs(p.z - ${g(CRACK_Z)}) - ${g(CRACK_H)}, ${g(CRACK_W)} - p.w), p.y - ${g(SILL_Y)});
  return min(sill, max(abs(p.z - ${g(GATE_Z)}) - ${g(GATE_T)}, uM[3].x * ${g(GATE_Y)} - p.y));
}
// light of a thin line from a to b gathered along a ray: from the ray's nearest approach to it, short of the surface at T
float lineGlow(vec4 ro, vec4 rd, float T, vec4 a, vec4 b){
  vec4 e = b - a, o = ro - a;
  float C = dot(e, e), B = dot(rd, e);
  float u = C > 1e-6 ? clamp((dot(e, o) - B * dot(rd, o)) / max(C - B * B, 1e-6), 0., 1.) : 0.;
  float s = clamp(dot(a + e * u - ro, rd), 0., T);
  u = C > 1e-6 ? clamp(dot(ro + rd * s - a, e) / C, 0., 1.) : 0.;
  vec4 q = o + rd * s - e * u;
  float d2 = dot(q, q);
  return 6e-5 / (d2 + 6e-5) + .25 * 2e-3 / (d2 + 2e-3);
}
`;
export const CPLACE: Place = { boxes: CBOXES, over: [], solid: SOLID, flatW: true, m: true,
  light: `  col += vec3(.8, .92, 1.) * (1.3 * uM[3].y * (lineGlow(ro, rd, t, uM[0], uM[1]) + lineGlow(ro, rd, t, uM[1], uM[2])) + 3. * uLampK[1] * halo(ro, rd, t, uLamp[1], 600.) + 1.1 * halo(ro, rd, t, ${v4s(GUIDE)}, 4.)) + vec3(.6, .85, 1.) * 3. * halo(ro, rd, t, uLamp[0], 300.);`,
  exit: `smoothstep(${g(CEXIT_Z - 1.2)}, ${g(CEXIT_Z + 1)}, p.z) * smoothstep(.6, .2, abs(p.w - 1.5))` };

/** The bot: cast at the key and reel it in, up over the plug and down again by the line, through the gate, out. */
export const CPATH: Move[] = [
  [0.5, { fwd: 1 }], [1.3, { turn: true }], [0.2, { turn: true, slide: 1 }], [0.4, { turn: true }], [1.4, { turn: true, use: true }], [1.3, {}],
  [1.7, { fwd: 1 }], [1.3, { turn: true }], [0.2, { turn: true, slide: 1 }], [0.4, { turn: true }], [1.1, { turn: true, use: true }], [1.3, {}],
  [1.9, { fwd: 1 }], [1.3, { turn: true }], [0.2, { turn: true, slide: -1 }], [0.4, { turn: true }], [1.2, { turn: true, use: true }], [1.3, {}],
  [2.6, { fwd: 1 }],
];

export const CAST: Demo = {
  id: 'cast', name: 'Cast and reel', does: 'Holds the look and casts a line along w: a loose thing comes to him, rock pulls him to it.', d1: 'keeps', built: true,
  keys: { slide: 'slide; with R, cast', turn: 'look along w', use: 'reel', alt: 'let go' },
  make: () => new CastGame(), place: CPLACE, path: CPATH,
};
