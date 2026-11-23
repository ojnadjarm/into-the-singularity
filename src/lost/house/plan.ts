/** The house in numbers (T1850 plan): one source for his body and his eye; x across the front, y up, z into the house, w hidden. */
import { type Slab, type Flight, type Ramp, ALLW } from '../stair.ts';

/** One ruler for every flight: 16 treads 0.4 deep and 0.25 high, each LEAN further in w and there within HW of its own w. */
export const TREADS = 16, RUN = 0.4, RISE = 0.25, LEAN = 0.125, HW = 0.3;
/** The stake's reach: one flight long. */
export const R = TREADS * RUN;
/** The steepest bend a stake's slide makes, and the bowl's. */
export const STAKE_K = 0.5, BOWL_K = 0.4;
/** A walked step over a drop deeper than this is refused. */
export const DROP = 1.2;
/** Stations along w: where he lands, where flight A sets him on the balcony, where the two houses meet, the tower stair's foot. */
export const W0 = 0, W1 = 2, WB = 3, W2 = 5.2;
/** He starts on the slip, 15 from the core, looking up 20 degrees. */
export const START = { x: 0, z: -19, w: W0, pitch: 0.35 };

const slab = (x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, w0 = ALLW[0], w1 = ALLW[1]): Slab => ({ lo: [x0, y0, z0, w0], hi: [x1, y1, z1, w1] });
const tread = { n: TREADS, run: RUN, rise: RISE, width: 1.4, th: 0.3, hw: HW };

/** The air: one box, no vault. */
export const AIR = slab(-60, 60, 0, 60, -60, 60);
/** The rock in three tiers, from under the sea. */
export const ROCK: Slab[] = [slab(-11, 11, -1, 2.6, -11.5, 8), slab(-9, 9, -1, 4.6, -8.5, 7), slab(-7, 7, -1, 6, -7, 6)];
/** The slip out of the sea and the stage it reaches. */
export const SLIP: Ramp = { foot: [0, 0, -20.5], axis: 'z+', len: 2, rise: 0.5, width: 3, th: 0.5, w0: 0, dw: 0, hw: ALLW[1] };
export const STAGE = slab(-2, 2, -1, 0.5, -18.5, -15.8);
/** The rock steps from the stage to the terrace (the top tier before the core), the same tread on every w. */
export const ROCK_STEPS: Flight = { ...tread, foot: [0, 0.5, -15.8], axis: 'z+', n: 22, width: 1.6, w0: 0, dw: 0, hw: ALLW[1] };
export const CORE = slab(-5.2, 5.2, 6, 22, -4, 4);
/** Flight A up the core's face, the inner lane: treads -0.14 to 1.74 (ana). */
export const FLIGHT_A: Flight = { ...tread, foot: [3.2, 6, -4.7], axis: 'x-', w0: -0.2, dw: LEAN };
export const BALCONY = slab(-5.4, -3.2, 9.7, 10, -7, -4);
/** Flight T1 from the balcony, the outer lane: treads 5.14 down to 3.26 (kata), each there within 0.53 of its w: its first 3 show on every w from 5 to 5.4. */
export const FLIGHT_T1: Flight = { ...tread, foot: [-3.2, 10, -6.2], axis: 'x+', w0: 5.2, dw: -LEAN, hw: 0.53 };
export const L1 = slab(3.2, 5.2, 13.7, 14, -7, -4, 2.3, 4.3);
/** Flight T2 over A, the inner lane: treads 3.24 to 5.12 (ana), each there within 0.6 of its w: its first 3 show on every w from 2.9 to 3.4. */
export const FLIGHT_T2: Flight = { ...tread, foot: [3.2, 14, -4.7], axis: 'x-', w0: 3.18, dw: LEAN, hw: 0.6 };
/** Landing L2, the lit door. */
export const L2 = slab(-5.2, -3.2, 17.7, 18, -5.4, -4, 4.1, 6.1);
/** The first house (w -2 to 3) and the second (w 3 to 7): a tower and a wing each. */
export const HOUSE1 = { tower: slab(-9.3, -5.3, 4.6, 24, -3, 1, -2, 3), wing: slab(5.2, 9, 4.6, 11, -3, 3, -2, 3) };
export const HOUSE2 = { tower: slab(5.2, 9, 4.6, 27, -3.6, 0.2, 3, 7), wing: slab(-9.6, -5.2, 4.6, 17, -2.5, 3.5, 3, 7) };
