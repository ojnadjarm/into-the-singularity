import { test } from 'node:test';
import assert from 'node:assert/strict';
import { type V4, sub, len } from '../src/math4.ts';
import { P } from '../src/synth.ts';
import { BOXES, HALL, GALLERY_Z, BODY, CORBEL, LAMPS, air } from '../src/lost/level.ts';
import { Creature, BONES, RADII, JOINTS, LEGS, LEG, ARM, G0, G1, REACH, HOME, SIGHT, SIGHT_T, sections, bend, inSlice, sdCreature, rad } from '../src/lost/creature.ts';
import { Game, type Frame } from '../src/lost/game.ts';
import { PATHS, walk, type Move } from '../src/lost/bot.ts';
import { Score } from '../src/lost/score.ts';
import { pieces } from './pieces.ts';

/** Runs that put it through its poses: the scripted hall, a catch, a long watch from the gallery, a chase along the nave. */
const RUNS: Move[][] = [
  PATHS[HALL],
  [[0.6, { strafe: -1 }], [3.5, { fwd: 1 }], [20, {}]],
  [[0.6, { strafe: -1 }], [14, {}], [3, { slide: 1 }], [3, { slide: -1 }], [1.3, { turn: 1 }], [4, {}]],
  [[0.6, { strafe: -1 }], [2, { fwd: 1 }], [3, { slide: 1 }], [4, { fwd: 1 }], [6, { slide: -1 }], [3, { fwd: -1 }], [8, {}]],
];
/** Every frame of every run. */
function poses(each: (g: Game) => void): void {
  for (const run of RUNS) { const g = new Game(HALL); walk(g, run, 1 / 30, () => each(g)); }
}

test('the skeleton: 60 joints, 59 bones, one tree', () => {
  assert.equal(JOINTS, 60);
  assert.equal(RADII.length, JOINTS);
  assert.equal(BONES.length, JOINTS - 1);
  const seen = new Set([G0]);
  for (let pass = 0; pass < BONES.length; pass++) for (const [a, b] of BONES) if (seen.has(a)) seen.add(b);
  assert.equal(seen.size, JOINTS, 'a joint hangs from nothing');
});

test('every bone keeps its 4D length in every pose', () => {
  let n = 0;
  poses((g) => {
    const J = g.creature.joints;
    for (const [a, b, l] of BONES) {
      assert.ok(J[a].every(Number.isFinite) && J[b].every(Number.isFinite));
      assert.ok(Math.abs(len(sub(J[a], J[b])) - l) < 1e-9, `bone ${a}-${b} is ${len(sub(J[a], J[b]))}, not ${l}`);
    }
    n++;
  });
  assert.ok(n > 2000);
});

test('two bones bend in whatever plane their pole gives, w included, and keep both lengths', () => {
  const a: V4 = [0, 2, 0, 0], [mid, end] = bend(a, [0.3, 0, 0.2, 1.1], 1.2, 2.7, [0, 1, 0, 0.8]);
  assert.ok(Math.abs(len(sub(mid, a)) - 1.2) < 1e-12 && Math.abs(len(sub(end, mid)) - 2.7) < 1e-12);
  assert.ok(Math.abs(mid[3]) > 0.3, 'the knee did not leave the slice');
  const [, far] = bend(a, [0, 2, 9, 0], 1.2, 2.7, [0, 1, 0, 0]);
  assert.ok(len(sub(far, a)) < 3.9, 'a foot out of reach is pulled in');
});

test('its joints bend in planes that hold w: knees, elbows and neck leave his slice', () => {
  const J = new Creature().joints, w = HOME[3];
  const knees = Array.from({ length: LEGS }, (_, i) => J[LEG + 2 * i][3] - w);
  assert.equal(knees.filter((k) => Math.abs(k) > 0.4).length, LEGS, `every knee stands off its slice: ${knees}`);
  assert.ok(Math.abs(J[19][3] - w) > 0.5 && Math.abs(J[21][3] - w) > 0.5, 'the elbows point along w');
  // hunting him through w, its head and its heading turn into w
  const g = new Game(HALL);
  walk(g, [[0.6, { strafe: -1 }], [1.5, {}]]);
  assert.ok(g.creature.hunting && g.creature.gaze[3] > 0.3, 'it does not look for him along w');
  assert.ok(g.creature.phi > 0.3, 'it has not turned toward him in the z w plane');
  assert.ok(Math.abs(g.creature.joints[G1][3] - g.creature.joints[G0][3]) > 0.2, 'its spine does not lean into w');
});

test('the gait: a 4D walker needs four feet down, and it always has them', () => {
  let steps = 0;
  poses((g) => {
    const down = g.creature.down.filter(Boolean).length, J = g.creature.joints;
    assert.ok(down >= 4, `${down} feet down`);
    g.creature.down.forEach((d, i) => { if (d) assert.ok(J[LEG + 2 * i + 1][1] < 0.2, 'a standing foot is off the floor'); });
    if (down < LEGS) steps++;
  });
  assert.ok(steps > 100, 'it never lifted a foot');
});

test('nothing of it reaches REACH along w, in any pose', () => {
  let far = 0;
  poses((g) => g.creature.joints.forEach((j, i) => { far = Math.max(far, Math.abs(j[3] - g.pres[3]) + RADII[i]); }));
  assert.ok(far < REACH && far > 1, `it reaches ${far} along w`);
});

test('cross-sections: the piece count changes with w as the skeleton predicts', () => {
  const g = new Game(HALL);
  walk(g, [[0.6, { strafe: -1 }], [2.5, {}]]);
  const counts = new Set<number>();
  let checked = 0;
  for (const J of [new Creature().joints, g.creature.joints]) for (let d = -REACH; d <= REACH + 1e-9; d += 0.3) {
    const w = J[G0][3] + d, n = sections(J, w);
    // skip the offsets where a piece is just being born or joined: the grid cannot tell there
    if (sections(J, w - 0.05) !== n || sections(J, w + 0.05) !== n) continue;
    assert.equal(pieces(J, w), n, `at ${d.toFixed(2)} from it`);
    counts.add(n);
    checked++;
  }
  assert.ok(checked >= 12, `only ${checked} slices checked`);
  assert.ok(counts.has(0) && counts.size >= 4 && Math.max(...counts) >= 4, `counts seen: ${[...counts]}`);
});

test('the gallery is safe: whatever he does south of the screen, it cannot reach him', () => {
  const g = new Game(HALL);
  const roam: Move[] = [[1.2, { strafe: -1 }], [0.3, { fwd: 1 }], [14, {}], [1, { slide: 1 }], [6, {}], [3, { strafe: 1 }], [1.3, { slide: -1 }],
    [1, { fwd: -1 }], [3, { strafe: -1 }], [1.3, { turn: 1 }], [6, {}], [1.3, { turn: -1 }], [2, { fwd: 1 }], [10, {}]];
  let north = 0, held = 0;
  walk(g, roam, 1 / 30, () => {
    north = Math.max(north, g.cam.pos[2]);
    if (Math.abs(g.cam.pos[3] - g.pres[3]) < 0.3) held++;
  });
  assert.equal(g.caught, 0);
  assert.ok(north <= GALLERY_Z - BODY + 1e-9 && north > GALLERY_Z - 0.4, `he stood at z ${north}`);
  assert.ok(held > 300, 'it never stood in his slice while he watched');
});

test('its voice comes through w: heard while his slice is still empty, silent out of the hall', () => {
  const g = new Game(HALL), score = new Score();
  let voiced = 0, feet = 0;
  walk(g, [[0.6, { strafe: -1 }], [3, {}]], 1 / 30, () => {
    const fr = g.frame(), unseen = Math.abs(fr.dw) > REACH, m = score.step(fr, false, 1 / 30);
    if (unseen && m.cues.includes('voice')) voiced++;
    if (unseen && m.cues.includes('foot')) feet++;
  });
  assert.ok(voiced >= 1 && feet >= 3, `voice ${voiced}, feet ${feet}`);
  const far = { ...new Game(HALL).frame(), dw: REACH + 0.8, ds: 3, events: ['voice'] } as Frame;
  const loud = new Score().step(far, false, 1 / 30).pings.filter((p) => !p.n);
  assert.ok(loud.length === 2 && loud.every((p) => p.g > 0.05 && p.f === p.f2 && p.f < 400), 'its call is two fixed low notes');
  const none = new Score().step({ ...far, room: 0 }, false, 1 / 30);
  assert.equal(none.pings.length, 0);
  assert.equal(none.p[P.body + 1], 0);
});

test('gothic form: pointed vaults, all above his head; the floor plan he walks is the plain box', () => {
  for (const b of BOXES) {
    assert.ok(b.ys - (b.rib ? CORBEL : 0) >= 1.7, 'a vault or a rib starts under his head');
    assert.ok(b.e.some((e) => e >= 0), 'a room without a vault');
    for (let k = 0; k < 60; k++) {
      // in and just round the box, at body height: air exactly where the plain boxes have air
      const r = (i: number): number => b.c[i] + (b.h[i] + 0.3) * (((k * [0.37, 0, 0.61, 0.83][i]) % 2) - 1);
      const p: V4 = [r(0), 0.2 + 1.4 * ((k * 0.29) % 1), r(2), r(3)];
      const plain = Math.max(...BOXES.map((o) => Math.min(...[0, 2, 3].map((i) => o.h[i] - Math.abs(p[i] - o.c[i])))));
      if (Math.abs(plain) > 1e-6) assert.equal(air(p) > 0, plain > 0, `the vault changes the walker's space at ${p}`);
    }
  }
  // the cell: the crown is higher than the springing by more than half the span (pointed, not round)
  assert.ok(air([0, 6.1, 2, 1.2]) > 0 && air([0, 6.3, 2, 1.2]) < 0, 'the crown of the cell is not at 6.2');
  assert.ok(air([1.99, 3.6, 2, 1.2]) < 0 && air([1.99, 3.15, 2, 1.2]) > 0, 'the arch does not spring from the wall at 3.2');
  // a rib stands out of the vault on odd z, above his head only
  assert.ok(air([0, 6.15, 2, 1.2]) > 0 && air([0, 6.15, 3, 1.2]) < 0);
  assert.equal(air([1.95, 1.5, 3, 1.2]), air([1.95, 1.5, 2, 1.2]));
});

test('the vault is 4D: its crown comes down as he nears the wall he cannot see', () => {
  const crown = (w: number): number => { let y = 3; while (air([0, y, 2, w]) > 0) y += 0.01; return y; };
  assert.ok(crown(1.2) > crown(2) + 0.5 && crown(2) > crown(2.3) + 0.5, `${crown(1.2)} ${crown(2)} ${crown(2.3)}`);
});

test('gas jets are points in 4D: every one burns in the air', () => {
  for (const l of LAMPS) assert.ok(air(l) > 0.1, `a jet in the rock: ${l}`);
});

test('the first sighting: once, as it nears his slice, it stands dead still, then comes on', () => {
  const g = new Game(HALL);
  let still = 0, sights = 0, last = g.creature.act, at = g.pres;
  walk(g, [[0.6, { strafe: -1 }], [16, {}]], 1 / 30, () => {
    if (g.creature.act === 'sight') {
      if (last !== 'sight') sights++;
      else { assert.ok(len(sub(g.pres, at)) < 1e-9, 'it moved while it stared'); still++; }
      assert.ok(Math.abs(g.cam.pos[3] - g.pres[3]) < SIGHT);
    }
    last = g.creature.act; at = g.pres;
  });
  assert.equal(sights, 1);
  assert.ok(Math.abs(still / 30 - SIGHT_T) < 0.1, `it stared for ${still} frames`);
  assert.ok(Math.abs(g.cam.pos[3] - g.pres[3]) < 0.01, 'it never came on');
});

test('he leaves its slice: it stands where it lost him, listens, and feels for him along w with one hand', () => {
  const g = new Game(HALL);
  walk(g, [[0.6, { strafe: -1 }], [14, {}], [8, { slide: 1 }]]);
  assert.ok(Math.abs(g.cam.pos[3] - g.pres[3]) > REACH && !g.creature.hunting);
  const at = g.pres, hand: V4[] = [];
  g.frame();
  walk(g, [[8, {}]], 1 / 30, () => {
    assert.ok(len(sub(g.pres, at)) < 1e-9, 'it walked with nothing to follow');
    hand.push(g.creature.joints[ARM + 3]);
  });
  const breaths = g.frame().events.filter((e) => e === 'breath').length;
  assert.ok(breaths >= 2, `${breaths} breaths in 8 s`);
  const toHim = Math.sign(g.cam.pos[3] - at[3]), late = hand.slice(60);
  assert.ok(late.every((h) => (h[3] - at[3]) * toHim > 0.8), 'its hand is not out along w, his way');
  assert.ok(Math.max(...late.map((h) => len(sub(h, late[0])))) > 0.3, 'the hand does not feel about');
});

test('the bones the renderer is given for his slice are all that the slice holds, in every pose', () => {
  let checked = 0, frame = 0;
  poses((g) => {
    if (frame++ % 6) return;
    const J = g.creature.joints, pos = g.cam.pos, a = g.cam.basis().a, s = inSlice(J, pos, a);
    assert.ok(s.n <= BONES.length && s.hn <= 2 * BONES.length && s.parts === s.spheres.length / 5);
    for (const j of J) {
      // each joint, dropped into his slice
      const d = (j[3] - pos[3]) * a[3] + (j[0] - pos[0]) * a[0] + (j[1] - pos[1]) * a[1] + (j[2] - pos[2]) * a[2];
      const q = j.map((v, i) => v - a[i] * d) as V4, full = sdCreature(q, J);
      if (full > 0.02) continue;
      let best = 1e9;
      for (let k = 0; k < s.n; k++) {
        const A = s.a.slice(4 * k, 4 * k + 4) as V4, ba = sub(s.b.slice(4 * k, 4 * k + 4) as V4, A), pa = sub(q, A);
        const h = Math.min(1, Math.max(0, (pa[0] * ba[0] + pa[1] * ba[1] + pa[2] * ba[2] + pa[3] * ba[3]) / len(ba) ** 2));
        best = Math.min(best, len(pa.map((v, i) => v - ba[i] * h) as V4) - rad(s.p[4 * k + 3], h));
        assert.ok(s.spheres.some((_, i) => i % 5 === 0 && len(sub(A, s.spheres.slice(i, i + 4) as V4)) < s.spheres[i + 4]), 'a bone outside every sphere');
      }
      assert.ok(Math.abs(best - full) < 1e-9, `a bone his slice holds was left out: ${best} against ${full}`);
      checked++;
    }
  });
  assert.ok(checked > 2000, `only ${checked} points checked`);
});
