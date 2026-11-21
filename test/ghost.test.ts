import { test } from 'node:test';
import assert from 'node:assert/strict';
import { type V4, add, scale } from '../src/math4.ts';
import { Game, idle, SLIDE, type Intent } from '../src/lost/game.ts';
import { HALL, air } from '../src/lost/level.ts';
import { GHOST_ALWAYS, GHOST_CREATURE, GHOST_FAR, GHOST_OUT, STEPS, ghostEase, ghostPos, ghostBones } from '../src/lost/ghost.ts';

const DT = 1 / 30;
const hold = (g: Game, secs: number, i: Partial<Intent> = {}): void => {
  for (let t = 0; t < secs - 1e-9; t += DT) g.step({ ...idle(), ...i }, DT);
};

test('ghosts: 0 at rest, 1 while sliding or holding the look, 0 again 1 s after', () => {
  const g = new Game(0);
  hold(g, 1);
  assert.equal(g.frame().ghost, 0);
  for (const i of [{ slide: 1 }, { slide: -1 }, { turn: true }]) {
    hold(g, 0.2, i);
    assert.equal(g.frame().ghost, 1, JSON.stringify(i));
    hold(g, 0.5);
    assert.ok(g.ghost > 0.4 && g.ghost < 0.6, `half way out: ${g.ghost}`);
    hold(g, 0.5);
    assert.ok(g.ghost < 1e-9, `gone 1 s after: ${g.ghost}`);
  }
  assert.equal(GHOST_OUT, 1);
});

/** The field along his view rays from `pos` with the frame's basis, on a grid of pixels and distances. */
function sample(pos: V4, fr: ReturnType<Game['frame']>): number[] {
  const out: number[] = [];
  for (const x of [-0.8, 0, 0.8]) for (const y of [-0.5, 0, 0.5]) for (const t of [0.5, 1.5, 3, 6]) {
    const rd = add(add(scale(fr.r, x), scale(fr.u, y)), scale(fr.f, 1.3));
    out.push(air(add(pos, scale(rd, t))));
  }
  return out;
}

test('ghosts: the ghost at step s is his slice after sliding by s, level or turned, ana and kata', () => {
  // the cell ana, level and turned; two rooms kata, at its far end (as its path slides)
  for (const [room, g0, turned, fwd] of [[0, 0, false, 0], [0, 0, true, 0], [2, 2, false, 1.8]] as const) {
    const a = new Game(room), b = new Game(room);
    for (const g of [a, b]) { hold(g, fwd, { fwd: 1 }); if (turned) hold(g, 1.6, { turn: true }); }
    const fa = a.frame(), s = STEPS[g0];
    hold(b, Math.abs(s) / SLIDE, { slide: Math.sign(s), turn: turned });
    const fb = b.frame(), gp = ghostPos(fa.pos, g0);
    for (let i = 0; i < 4; i++) {
      assert.ok(Math.abs(gp[i] - fb.pos[i]) < 1e-9, `room ${room} ${turned ? 'turned' : 'level'}: ghost ${gp} vs slid ${fb.pos}`);
      for (const k of ['r', 'u', 'f'] as const) assert.ok(Math.abs(fa[k][i] - fb[k][i]) < 1e-9);
    }
    const ga = sample(gp, fa), gb = sample(fb.pos, fb);
    ga.forEach((v, i) => assert.ok(Math.abs(v - gb[i]) < 1e-9, `field ${v} vs ${gb[i]}`));
    assert.ok(new Set(ga.map((v) => v.toFixed(3))).size > 3, 'the samples see the level');
  }
});

test('ghosts: the two constants, always on and the creature included, work', () => {
  assert.equal(GHOST_ALWAYS, false);
  assert.equal(GHOST_CREATURE, true);
  const g = new Game(0);
  g.ghostAlways = true;
  hold(g, 1);
  assert.equal(g.ghost, 1);
  assert.equal(ghostEase(0, false, 1, true), 1);
  assert.equal(ghostEase(1, false, 1, false), 0);
  // the hall: it comes into his slice, seen from the gallery
  const h = new Game(HALL);
  hold(h, 0.6, { strafe: -1 });
  hold(h, 0.8, { fwd: -1 });
  hold(h, 12.7);
  const fr = h.frame(), on = ghostBones(fr), off = ghostBones(fr, false);
  assert.ok(on.n > 0 && on.mask.some((m) => m !== 0), `the near ghosts hold it: ${on.n} bones`);
  assert.ok(on.radii.some((r) => r > 0));
  assert.equal(off.n, 0);
  assert.deepEqual(off.mask, [0, 0, 0, 0, 0, 0, 0, 0]);
  assert.deepEqual(ghostBones(fr), on);
});

test('ghosts (T1806): sliding shows only the side he moves toward, the held look one each side, the far ones off', () => {
  assert.equal(GHOST_FAR, false);
  const g = new Game(0);
  hold(g, 0.2, { slide: 1 });
  assert.deepEqual([g.ana, g.kata, g.frame().ghost], [1, 0, 1]);
  hold(g, 0.2, { slide: -1 });
  assert.ok(g.kata === 1 && g.ana < 1, `toward kata: ana ${g.ana} fading`);
  hold(g, 1);
  hold(g, 0.2, { turn: true });
  assert.deepEqual([g.ana, g.kata], [1, 1]);
  // sliding while he holds the look: still only the side he moves toward comes in
  const h = new Game(0);
  hold(h, 0.2, { turn: true, slide: 1 });
  assert.deepEqual([h.ana, h.kata], [1, 0]);
  hold(h, 1);
  assert.ok(Math.max(h.ana, h.kata, h.ghost) < 1e-9, 'gone 1 s after');
});
