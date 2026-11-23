import { test } from 'node:test';
import assert from 'node:assert/strict';
import { idle, type Intent } from '../src/lost/game.ts';
import { walk } from '../src/lost/bot.ts';
import type { V4 } from '../src/math4.ts';
import { type Bent, flat, bowl, stands, joined, march } from '../src/lost/bend.ts';
import { BOWL, BowlGame, XC, START, ALCOVE_W, ALCOVE_H, GOLD, EYE, KMAX, bair } from '../src/lost/demos/bowl.ts';

// a fixed sequence, so every run samples the same points
let seed = 7;
const rnd = (): number => ((seed = (seed * 16807) % 2147483647) / 2147483647);

/** Hold one intent for some seconds. */
const hold = (g: BowlGame, secs: number, i: Partial<Intent>): void => walk(g, [[secs, i]]);
const [SX, SZ, SW] = START;
/** The straight way from his start to a lamp is air on the slice s, and s holds the lamp's alcove there. */
const shows = (s: Bent, l: V4): boolean => joined(bair, s, [SX, SZ], [l[0], l[2]]) && Math.abs(s(l[0], l[2]) - l[3]) < ALCOVE_H;
/** The bends from his start, ana (dir 1) or kata (-1), at most KMAX, that show a lamp's alcove. */
const opening = (l: V4, dir: number): number[] => Array.from({ length: 41 }, (_, i) => dir * KMAX * i / 40).filter((k) => shows(bowl(SX, SZ, SW, k), l));

test('bowl: level, from the start the far wall shows the empty alcove only', () => {
  assert.equal(SW, ALCOVE_W[1], 'he starts on the empty alcove\'s w');
  assert.ok(joined(bair, flat(SW), [SX, SZ], [XC, GOLD[2]]), 'the way straight ahead runs into the empty alcove');
  const t = march(bair, flat(SW), 0, [SX, 1.6, SZ, SW], [0, 0, 1]);
  assert.ok(SZ + t > 10.5, `the look ahead ends at the alcove's back, z ${SZ + t}`);
  // the gold's and the eye's alcoves are rock on his level slice, on the whole far wall
  for (const l of [GOLD, EYE]) assert.ok(!shows(flat(SW), l), `${l} not on his slice`);
  for (let i = 0; i < 2000; i++) {
    const x = XC - 2 + 4 * rnd(), z = 9.2 + 1.7 * rnd();
    if (bair([x, 1, z, SW]) >= 0) assert.ok(Math.abs(x - XC) < 1, `air at ${x} ${z} is the empty alcove`);
  }
});

test('bowl: a bend ana shows the gold\'s alcove, one kata the cold eye\'s, both within KMAX', () => {
  const ana = opening(GOLD, 1), kata = opening(EYE, -1);
  assert.ok(ana.length > 0, 'some bend ana joins him to the gold');
  assert.ok(kata.length > 0, 'some bend kata joins him to the cold eye');
  assert.ok(Math.max(...ana) <= KMAX && Math.min(...kata) >= -KMAX);
  for (const k of ana) assert.ok(!shows(bowl(SX, SZ, SW, k), EYE), `the ana bend ${k} never shows the eye`);
  // and the game's tip, as the bot holds it, lands in that window
  const g = new BowlGame();
  hold(g, BOWL.path[0][0], BOWL.path[0][1]);
  assert.ok(kata.some((k) => Math.abs(k - g.k) < 0.011), `the bot's kata tip ${g.k}`);
});

test('bowl: held and tipped, he never moves; walking with the bowl held never changes w (D1)', () => {
  const g = new BowlGame(), p0 = [...g.cam.pos];
  hold(g, 0.5, { turn: true, slide: 1 });
  assert.ok(g.k > 0.15, `tipped ana ${g.k}`);
  hold(g, 1.5, { turn: true, slide: -1 });
  assert.ok(g.k < -0.3 && g.k >= -KMAX, `tipped kata ${g.k}, never past KMAX`);
  hold(g, 0.5, { turn: true });
  assert.deepEqual(g.cam.pos, p0, 'his x, z and w are where they were');
  assert.equal(g.cam.lift, 0, 'the look stays level');
  for (let i = 0; i < 600; i++) {
    const w0 = g.cam.pos[3];
    g.step({ ...idle(), strafe: rnd() * 2 - 1, fwd: rnd() * 2 - 1, yaw: rnd() - 0.5, turn: true, slide: rnd() < 0.3 ? rnd() * 2 - 1 : 0 }, 1 / 30);
    assert.equal(g.cam.pos[3], w0, 'walking with the bowl held');
  }
  assert.ok(g.cam.pos[2] !== p0[2] || g.cam.pos[0] !== p0[0], 'he walked');
  hold(g, 2, {});
  assert.equal(g.k, 0, 'released, it is level again');
});

test('bowl: left in place, walking rides it, and he stops at rock on it', () => {
  const g = new BowlGame();
  hold(g, 1.2, { turn: true, slide: 1 });
  assert.equal(g.k, KMAX);
  hold(g, 0.1, { turn: true, alt: true });
  assert.ok(g.stay, 'G leaves it');
  hold(g, 1, {});
  assert.equal(g.k, KMAX, 'left, it does not ease level');
  hold(g, 5, { fwd: 1 });
  const [x, , z, w] = g.cam.pos, s = g.slice();
  assert.ok(Math.abs(w - s(x, z)) < 1e-12, `w ${w} is the bowl's at his x z, ${s(x, z)}`);
  assert.ok(w > SW + 1.5, `the walk carried him ana: ${SW} -> ${w}`);
  assert.ok(stands(bair, s, x, z) && !stands(bair, s, x, z + 0.1), `stopped at rock at z ${z}`);
  assert.ok(!g.out && z < 9, 'short of the alcoves: the bend is too steep for them');
  // G again picks it up: he keeps his w, and with R let go it eases level
  hold(g, 0.1, { alt: true });
  assert.ok(!g.stay);
  hold(g, 2, {});
  assert.equal(g.k, 0);
  assert.equal(g.cam.pos[3], w);
  // a gentler bend left in place carries him up into the gold's alcove
  const h = new BowlGame();
  hold(h, 0.6, { turn: true, slide: 1 });
  hold(h, 0.1, { turn: true, alt: true });
  hold(h, 6, { fwd: 1 });
  assert.ok(h.out, `out at ${h.cam.pos}`);
});

test('bowl: walking into the cold eye\'s alcove puts him back at the start', () => {
  const g = new BowlGame();
  hold(g, 1.65, { slide: -1 });
  assert.ok(Math.abs(g.cam.pos[3] - EYE[3]) < 0.1, `on the eye's w ${g.cam.pos[3]}`);
  for (let i = 0; i < 180 && !g.caught; i++) g.step({ ...idle(), fwd: 1 }, 1 / 30);
  assert.equal(g.caught, 1);
  assert.deepEqual(g.cam.pos.filter((_, i) => i !== 1), [SX, SZ, SW]);
  assert.ok(!g.out && g.k === 0 && !g.stay);
});

test('bowl: the bot\'s path ends out, within 30 s, never caught', () => {
  const g = BOWL.make() as BowlGame;
  assert.ok(BOWL.built);
  walk(g, BOWL.path);
  assert.ok(g.out, `out at ${g.cam.pos}`);
  assert.equal(g.caught, 0);
  assert.ok(BOWL.path.reduce((t, [s]) => t + s, 0) <= 30);
});
