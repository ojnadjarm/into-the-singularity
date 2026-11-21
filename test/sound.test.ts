import { test } from 'node:test';
import assert from 'node:assert/strict';
import { Camera } from '../src/camera.ts';
import { newState, place, visitor, collide, advance } from '../src/world.ts';
import { Score, wPan, wCutoff, leverPartial, bodyGain, bodyBright } from '../src/score.ts';
import { Synth, CEIL, P, PITCH } from '../src/synth.ts';

const SR = 48000, DT = 1 / 30;
const db = (x: number): number => 20 * Math.log10(x);

interface Drive { lift?: number; strafe?: number; fwd?: number; guess?: string }

/** Play an act through the real world, score and synth; drive(t) is his hands. */
function play(act: number, seconds: number, drive: (t: number) => Drive): { peak: number; rms: number; cues: string[]; finite: boolean } {
  const cam = new Camera(), state = newState(act), score = new Score(), synth = new Synth(SR);
  place(cam, act);
  const n = Math.round(SR * DT), L = new Float32Array(n), R = new Float32Array(n), cues: string[] = [];
  let peak = 0, sum = 0, count = 0, finite = true;
  for (let t = 0; t < seconds; t += DT) {
    const d = drive(t);
    if (d.lift !== undefined) cam.lift += Math.max(-DT * 0.45, Math.min(DT * 0.45, d.lift - cam.lift));
    if (d.guess) state.guess = d.guess;
    cam.move((d.strafe ?? 0) * 2.4 * DT, (d.fwd ?? 0) * 2.4 * DT, act === 0);
    collide(act, cam);
    advance(state, cam, DT);
    const b = cam.basis();
    const m = score.step({ act, time: t, lift: cam.lift, pos: cam.pos, r: b.r, u: b.u, f: b.f, a: b.a, vis: visitor(state) }, state.done, DT);
    cues.push(...m.cues);
    synth.set(m.p);
    m.pings.forEach((p) => synth.play(p));
    synth.render(L, R);
    for (const buf of [L, R]) for (const x of buf) {
      finite &&= Number.isFinite(x);
      peak = Math.max(peak, Math.abs(x));
      if (t > 2) { sum += x * x; count++; }
    }
  }
  return { peak, rms: Math.sqrt(sum / count), cues, finite };
}

/** The walk of the preview: lift, step round the wall through w, level inside. */
const vaultWalk = (t: number): Drive =>
  t < 0.7 ? { fwd: 1 } : t < 3.5 ? { lift: 1 } : t < 4.3 ? { lift: 1, strafe: 1 } : t < 6 ? { lift: 1, fwd: 1 }
    : t < 6.8 ? { lift: 1, strafe: -1 } : { lift: 0 };

const SCRIPT: ((t: number) => Drive)[] = [
  (t) => ({ lift: t > 6 ? 1 : 0, fwd: t < 2 ? 0.5 : 0 }),
  (t) => ({ lift: t > 9 ? 1 : 0, strafe: t > 3 && t < 5 ? 1 : 0 }),
  vaultWalk,
  (t) => ({ guess: t > 2 ? 'line' : '', lift: t > 3 ? 1 : 0 }),
  (t) => ({ lift: t > 6 && t < 12 ? 0.8 : 0, fwd: t < 6 ? 1 : 0, strafe: t > 8 && t < 11 ? 1 : 0 }),
];

test('w is told by ear without pitch: the w voice moves right and the filter opens with w, centred at w = 0', () => {
  for (let w = -6; w < 6; w += 0.05) {
    assert.ok(wPan(w + 0.05) > wPan(w), `pan at ${w}`);
    assert.ok(wCutoff(w + 0.05) > wCutoff(w), `cutoff at ${w}`);
  }
  assert.equal(wPan(0), 0);
  assert.ok(wCutoff(-6) > 60 && wCutoff(6) < 10000);
  assert.ok(wCutoff(6) / wCutoff(-6) < 6, 'opens a little');
});

test('the lever steps up the chord, octave to double octave, never down', () => {
  for (let l = 0; l < 1; l += 0.01) assert.ok(leverPartial(l + 0.01) >= leverPartial(l));
  assert.deepEqual([...new Set(Array.from({ length: 101 }, (_, k) => leverPartial(k / 100)))], [2, 3, 4]);
});

test('a body is heard before it crosses and is loudest at the crossing', () => {
  const r = 1.3;
  assert.ok(bodyGain(r, 2.4) > 0.05, 'audible while still out of the slice');
  for (let d = 0; d < 4; d += 0.05) assert.ok(bodyGain(r, d) > bodyGain(r, d + 0.05), `falls at ${d}`);
  assert.equal(bodyGain(r, 0), 1);
  assert.equal(bodyGain(r, -0.7), bodyGain(r, 0.7));
  for (let d = 0; d < 4; d += 0.05) assert.ok(bodyBright(r, d) > bodyBright(r, d + 0.05), `brightness falls at ${d}`);
});

test('each key moment sets off its own sound', () => {
  const flat = play(0, 14, SCRIPT[0]).cues;
  assert.ok(flat.includes('enter') && flat.includes('leave') && flat.includes('done'), flat.join());
  const space = play(1, 16, SCRIPT[1]).cues;
  assert.ok(space.includes('enter') && space.includes('leave') && space.includes('step'), space.join());
  const vault = play(2, 12, vaultWalk).cues;
  assert.ok(vault.indexOf('open') >= 0 && vault.indexOf('open') < vault.indexOf('inside'), vault.join());
  const sheets = play(3, 8, SCRIPT[3]).cues;
  assert.equal(sheets.filter((c) => c === 'meet').length, 1, sheets.join());
});

test('offline render: peak under 0 dBFS, loudness even across the acts', () => {
  const runs = SCRIPT.map((drive, act) => play(act, 16, drive));
  runs.forEach((r, act) => {
    console.log(`act ${act}: peak ${db(r.peak).toFixed(1)} dBFS, rms ${db(r.rms).toFixed(1)} dBFS`);
    assert.ok(r.finite, `act ${act} finite`);
    assert.ok(r.peak <= CEIL && db(r.peak) < -0.9, `act ${act} peak ${db(r.peak)}`);
    assert.ok(db(r.rms) > -30, `act ${act} too quiet`);
  });
  const levels = runs.map((r) => db(r.rms));
  assert.ok(Math.max(...levels) - Math.min(...levels) < 3, `spread ${levels.map((x) => x.toFixed(1)).join(' ')}`);
});

/** Power above `hi` Hz over power below `lo` Hz, in dB, by FFT frames of a mono signal. */
function split(x: Float32Array, lo: number, hi: number): number {
  const N = 8192, re = new Float64Array(N), im = new Float64Array(N);
  let below = 0, above = 0;
  for (let o = 0; o + N <= x.length; o += N) {
    for (let i = 0; i < N; i++) { re[i] = x[o + i] * (0.5 - 0.5 * Math.cos(2 * Math.PI * i / N)); im[i] = 0; }
    for (let i = 1, j = 0; i < N; i++) {
      let bit = N >> 1;
      for (; j & bit; bit >>= 1) j ^= bit;
      j ^= bit;
      if (i < j) { [re[i], re[j]] = [re[j], re[i]]; [im[i], im[j]] = [im[j], im[i]]; }
    }
    for (let len = 2; len <= N; len <<= 1) {
      const a = -2 * Math.PI / len;
      for (let i = 0; i < N; i += len) for (let k = 0; k < len / 2; k++) {
        const c = Math.cos(a * k), s = Math.sin(a * k), u = i + k, v = u + len / 2;
        const tr = re[v] * c - im[v] * s, ti = re[v] * s + im[v] * c;
        re[v] = re[u] - tr; im[v] = im[u] - ti; re[u] += tr; im[u] += ti;
      }
    }
    for (let k = 1; k < N / 2; k++) {
      const f = k * SR / N, e = re[k] * re[k] + im[k] * im[k];
      if (f < lo) below += e; else if (f > hi) above += e;
    }
  }
  return 10 * Math.log10(above / below);
}

test('calm: energy above 2 kHz at least 12 dB under the energy below 500 Hz, no held voice above 400 Hz', () => {
  SCRIPT.forEach((drive, act) => {
    const cam = new Camera(), state = newState(act), score = new Score(), synth = new Synth(SR);
    place(cam, act);
    const n = Math.round(SR * DT), L = new Float32Array(n), R = new Float32Array(n), mono = new Float32Array(Math.round(16 / DT) * n);
    let top = 0, at = 0;
    for (let t = 0; t < 16; t += DT) {
      const d = drive(t);
      if (d.lift !== undefined) cam.lift += Math.max(-DT * 0.45, Math.min(DT * 0.45, d.lift - cam.lift));
      if (d.guess) state.guess = d.guess;
      cam.move((d.strafe ?? 0) * 2.4 * DT, (d.fwd ?? 0) * 2.4 * DT, act === 0);
      collide(act, cam);
      advance(state, cam, DT);
      const b = cam.basis();
      const m = score.step({ act, time: t, lift: cam.lift, pos: cam.pos, r: b.r, u: b.u, f: b.f, a: b.a, vis: visitor(state) }, state.done, DT);
      const root = m.p[P.root];
      const held = [m.p[P.wGain] > 0 ? m.p[P.wFreq] : 0, m.p[P.lev] > 0 ? m.p[P.levN] * root : 0,
        ...PITCH.filter((k) => k >= P.chord && k < P.body).map((k) => m.p[k] * root),
        ...PITCH.filter((k) => k >= P.body && (k - P.body) % 7 === 0).map((k) => (m.p[k + 1] > 0 ? m.p[k] : 0))];
      top = Math.max(top, ...held);
      synth.set(m.p);
      m.pings.forEach((p) => synth.play(p));
      synth.render(L, R);
      for (let i = 0; i < n && at < mono.length; i++) mono[at++] = (L[i] + R[i]) / 2;
    }
    const db = split(mono, 500, 2000);
    console.log(`act ${act}: above 2 kHz ${db.toFixed(1)} dB vs below 500 Hz, highest held fundamental ${top.toFixed(0)} Hz`);
    assert.ok(db <= -12, `act ${act}: ${db.toFixed(1)} dB`);
    assert.ok(top <= 400, `act ${act}: ${top.toFixed(0)} Hz`);
  });
});
