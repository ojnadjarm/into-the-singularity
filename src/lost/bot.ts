/** One scripted way through each room, from its start: the tests walk it, the capture films it. */
import { type Intent, idle, Game } from './game.ts';

/** Seconds, then what he holds. */
export type Move = [number, Partial<Intent>];

const TURN_T = 1.3;

export const PATHS: Move[][] = [
  // the cell: look through w, the wall ends; slide ana past its end, walk on
  [[TURN_T, { turn: true }], [TURN_T, {}], [1.4, { slide: 1 }], [3.9, { fwd: 1 }]],
  // the fold: look, the cell is a corridor along w; slide along it while looking, back to level, leave
  [[TURN_T, { turn: true }], [4.3, { turn: true, slide: 1 }], [TURN_T, {}], [1.6, { fwd: 1 }]],
  // two rooms: to the far end, slide kata, back to the same spot, out by the door that was not there
  [[1.8, { fwd: 1 }], [2.4, { slide: -1 }], [2.2, { fwd: -1 }], [2, { strafe: -1 }]],
  // the hall: leave its slice before it fills his, walk through where it is
  [[0.55, { strafe: -1 }], [1.8, { fwd: 1, slide: 1 }], [5.6, { fwd: 1 }]],
  // the way out: look and slide kata down the corridor, past the wall that ends in w, back to the door's w
  [[TURN_T, { turn: true }], [4.3, { turn: true, slide: -1 }], [TURN_T, {}], [2.2, { fwd: 1 }],
    [1.5, { slide: 1 }], [1.9, { fwd: 1 }], [1.7, { slide: -1 }], [1.2, { fwd: 1 }]],
];

/** Walk a path on a game; `each` sees every frame. */
export function walk(g: Game, path: Move[], dt = 1 / 30, each?: () => void): void {
  for (const [secs, hold] of path) {
    const i = { ...idle(), ...hold };
    for (let t = 0; t < secs - 1e-9; t += dt) { g.step(i, dt); each?.(); }
  }
}
