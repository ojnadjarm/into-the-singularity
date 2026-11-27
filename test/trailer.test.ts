import { test } from 'node:test';
import assert from 'node:assert/strict';
import { build } from 'esbuild';
import { dot } from '../src/math4.ts';
import { P, NP, Synth } from '../src/synth.ts';
import { TWIST, STATIC, OTHERWISE, whole, well, sdSteps } from '../src/lost/trailer/well.ts';
import { sdGroups } from '../src/lost/stair.ts';
import { SHOTS, CREDITS, TITLE, DURATION, FRAMES, FPS, CUES, at, frame, onStair, frameOf } from '../src/lost/trailer/timeline.ts';
import { score, ROOT, CHORD, EVENTS } from '../src/lost/trailer/score.ts';
import { view, POST, FILM } from '../src/lost/trailer/shader.ts';

test('trailer: the shots run end to end, 60 to 100 s, the credits as asked', () => {
  SHOTS.forEach((s, i) => { assert.equal(s.t0, i ? SHOTS[i - 1].t1 : 0); assert.ok(s.t1 > s.t0); assert.ok(!!s.cam !== !!s.card, s.id); });
  assert.ok(DURATION >= 60 && DURATION <= 100);
  assert.equal(FRAMES, DURATION * FPS);
  assert.deepEqual(CREDITS, ['Directed by Oscar Nadjar', 'Made by Claude', 'Concept art: Google image model']);
  assert.deepEqual(at(DURATION - 3).card, CREDITS);
  assert.equal(at(SHOTS.find((s) => s.id === 'title')!.t0 + 2).card[0], TITLE);
  const pictures = SHOTS.filter((s) => s.cam).length;
  assert.ok(pictures >= 6 && pictures <= 10);
});

test('trailer: a frame is a pure function of its number', () => {
  for (let n = 0; n < FRAMES; n += 7) assert.deepEqual(frame(n), frame(n));
  const a = JSON.stringify([0, 500, 1000, 2000].map(frame));
  for (let n = FRAMES - 1; n >= 0; n -= 97) frame(n);
  assert.equal(JSON.stringify([0, 500, 1000, 2000].map(frame)), a);
});

test('trailer: every frame holds an orthonormal slice, black at each cut', () => {
  for (let n = 0; n < FRAMES; n += 5) {
    const st = frame(n), v = [st.r, st.u, st.f, st.a];
    v.forEach((x, i) => v.forEach((y, j) => assert.ok(Math.abs(dot(x, y) - (i === j ? 1 : 0)) < 1e-9, `frame ${n}`)));
    assert.ok(st.fade >= 0 && st.fade <= 1);
  }
  for (const s of SHOTS) assert.ok(at(s.t0).fade > 0.99, s.id);
});

test('trailer: the camera and the bearer stand in the air, his feet on stone', () => {
  for (let n = 0; n < FRAMES; n += 3) {
    const st = frame(n);
    if (!st.figs.length) continue;
    assert.ok(well(st.pos) > 0.2, `eye in stone at frame ${n}: ${well(st.pos)}`);
    const [x, y, z, w] = st.figs[0];
    assert.ok(well([x, y + 0.9, z, w]) > 0.1, `bearer in stone at frame ${n}`);
    assert.ok(well([x, y - 0.1, z, w]) < 0.02, `bearer on nothing at frame ${n}: ${well([x, y - 0.1, z, w])}`);
  }
});

test('trailer: the stair is real 4D matter: its treads come and go by w alone', () => {
  const [lo, hi] = TWIST;
  for (let i = 0; i < 8; i++) {
    assert.equal(whole(lo, i, 0), 0); assert.equal(whole(hi, i, 0), 0);
    assert.equal(whole(lo, i, 3.1), 1); assert.equal(whole(hi, i, 3.1), 1);
    assert.equal(whole(lo, i, 6.58), 0);
  }
  // it ends under him one tread ahead: the ninth stands, the rest above are gone
  assert.equal(whole(hi, 0, 6.58), 1);
  assert.ok(whole(hi, 2, 6.58) < 1);
  assert.equal(whole(hi, 7, 6.58), 0);
  // the same point of space: stone on one w, air on another
  const [x, y, z] = onStair(2);
  assert.ok(sdSteps(lo, [x, y - 0.1, z, 3.1]) < 0);
  assert.ok(well([x, y - 0.1, z, 0]) > 0.3);
  // what stands on every w does not know w
  assert.equal(sdGroups([1, 20, 2, -3], STATIC), sdGroups([1, 20, 2, 4], STATIC));
});

test('trailer: the sound is low, locked to the twists, and silent at the end', () => {
  assert.ok(CHORD.every((c) => c * ROOT < 200));
  for (const e of Object.values(EVENTS)) for (const p of e) if (!p.n) assert.ok((p.f2 ?? p.f) === p.f, 'a tone slides in pitch');
  const knocks = CUES.filter((c) => c.name === 'knock'), drops = CUES.filter((c) => c.name === 'drop');
  assert.equal(knocks.length, 16);
  assert.ok(drops.length >= 14);
  const grow = SHOTS.find((s) => s.id === 'grow')!, shear = SHOTS.find((s) => s.id === 'shear')!, end = SHOTS.find((s) => s.id === 'end')!;
  assert.ok(knocks.every((c) => c.t > grow.t0 && c.t < grow.t1));
  assert.ok(drops.every((c) => (c.t > shear.t0 && c.t < shear.t1) || (c.t > end.t0 && c.t < end.t1)));
  assert.ok(drops.some((c) => c.t > end.t0));
  let pings = 0;
  for (let n = 1; n <= FRAMES; n++) {
    const m = score(n / FPS, 1 / FPS);
    assert.equal(m.p.length, NP);
    assert.ok(m.p.every(Number.isFinite));
    pings += m.pings.filter((p) => p.n && p.f === 150).length;
  }
  assert.equal(pings, 16);
  assert.deepEqual(score(40, 1 / FPS), score(40, 1 / FPS));
  // through the Synth: sound in the shots, none after the last frame's tail
  const synth = new Synth(48000), l = new Float32Array(4800), r = new Float32Array(4800);
  let peak = 0;
  for (let n = 1; n <= 20 * FPS; n++) {
    const m = score(n / FPS, 1 / FPS);
    synth.set(m.p); for (const p of m.pings) synth.play(p);
    synth.render(l.subarray(0, 1600), r.subarray(0, 1600));
    for (let i = 0; i < 1600; i++) peak = Math.max(peak, Math.abs(l[i]));
  }
  assert.ok(peak > 0.01 && peak <= 1, `peak ${peak}`);
  const last = score(DURATION, 1 / FPS).p;
  assert.equal(last[P.bed], 0); assert.equal(last[P.air], 0);
});

test('trailer: the entry builds, its shaders are whole', async () => {
  const out = await build({ entryPoints: ['src/lost/trailer/main.ts'], bundle: true, format: 'esm', write: false });
  assert.ok(out.outputFiles[0].text.length > 20000);
  for (const src of [view(FILM), POST]) {
    assert.ok(src.startsWith('#version 300 es'));
    assert.equal(src.split('{').length, src.split('}').length);
    assert.ok(!src.includes('undefined') && !src.includes('NaN'));
  }
});

test('trailer: no one down: flights by five gravities, each walker upright on stone by his own', () => {
  const ups = new Set(OTHERWISE.map((s) => `${s.up ?? 1}${s.us ?? 1}`));
  assert.ok(ups.size >= 5, [...ups].join(' '));
  assert.ok(OTHERWISE.some((s) => s.hw < 50));
  for (const t of [5, 20, 30, 45, 55, 70]) {
    const st = at(t), seen = new Set<string>();
    assert.ok(st.figs.length >= 5);
    st.figs.forEach((f, i) => {
      const up = st.fm[i].slice(3, 6);
      seen.add(up.join());
      if (i === 1) return;
      const p = (h: number): [number, number, number, number] => [f[0] + up[0] * h, f[1] + up[1] * h, f[2] + up[2] * h, f[3]];
      assert.ok(well(p(-0.1)) < 0.05, `walker ${i} on nothing at ${t}: ${well(p(-0.1))}`);
      assert.ok(well(p(0.9)) > 0.1, `walker ${i} in stone at ${t}`);
    });
    assert.ok(seen.size >= 4);
  }
  assert.deepEqual(frameOf([1, 1]), [[1, 0, 0], [0, 1, 0], [0, 0, 1]]);
});
