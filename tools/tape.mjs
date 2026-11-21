// Play a tape.json from `capture.mjs video` through the synth, offline: `tape.mjs <tape.json> <out.wav>`.
// A tape with frames is scored again by the current score, so one capture can be heard before and after a change.
import { readFileSync, writeFileSync } from 'node:fs';
import { Synth } from '../src/synth.ts';
import { Score } from '../src/score.ts';

const [src, out] = process.argv.slice(2);
const SR = 48000, tape = JSON.parse(readFileSync(src, 'utf8')), synth = new Synth(SR);
const score = new Score(), chunks = [];
let peak = 0, sum = 0, n = 0, owed = 0;
for (let m of tape) {
  if (m.fr && m.fr.act !== undefined) {
    for (const c of m.ui) score.cue(c);
    m = { ...score.step(m.fr, m.done, m.dt), dt: m.dt };
  }
  synth.set(m.p);
  for (const p of m.pings) synth.play(p);
  owed += m.dt * SR;
  const len = Math.floor(owed);
  owed -= len;
  const L = new Float32Array(len), R = new Float32Array(len), pcm = new Int16Array(len * 2);
  synth.render(L, R);
  for (let i = 0; i < len; i++) {
    pcm[2 * i] = Math.round(L[i] * 32767);
    pcm[2 * i + 1] = Math.round(R[i] * 32767);
    peak = Math.max(peak, Math.abs(L[i]), Math.abs(R[i]));
    sum += L[i] * L[i] + R[i] * R[i];
  }
  n += len;
  chunks.push(Buffer.from(pcm.buffer));
}
const data = Buffer.concat(chunks), head = Buffer.alloc(44);
head.write('RIFF', 0); head.writeUInt32LE(36 + data.length, 4); head.write('WAVEfmt ', 8);
head.writeUInt32LE(16, 16); head.writeUInt16LE(1, 20); head.writeUInt16LE(2, 22); head.writeUInt32LE(SR, 24);
head.writeUInt32LE(SR * 4, 28); head.writeUInt16LE(4, 32); head.writeUInt16LE(16, 34);
head.write('data', 36); head.writeUInt32LE(data.length, 40);
writeFileSync(out, Buffer.concat([head, data]));
const db = (x) => (20 * Math.log10(x)).toFixed(1);
console.log(`${(n / SR).toFixed(1)} s, peak ${db(peak)} dBFS, rms ${db(Math.sqrt(sum / n / 2))} dBFS`);
