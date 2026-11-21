import { test } from 'node:test';
import assert from 'node:assert/strict';
import { Camera } from '../src/camera.ts';
import { newState, place, visitor, collide, advance } from '../src/world.ts';
import { Score, wPitch, wCutoff, leverPartial, bodyGain, bodyPitch } from '../src/score.ts';
import { Synth, CEIL } from '../src/synth.ts';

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

test('w is told by ear: pitch and filter rise with w, in tune at w = 0', () => {
  for (let w = -6; w < 6; w += 0.05) {
    assert.ok(wPitch(100, w + 0.05) > wPitch(100, w), `pitch at ${w}`);
    assert.ok(wCutoff(w + 0.05) > wCutoff(w), `cutoff at ${w}`);
  }
  assert.equal(wPitch(100, 0), 400);
  assert.ok(wCutoff(-6) > 60 && wCutoff(6) < 10000);
});

test('the lever sings a higher overtone at every higher angle', () => {
  for (let l = 0; l < 1; l += 0.01) assert.ok(leverPartial(l + 0.01) > leverPartial(l));
});

test('a body is heard before it crosses and is loudest at the crossing', () => {
  const r = 1.3;
  assert.ok(bodyGain(r, 2.4) > 0.05, 'audible while still out of the slice');
  for (let d = 0; d < 4; d += 0.05) assert.ok(bodyGain(r, d) > bodyGain(r, d + 0.05), `falls at ${d}`);
  assert.equal(bodyGain(r, 0), 1);
  assert.equal(bodyGain(r, -0.7), bodyGain(r, 0.7));
  assert.ok(bodyPitch(440, 1) > 440 && bodyPitch(440, -1) < 440);
  assert.equal(bodyPitch(440, 0), 440);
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
