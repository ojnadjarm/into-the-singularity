import { test } from 'node:test';
import assert from 'node:assert/strict';
import { CROOMS, KEY, TAKE, AHEAD, UP_W, cfree, cast, CastGame, CAST } from '../src/lost/demos/cast.ts';
import { idle, type Intent } from '../src/lost/game.ts';
import { walk } from '../src/lost/bot.ts';

type P3 = [number, number, number];
const STEP = 0.1;

/** Every x z w he can stand on from a start, walking and sliding alone (the gate shut). */
function reach(from: P3): P3[] {
  const key = (p: P3): string => p.map((c, i) => Math.round((c - from[i]) / STEP)).join(',');
  const seen = new Set([key(from)]), todo = [from], all = [from];
  while (todo.length) {
    const p = todo.pop()!;
    for (const ax of [0, 1, 2]) for (const s of [-STEP, STEP]) {
      const q = [...p] as P3;
      q[ax] += s;
      if (seen.has(key(q)) || !cfree(q[0], q[1], q[2], 0)) continue;
      seen.add(key(q));
      todo.push(q);
      all.push(q);
    }
  }
  return all;
}

test('cast: walking and sliding bring him under the key, never within his hand of it', () => {
  const all = reach(CROOMS[0].start);
  assert.ok(all.some(([, z, w]) => Math.abs(z + AHEAD - KEY[2]) < 0.2 && w < KEY[3]), 'he stands where the line falls under the key');
  assert.ok(all.some(([, z, w]) => z > 6 && w > UP_W), 'a slide takes him over the plug too');
  const near = Math.min(...all.map(([x, z, w]) => Math.hypot(x - KEY[0], z - KEY[2], w - KEY[3])));
  assert.ok(near > TAKE, `nearest ${near.toFixed(2)}`);
});

test('cast: the line stops at the key in its crack, else at the last w he could stand on before rock', () => {
  const [x] = CROOMS[0].start, z = KEY[2] - AHEAD;
  const up = cast(x, z, 1.5, 1, KEY);
  assert.ok(up.hit && up.end === KEY[3], 'the key');
  const none = cast(x, z, 1.5, 1, null);
  assert.ok(!none.hit && Math.abs(none.to - 1.75) < 0.03, `no key: ${none.to}`);
  assert.ok(none.end > KEY[3], 'the bare line runs on up the crack');
  const kata = cast(x, z, 1.5, -1, KEY);
  assert.ok(!kata.hit && Math.abs(kata.to - 1.25) < 0.03, 'kata: the corridor floor');
  const over = cast(x, 6.5, 1.5, 1, KEY);
  assert.ok(!over.hit && Math.abs(over.to - (UP_W + 0.75)) < 0.03, `up the shaft: ${over.to}`);
  for (let w = 1.25; w <= over.to; w += 0.01) assert.ok(cfree(x, 6.5, w, 0), 'every w on the way stands');
});

/** Hold an intent for some frames, asserting at each. */
function hold(g: CastGame, i: Partial<Intent>, n: number, each?: () => void): void {
  for (let k = 0; k < n; k++) { g.step({ ...idle(), ...i }, 1 / 30); each?.(); }
}

test('cast: a reel moves him only through air and only in w; a reeled key ends in his hand', () => {
  const g = new CastGame();
  const [x, z] = [g.cam.pos[0], KEY[2] - AHEAD];
  hold(g, { fwd: 1 }, Math.round((z - g.cam.pos[2]) / 2.4 * 30));
  g.cam.pos[2] = z;
  hold(g, { turn: true }, 40);
  hold(g, { turn: true, slide: 1 }, 2);
  hold(g, { turn: true }, 20);
  assert.ok(g.line?.hit, 'the line holds the key');
  hold(g, { turn: true, use: true }, 90);
  assert.ok(g.carried && !g.line, 'reeled in');
  const k = g.key(), p = g.cam.pos;
  assert.ok(Math.hypot(k[0] - p[0], k[2] - p[2]) < 0.8 && k[3] === p[3], 'in his hand, on his w');

  // the way over: walk to the shaft, cast ana, reel: x and z hold, every w stands
  hold(g, {}, 45);
  hold(g, { fwd: 1 }, Math.round((6.5 - g.cam.pos[2]) / 2.4 * 30));
  g.cam.pos[2] = 6.5;
  hold(g, { turn: true }, 40);
  hold(g, { turn: true, slide: 1 }, 20);
  const [x0, , z0] = g.cam.pos;
  hold(g, { turn: true, use: true }, 90, () => {
    const q = g.cam.pos;
    assert.ok(q[0] === x0 && q[2] === z0, 'never in x or z');
    assert.ok(cfree(q[0], q[2], q[3], 0), `in the air at w ${q[3]}`);
  });
  assert.ok(g.cam.pos[3] > UP_W + 0.5 && !g.line, `pulled up to w ${g.cam.pos[3]}`);
  assert.equal(x, x0);
});

test('cast: walking alone never changes w', () => {
  const g = new CastGame();
  let seed = 3;
  const rnd = (): number => ((seed = (seed * 16807) % 2147483647) / 2147483647);
  const w = g.cam.pos[3];
  for (let k = 0; k < 600; k++) {
    g.step({ ...idle(), fwd: rnd() * 2 - 1, strafe: rnd() * 2 - 1, yaw: rnd() - 0.5, pitch: rnd() * 0.2 - 0.1, turn: rnd() < 0.3, alt: rnd() < 0.1 }, 1 / 30);
    assert.equal(g.cam.pos[3], w);
  }
});

test('cast: the bot casts, reels and is out within 30 s, a cast and a reel in its first 15 s', () => {
  const g = new CastGame();
  let t = 0, cast15 = false, reel15 = false;
  walk(g, CAST.path, 1 / 30, () => {
    t += 1 / 30;
    if (t < 15 && g.line) cast15 = true;
    if (t < 15 && g.carried) reel15 = true;
  });
  assert.ok(cast15 && reel15, 'a cast and a reel before 15 s');
  assert.ok(g.out, `out: at ${g.cam.pos}`);
  assert.ok(t <= 30);
  assert.ok(CAST.built && CAST.d1 === 'keeps');
  console.log(`bot through cast and reel: ${t.toFixed(1)} s`);
});
