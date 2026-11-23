/** The two houses and the balcony beat (T1857): one core on every w, a house on each side of WB; the bowl shows which way it goes on, the slide swaps it. */
import type { Part, Station } from './part.ts';
import type { Group, Ramp, Slab } from '../stair.ts';
import { BALCONY, FLIGHT_T1, HOUSE1, HOUSE2, W1, W2 } from './plan.ts';

/** How far along w a tower narrows to nothing at the houses' seam, WB. */
const TAPER = 0.6;
/** A tower as a block whose end in w leans TAPER across x: out narrows it into the core's flank by its top w, else it grows out of the flank from its bottom w. */
const tower = (s: Slab, out: boolean): Ramp => {
  const hw = (s.hi[3] - s.lo[3] - TAPER) / 2;
  return { foot: [out ? s.lo[0] : s.hi[0], s.hi[1], (s.lo[2] + s.hi[2]) / 2], axis: out ? 'x+' : 'x-', len: s.hi[0] - s.lo[0], rise: 0,
    width: s.hi[2] - s.lo[2], th: s.hi[1] - s.lo[1], w0: (s.lo[3] + s.hi[3] + (out ? -TAPER : TAPER)) / 2, dw: out ? TAPER : -TAPER, hw };
};
/** The first house (w -2 to 3) and the second (w 3 to 7): a tower and a wing each; the first tower narrows from w 2.4 to 3, the second grows from 3 to 3.6. */
const T1 = tower(HOUSE1.tower, true), T2 = tower(HOUSE2.tower, false);
export const FIRST: Group = { slabs: [HOUSE1.wing], ramps: [T1] };
export const SECOND: Group = { slabs: [HOUSE2.wing], ramps: [T2] };
/** The same four pieces culled by place, one group on each flank of the core, so neither bound spans the core. */
const FLANKS: Group[] = [{ slabs: [HOUSE2.wing], ramps: [T1] }, { slabs: [HOUSE1.wing], ramps: [T2] }];

const onBalcony = (x: number, z: number): boolean => x >= BALCONY.lo[0] && x <= BALCONY.hi[0] && z >= BALCONY.lo[2] && z <= BALCONY.hi[2];

export const STATIONS: Station[] = [
  { name: 'The balcony', line: 'Pull the stake. Hold the bowl and tip it: which way does the house go on? Then slide there.',
    start: [-4.3, -5.5, W1], feet: BALCONY.hi[1], guide: [-1.8, BALCONY.hi[1] + 2.2, FLIGHT_T1.foot[2], W2],
    in: (p) => p[1] >= BALCONY.hi[1] - 1e-6 },
];

/** Hold the bowl and tip it ana: the far rim shows the other tower; let go, slide ana to the tower stair's w. */
const PATH: Part['path'] = [[1.5, { turn: true, slide: 1 }], [0.5, {}], [2.68, { slide: 1 }], [0.5, {}]];

const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
const v3 = (a: number[]): string => `vec3(${a.slice(0, 3).map(g).join(', ')})`;
const inside = (s: Slab): string => `all(greaterThan(s.p.xyz, ${v3(s.lo.map((l) => l - 0.01))})) && all(lessThan(s.p.xyz, ${v3(s.hi.map((h) => h + 0.01))}))`;
/** Which house a wall point belongs to (1, 2), and its top. */
const which = (n: number, ss: Slab[]): string => ss.map((s) => `    if (s.p.w >= ${g(s.lo[3])} && s.p.w <= ${g(s.hi[3])} && ${inside(s)}) { hs = ${g(n)}; top = ${g(s.hi[1])}; }
`).join('');
/** Each house's walls in rows of windows, some lit: the first's warm, the second's a deeper orange. */
const DRESS = `  if (s.kind == 1 && abs(s.n.y) < .5) {
    float hs = 0., top = 0.;
${which(1, [HOUSE1.tower, HOUSE1.wing])}${which(2, [HOUSE2.tower, HOUSE2.wing])}    vec2 c = vec2((abs(s.n.x) > .5 ? s.p.z : s.p.x) / 1.4, (s.p.y - 6.4) / 1.9), f = fract(c) - .5;
    if (hs > 0. && s.p.y > 6.4 && s.p.y < top - .8 && abs(f.x) < .19 && abs(f.y) < .25)
      col = fract(sin(dot(floor(c) + hs * 7.3, vec2(12.9898, 78.233))) * 43758.5453) > .45 ? (hs < 1.5 ? vec3(1., .82, .48) : vec3(1., .6, .28)) : col * .35;
  }
`;

export const SELVES: Part = {
  mark: 'selves',
  groups: FLANKS,
  stations: STATIONS,
  path: PATH,
  goal: (p, feet, bent) => !bent && feet >= BALCONY.hi[1] - 1e-6 && onBalcony(p[0], p[2]) && p[3] >= 5 && p[3] <= 5.4,
  dress: DRESS,
};
