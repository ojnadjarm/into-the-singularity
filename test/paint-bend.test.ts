import { test } from 'node:test';
import assert from 'node:assert/strict';
import type { V4 } from '../src/math4.ts';
import { idle } from '../src/lost/game.ts';
import { SETTLE, PPLACE, PaintGame, anchorSrc, anchorOf, normalAt } from '../src/lost/paint.ts';
import { frag, ghostFrag } from '../src/lost/shader.ts';
import { sair } from '../src/lost/slant.ts';
import { flat, bowl, march } from '../src/lost/bend.ts';
import { R } from '../src/lost/demos/stake.ts';
import { STAKEP, BOWLP, OPENP, StakepGame, BowlpGame } from '../src/lost/demos/painted.ts';

const dt = 1 / 60;
/** A number's value at time t from its history (linear between steps, the first before them). */
function at(h: [number, number][], t: number): number {
  if (t <= h[0][0]) return h[0][1];
  for (let i = 1; i < h.length; i++) if (h[i][0] >= t) return h[i - 1][1] + (h[i][1] - h[i - 1][1]) * (t - h[i - 1][0]) / (h[i][0] - h[i - 1][0]);
  return h[h.length - 1][1];
}

/** A stake driven where he stands, the rest slid ana for 0.5 s, then still for 1 s: per step the time, the frame, the two slices at the stake and 6 away. */
function staked(): { t: number; m: number[]; lag: number; n: [number, number]; o: [number, number] }[] {
  const g = new StakepGame();
  g.step({ ...idle(), use: true }, dt);
  g.step(idle(), dt);
  assert.ok(g.stake, 'the stake is driven');
  const [sx, , sz] = g.stake!, out = [];
  let t = 0;
  for (let i = 0; i < 90; i++) {
    g.step({ ...idle(), slide: i < 30 ? 1 : 0 }, dt);
    t += dt;
    const fr = g.frame(), s = g.slice(), w = g.was();
    out.push({ t, m: fr.m!, lag: fr.lag!, n: [s(sx, sz), s(sx, sz + R)] as [number, number], o: [w(sx, sz), w(sx, sz + R)] as [number, number] });
  }
  return out;
}

test('paint-bend a: the old slice in uM is the slice SETTLE before, at every step; 1 s after the slide it is the slice now, lag 0', () => {
  const st = staked(), first: [number, number][] = [[0, st[0].m[3]]], sw = [...first], wb: [number, number][] = [[0, st[0].m[3]]];
  for (const { t, m } of st) { sw.push([t, m[3]]); wb.push([t, m[4]]); }
  for (const { t, m } of st) {
    assert.ok(Math.abs(m[8] - at(sw, t - SETTLE)) < 1e-9, `stake's w at ${t.toFixed(3)}: ${m[8]} vs ${at(sw, t - SETTLE)}`);
    assert.ok(Math.abs(m[9] - at(wb, t - SETTLE)) < 1e-9, `rest's w at ${t.toFixed(3)}: ${m[9]} vs ${at(wb, t - SETTLE)}`);
  }
  const moved = st[29].m[4] - st[0].m[4];
  assert.ok(moved > 0.4, `the rest slid ${moved}`);
  assert.ok(st.slice(0, 30).some((s) => s.lag > 0.1), 'sliding, the far part is wet');
  const end = st[st.length - 1];
  assert.equal(end.m[8], end.m[3]);
  assert.equal(end.m[9], end.m[4]);
  assert.equal(end.lag, 0);
});

test('paint-bend b: on the stake old and new w are equal while the rest slides; 6 away they differ by the slide of the last SETTLE', () => {
  const st = staked(), wb: [number, number][] = [[0, st[0].n[0]], ...st.map((s): [number, number] => [s.t, s.n[1]])];
  for (const { t, n, o } of st) {
    assert.equal(o[0], n[0], `at the stake, ${t.toFixed(3)} s`);
    assert.ok(Math.abs(n[1] - o[1] - (n[1] - at(wb, t - SETTLE))) < 1e-9, `6 away at ${t.toFixed(3)} s`);
  }
  assert.ok(st.slice(10, 30).every(({ n, o }) => Math.abs(n[1] - o[1]) > 0.1), 'sliding, 6 away the old slice lags');
});

test('paint-bend c: the bowl tipped: at his own spot old and new are equal, at the rim not', () => {
  const g = new BowlpGame();
  for (let i = 0; i < 30; i++) {
    g.step({ ...idle(), turn: true, slide: 1 }, dt);
    const [x, , z] = g.cam.pos, s = g.slice(), w = g.was();
    assert.equal(w(x, z), s(x, z), 'his own spot');
    if (i > 10) assert.ok(Math.abs(s(x, z + 6) - w(x, z + 6)) > 0.05, `the rim, step ${i}: ${s(x, z + 6)} vs ${w(x, z + 6)}`);
  }
  assert.ok(g.frame().lag! > 0.05);
});

test('paint-bend d: anchorSrc() is the painted room\'s anchor; anchorSrc([]) has no round', () => {
  assert.equal(PPLACE.paint!.anchor, anchorSrc());
  assert.ok(frag(PPLACE).includes(anchorSrc()));
  assert.ok(anchorSrc().includes('d = vec3(p.x - '));
  assert.ok(!anchorSrc([]).includes('d = vec3(p.x - '));
  assert.ok(anchorSrc([]).includes('vec4 anchor(vec4 p, vec4 n)'));
});

test('paint-bend e: a world point has the same anchor seen on a level slice and on a bent one', () => {
  let same = 0;
  for (const room of [0, 1, 2]) {
    const g = new PaintGame(room), ro = [...g.cam.pos] as V4;
    for (let a = -0.6; a <= 0.6; a += 0.1) for (let b = -0.4; b <= 0.2; b += 0.1) {
      const dir: [number, number, number] = [Math.sin(a) * Math.cos(b), Math.sin(b), Math.cos(a) * Math.cos(b)];
      const s = bowl(ro[0], ro[2], ro[3], 0.3), tb = march(sair, s, 0.3, ro, dir);
      if (tb >= 30) continue;
      const x = ro[0] + dir[0] * tb, z = ro[2] + dir[2] * tb, pb: V4 = [x, ro[1] + dir[1] * tb, z, s(x, z)];
      // his eye on the level slice through that point
      const rl: V4 = [ro[0], ro[1], ro[2], pb[3]], tl = march(sair, flat(pb[3]), 0, rl, dir);
      const pl: V4 = [rl[0] + dir[0] * tl, rl[1] + dir[1] * tl, rl[2] + dir[2] * tl, pb[3]];
      if (Math.hypot(...pl.map((c, k) => c - pb[k])) > 0.01) continue;
      const ab = anchorOf(pb, normalAt(pb)), al = anchorOf(pl, normalAt(pl));
      assert.equal(ab[2], al[2], `surface at ${pb}`);
      assert.ok(Math.abs(ab[0] - al[0]) < 0.02 && Math.abs(ab[1] - al[1]) < 0.02, `${ab} vs ${al} at ${pb}`);
      same++;
    }
  }
  assert.ok(same > 60, `${same} points seen both ways`);
});

test('paint-bend f: paint, bend and was build within 56000 bytes; paint and bend without was throws', () => {
  for (const d of [STAKEP, BOWLP, OPENP]) {
    assert.ok(d.hidden && d.place.paint, d.id);
    for (const s of [frag(d.place), ghostFrag(d.place)]) assert.ok(s.length <= 56000, `${d.id}: ${s.length} bytes`);
  }
  for (const d of [STAKEP, BOWLP]) assert.ok(d.place.bend?.was && frag(d.place).includes('SWL('), d.id);
  assert.ok(OPENP.place.open?.skyAnchor && frag(OPENP.place).includes(OPENP.place.open.skyAnchor));
  assert.throws(() => frag({ ...STAKEP.place, bend: { w: STAKEP.place.bend!.w, k: STAKEP.place.bend!.k } }), /was/);
});

test('paint-bend: the painted games give wl, mode and lag; at rest two frames a second apart are the same frame', () => {
  for (const d of [STAKEP, BOWLP, OPENP]) {
    const g = d.make() as unknown as { step: StakepGame['step']; frame: () => ReturnType<StakepGame['frame']> };
    for (let i = 0; i < 90; i++) g.step(idle(), dt);
    const a = JSON.stringify({ ...g.frame(), events: [] });
    for (let i = 0; i < 60; i++) g.step(idle(), dt);
    const fr = g.frame();
    assert.equal(JSON.stringify({ ...fr, events: [] }), a, d.id);
    assert.ok(typeof fr.wl === 'number' && typeof fr.mode === 'number' && fr.time === 0, d.id);
  }
});

test('paint-bend: a pulled stake eases level at 4 a second, nothing jumps', () => {
  const g = new StakepGame();
  g.step({ ...idle(), use: true }, dt);
  g.step(idle(), dt);
  for (let i = 0; i < 60; i++) g.step({ ...idle(), slide: 1 }, dt);
  for (let i = 0; i < 10; i++) g.step({ ...idle(), fwd: -1 }, dt);
  let m = g.frame().m!;
  const w = g.cam.pos[3], span = Math.max(Math.abs(m[4] - w), Math.abs(m[3] - w));
  g.step({ ...idle(), use: true }, dt);
  assert.equal(g.stake, null);
  let t = dt;
  for (;;) {
    const n = g.frame().m!;
    assert.ok(Math.abs(n[4] - m[4]) <= 4 * dt + 1e-9 && Math.abs(n[3] - m[3]) <= 4 * dt + 1e-9, `a jump at ${t.toFixed(3)} s`);
    m = n;
    if (n[3] === n[4] || t > 3) break;
    g.step(idle(), dt);
    t += dt;
  }
  assert.equal(m[3], m[4], 'level');
  assert.equal(m[3], g.cam.pos[3], 'on his w');
  assert.ok(Math.abs(t - span / 4) < 3 * dt, `level after ${t.toFixed(3)} s, span ${span.toFixed(3)}`);
});
