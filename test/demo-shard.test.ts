import { test } from 'node:test';
import assert from 'node:assert/strict';
import type { V4 } from '../src/math4.ts';
import { idle, type Intent } from '../src/lost/game.ts';
import { walk } from '../src/lost/bot.ts';
import { SHARD, ShardGame, COMB, LOCKS, GATES, SC, cutPoly, sameCut, field, stopZ } from '../src/lost/demos/shard.ts';

// a fixed sequence, so every run samples the same points
let seed = 7;
const rnd = (): number => ((seed = (seed * 16807) % 2147483647) / 2147483647);

test('shard: the comb cut at the three locks gives one bar, two and three', () => {
  const n = LOCKS.map((l) => cutPoly(COMB, l.ang, l.push).length);
  assert.deepEqual([...n].sort(), [1, 2, 3]);
  for (let a = 0; a < 3; a++) for (let b = 0; b < 3; b++) {
    assert.equal(sameCut(cutPoly(COMB, LOCKS[a].ang, LOCKS[a].push), cutPoly(COMB, LOCKS[b].ang, LOCKS[b].push)), a === b);
  }
});

test('shard: its field is a 4D distance bound and his slice cuts it exactly on cutPoly\'s bars', () => {
  for (let k = 0; k < 40; k++) {
    const g = new ShardGame();
    g.ang = (rnd() - 0.5) * Math.PI;
    g.push = (rnd() - 0.5) * 3;
    g.step({ ...idle(), yaw: (rnd() - 0.5) * 0.5 }, 1 / 30);
    const h = g.held(), f = (p: V4): number => field(p, h);
    // Lipschitz 1 between pairs of points about the thing
    for (let i = 0; i < 400; i++) {
      const a: V4 = [0, 1, 2, 3].map((j) => h.c[j] + (rnd() - 0.5) * 1.6) as V4;
      const b: V4 = a.map((v) => v + (rnd() - 0.5) * 0.3) as V4;
      assert.ok(Math.abs(f(a) - f(b)) <= Math.hypot(...a.map((v, j) => v - b[j])) + 1e-9, `at ${a} ${b}`);
    }
    // along his right through the thing's middle, on his own w: solid exactly on the bars
    const bars = cutPoly(COMB, g.ang, g.push);
    for (let i = 0; i <= 400; i++) {
      const u = -0.7 + 1.4 * i / 400, X = u / SC;
      if (bars.some(([a, b]) => Math.abs(X - a) < 1e-3 || Math.abs(X - b) < 1e-3)) continue;
      const p: V4 = [h.c[0] + h.r[0] * u, h.c[1], h.c[2] + h.r[1] * u, g.cam.pos[3]];
      assert.equal(f(p) < 0, bars.some(([a, b]) => X > a && X < b), `ang ${g.ang} push ${g.push} at ${X}`);
    }
  }
});

/** A game stood before gate k, holding the cut of lock j. */
function at(k: number, j: number): ShardGame {
  const g = new ShardGame(k);
  g.cam.pos = [g.cam.pos[0], g.cam.pos[1], stopZ(k) - 0.1, g.cam.pos[3]];
  g.ang = LOCKS[j].ang;
  g.push = LOCKS[j].push;
  walk(g, [[1.5, {}]]);
  return g;
}

test('shard: a gate opens only on its own cut, not on the two others\'', () => {
  for (let k = 0; k < 3; k++) for (let j = 0; j < 3; j++) assert.equal(at(k, j).sink[k] > 0, j === k, `gate ${k}, cut ${j}`);
  // shut, it stops him; open, he walks through
  const g = at(0, 1);
  walk(g, [[1, { fwd: 1 }]]);
  assert.ok(g.cam.pos[2] < GATES[0], `stopped at ${g.cam.pos[2]}`);
  const h = at(0, 0);
  walk(h, [[1, { fwd: 1 }]]);
  assert.ok(h.cam.pos[2] > GATES[0], `through to ${h.cam.pos[2]}`);
});

test('shard: Q E push it, R held turns it; his own w never changes on the bot\'s path', () => {
  const g = new ShardGame(), p0 = g.push;
  walk(g, [[0.5, { slide: 1 }]]);
  assert.ok(g.push > p0 && g.ang === 0);
  walk(g, [[0.5, { slide: -1, turn: true }]]);
  assert.ok(g.ang < 0 && g.cam.lift === 0, 'turns the thing, not his look');
  const h = SHARD.make(), w = h.cam.pos[3];
  walk(h, SHARD.path, 1 / 30, () => assert.equal(h.cam.pos[3], w));
});

test('shard: the bot\'s path ends out, within 30 s', () => {
  const g = SHARD.make();
  assert.ok(SHARD.built);
  walk(g, SHARD.path);
  assert.ok(g.out, `out at ${g.cam.pos}`);
  assert.ok(SHARD.path.reduce((t, [s]) => t + s, 0) <= 30);
});
