import { test } from 'node:test';
import assert from 'node:assert/strict';
import { idle, type Intent } from '../src/lost/game.ts';
import { walk } from '../src/lost/bot.ts';
import { REACH, ReachGame, XC, SHAFT_Z, LOW, HIGH, fits, pressed } from '../src/lost/demos/reach.ts';

// a fixed sequence, so every run samples the same points
let seed = 11;
const rnd = (): number => ((seed = (seed * 16807) % 2147483647) / 2147483647);

/** Hold one intent for some seconds. */
const hold = (g: ReachGame, secs: number, i: Partial<Intent>): void => walk(g, [[secs, i]]);

test('reach: a body of no length presses at most one plate, on every slice', () => {
  for (let i = 0; i < 20000; i++) {
    const x = XC - 1.5 + 3 * rnd(), z = 14 * rnd(), w = 6 * rnd();
    assert.ok(pressed(x, z, w, w).filter(Boolean).length <= 1, `at ${x} ${z} ${w}`);
  }
});

test('reach: stretched along the shaft from one plate\'s w to the other\'s, it presses both and the gate opens', () => {
  assert.deepEqual(pressed(XC, SHAFT_Z, LOW, HIGH), [true, true]);
  assert.ok(fits(XC, SHAFT_Z, LOW, HIGH, false), 'the shaft holds the whole stretched body');
  const g = new ReachGame();
  hold(g, 1.7, { fwd: 1 });
  assert.ok(!g.open);
  hold(g, 3, { slide: 1 });
  assert.ok(g.lit[0] && g.lit[1], `lit ${g.lit} at w ${g.cam.pos[3]} + ${g.len}`);
  hold(g, 1, {});
  assert.ok(g.open, 'the gate stands open');
  hold(g, 1, { alt: true });
  assert.equal(g.len, 0);
  assert.ok(g.open, 'and stays open once both were pressed together');
});

test('reach: a stretched body walks only where every slice it spans lets it by', () => {
  // beside the shaft his own slice is open, the slices up the shaft are rock
  assert.ok(fits(XC, SHAFT_Z + 1, LOW, LOW, false));
  assert.ok(!fits(XC, SHAFT_Z + 1, LOW, LOW + 1, false));
  const g = new ReachGame();
  hold(g, 1.7, { fwd: 1 });
  hold(g, 0.8, { slide: 1 });
  assert.ok(g.len > 0.5, `stretched ${g.len}`);
  const z = g.cam.pos[2];
  hold(g, 1, { fwd: 1 });
  assert.ok(g.cam.pos[2] < SHAFT_Z + 0.3, `stopped at z ${g.cam.pos[2]} (from ${z})`);
  // drawn back, the same walk goes on down his own slice
  hold(g, 0.1, { alt: true });
  hold(g, 0.6, { fwd: 1 });
  assert.ok(g.cam.pos[2] > SHAFT_Z + 0.8, `walks on to z ${g.cam.pos[2]}`);
  // and the stretch stops at rock: never past the shaft's top
  const h = new ReachGame();
  hold(h, 1.7, { fwd: 1 });
  hold(h, 6, { slide: 1 });
  assert.ok(fits(h.cam.pos[0], h.cam.pos[2], h.cam.pos[3], h.cam.pos[3] + h.len, false));
  assert.ok(h.cam.pos[3] + h.len < 4.6, `far end at ${h.cam.pos[3] + h.len}`);
});

test('reach: walking never changes either end\'s w; only stretch, gather and draw back do', () => {
  const g = new ReachGame();
  hold(g, 1.7, { fwd: 1 });
  hold(g, 1.2, { slide: 1 });
  for (let i = 0; i < 600; i++) {
    const w0 = g.cam.pos[3], w1 = w0 + g.len;
    g.step({ ...idle(), strafe: rnd() * 2 - 1, fwd: rnd() * 2 - 1, yaw: rnd() - 0.5, turn: rnd() < 0.3 }, 1 / 30);
    assert.equal(g.cam.pos[3], w0, 'his own end');
    assert.equal(g.cam.pos[3] + g.len, w1, 'the far end');
    assert.equal(g.cam.lift, 0, 'the look stays level');
  }
  const w1 = g.cam.pos[3] + g.len;
  g.step({ ...idle(), use: true }, 1 / 30);
  assert.ok(Math.abs(g.cam.pos[3] - w1) < 1e-9 && g.len === 0, 'gather: he is where the far end was');
});

test('reach: the bot\'s path ends out, within 30 s', () => {
  const g = REACH.make();
  assert.ok(REACH.built);
  walk(g, REACH.path);
  assert.ok(g.out, `out at ${g.cam.pos}`);
  assert.ok(REACH.path.reduce((t, [s]) => t + s, 0) <= 30);
});
