import { test } from 'node:test';
import assert from 'node:assert/strict';
import { idle, type Intent, WALK, SLIDE } from '../src/lost/game.ts';
import { walk } from '../src/lost/bot.ts';
import { flat, tent, slope, joined } from '../src/lost/bend.ts';
import { STAKE, StakeGame, XC, WALL_Z0, WALL_Z1, MOUTH_W, FAR_W, R, KMAX, START, sair } from '../src/lost/demos/stake.ts';

// a fixed sequence, so every run samples the same points
let seed = 11;
const rnd = (): number => ((seed = (seed * 16807) % 2147483647) / 2147483647);

/** Hold one intent for some seconds. */
const hold = (g: StakeGame, secs: number, i: Partial<Intent>): void => walk(g, [[secs, i]]);
/** One frame with F down, then one with it up: drive or pull the stake. */
const press = (g: StakeGame): void => { hold(g, 1 / 30, { use: true }); hold(g, 1 / 30, {}); };
/** Points in the first and the second chamber, on the room's middle line. */
const A: [number, number] = [XC, WALL_Z0 - 1], B: [number, number] = [XC, WALL_Z1 + 1];

test('stake: on no level slice is there a way through: the bore is a pocket shorter than 2 on each', () => {
  for (let w = 0.5; w <= 5.5; w += 0.01) {
    assert.ok(!joined(sair, flat(w), A, B), `level w ${w} joins the chambers`);
    // the runs of air inside the wall, along the room's middle at his height
    let run = 0, longest = 0;
    for (let z = WALL_Z0; z <= WALL_Z1; z += 0.005) {
      run = sair([XC, 1, z, w]) >= 0 ? run + 0.005 : 0;
      longest = Math.max(longest, run);
    }
    assert.ok(longest < 2, `a pocket ${longest.toFixed(2)} long at w ${w}`);
  }
});

test('stake: staked at the mouth and slid to the far end\'s w, the straight way is air, and the bot walks it', () => {
  assert.ok(joined(sair, tent(FAR_W, XC, WALL_Z0, MOUTH_W, R), A, B), 'the bend joins the chambers');
  const g = STAKE.make() as StakeGame;
  let through = false;
  walk(g, STAKE.path, 1 / 30, () => { if (g.stake && g.cam.pos[2] > WALL_Z1) through = true; });
  assert.ok(through, 'he crossed the wall on his bend');
});

test('stake: on his bend w follows the slice step by step (D1 bent), his floor speed is WALK over hypot(1, slope)', () => {
  const g = new StakeGame();
  walk(g, STAKE.path.slice(0, 4));
  assert.ok(g.stake, 'staked');
  const s = g.slice(), dt = 1 / 30;
  let steps = 0;
  while (g.cam.pos[2] < WALL_Z1) {
    const [x0, , z0, w0] = g.cam.pos, k = slope(s, x0, z0);
    g.step({ ...idle(), fwd: 1 }, dt);
    const [x, , z, w] = g.cam.pos;
    assert.ok(Math.abs(w - s(x, z)) < 1e-12, `w ${w} is the slice's ${s(x, z)} at z ${z}`);
    assert.ok(w > w0, `walking carried him ana at z ${z}`);
    const got = Math.hypot(x - x0, z - z0), want = WALK * dt / Math.hypot(1, k);
    assert.ok(Math.abs(got - want) < 1e-9, `floor speed ${got / dt} at slope ${k}, want ${want / dt}`);
    assert.ok(++steps < 300, 'stuck on the bend');
  }
  assert.ok(Math.abs(g.cam.pos[3] - FAR_W) < 0.3, `at the far end's w: ${g.cam.pos[3]}`);
});

test('stake: no stake driven, walking never changes w, and a slide moves him as in the pilot', () => {
  const g = new StakeGame();
  for (let i = 0; i < 600; i++) {
    const w0 = g.cam.pos[3];
    g.step({ ...idle(), strafe: rnd() * 2 - 1, fwd: rnd() * 2 - 1, yaw: rnd() - 0.5 }, 1 / 30);
    assert.equal(g.cam.pos[3], w0);
  }
  g.place(0);
  hold(g, 1, { slide: 1 });
  assert.ok(Math.abs(g.cam.pos[3] - (START[2] + SLIDE)) < 1e-9, `slid to ${g.cam.pos[3]}`);
  assert.equal(g.stake, null);
});

test('stake: standing on the stake, a slide moves only the rest of his reality; F again pulls it, level on his w', () => {
  const g = new StakeGame();
  press(g);
  const p0 = [...g.cam.pos];
  assert.deepEqual(g.stake, p0);
  hold(g, 1.5, { slide: 1 });
  assert.deepEqual(g.cam.pos, p0, 'he stays where he stood');
  assert.ok(Math.abs(g.wb - (p0[3] + 1.5 * SLIDE)) < 0.03, `the rest slid ana to ${g.wb}`);
  hold(g, 1, { fwd: 1 });
  const w = g.cam.pos[3];
  assert.ok(w > p0[3], 'walking off the stake carries him along the bend');
  press(g);
  assert.equal(g.stake, null);
  assert.equal(g.cam.pos[3], w, 'pulled, he keeps his w');
  assert.equal(g.slice()(XC + 1.5, 9), w, 'and his reality is level on it');
});

test('stake: a slide is held to a bend of slope 1 at most', () => {
  for (const dir of [1, -1]) {
    const g = new StakeGame();
    walk(g, STAKE.path.slice(0, 3));
    hold(g, 12, { slide: dir });
    const sw = g.stake![3];
    assert.ok(Math.abs(g.wb - sw) <= R * KMAX + 1e-9, `wb ${g.wb} from ${sw}`);
    const s = g.slice();
    for (let i = 0; i < 500; i++) {
      const x = XC - 2 + 4 * rnd(), z = 12 * rnd();
      assert.ok(slope(s, x, z) <= KMAX + 1e-6, `slope ${slope(s, x, z)} at ${x} ${z}`);
    }
  }
});

test('stake: the bot\'s path ends out, within 30 s, never caught', () => {
  const g = STAKE.make() as StakeGame;
  assert.ok(STAKE.built);
  walk(g, STAKE.path);
  assert.ok(g.out, `out at ${g.cam.pos}`);
  assert.equal(g.caught, 0);
  assert.ok(STAKE.path.reduce((t, [s]) => t + s, 0) <= 30);
});
