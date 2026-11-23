/** The tower stair and the lit door (T1858): T1 leans kata from the balcony to L1, T2 ana from L1 to L2 and the door in the core's face. */
import type { Flight, Slab } from '../stair.ts';
import type { Part, Station } from './part.ts';
import { BALCONY, CORE, ROCK, FLIGHT_T1, FLIGHT_T2, L1, L2, WB, W2 } from './plan.ts';

/** A flight's first 3 treads again on a wider window of w, so its foot is found from further off. */
const foot = (f: Flight): Flight => ({ ...f, n: 3, hw: 0.6 });
/** Where he stands on L1 after T1, and the door's middle on L2. */
const L1W = 3.2, DOOR = { x: (L2.lo[0] + L2.hi[0]) / 2, y: L2.hi[1], z: CORE.lo[2] };
const E = 1e-6;
/** The two lanes meet between the outer (T1) and the inner (T2). */
const LANES = (FLIGHT_T1.foot[2] + FLIGHT_T2.foot[2]) / 2;
const top = (s: Slab): number => s.hi[1];
/** Between the balcony and L1 over the terrace, past the houses' seam: the air a fall from a tower flight goes through. */
const column = (p: number[]): boolean => p[0] > BALCONY.hi[0] && p[0] < L1.lo[0] && p[2] >= BALCONY.lo[2] && p[2] <= BALCONY.hi[2] && p[1] > ROCK[2].hi[1] + E && p[3] > WB;

export const STATIONS: Station[] = [
  { name: 'The tower stair', line: 'Cold treads lean kata, warm ones ana. Stake at the foot, slide their way, climb.', start: [-4.3, -5.5, W2],
    feet: top(BALCONY), guide: [(L1.lo[0] + L1.hi[0]) / 2, top(L1) + 1.4, -5.5, L1W],
    in: (p) => p[1] < top(L1) - E && ((p[0] <= BALCONY.hi[0] && p[1] >= top(BALCONY) - E && p[3] >= W2 - 0.3) || (column(p) && p[2] < LANES)) },
  { name: 'The lit door', line: 'The door is lit above. Read the treads first, then stake and slide.', start: [(L1.lo[0] + L1.hi[0]) / 2, -5.5, L1W],
    feet: top(L1), guide: [DOOR.x, DOOR.y + 1.1, DOOR.z - 0.15, W2],
    in: (p) => p[3] > WB && ((p[1] >= top(L1) - E && p[2] >= BALCONY.lo[2] && p[2] <= BALCONY.hi[2]) || (column(p) && p[2] >= LANES)) },
];

const TURN = Math.PI / 30;
/** Turn to T1's foot, stake, slide kata 2, climb to L1, pull; turn, along L1 to T2's foot, stake, slide ana 2, climb to the door. */
const PATH: Part['path'] = [
  [1, { yaw: TURN }], [0.3, { strafe: 1 }], [0.43, { fwd: 1 }], [0.1, { use: true }], [0.3, {}], [1.66, { slide: -1 }], [0.5, {}],
  [3.2, { fwd: 1 }], [0.1, { use: true }], [0.7, {}],
  [1, { yaw: TURN }], [0.63, { strafe: 1 }], [0.29, { fwd: 1 }], [0.1, { use: true }], [0.3, {}], [1.66, { slide: 1 }], [0.5, {}],
  [3.4, { fwd: 1 }],
];

/** The door in the core's face over L2, warm light in it. */
const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
const DRESS = `  if (s.kind == 1 && s.n.z < -.5 && abs(s.p.z - (${g(DOOR.z)})) < .05 && abs(s.p.x - (${g(DOOR.x)})) < .55 && s.p.y > ${g(DOOR.y)} && s.p.y < ${g(DOOR.y + 2.1)}) col = vec3(1., .74, .38);
`;

export const TOWER: Part = {
  mark: 'tower',
  // each foot its own group: its three treads are read only near them
  groups: [{ flights: [FLIGHT_T1] }, { flights: [foot(FLIGHT_T1)] }, { slabs: [L1] }, { flights: [FLIGHT_T2] }, { flights: [foot(FLIGHT_T2)] }, { slabs: [L2] }],
  stations: STATIONS,
  path: PATH,
  goal: (p, feet) => feet >= top(L2) - E && p[0] >= L2.lo[0] && p[0] <= L2.hi[0] && p[2] >= L2.lo[2] && p[2] <= L2.hi[2],
  dress: DRESS,
};
