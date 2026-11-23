/** The front (T1856): the slip, the rock and its steps, the terrace, the core and its door, flight A that stops in the air, the balcony. */
import type { Part, Station } from './part.ts';
import { ROCK, SLIP, STAGE, ROCK_STEPS, CORE, FLIGHT_A, BALCONY, START, W0, W1 } from './plan.ts';

/** The terrace's front edge, a little down the rock steps: behind it is the broken stair's station. */
const TOP_Z = ROCK[2].lo[2] - 0.2;

export const STATIONS: Station[] = [
  { name: 'The landing', line: 'A house on a rock. Climb to its door.', start: [START.x, START.z, START.w],
    feet: SLIP.rise * (START.z - SLIP.foot[2]) / SLIP.len, guide: [0, 7.4, CORE.lo[2] - 0.3, W0], in: (p) => p[2] < TOP_Z },
  { name: 'The broken stair', line: 'The stair stops in the air. Drive a stake at its foot, then slide until it is whole.', start: [3.8, -6.6, W0],
    feet: ROCK[2].hi[1], guide: [-4.3, BALCONY.hi[1] + 1.4, -5.5, W1], in: (p) => p[2] >= TOP_Z },
];

const UP = 0.35 / 18;
/** Look at the house, up the rock to the terrace, along to A's foot, face it; drive the stake, slide ana until it is whole, up it, step in, pull the stake. */
const PATH: Part['path'] = [
  [0.8, {}], [0.6, { fwd: 1, pitch: -UP }], [4.6, { fwd: 1 }], [1.3, { strafe: 1 }], [0.75, { fwd: 1 }],
  [0.5, { yaw: -Math.PI / 30 }], [0.05, { fwd: 1 }], [0.1, { use: true }], [0.3, {}], [1.66, { slide: 1 }], [0.5, {}],
  [3.15, { fwd: 1 }], [0.33, { strafe: -1 }], [0.1, { use: true }], [0.7, {}],
];

/** The door in the core's face, its frame lit. */
const DRESS = `  if (s.kind == 1 && s.n.z < -.5 && abs(s.p.z + ${-CORE.lo[2]}.) < .05 && abs(s.p.x) < .6 && s.p.y < 8.) col = abs(s.p.x) > .5 || s.p.y > 7.9 ? vec3(1., .78, .42) : vec3(.12, .08, .05);
`;

export const FRONT: Part = {
  mark: 'front',
  groups: [{ ramps: [SLIP], slabs: [STAGE] }, { slabs: ROCK }, { flights: [ROCK_STEPS] }, { slabs: [CORE] }, { flights: [FLIGHT_A] }, { slabs: [BALCONY] }],
  stations: STATIONS,
  path: PATH,
  goal: (p, feet, staked) => !staked && feet >= BALCONY.hi[1] - 1e-6 && p[0] >= BALCONY.lo[0] && p[0] <= BALCONY.hi[0] && p[2] >= BALCONY.lo[2] && p[2] <= BALCONY.hi[2],
  dress: DRESS,
};
