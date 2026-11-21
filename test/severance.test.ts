import { test } from 'node:test';
import assert from 'node:assert/strict';
import { type V4, sub, len } from '../src/math4.ts';
import { HALL, air } from '../src/lost/level.ts';
import { Creature, BONES, RADII, FAT, G0, HEAD, HEART, HOME, REACH, FEEL, DEN_Z, sdBone, sideOf, walled } from '../src/lost/creature.ts';
import { Game } from '../src/lost/game.ts';
import { walk } from '../src/lost/bot.ts';
import { pieces } from './pieces.ts';

/** Flood fill of its body in 4D from its root, on a grid of step h: which joints the fill reaches. `cut` leaves one bone out. */
function reached(J: V4[], cut = -1, h = 0.03): boolean[] {
  const side = sideOf(J), o = J[G0], N = 256;
  const bones = BONES.map(([a, b], k) => ({ a: J[a], b: J[b], k, r: Math.max(RADII[a], RADII[b]) * 1.4 * FAT })).filter((b) => b.k !== cut);
  const inside = (c: number[]): boolean => {
    const p = c.map((v, i) => o[i] + v * h) as V4;
    return bones.some((b) => p.every((v, i) => v > Math.min(b.a[i], b.b[i]) - b.r && v < Math.max(b.a[i], b.b[i]) + b.r) && sdBone(p, b.a, b.b, b.k, side) < 0);
  };
  const key = (c: number[]): number => c.reduce((s, v) => s * N + v + N / 2, 0);
  const seen = new Set([key([0, 0, 0, 0])]), todo = [[0, 0, 0, 0]];
  while (todo.length) {
    const c = todo.pop()!;
    for (let ax = 0; ax < 4; ax++) for (const s of [-1, 1]) {
      const q = [...c];
      q[ax] += s;
      if (seen.has(key(q)) || !inside(q)) continue;
      seen.add(key(q));
      todo.push(q);
    }
  }
  return J.map((j) => seen.has(key(j.map((v, i) => Math.round((v - o[i]) / h)))));
}

test('one body: a flood fill in 4D from its root reaches every joint, while his slice holds loose pieces', () => {
  const g = new Game(HALL);
  walk(g, [[0.6, { strafe: -1 }], [14, {}]]);
  for (const J of [new Creature().joints, g.creature.joints]) {
    const got = reached(J);
    assert.ok(got.every(Boolean), `joints the body does not reach: ${got.flatMap((r, i) => (r ? [] : [i]))}`);
  }
  // the fill can tell: without the stalk it hangs on, the heart is cut off
  const J = new Creature().joints, cut = reached(J, BONES.findIndex(([, b]) => b === HEART));
  assert.ok(!cut[HEART] && !cut[HEART + 1] && cut[HEAD]);
});

test('Severance: when it stands in his slice he sees 7 to 11 pieces; at its body one to three', () => {
  const g = new Game(HALL);
  walk(g, [[0.6, { strafe: -1 }], [12, {}]]);
  for (let i = 0; i < 4; i++) {
    walk(g, [[2.3, {}]]);
    const J = g.creature.joints, w = g.cam.pos[3], n = pieces(J, w);
    assert.ok(Math.abs(w - g.pres[3]) < 0.01);
    assert.ok(n >= 7 && n <= 11, `${n} pieces in his slice`);
    const mass = pieces(J, J[G0][3]);
    assert.ok(mass >= 1 && mass <= 3, `${mass} pieces where its body is`);
  }
});

/** He lets it find him from the gallery, leaves its slice, crosses the nave and stands in the cell north of it, at `w`. */
function toCell(w: number): Game {
  const g = new Game(HALL);
  walk(g, [[0.55, { strafe: -1 }]]);
  while (!g.creature.met) walk(g, [[0.1, {}]]);
  walk(g, [[1.65, { slide: 1 }], [7.2, { fwd: 1 }]]);
  assert.equal(g.room, HALL + 1);
  assert.equal(g.caught, 0);
  assert.ok(Math.abs(g.cam.pos[3] - g.pres[3]) > REACH, 'he did not leave its slice');
  while (g.cam.pos[3] > w) walk(g, [[0.1, { slide: -1 }]]);
  // a closed room in his slice: rock on all four sides
  const [x, , z] = g.cam.pos;
  assert.ok(g.cam.pos[2] < DEN_Z + 0.5);
  for (const p of [[x - 1.4, z], [x + 1.4, z], [x, 26.8], [x, 29.6]]) assert.ok(air([p[0], 1, p[1], g.cam.pos[3]]) < 0, 'the cell is open in his slice');
  return g;
}

test('a god in his slice: a closed room does not hide him; it comes round through w and has him', () => {
  const g = toCell(3.5);
  assert.ok(Math.abs(g.cam.pos[3] - g.pres[3]) < REACH);
  walk(g, [[60, {}]]);
  assert.ok(g.caught >= 1, `the room saved him: it stands at ${g.pres}, he at ${g.cam.pos}`);
});

test('an animal in 4D: deeper in the same cell the door is out of its reach along w, rock on every slice it spans, and he is hidden', () => {
  const g = toCell(2.6);
  assert.ok(Math.abs(g.cam.pos[3] - g.pres[3]) < 1, 'he is not in its slice');
  assert.ok(walled(g.creature.joints[HEAD], [g.cam.pos[0], 1.2, g.cam.pos[2], g.cam.pos[3]]));
  walk(g, [[60, {}]], 1 / 30, () => assert.ok(!g.creature.hunting));
  assert.equal(g.caught, 0);
});
test('walls: one slice of rock is looked round, a wall across all it spans is not', () => {
  const a: V4 = [0, 1, 0, 0], b: V4 = [0, 1, 4, 0];
  const slab = (span: number) => (p: V4): number => (Math.abs(p[2] - 2) < 0.5 && Math.abs(p[3]) < span ? -1 : 1);
  assert.ok(!walled(a, b, slab(0.5)));
  assert.ok(walled(a, b, slab(REACH + 0.1)));
});

test('it faces one way: lost, it does not find him behind its head, and does where its head points or by touch', () => {
  const far = 4;
  const lost = (): Creature => {
    const c = new Creature();
    for (let i = 0; i < 300; i++) c.step([HOME[0], 1.2, HOME[2] - 3, HOME[3] + 0.5], true, 1 / 30);
    for (let i = 0; i < 30; i++) c.step([HOME[0], 1.2, HOME[2] - 3, HOME[3] + 3 * REACH], true, 1 / 30);
    assert.ok(c.met && !c.hunting);
    return c;
  };
  const at = (c: Creature, d: number): V4 => [c.pos[0], 1.2, c.joints[HEAD][2] + d * Math.sign(c.gaze[2] || 1), c.pos[3] + 0.2];
  const behind = lost();
  for (let i = 0; i < 300; i++) { behind.step(at(behind, -far), true, 1 / 30); assert.ok(!behind.hunting, 'it found him behind its head'); }
  const ahead = lost();
  let found = false;
  for (let i = 0; i < 400 && !found; i++) { ahead.step(at(ahead, far), true, 1 / 30); found = ahead.hunting; }
  assert.ok(found, 'it never saw him before its beak');
  const close = lost(), back = at(close, -1);
  assert.ok(len(sub(back, close.joints[HEAD])) < FEEL);
  close.step(back, true, 1 / 30);
  assert.ok(close.hunting, 'it did not feel him at its back');
});
