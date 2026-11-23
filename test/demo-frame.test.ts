import { test } from 'node:test';
import assert from 'node:assert/strict';
import { idle, type Intent } from '../src/lost/game.ts';
import { walk } from '../src/lost/bot.ts';
import { FRAME, FrameGame, frameOpen, START, ARM, DIAL_MAX, LOW_W, HIGH_W, SHAFT_Z, GOLD } from '../src/lost/demos/frame.ts';

// a fixed sequence, so every run samples the same points
let seed = 11;
const rnd = (): number => ((seed = (seed * 16807) % 2147483647) / 2147483647);

/** Hold one intent for some seconds. */
const hold = (g: FrameGame, secs: number, i: Partial<Intent>): void => walk(g, [[secs, i]]);
const [SX, SZ, SW] = START;
const within = (v: number, [a, b]: number[]): boolean => v >= a && v <= b;

test('frame: the step is open only at the shaft, with the dial on the other corridor', () => {
  let opens = 0;
  for (const w of [1.5, 4.1]) for (const f of [[0, 1], [0, -1], [1, 0], [-1, 0]] as [number, number][])
    for (let z = 0.3; z < 11.5; z += 0.05) for (let d = -DIAL_MAX; d <= DIAL_MAX + 1e-9; d += 0.05) {
      if (!frameOpen(SX, z, w, f, d)) continue;
      opens++;
      const zf = z + f[1] * ARM;
      assert.ok(within(zf, SHAFT_Z), `the frame at z ${zf} is in the shaft`);
      assert.ok(within(w + d, [LOW_W[0], HIGH_W[1]]) && !within(w + d, w < 3 ? LOW_W : HIGH_W), `w ${w} + dial ${d} is up or down the shaft, off his corridor`);
    }
  assert.ok(opens > 0, 'some spot opens');
  // from the start's w, facing on, a dial onto the high corridor opens, and from the high corridor one back down
  assert.ok(frameOpen(SX, 3.6, SW, [0, 1], 2.6), 'one arm short of the shaft, dial 2.6');
  assert.ok(frameOpen(SX, 5.6, 4.1, [0, -1], -2.6), 'from the high way, facing back, dial -2.6');
  assert.ok(!frameOpen(SX, 2, SW, [0, 1], 2.6), 'short of it: rock between');
  assert.ok(!frameOpen(SX, 3.6, SW, [0, 1], DIAL_MAX), 'a dial past the high way: rock');
  assert.ok(!frameOpen(SX, 3.6, SW, [0, 1], 0.3), 'a dial within his own corridor: no step');
});

test('frame: an open step lands him one arm ahead on w + dial; a closed one leaves him', () => {
  const g = new FrameGame();
  hold(g, 0.1, { use: true });
  assert.ok(g.raised, 'F raises it');
  hold(g, 2, { slide: 1 });
  const d = g.dial;
  assert.ok(Math.abs(d - 2.4) < 0.05, `the dial turned, ${d}`);
  assert.equal(g.cam.pos[3], SW, 'raised, Q and E turn the dial, not him');
  // closed here: nothing moves
  const p0 = [...g.cam.pos];
  assert.ok(!g.open());
  hold(g, 0.1, { alt: true });
  assert.deepEqual(g.cam.pos, p0, 'a closed step leaves him');
  // carried to the shaft it opens
  for (let i = 0; i < 90 && !g.open(); i++) g.step({ ...idle(), fwd: 0.5 }, 1 / 30);
  assert.ok(g.open(), `open at z ${g.cam.pos[2]}`);
  const p1 = [...g.cam.pos];
  hold(g, 0.1, { alt: true });
  const p = g.cam.pos;
  assert.ok(Math.abs(p[2] - (p1[2] + ARM)) < 1e-9 && Math.abs(p[0] - p1[0]) < 1e-9, `one arm ahead: ${p1} -> ${p}`);
  assert.ok(Math.abs(p[3] - (SW + d)) < 1e-9, `on w + dial: ${p[3]}`);
  assert.ok(!g.raised && g.dial === 0, 'through it, the frame is lowered and its dial at 0');
});

test('frame: walking never changes w, the frame lowered or raised (D1)', () => {
  for (const raise of [false, true]) {
    const g = new FrameGame();
    if (raise) { hold(g, 0.1, { use: true }); hold(g, 1, { slide: 1 }); }
    for (let i = 0; i < 900; i++) {
      const w0 = g.cam.pos[3];
      g.step({ ...idle(), strafe: rnd() * 2 - 1, fwd: rnd() * 2 - 1, yaw: rnd() - 0.5, turn: rnd() < 0.3, slide: raise && rnd() < 0.3 ? rnd() * 2 - 1 : 0 }, 1 / 30);
      assert.equal(g.cam.pos[3], w0, `walking, the frame ${raise ? 'raised' : 'lowered'}`);
      assert.equal(g.cam.lift, 0, 'the look is off');
    }
    assert.equal(g.raised, raise);
    assert.ok(Math.abs(g.dial) <= DIAL_MAX);
  }
});

test('frame: the cold eye\'s corridor puts him back at the start', () => {
  const g = new FrameGame();
  for (let i = 0; i < 240 && !g.caught; i++) g.step({ ...idle(), fwd: 1 }, 1 / 30);
  assert.equal(g.caught, 1);
  assert.deepEqual(g.cam.pos.filter((_, i) => i !== 1), [SX, SZ, SW]);
  assert.ok(!g.out && !g.raised);
});

test('frame: the bot\'s path ends out by the gold, within 30 s, never caught', () => {
  const g = FRAME.make() as FrameGame;
  assert.ok(FRAME.built && FRAME.d1 === 'bends');
  walk(g, FRAME.path);
  assert.ok(g.out, `out at ${g.cam.pos}`);
  assert.equal(g.caught, 0);
  assert.ok(Math.abs(g.cam.pos[3] - GOLD[3]) < 0.5);
  assert.ok(FRAME.path.reduce((t, [s]) => t + s, 0) <= 30);
});
