/** The mechanic demos (T1826): one module each in `demos/`, picked by `?m=<id>`, listed on the menu. */
import type { Game } from './game.ts';
import type { Place } from './shader.ts';
import type { Move } from './bot.ts';
import { SLANT, SPATH, SPLACE, SlantGame } from './slant.ts';
import { STAKE } from './demos/stake.ts';
import { BOWL } from './demos/bowl.ts';
import { REACH } from './demos/reach.ts';
import { CAST } from './demos/cast.ts';
import { FRAME } from './demos/frame.ts';
import { SHARD } from './demos/shard.ts';
import { CUT } from './demos/cut.ts';
import { BEND } from './demos/bend.ts';
import { OPEN } from './demos/open.ts';
import { STEPS } from './demos/steps.ts';
import { STAKEP, BOWLP, OPENP } from './demos/painted.ts';

export interface Demo {
  /** `?m=<id>`. */
  id: string;
  name: string;
  /** What he does, one line: the menu. */
  does: string;
  d1: 'keeps' | 'bends';
  /** False: a stub; the menu says "not built yet". */
  built: boolean;
  /** Off the menu. */
  hidden?: boolean;
  /** The legend's word per key; a key left out is not shown. */
  keys: { slide?: string; turn?: string; use?: string; alt?: string };
  make: () => Game;
  place: Place;
  /** The bot's way to the goal, 30 s of game time at most. */
  path: Move[];
  /** Named moments of `path`, in seconds. */
  marks?: Record<string, number>;
}

/** A demo not built yet: the slant room, every line "Not built yet.". */
// a function declaration: the stubs call it while this module is still loading
export function stub(id: string, name: string, does: string, d1: Demo['d1']): Demo {
  const rooms = SLANT.rooms.map((r) => ({ ...r, name, line: 'Not built yet.' }));
  const make = (): Game => { const g = new SlantGame(); g.world = { ...SLANT, rooms }; return g; };
  return { id, name, does, d1, built: false, keys: { slide: 'slide', turn: 'turn' }, make, place: SPLACE, path: SPATH };
}

export const DEMOS: Demo[] = [STAKE, BOWL, REACH, CAST, FRAME, SHARD, CUT, BEND, OPEN, STEPS, STAKEP, BOWLP, OPENP];

export const demo = (id: string | null): Demo | undefined => DEMOS.find((d) => d.id === id);
