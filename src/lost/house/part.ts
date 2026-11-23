/** A part of the house's route (T1856): its matter, its stations, the bot's way through it, its goal. */
import type { V4 } from '../../math4.ts';
import type { Room } from '../level.ts';
import type { Group } from '../stair.ts';
import type { Move } from '../bot.ts';

/** A station: its line, where he is put back (start, feet), the light at its goal, the points it holds (x, his feet, z, w). */
export interface Station extends Room { feet: number; guide: V4; in: (p: V4) => boolean }

export interface Part {
  /** Its moment in `Demo.marks`. */
  mark: string;
  groups: Group[];
  stations: Station[];
  /** From the end of the part before to its own end. */
  path: Move[];
  goal?: (pos: V4, feet: number, staked: boolean) => boolean;
  /** Its own GLSL for `Place.dress`. */
  dress?: string;
}
