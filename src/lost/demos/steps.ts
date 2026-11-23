/** The stairs' proof room (T1852, hidden): a stair up to a gallery, a stair leaning in w, a slope down; one gravity. */
import type { V4 } from '../../math4.ts';
import { type Box, type Room, box, free as freeIn, air } from '../level.ts';
import { Game, type Frame } from '../game.ts';
import type { Place } from '../shader.ts';
import type { Move } from '../bot.ts';
import type { Demo } from '../demos.ts';
import { flat } from '../bend.ts';
import { type Group, ALLW, sdGroups, ground, clear, groupsGLSL } from '../stair.ts';

/** The room's middle in x, its width, where he is out. */
export const XC = 12, HALF = 2, EXIT_Z = 19;
export const SBOXES: Box[] = [box(0, XC - HALF, XC + HALF, 5, 0, 20.5, -0.6, 2.65, 4.5, 'xw')];
/** The leaning stair's own w at its foot: his w where he starts. */
export const W = 0.5;
const tread = { run: 0.4, rise: 0.25, width: 2 * HALF, th: 0.3 };
/** A: 8 treads on every w up to the gallery at 2; B: 6 treads leaning in w up to the landing at 3.5; a slope back down to the floor; each its own group. */
export const GROUPS: Group[] = [
  { flights: [{ ...tread, foot: [XC, 0, 2.5], axis: 'z+', n: 8, w0: 0, dw: 0, hw: ALLW[1] }] },
  { slabs: [{ lo: [XC - HALF, 0, 5.7, ALLW[0]], hi: [XC + HALF, 2, 7.2, ALLW[1]] }] },
  { flights: [{ ...tread, foot: [XC, 2, 7.2], axis: 'z+', n: 6, w0: W - 0.0625, dw: 0.125, hw: 0.3 }] },
  { slabs: [{ lo: [XC - HALF, 0, 9.6, ALLW[0]], hi: [XC + HALF, 3.5, 11, ALLW[1]] }] },
  { ramps: [{ foot: [XC, 0, 18], axis: 'z-', len: 7, rise: 3.5, width: 2 * HALF, th: 0.3, w0: 0, dw: 0, hw: ALLW[1] }] },
];
const sair = (p: V4): number => Math.min(air(p, SBOXES), sdGroups(p, GROUPS));

export const ROOMS: Room[] = [
  { name: 'The stair', line: 'Walk up. Each step lifts you.', start: [XC, 1, W] },
  { name: 'The leaning stair', line: 'Its steps lean in w. Climb, slide ana, climb.', start: [XC, 6.4, W] },
  { name: 'The slope', line: 'Walk down the slope and out.', start: [XC, 10.3, W] },
];
const roomAt = (p: V4): number => (air(p, SBOXES) < 0 ? -1 : p[2] < 5.7 ? 0 : p[2] < 9.6 ? 1 : 2);

const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
const v4s = (a: V4): string => `vec4(${a.map(g).join(', ')})`;
const GUIDE: V4 = [XC, 2.4, EXIT_Z + 0.5, W];
const place: Place = { boxes: SBOXES, over: [], solid: groupsGLSL(GROUPS, 'solid'), flatW: true,
  light: `  col += vec3(.8, .92, 1.) * 1.1 * halo(ro, rd, t, ${v4s(GUIDE)}, 4.) + TO * 5. * halo(ro, rd, t, uLamp[0], 300.);`,
  exit: `smoothstep(${g(EXIT_Z - 1.2)}, ${g(EXIT_Z + 1)}, p.z)` };

/** The lamp in his hand: right of him, below his eye, ahead, on his own w. */
const HAND: [number, number, number] = [0.3, -0.3, 0.6];
/** A dim lamp over the gallery. */
const JET: V4 = [XC, 4.4, 6.4, W];

export class StepsGame extends Game {
  constructor(room = 0) {
    super(room, { rooms: ROOMS, free: (x, z, w, y = 0) => freeIn(x, z, w, SBOXES) && clear(sair, flat(w), x, z, y), roomAt, exitZ: EXIT_Z, creature: false,
      ground: (x, z, w, feet) => Math.max(0, ground(GROUPS, x, z, w, feet)), drop: 1.2 });
  }

  frame(): Frame {
    const fr = super.frame(), p = this.cam.pos, { R: r, F } = this.cam;
    const hand: V4 = [p[0] + r[0] * HAND[0] + F[0] * HAND[2], p[1] + HAND[1], p[2] + r[2] * HAND[0] + F[2] * HAND[2], p[3]];
    return { ...fr, lamps: [hand, GUIDE, JET], lampK: [0.35, 1, 0.3] };
  }
}

/** Up the stair; up the leaning one until its next tread is not there; slide ana until it is; on, down the slope, out. */
export const PATH: Move[] = [[3.4, { fwd: 1 }], [0.3, { slide: 1 }], [5, { fwd: 1 }]];

export const STEPS: Demo = {
  id: 'steps', name: 'The stair', d1: 'keeps', built: true, hidden: true,
  does: 'Walks up a stair, up one whose steps lean in w, and down a slope: one gravity.',
  keys: { slide: 'slide' }, make: () => new StepsGame(), place, path: PATH,
};
