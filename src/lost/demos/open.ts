/** The open air's proof (T1853, hidden): a wet flat under a dusk sky, two rock stacks; the near one's top is there only ana of him. */
import type { V4 } from '../../math4.ts';
import { type Box, type Room, box, free as freeIn } from '../level.ts';
import { Game, type Frame, type Intent } from '../game.ts';
import type { Place } from '../shader.ts';
import type { Move } from '../bot.ts';
import type { Demo } from '../demos.ts';

/** The air: one box, no vault, far past the march's reach. */
const AIR: Box[] = [box(0, -100, 100, 50, -100, 100, -50, 50, 0, '')];
/** A stack: its middle in x z, half its width, its height; the near one 12 away, the far one 30 away and 20 high. */
export const NEAR: [number, number] = [0, 12], FAR: [number, number] = [7, 29.2];
const NEAR_H = 2, NEAR_Y = 2.5, FAR_H = 2.5, FAR_Y = 20;
/** The near stack's top: up to TOP_Y, there only from w TOP_W - TOP_HW to TOP_W + TOP_HW. */
export const TOP_W = 2.5, TOP_HW = 1.5, TOP_H = 1.4, TOP_Y = 6;
/** He is out at the near stack's foot with its top there. */
const FOOT = 1;

/** Distance out of a 4D box (positive outside). */
const sdBox = (p: V4, c: V4, h: V4): number => {
  const q = p.map((x, i) => Math.abs(x - c[i]) - h[i]);
  return Math.hypot(...q.map((x) => Math.max(x, 0))) + Math.min(Math.max(...q), 0);
};
const BOXES: [V4, V4][] = [
  [[NEAR[0], NEAR_Y / 2, NEAR[1], 0], [NEAR_H, NEAR_Y / 2, NEAR_H, 1e3]],
  [[NEAR[0], (NEAR_Y + TOP_Y) / 2, NEAR[1], TOP_W], [TOP_H, (TOP_Y - NEAR_Y) / 2, TOP_H, TOP_HW]],
  [[FAR[0], FAR_Y / 2, FAR[1], 0], [FAR_H, FAR_Y / 2, FAR_H, 1e3]],
];
/** The stacks: distance out of the rock (positive in the air). */
export const rock = (p: V4): number => Math.min(...BOXES.map(([c, h]) => sdBox(p, c, h)));

const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
const v4s = (a: V4): string => `vec4(${a.map(g).join(', ')})`;
const [B0, B1, B2] = BOXES.map(([c, h]) => `sBox(p, ${v4s(c)}, ${v4s(h)})`);
const SOLID = `float sBox(vec4 p, vec4 c, vec4 h){ vec4 q = abs(p - c) - h; return length(max(q, 0.)) + min(max(max(q.x, q.y), max(q.z, q.w)), 0.); }
// the stacks: the near one, its top only ana, the far one
float solid(vec4 p){ return min(min(${B0}, ${B1}), ${B2}); }
`;

/** Dusk after c-key: a low warm band, cold above, a few brown streaks. */
const SKY = `vec3 skyCol(vec4 rd){
  float y = max(rd.y, 0.), n = noise(vec3(atan(rd.x, rd.z) * 3., y * 9., 1.));
  vec3 c = mix(vec3(.86, .76, .52), vec3(.16, .34, .44), smoothstep(.02, .35, y + .08 * (n - .5)));
  return mix(c, vec3(.46, .32, .2), .45 * smoothstep(.55, .8, n) * smoothstep(.1, .3, y));
}
`;
/** One lit window high on the far stack's face toward him. */
const DRESS = `  if (s.kind == 1 && s.n.z < -.5 && abs(s.p.x - ${g(FAR[0])}) < .6 && abs(s.p.y - 16.8) < .8) col = vec3(1., .78, .42) * 1.5;
`;

export const OPLACE: Place = { boxes: AIR, over: [], solid: SOLID, flatW: true, exit: '0.', dress: DRESS,
  open: { far: 70, top: 30, steps: 96, haze: [8, 60], sun: [0.3, 0.25, 1, 0], sky: SKY } };

const ROOMS: Room[] = [{ name: 'Open air', line: 'Walk to the near rock. Slide until its top is there.', start: [0, 0, 0] }];

export class OpenGame extends Game {
  constructor() {
    super(0, { rooms: ROOMS, free: (x, z, w) => freeIn(x, z, w, AIR) && rock([x, 1, z, w]) >= 0.25, roomAt: () => 0, exitZ: 1e9, creature: false });
  }

  step(i: Intent, dt: number): void {
    super.step(i, dt);
    const [x, , z, w] = this.cam.pos;
    if (!this.out && Math.abs(x - NEAR[0]) < NEAR_H && z > NEAR[1] - NEAR_H - FOOT && Math.abs(w - TOP_W) < TOP_HW) { this.out = true; this.events.push('out'); }
  }

  /** No lamps: the dusk is the only light. */
  frame(): Frame { return { ...super.frame(), lamps: [[0, -99, 0, 0], [0, -99, 0, 0], [0, -99, 0, 0], [0, -99, 0, 0]], lampK: [0, 0, 0, 0] }; }
}

/** The bot: look at the far stack and back, walk to the near one, look up, slide ana until its top stands, step to its foot. */
const PATH: Move[] = [[2.5, {}], [1.5, { yaw: 0.008 }], [1, {}], [1.5, { yaw: -0.008 }], [2.6, { fwd: 1 }], [0.4, { pitch: 0.02 }],
  [1, {}], [1.5, { slide: 1 }], [1.5, {}], [1.5, { fwd: 1 }]];

export const OPEN: Demo = {
  id: 'open', name: 'Open air', does: 'A sea under a dusk sky, two rock stacks; slide ana and the near one grows its top.', d1: 'keeps',
  built: true, hidden: true, keys: { slide: 'slide' }, make: () => new OpenGame(), place: OPLACE, path: PATH,
};
