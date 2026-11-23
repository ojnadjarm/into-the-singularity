/** The House on the Stack (T1850): `?house`, its parts in a row; the front is built (T1856), the rest are stubs. */
import type { Demo } from '../demos.ts';
import type { Part } from './part.ts';
import { FRONT } from './front.ts';
import { SELVES } from './selves.ts';
import { TOWER } from './tower.ts';
import { HouseGame } from './game.ts';
import { hplace } from './look.ts';

export const PARTS: Part[] = [FRONT, SELVES, TOWER];

const secs = (ps: Part[]): number => ps.reduce((t, p) => t + p.path.reduce((u, [s]) => u + s, 0), 0);

export const house = (plain: boolean): Demo => ({
  id: 'house', name: 'The House on the Stack', does: 'Climb a house whose stairs are whole only through w', d1: 'bends', built: true,
  keys: { slide: 'slide', turn: 'hold: the bowl, Q E tip it', use: 'drive / pull the stake' }, make: () => new HouseGame(), place: hplace(plain),
  path: PARTS.flatMap((p) => p.path), marks: Object.fromEntries(PARTS.map((p, i) => [p.mark, secs(PARTS.slice(0, i))])),
});
