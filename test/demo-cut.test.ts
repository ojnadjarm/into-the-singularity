import { test } from 'node:test';
import assert from 'node:assert/strict';
import { XC, EYE, NEAR, ROCKS, CROOMS, EXIT_Z, SHADE, sliceD, crossing, seen, cutFree, CutGame, CUT } from '../src/lost/demos/cut.ts';
import { idle } from '../src/lost/game.ts';
import { walk } from '../src/lost/bot.ts';

const [, Z0, W0] = CROOMS[0].start;
const ANGLES = Array.from({ length: 360 }, (_, k) => (k + 0.5) * Math.PI / 360);

test('cut: its slice is a flat 3D cut through its eye, turning in z-w; it meets his along one z', () => {
  for (const th of ANGLES) {
    assert.ok(Math.abs(sliceD(EYE, th)) < 1e-9, 'through its eye');
    const zc = crossing(EYE, th, W0);
    for (const [x, y] of [[XC - 2, 0], [XC, 1.3], [XC + 2, 4]]) {
      assert.ok(Math.abs(sliceD([x, y, zc, W0], th)) < 1e-9, `on it at z ${zc}`);
      assert.ok(Math.abs(sliceD([x, y, zc + 0.5, W0], th)) > 0.49 * Math.sin(th), 'off it beside');
    }
  }
});

test('cut: in the two shadows of the rocks he is seen at no angle; between them, at some', () => {
  const never = (z: number): boolean => ANGLES.every((th) => !seen([XC, 1, z, W0], th));
  for (let z = Z0; z <= SHADE[0] - 0.05; z += 0.05) assert.ok(never(z), `near shadow, z ${z.toFixed(2)}`);
  for (let z = SHADE[0] + 0.05; z <= SHADE[1] - 0.05; z += 0.05) assert.ok(!never(z), `open floor, z ${z.toFixed(2)}`);
  for (let z = SHADE[1] + 0.05; z <= EXIT_Z + 0.5; z += 0.05) assert.ok(never(z), `far shadow, z ${z.toFixed(2)}`);
  // the shadow is narrower than the hall: beside it, at its edge, he is seen
  assert.ok(ANGLES.some((th) => seen([XC + 2, 1, SHADE[0] - 0.2, W0], th)), 'the band passes beside the shadow');
  assert.ok(NEAR > 0);
});

test('cut: the rocks are not in his reality: his slice walks through their z', () => {
  for (let z = Z0; z <= EXIT_Z; z += 0.05) assert.ok(cutFree(XC, z, W0), `free at z ${z.toFixed(2)}`);
  for (const r of ROCKS) {
    const z = (r[2] + r[3]) / 2, w = (r[4] + r[5]) / 2;
    assert.ok(!cutFree(XC, z, w), `rock at z ${z}, w ${w}`);
  }
});

test('cut: holding forward from the start he is caught and put back; the bot is never caught', () => {
  const g = new CutGame();
  let back = false;
  for (let k = 0; k < 6 * 30 && !g.caught; k++) {
    g.step({ ...idle(), fwd: 1 }, 1 / 30);
    if (g.caught) back = g.cam.pos[2] === Z0 && g.fade === 1;
  }
  assert.equal(g.caught, 1, 'caught crossing the open floor');
  assert.ok(back, 'back at the start, faded');
  const b = CUT.make();
  walk(b, CUT.path);
  assert.equal(b.caught, 0);
});

test('cut: walking never changes w', () => {
  const g = new CutGame();
  let seed = 7;
  const rnd = (): number => ((seed = (seed * 16807) % 2147483647) / 2147483647);
  const w = g.cam.pos[3];
  for (let k = 0; k < 600; k++) {
    g.step({ ...idle(), fwd: rnd() * 2 - 1, strafe: rnd() * 2 - 1, yaw: rnd() - 0.5, pitch: rnd() * 0.2 - 0.1, turn: rnd() < 0.3 }, 1 / 30);
    assert.equal(g.cam.pos[3], w);
  }
});

test('cut: the bot waits, dashes and is out within 30 s', () => {
  const g = CUT.make();
  let t = 0;
  walk(g, CUT.path, 1 / 30, () => { t += 1 / 30; });
  assert.ok(g.out, `out: at ${g.cam.pos}`);
  assert.ok(t <= 30 && CUT.built && CUT.d1 === 'keeps');
  console.log(`bot through its cut: ${t.toFixed(1)} s`);
});
