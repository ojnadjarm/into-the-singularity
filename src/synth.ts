/** The instrument: smoothed parameters and one-shots in, stereo samples out. No DOM, no Web Audio. */

/** Slots of the parameter vector. */
export const P = {
  root: 0, bed: 1, bright: 2, cut: 3, width: 4,
  wFreq: 5, wGain: 6, wPan: 7,
  levN: 8, lev: 9, bow: 10,
  wall: 11, wallCut: 12, air: 13, airCut: 14, space: 15,
  chord: 16, body: 22,
} as const;
export const CHORD = 6;
export const BODIES = 5;
/** Per body: f, g, pan, bright, ratio, spread, trem. */
export const BODY = 7;
export const NP = P.body + BODIES * BODY;
/** Slots that hold a pitch: never glided, changed only under a dip of the continuous layers. */
export const PITCH = [P.root, P.wFreq, ...Array.from({ length: CHORD }, (_, j) => P.chord + j),
  ...Array.from({ length: BODIES }, (_, b) => [P.body + b * BODY, P.body + b * BODY + 4]).flat()];

/** A one-shot: sine (FM by ratio r, index i) or band noise (n) from f to f2, attack a, decay t. */
export interface Ping {
  d?: number; f: number; f2?: number; a?: number; t: number; g: number;
  pan?: number; r?: number; i?: number; n?: number;
}

interface Voice {
  wait: number; age: number; f: number; f2: number; att: number; dec: number; g: number;
  gl: number; gr: number; r: number; i: number; n: boolean;
  env: number; ph: number; pm: number; ic1: number; ic2: number;
}

const TAU = Math.PI * 2;
const CHUNK = 16;
const SLOT = [1, 0.7, 0.55, 0.4, 0.3, 0.22];
const LFO = [0.05, 0.071, 0.043, 0.089, 0.113, 0.061];
const DELAY = [0.0531, 0.0677, 0.0797, 0.0913];
const HARM = 3;
/** Output ceiling, -1 dBFS. */
export const CEIL = 0.89;

/** State-variable band-pass, one sample. */
class Band {
  private ic1 = 0;
  private ic2 = 0;
  private a1 = 0;
  private a2 = 0;
  private a3 = 0;
  set(fc: number, q: number, sr: number): void {
    const g = Math.tan(Math.PI * Math.min(fc, sr * 0.45) / sr), k = 1 / q;
    this.a1 = 1 / (1 + g * (g + k));
    this.a2 = g * this.a1;
    this.a3 = g * this.a2;
  }
  run(x: number): number {
    const v3 = x - this.ic2, v1 = this.a1 * this.ic1 + this.a2 * v3, v2 = this.ic2 + this.a2 * this.ic1 + this.a3 * v3;
    this.ic1 = 2 * v1 - this.ic1;
    this.ic2 = 2 * v2 - this.ic2;
    return v1;
  }
}

export class Synth {
  private sr: number;
  private t = new Float64Array(NP);
  private s = new Float64Array(NP);
  private pitch = new Float64Array(NP);
  private fresh = true;
  private fade = 0;
  private seed = 22222;
  private bedA = new Float64Array(CHORD);
  private bedB = new Float64Array(CHORD);
  private lfo = new Float64Array(CHORD);
  private amp = new Float64Array(CHORD);
  private lp = new Float64Array(4);
  private lpW = new Float64Array(2);
  private xf = 1;
  private phW = 0;
  private phLev = 0;
  private hg = new Float64Array(HARM);
  private bph = new Float64Array(BODIES * 4);
  private tremPh = new Float64Array(BODIES);
  private bow = new Band();
  private wall = new Band();
  private airL = new Band();
  private airR = new Band();
  private voices: Voice[] = [];
  private lines: Float32Array[];
  private at = [0, 0, 0, 0];
  private damp = [0, 0, 0, 0];
  private dc = [0, 0];

  constructor(sampleRate: number) {
    this.sr = sampleRate;
    this.lines = DELAY.map((d) => new Float32Array(Math.round(d * sampleRate)));
    for (let j = 0; j < CHORD; j++) this.bedB[j] = 1.1 + 0.7 * j;
  }

  /** New targets; the first call sets them at once. */
  set(p: ArrayLike<number>): void {
    for (let k = 0; k < NP; k++) this.t[k] = p[k];
    if (this.fresh) { this.s.set(this.t); this.pitch.set(this.t); this.fresh = false; }
  }

  play(p: Ping): void {
    if (this.voices.length >= 24) this.voices.shift();
    const pan = ((p.pan ?? 0) + 1) * Math.PI / 4;
    this.voices.push({
      wait: (p.d ?? 0) * this.sr, age: 0, f: p.f, f2: p.f2 ?? p.f, att: Math.max(1, (p.a ?? 0.003) * this.sr),
      dec: Math.exp(-1 / (p.t * this.sr)), g: p.g, gl: Math.cos(pan), gr: Math.sin(pan),
      r: p.r ?? 1, i: p.i ?? 0, n: !!p.n, env: 0, ph: 0, pm: 0, ic1: 0, ic2: 0,
    });
  }

  private noise(): number {
    let x = this.seed;
    x ^= x << 13; x ^= x >>> 17; x ^= x << 5;
    this.seed = x;
    return x / 2147483648;
  }

  /** Fill n stereo samples. */
  render(L: Float32Array, R: Float32Array, n = L.length): void {
    const { sr, s, t } = this;
    const w = TAU / sr;
    const ease = 1 - Math.exp(-CHUNK / (0.3 * sr)), slow = 1 - Math.exp(-CHUNK / (0.6 * sr));
    const glide = 1 - Math.exp(-CHUNK / (0.12 * sr));
    for (let o = 0; o < n; o += CHUNK) {
      const m = Math.min(CHUNK, n - o);
      for (let k = 0; k < NP; k++) s[k] += (t[k] - s[k]) * (k === P.levN ? slow : ease);
      // a new pitch: the continuous layers fade out, the pitches change in silence, the layers fade back in
      if (PITCH.some((k) => t[k] !== this.pitch[k])) {
        this.xf = Math.max(0, this.xf - m / (0.35 * sr));
        if (this.xf === 0) for (const k of PITCH) this.pitch[k] = t[k];
      } else this.xf = Math.min(1, this.xf + m / (1.5 * sr));
      for (const k of PITCH) s[k] = this.pitch[k];
      const xf = this.xf;

      const root = s[P.root], bright = s[P.bright], width = s[P.width], bed = s[P.bed] * xf;
      for (let j = 0; j < CHORD; j++) {
        this.lfo[j] += LFO[j] * w * m;
        this.amp[j] = SLOT[j] * (0.65 + 0.35 * Math.sin(this.lfo[j]));
      }
      const cut = 1 - Math.exp(-w * s[P.cut]);
      const incW = s[P.wFreq] * w, wGain = s[P.wGain] * xf, wPan = (s[P.wPan] + 1) * 0.785398;
      const wl = Math.cos(wPan), wr = Math.sin(wPan);
      const lev = s[P.lev] * xf, incLev = root * w, levN = s[P.levN];
      if (lev > 1e-4) for (let k = 0; k < HARM; k++) {
        const x = (k + 2 - levN) / 0.6;
        this.hg[k] = Math.exp(-x * x) / Math.sqrt(1 + k * 0.5);
      }
      const bowG = s[P.bow] * xf, wallG = s[P.wall] * xf, airG = s[P.air] * xf;
      if (bowG > 1e-4) this.bow.set(levN * root, 2, sr);
      if (wallG > 1e-4) this.wall.set(s[P.wallCut], 0.9, sr);
      if (airG > 1e-4) { this.airL.set(s[P.airCut], 0.8, sr); this.airR.set(s[P.airCut] * 1.13, 0.8, sr); }
      for (let b = 0; b < BODIES; b++) this.tremPh[b] += s[P.body + b * BODY + 6] * w * m;
      const fb = 0.55 + 0.4 * Math.min(1, Math.max(0, s[P.space]));
      const wet = 0.55 * Math.sqrt(1 - fb * fb);
      for (const v of this.voices) if (v.wait <= 0) v.f += (v.f2 - v.f) * glide;

      for (let i = o; i < o + m; i++) {
        let l = 0, r = 0, sl = 0, sr2 = 0;

        // bed
        let bl = 0, br = 0;
        for (let j = 0; j < CHORD; j++) {
          const inc = root * s[P.chord + j] * w;
          let a = this.bedA[j] + inc, b = this.bedB[j] + inc;
          if (a > TAU) a -= TAU;
          if (b > TAU) b -= TAU;
          this.bedA[j] = a;
          this.bedB[j] = b;
          const ya = Math.sin(a + bright * Math.sin(a)), yb = Math.sin(b + bright * Math.sin(b));
          const mid = (ya + yb) * 0.5, side = (ya - yb) * 0.5 * width;
          bl += this.amp[j] * (mid + side);
          br += this.amp[j] * (mid - side);
        }
        const lp = this.lp;
        lp[0] += cut * (bl - lp[0]); lp[1] += cut * (lp[0] - lp[1]);
        lp[2] += cut * (br - lp[2]); lp[3] += cut * (lp[2] - lp[3]);
        l += lp[1] * bed; r += lp[3] * bed;
        sl += lp[1] * bed * 0.35; sr2 += lp[3] * bed * 0.35;

        // where he is in w: one held tone, through the bed's low-pass, panned by w
        this.phW += incW; if (this.phW > TAU) this.phW -= TAU;
        const lw = this.lpW;
        lw[0] += cut * (Math.sin(this.phW + 0.8 * Math.sin(this.phW)) - lw[0]); lw[1] += cut * (lw[0] - lw[1]);
        const wv = lw[1] * wGain;
        l += wv * wl; r += wv * wr; sl += wv * wl; sr2 += wv * wr;

        // the lever: one overtone of the root picked by the angle
        if (lev > 1e-4) {
          this.phLev += incLev; if (this.phLev > TAU) this.phLev -= TAU;
          let hl = 0, hr = 0;
          for (let k = 0; k < HARM; k++) {
            const x = (k + 2) * this.phLev, y = this.hg[k] * Math.sin(x + 0.3 * Math.sin(x));
            if (k & 1) { hl += y * 0.3; hr += y; } else { hl += y; hr += y * 0.3; }
          }
          l += hl * lev; r += hr * lev; sl += hl * lev; sr2 += hr * lev;
        }
        if (bowG > 1e-4) {
          const y = this.bow.run(this.noise()) * bowG * 4;
          l += y; r += y; sl += y; sr2 += y;
        }

        // 4D bodies
        for (let b = 0; b < BODIES; b++) {
          const q = P.body + b * BODY, g = s[q + 1] * xf;
          if (g < 1e-4) continue;
          const inc = s[q] * w, bi = s[q + 3], spread = s[q + 5], p4 = b * 4, ph = this.bph;
          ph[p4] += inc; if (ph[p4] > TAU) ph[p4] -= TAU;
          ph[p4 + 1] += inc * s[q + 4]; if (ph[p4 + 1] > TAU) ph[p4 + 1] -= TAU;
          const mod = bi * Math.sin(ph[p4 + 1]);
          const y = Math.sin(ph[p4] + mod) * g * (s[q + 6] > 0 ? 0.7 + 0.3 * Math.sin(this.tremPh[b]) : 1);
          const pan = (s[q + 2] + 1) * 0.785398;
          let yl = y * Math.cos(pan), yr = y * Math.sin(pan);
          if (spread > 0.01) {
            yl += Math.sin(ph[p4] + mod + 1.3) * g * spread * 0.6;
            yr += Math.sin(ph[p4] + mod - 1.3) * g * spread * 0.6;
          }
          l += yl; r += yr; sl += yl; sr2 += yr;
        }

        // wall and air
        if (wallG > 1e-4) {
          const y = this.wall.run(this.noise()) * wallG;
          l += y; r += y; sl += y * 0.5; sr2 += y * 0.5;
        }
        if (airG > 1e-4) {
          l += this.airL.run(this.noise()) * airG;
          r += this.airR.run(this.noise()) * airG;
        }

        // one-shots
        for (let k = 0; k < this.voices.length; k++) {
          const v = this.voices[k];
          if (v.wait > 0) { v.wait--; continue; }
          v.env = v.age < v.att ? (v.age + 1) / v.att : v.env * v.dec;
          v.age++;
          let y: number;
          if (v.n) {
            const g = Math.tan(Math.PI * Math.min(v.f, sr * 0.45) / sr), a1 = 1 / (1 + g * (g + 0.5)), a2 = g * a1;
            const v3 = this.noise() - v.ic2, v1 = a1 * v.ic1 + a2 * v3, v2 = v.ic2 + a2 * v.ic1 + g * a2 * v3;
            v.ic1 = 2 * v1 - v.ic1;
            v.ic2 = 2 * v2 - v.ic2;
            y = v1 * 2;
          } else {
            v.ph += v.f * w; if (v.ph > TAU) v.ph -= TAU;
            v.pm += v.f * v.r * w; if (v.pm > TAU) v.pm -= TAU;
            y = Math.sin(v.ph + v.i * v.env * Math.sin(v.pm));
          }
          y *= v.env * v.g;
          l += y * v.gl; r += y * v.gr; sl += y * v.gl; sr2 += y * v.gr;
        }

        // space: four delay lines fed back through a Householder mix
        let sum = 0;
        const out = this.damp;
        for (let k = 0; k < 4; k++) {
          out[k] += 0.45 * (this.lines[k][this.at[k]] - out[k]);
          sum += out[k];
        }
        sum *= 0.5;
        for (let k = 0; k < 4; k++) {
          const line = this.lines[k];
          line[this.at[k]] = (k & 1 ? sr2 : sl) + fb * (out[k] - sum);
          if (++this.at[k] >= line.length) this.at[k] = 0;
        }
        l += (out[0] + out[2]) * wet;
        r += (out[1] + out[3]) * wet;

        // out: no DC, fade in, soft ceiling
        this.dc[0] += 0.004 * (l - this.dc[0]);
        this.dc[1] += 0.004 * (r - this.dc[1]);
        if (this.fade < 1) this.fade += 1 / (1.2 * sr);
        L[i] = CEIL * Math.tanh((l - this.dc[0]) * this.fade / CEIL);
        R[i] = CEIL * Math.tanh((r - this.dc[1]) * this.fade / CEIL);
      }
      let k = 0;
      for (const v of this.voices) if (v.wait > 0 || v.age < v.att || v.env > 1e-4) this.voices[k++] = v;
      this.voices.length = k;
    }
  }
}
