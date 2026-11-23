/** GLSL for the pilot: the level's vaulted boxes and the creature's bones written out as 4D distance fields, painted in Tidewater. */
import { type Box, BOXES, OVER, EXIT_Z, RIB, RIB_W, CORBEL, TORN, TALL } from './level.ts';
import { BONES, RADII, KIND, PARTS, BESIDE, FAT, SPAN, HEAD, VITAL, POLY, FACE, CAP } from './creature.ts';
import { BEND_GLSL } from './bend.ts';
import type { V4 } from '../math4.ts';

const f = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
const v = (a: number[]): string => `vec4(${a.map(f).join(', ')})`;

/** Gas jets the shader lights at once: the nearest to him. */
export const LIT = 4;

export const UNIFORMS = ['uRes', 'uTime', 'uFade', 'uOut', 'uNear', 'uPos', 'uR', 'uU', 'uF', 'uA', 'uParts', 'uN', 'uNh', 'uRange', 'uSph', 'uSphR', 'uBa', 'uBe', 'uBs', 'uBu', 'uBv', 'uBp', 'uBq', 'uHa', 'uHb', 'uHq', 'uHz', 'uHzR', 'uHead', 'uHeart', 'uGaze', 'uSide', 'uLamp', 'uLampK'];

/** One box of air: walls, one pointed arch per spanned axis, floor and cap, ribs; `full` also keeps the distance to its walls (dv) and to its long walls (gx). */
const boxSrc = (full: boolean) => (b: Box): string => {
  const arch = ['x', 'z', 'w'].map((a, i) => {
    const r = f((1 + b.e[i]) * b.h[[0, 2, 3][i]]);
    return b.e[i] < 0 ? '' : a === 'w' ? ` v = min(v, WA(q.w, u, ${r}));` : ` v = min(v, ${r} - length(vec2(q.${a} + ${r}, u)));`;
  }).join('');
  return `  { q = abs(p - ${v(b.c)}) - ${v(b.h)}; u = max(p.y - ${f(b.ys)}, 0.); v = -max(q.x, max(q.z, W(q.w)));${arch} k = min(v, -q.y);`
    + (b.rib ? ` k = min(k, max(max(v - ${f(RIB)}, rs), ${f(b.ys - CORBEL)} - p.y));` : '') + ' d = max(d, k);'
    + (full ? ' if (q.y < 0.) dv = max(dv, v);' + (b.ys >= TALL ? ' if (max(max(q.z, q.w), q.y) < 0.) gx = max(gx, -q.x);' : '') : '') + ' }';
};
/** The boxes room by room: a room further than 1 from the point is passed over, and bounds the distance instead. */
const roomsSrc = (full: boolean, pl: Place): string => [...new Set(pl.boxes.map((b) => b.room))].map((r) => {
  const bs = [...pl.boxes, ...pl.over].filter((b) => b.room === r);
  const lo = [0, 1, 2, 3].map((i) => Math.min(...bs.map((b) => b.c[i] - b.h[i]))), hi = [0, 1, 2, 3].map((i) => Math.max(...bs.map((b) => b.c[i] + b.h[i])));
  return `  q = abs(p - ${v(lo.map((l, i) => (l + hi[i]) / 2))}) - ${v(lo.map((l, i) => (hi[i] - l) / 2))}; k = max(max(q.x, q.y), max(q.z, W(q.w)));\n  if (k < 1.) {\n${bs.map(boxSrc(full)).join('\n')}\n  } else far = min(far, k);`;
}).join('\n') + '\n  d = max(d, -far);';
/** The whorl of the wrong sky: its centre SC lies off his slice, S3 is the side of it he cannot see. */
const unit = (a: number[]): number[] => { const l = Math.hypot(...a); return a.map((x) => x / l); };
const off = (a: number[], b: number[]): number[] => { const k = a.reduce((t, x, i) => t + x * b[i], 0); return a.map((x, i) => x - k * b[i]); };
const SC = unit([0, 0.86, 0.36, 0.36]), S1 = [1, 0, 0, 0], S3 = unit(off([0, 0, 0, 1], SC)), S2 = unit(off(off([0, 0, 1, 0], SC), S3));
const N = BONES.length;
/** A bone's bound is widened by this much a unit of distance, so the rays that pass just outside it still draw its silhouette. */
const EDGE = 0.013;

const NOISE = `float hash3(vec3 p){ return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p){
  vec3 i = floor(p), u = fract(p); u = u * u * (3. - 2. * u);
  return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), u.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), u.x), u.y),
             mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), u.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), u.x), u.y), u.z);
}
`;

/** The level's air as a distance field: the boxes under their vaults, the shell torn open above. */
const AIR = (pl: Place): string => `${pl.m ? 'uniform vec4 uM[4];\n' : ''}${pl.solid}// distance out of the nearest rib's slab: ribs sit on odd z and odd w; W scales a distance along w into one within the slice
float ribs(vec4 p){ return ${pl.flatW ? `abs(mod(p.z, 2.) - 1.) - ${f(RIB_W)}` : `min(abs(mod(p.z, 2.) - 1.) - ${f(RIB_W)}, W(abs(mod(p.w, 2.) - 1.) - ${f(RIB_W)}))`}; }
${pl.open ? '' : `
float tri(float x){ return abs(fract(x) - .5) * 2.; }
// over its hall (1) the vault is all but gone
float hallK(vec4 p){ return smoothstep(-3., -3.8, p.x) * smoothstep(27.5, 26.5, p.z); }
float tearY(vec4 p){ return 5.3 + .3 * hallK(p); }
// positive where the shell is torn away: a 4D field, more gone higher up
float hole(vec4 p, float yt){
  float a = tri(p.x * .23 + p.z * .31 + p.w * .41 + .35 * tri(p.z * .37 - p.y * .29 + p.w * .13));
  float b = tri(p.x * .41 - p.z * .19 + p.y * .27 - p.w * .33 + .2);
  return (a + b - 1. + .14 * tri(p.x * 1.7 + p.y * 1.3 + p.z * 2.1 + p.w * .9) + (.22 + .3 * hallK(p)) * (p.y - yt)) * .25;
}
`}
// depth into the air (positive) or the rock: the level's boxes, each under its pointed vault, the shell torn open above
float air(vec4 p){
  float d = -1e5, far = 1e5, rs = ribs(p), u, v, k; vec4 q;
${roomsSrc(false, pl)}
${pl.solid ? '  d = min(d, solid(p));\n' : ''}${pl.open ? '  return d;' : `  float yt = tearY(p);
  return p.y > yt - .3 ? max(d, min(max(-${f(TORN)} - d, min(hole(p, yt), rs)), p.y - yt)) : d;`}
}

`;
/** A bone's shard entered exactly along a ray (its five faces, its kink): the same solid as `bone`. */
const SHARD = `const vec2 P0 = vec2(${POLY[0].map(f).join(', ')}), P1 = vec2(${POLY[1].map(f).join(', ')}), P2 = vec2(${POLY[2].map(f).join(', ')}), P3 = vec2(${POLY[3].map(f).join(', ')}), P4 = vec2(${POLY[4].map(f).join(', ')});
// one face of a shard along the ray, f.x + f.y t <= 0: it narrows the span iv of t inside
void cut(vec2 f, inout vec2 iv){
  float t = -f.x / f.y;
  if (f.y > 0.) iv.y = min(iv.y, t); else if (f.y < 0.) iv.x = max(iv.x, t); else if (f.x > 0.) iv.y = -1.;
}
// one convex piece of a shard: its section radius r and hidden half-width ry, linear in h (each a value at t = 0 and a slope), y its offset along the creature's hidden side; h from lo to hi
float piece(vec2 C[5], vec2 H, vec2 S, vec2 Y, vec2 R, vec2 RY, float lo, float hi, float tmax){
  vec2 iv = vec2(.02, tmax);
  cut(vec2(lo, 0.) - H, iv); cut(H - vec2(hi, 0.), iv);
  for (int j = 0; j < 5; j++) cut(C[j] - ${f(FACE)} * R, iv);
  cut(Y - RY, iv); cut(-Y - RY, iv);
  cut(S - ${f(CAP)} * RY, iv); cut(-S - ${f(CAP)} * RY, iv);
  return iv.x < iv.y ? iv.x : 1e5;
}
// bone k along the ray from ro: a prism round all of it (its five faces at its largest radius, its span along h and its own hidden side) widened by m a unit of t,
// then, when the ray passes that and could come nearer than tmax, where it first enters the bone, exactly: its point, the shaft to its kink, the shaft from it, the point beyond.
// The same solid as bone(). x: entry (1e5 none), y: 1 when the ray passes the prism
vec2 shard(vec4 w0, vec4 rd, int k, float tmax, float m){
  vec4 e = uBe[k], pr = uBp[k], q = uBq[k];
  vec2 H = vec2(dot(w0, e), dot(rd, e)), S = vec2(dot(w0, uBs[k]), dot(rd, uBs[k]));
  vec2 U = vec2(dot(w0, uBu[k]), dot(rd, uBu[k])), V = vec2(dot(w0, uBv[k]), dot(rd, uBv[k]));
  vec2 C[5] = vec2[5](P0.x * U + P0.y * V, P1.x * U + P1.y * V, P2.x * U + P2.y * V, P3.x * U + P3.y * V, P4.x * U + P4.y * V);
  vec2 rm = vec2(max(max(pr.x, pr.y), pr.z), -m), iv = vec2(.02, 1e5);
  cut(vec2(-q.y, 0.) - H, iv); cut(H - vec2(1. + q.z, 0.), iv);
  cut(S - ${f(CAP)} * rm, iv); cut(-S - ${f(CAP)} * rm, iv);
  for (int j = 0; j < 5; j++) cut(C[j] - ${f(FACE)} * rm, iv);
  if (iv.x >= iv.y) return vec2(1e5, 0.);
  if (iv.x >= tmax) return vec2(1e5, 1.);
  vec2 Y = vec2(dot(w0, uSide), dot(rd, uSide)), Yh = Y - q.w * H;
  float s1 = (pr.z - pr.x) / q.x, s2 = (pr.y - pr.z) / (1. - q.x), t;
  vec2 R1 = vec2(pr.x, 0.) + s1 * H, R2 = vec2(pr.z - q.x * s2, 0.) + s2 * H;
  t = piece(C, H, S, Y, vec2(pr.x, 0.) + pr.x / q.y * H, vec2(pr.x, 0.), -1e5, 0., tmax);
  t = min(t, piece(C, H, S, Yh, R1, R1, 0., q.x, min(t, tmax)));
  t = min(t, piece(C, H, S, Yh, R2, R2, q.x, 1., min(t, tmax)));
  return vec2(min(t, piece(C, H, S, Y - vec2(q.w, 0.), vec2(pr.y * (1. + 1. / q.z), 0.) - pr.y / q.z * H, vec2(pr.y, 0.), 1., 1e5, min(t, tmax))), 1.);
}

`;

/** What he sees at p: the place's air and solid shapes, and in the pilot's halls the dressing of its walls; gFl the distance to the nearest flame. */
const seenSrc = (pl: Place): string => `// what he sees: air with the torn shell above and, on the walls, ringed shafts, tomb chests, weepers, candles, a pierced gallery; gFl is the distance to the nearest flame
float gFl;
float seen(vec4 p){
  float d = -1e5, far = 1e5, dv = -1e5, gx = -1e5, rs = ribs(p), u, v, k; vec4 q;
${roomsSrc(true, pl)}
${pl.solid ? '  d = min(d, solid(p));\n' : ''}  gFl = 9.;
${pl.open ? '  return d;\n}' : `  float yt = tearY(p);
  if (p.y > yt - .3) return max(d, min(max(-${f(TORN)} - d, min(hole(p, yt), rs)), p.y - yt));
  if (dv > .7) return min(d, dv - .3);
  float s = rs + ${f(RIB_W)}, ring = .045 * (1. - smoothstep(.03, .09, abs(tri(p.y / 1.9 + .2) - .5) * .95));
  d = min(d, min(length(vec2(dv, s)) - .14 - ring, length(vec2(dv - .03, s - .2)) - .065));
  if (gx > -.1 && dv < gx + .05) {
    float az = abs(p.z - 2. * floor(p.z * .5 + .5)), ac = abs(az - .42), cut = .3 - rs;
    d = min(d, min(max(max(gx - .2, p.y - .5), cut), max(max(gx - .23, abs(p.y - .52) - .03), cut - .04)));
    float wr = length(vec2(gx - .1, az));
    d = min(d, min(max(max(wr - .085 + .06 * (p.y - .55), p.y - 1.22), cut), max(length(vec2(wr, p.y - 1.25)) - .065, cut)));
    d = min(d, max(max(length(vec2(gx - .1, ac)) - .018, abs(p.y - .62) - .08), cut));
    gFl = length(vec3(gx - .1, (p.y - .74) * .55, ac)) + 4. * max(cut, 0.);
    d = min(d, max(gFl - .022, cut));
    float hx = (tri(p.z / .3) - .5) * .15;
    d = min(d, min(max(gx - .3, abs(p.y - 2.6) - .05), length(vec2(gx - .27, p.y - 3.1)) - .035));
    d = min(d, max(max(abs(gx - .27) - .02, abs(p.y - 2.87) - .22), .09 - length(vec2(hx, p.y - 2.87))));
  }
  return d;
}`}`;

/** Whether a mover on the slice he came from shut this line of sight (painted): how long ago its edge passed (un) and the tone of its stroke; sees p, t, ro, rd, back, d0. */
const moverSrc = (pl: Place): string => { const B = pl.bend; return `    // was this line of sight shut by a mover on the slice he came from? its deepest point in it then (mO at tb), the same point now (mN)
    float tm = .05, mO = 1e5, tb = 0., te = min(t, 24.) - .08;
${pl.shared ? `    // every step below through one call of solid: ph 0 the march, 1 at p, 2 at pc, 3 the secant, 4 the gradient, 5 done
    float mN = 0., ua = 0., ub = 1., fa = 0., fb = 0., um = 0.;
    vec3 g = vec3(0.);
    vec4 pc = p;
    int ph = 0, j = 0;
    for (int i = 0; i < 32; i++) {
      if (ph == 0 && (j == 20 || tm >= te)) {
        pc = ${B ? 'SP(ro + rd * tb, 0.);\n        back.w = SWL(pc) - SW(pc);' : 'ro + rd * tb;'}
        ph = mO < 0. ? (d0 < 0. ? 1 : 2) : 5;
      }
      if (ph == 5) break;
      float e = solid(ph == 0 ? ${B ? 'SPL(ro + rd * tm)' : 'ro + rd * tm + back'} : ph == 1 ? p : ph == 2 ? pc : ph == 3 ? pc + back * um : pc + (j == 0 ? E.xyyy : j == 1 ? E.yxyy : E.yyxy));
      if (ph == 0) {
        if (e < mO) { mO = e; tb = tm; }
        tm += max(abs(e), .15);
        j++;
      } else if (ph == 1) ph = e < .02 ? 5 : 2;
      else if (ph == 2) {
        mN = e; fa = mN; fb = mO; j = 0;
        ph = mN > .002 ? 3 : 5;
      } else if (ph == 3) {
        if (e > 0.) { ua = um; fa = e; } else { ub = um; fb = e; }
        if (++j == 4) { j = 0; ph = 4; }
      } else {
        if (j == 0) g.x = e; else if (j == 1) g.y = e; else g.z = e;
        if (++j == 3) ph = 5;
      }
      if (ph == 3) um = clamp(ua + (ub - ua) * fa / (fa - fb), ua + .1 * (ub - ua), ub - .1 * (ub - ua));
    }
    // the canvas a mover has left: how long ago its edge passed this line of sight (0 now, 1 on the slice he came from), and the tone of the stroke on its face that passed
    if (mN > .002) {
      un = ua + (ub - ua) * fa / (fa - fb);
      g = (g - mN) / E.x;
      vec4 ft = anchor(pc - vec4(g, 0.) * mN / max(dot(g, g), .01), vec4(g, 0.));
      tone = noise(vec3(ft.x * 16., ft.y * 1.5, ft.z));
    }
` : `    for (int i = 0; i < 20 && tm < te; i++) {
      float e = solid(${B ? 'SPL(ro + rd * tm)' : 'ro + rd * tm + back'});
      if (e < mO) { mO = e; tb = tm; }
      tm += max(abs(e), .15);
    }
    vec4 pc = ${B ? 'SP(ro + rd * tb, 0.);\n    back.w = SWL(pc) - SW(pc);' : 'ro + rd * tb;'}
    // not where the same body has only drawn back under this line of sight (d0 says that)
    float mN = mO < 0. && !(d0 < 0. && solid(p) < .02) ? solid(pc) : 0.;
    // the canvas a mover has left: how long ago its edge passed this line of sight (0 now, 1 on the slice he came from), and the tone of the stroke on its face that passed
    if (mN > .002) {
      // the w on which the mover's face crossed that point, between the two slices
      float ua = 0., ub = 1., fa = mN, fb = mO;
      for (int i = 0; i < 4; i++) {
        float um = clamp(ua + (ub - ua) * fa / (fa - fb), ua + .1 * (ub - ua), ub - .1 * (ub - ua)), fm = solid(pc + back * um);
        if (fm > 0.) { ua = um; fa = fm; } else { ub = um; fb = fm; }
      }
      un = ua + (ub - ua) * fa / (fa - fb);
      vec3 g = (vec3(solid(pc + E.xyyy), solid(pc + E.yxyy), solid(pc + E.yyxy)) - mN) / E.x;
      vec4 ft = anchor(pc - vec4(g, 0.) * mN / max(dot(g, g), .01), vec4(g, 0.));
      tone = noise(vec3(ft.x * 16., ft.y * 1.5, ft.z));
    }
`}`; };

/** A place for the shader: its air boxes, the boxes only seen, solid shapes in the air (GLSL that defines `float solid(vec4 p)`, or none), the glow of its way out at p; `flatW` keeps ribs and shafts off the odd w, where they would pop in and out as he slides; `light` adds to the colour (GLSL, sees ro rd t); `m` declares `uniform vec4 uM[4]` (a demo's numbers) before `solid`; `bend` bends his slice (needs `m`); `shared`: the matter's repeated probes go through one call each in a loop, a shorter compile (T1876). */
export interface Place { boxes: Box[]; over: Box[]; solid: string; exit: string; flatW?: boolean; light?: string; paint?: Paint; m?: boolean; bend?: Bend; open?: Open; dress?: string; shared?: boolean; split?: boolean; probe?: string }
/** A place under the open sky (T1853): no torn shell, its own reach, haze, light and sky; the floor at y 0 is the sea that mirrors it. */
export interface Open {
  far: number;
  top: number;
  steps?: number;
  haze: [number, number];
  /** The direction to its light, no w. */
  sun: V4;
  /** GLSL that defines `vec3 skyCol(vec4 rd)`. */
  sky: string;
  /** GLSL vec2 in rd: a sky stroke's place for the stroke pass. */
  skyAnchor?: string;
  /** Steps of the sea's mirror march, 12 when left out. */
  mirror?: number;
}
/** A slice that is not flat (T1830), GLSL each: `w` the slice's w at p, `k` a bound on its slope, `cut` the ray's t where w jumps (in ro, rd; none: 1e5); `was` the slice's w at p SETTLE ago (reads uM; needed with paint). */
export interface Bend { w: string; k: string; cut?: string; was?: string }
/** The slice's w, its point at p (s along w beside it), the ray's origin for the halo of a light at l. */
const bendSrc = (b: Bend): string => `${BEND_GLSL}float SW(vec4 p){ return ${b.w}; }
vec4 SP(vec4 p, float s){ p.w = SW(p) + s; return p; }
#define BRO(l) (ro + vec4(0., 0., 0., SW(l) - uPos.w))
${b.was ? `// the slice he came from, and its point at p
float SWL(vec4 p){ return ${b.was}; }
vec4 SPL(vec4 p){ p.w = SWL(p); return p; }
` : ''}`;
/** A place drawn for the stroke pass (T1808): GLSL that defines \`vec4 anchor(vec4 p, vec4 n)\` (a stroke's place on its 4D surface), and its lights' own glow as a vec2 (sees ro rd t). Needs \`solid\`. */
export interface Paint {
  anchor: string;
  glow: string;
  /** His view under the strokes at this fraction of the render scale (1 when left out). */
  view?: number;
}
/** A pass of a split place (T1878): its fragment shader and how many float textures it writes. */
export interface Pass { frag: string; outs: number }
/** The textures a split place's passes write, in order, by the name the view reads each by: the march (t, kind, edge), the normal, the near probes (c0, ao, crease, d0), the far ones (sun, ca, ck, rk), the mirror's reach (rt), the place's probe, the mover (un, tone). */
const slots = (pl: Place): string[] => ['A', 'N', 'C', 'D', 'F', ...(pl.probe ? ['probe'] : []), ...(pl.paint ? ['H'] : [])];
const PILOT: Place = { boxes: BOXES, over: OVER, solid: '', exit: `smoothstep(${f(EXIT_Z - 1.2)}, ${f(EXIT_Z + 1)}, p.z) * step(p.w, 1.)` };

/** The view's shader for a place. */
export const frag = (pl: Place): string => { const P = pl.paint, B = pl.bend, O = pl.open, S = !!pl.split;
  if (P && B && !B.was) throw new Error('frag: a painted place with a bend needs bend.was, the slice it had SETTLE ago');
  if (S && (!O || !pl.solid)) throw new Error('frag: a split place needs open and solid');
  return `#version 300 es
precision highp float;
uniform vec2 uRes;
uniform float uTime, uFade, uOut, uNear;
uniform vec4 uPos, uR, uU, uF, uA, uGaze, uSide;
uniform vec4 uLamp[${LIT}], uHead, uHeart, uHz;
uniform float uLampK[${LIT}], uHzR;
// what his slice can hold of the creature: uN bones (start, axis over length, hidden side, section u v, then ra rb its kink's radius id, then kink, points over length, rise along its side), part by part, a sphere and a run of bones each
uniform int uParts, uN;
uniform ivec2 uRange[${PARTS}], uNh;
uniform vec4 uSph[${PARTS}];
uniform float uSphR[${PARTS}];
uniform vec4 uBa[${N}], uBe[${N}], uBs[${N}], uBu[${N}], uBv[${N}], uBp[${N}], uBq[${N}];
// the bones of the slice beside his one way (the first uNh.x) and the other (to uNh.y), moved into his
uniform vec4 uHa[${2 * N}], uHb[${2 * N}], uHq[${2 * N}];
const int KIND[${N}] = int[${N}](${KIND.join(', ')});
${S ? `// what the passes before this one found (T1878)\nuniform highp sampler2D ${slots(pl).map((_, i) => `uS${i}`).join(', ')};\n` : ''}${P ? `// for the stroke pass: o colour and how the w he came from differs here; o1 the stroke's anchor, depth, surface; o2 the lights' glow, when a mover uncovered this, its stroke's tone
layout(location = 0) out vec4 o;
layout(location = 1) out vec4 o1;
layout(location = 2) out vec4 o2;
uniform float uWl;` : 'out vec4 o;'}

const float GD = ${f(BESIDE)};

float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
${NOISE}float fbm(vec3 p){ return .5 * noise(p) + .3 * noise(p * 2.3 + 7.) + .2 * noise(p * 5.1 + 3.); }

#define W(x) (x)
#define WA(q, u, r) (r - length(vec2(q + r, u)))
${S ? (pl.m ? 'uniform vec4 uM[4];\n' : '') : AIR(pl)}${B ? bendSrc(B) : ''}${O ? O.sky : ''}
${S ? '' : seenSrc(pl)}

// the wrong sky, a whorl on the sphere of 4D directions: x its light, y stars, z the phase along its arms, w the angle from its centre
vec4 sky(vec4 rd){
  float c = dot(rd, ${v(SC)});
  vec3 u = vec3(dot(rd, ${v(S1)}), dot(rd, ${v(S2)}), dot(rd, ${v(S3)}) + .12 * (uPos.w - 3.));
  float r = length(u), arm = 2. * atan(u.y, u.x) + 5.5 * log(r + .04) + 3. * u.z + .45 * uPos.w - .02 * uTime;
  float lit = smoothstep(-.35, .25, c), x = ((.5 + .5 * sin(arm)) * (1.15 - .55 * r) + .25 * exp(-r * r * 3.) + 1.3 * exp(-r * r * 26.)) * lit;
  vec3 sp = u * 34. + c * 7., si = floor(sp);
  float st = step(.93, hash3(si)) * smoothstep(.3, .05, length(fract(sp) - .5 - .25 * (vec3(hash3(si + 3.), hash3(si + 7.), hash3(si + 11.)) - .5)));
  // falling lights, hung still
  float az = atan(rd.x, rd.z) * 7. + rd.w * 5., id = floor(az), e0 = .25 + .5 * hash(vec2(id, 2.));
  st += .8 * step(.7, hash(vec2(id, 9.))) * smoothstep(.06, .0, abs(fract(az) - .5)) * smoothstep(e0, e0 + .015, rd.y) * smoothstep(e0 + .35, e0, rd.y);
  return vec4(x, st * lit, arm, r);
}

${S ? '' : `// a bone: a shard of black glass, every face a plane; mirrors sdBone. h along it, its section (qs hidden side, qu qv the five faces), y along the creature's hidden side
${SHARD}// at the hit only: rings (the five faces over their radius), the hidden coordinate, its half-width, the face's normal, how far to the nearest edge
vec3 gHit;
vec4 gN;
float gEdge;
float bone(vec4 p, int k){
  vec4 pa = p - uBa[k], pr = uBp[k], q = uBq[k], e = uBe[k];
  float h = dot(pa, e), qs = dot(pa, uBs[k]), y = dot(pa, uSide) - clamp(h, 0., 1.) * q.w;
  vec2 c = vec2(dot(pa, uBu[k]), dot(pa, uBv[k]));
  float rm = pr.z, r, ry, sh;
  if (h < 0.) { sh = pr.x / q.y; r = pr.x + h * sh; ry = pr.x; }
  else if (h < q.x) { sh = (rm - pr.x) / q.x; r = pr.x + h * sh; ry = r; }
  else if (h < 1.) { sh = (pr.y - rm) / (1. - q.x); r = rm + (h - q.x) * sh; ry = r; }
  else { sh = -pr.y / q.z; r = pr.y + (h - 1.) * sh; ry = pr.y; }
  float pg = max(max(max(dot(P0, c), dot(P1, c)), max(dot(P2, c), dot(P3, c))), dot(P4, c));
  return max(max(pg - ${f(FACE)} * r, abs(y) - ry), abs(qs) - ${f(CAP)} * ry) * inversesqrt(1. + sh * sh * dot(e, e));
}

// the two faces p lies most outside of so far: their values and normals
float gV1, gV2;
vec4 gN1, gN2;
void plane(float val, vec4 g){
  g = normalize(g);
  if (val > gV1) { gV2 = gV1; gN2 = gN1; gV1 = val; gN1 = g; } else if (val > gV2) { gV2 = val; gN2 = g; }
}

// the face of bone k that p lies on, its normal, and the nearest edge: of its own faces, its kinks, or where another bone meets it (d2)
void facet(vec4 p, int k, float d2){
  vec4 pa = p - uBa[k], pr = uBp[k], q = uBq[k], e = uBe[k], u = uBu[k], v = uBv[k];
  float h = dot(pa, e), qs = dot(pa, uBs[k]), ys = dot(pa, uSide) - clamp(h, 0., 1.) * q.w;
  vec2 c = vec2(dot(pa, u), dot(pa, v));
  float rm = pr.z, r, ry, sh, shy;
  if (h < 0.) { sh = pr.x / q.y; r = pr.x + h * sh; ry = pr.x; shy = 0.; }
  else if (h < q.x) { sh = (rm - pr.x) / q.x; r = pr.x + h * sh; ry = r; shy = sh; }
  else if (h < 1.) { sh = (pr.y - rm) / (1. - q.x); r = rm + (h - q.x) * sh; ry = r; shy = sh; }
  else { sh = -pr.y / q.z; r = pr.y + (h - 1.) * sh; ry = pr.y; shy = 0.; }
  gV1 = gV2 = -1e9;
  plane(dot(P0, c) - ${f(FACE)} * r, P0.x * u + P0.y * v - ${f(FACE)} * sh * e);
  plane(dot(P1, c) - ${f(FACE)} * r, P1.x * u + P1.y * v - ${f(FACE)} * sh * e);
  plane(dot(P2, c) - ${f(FACE)} * r, P2.x * u + P2.y * v - ${f(FACE)} * sh * e);
  plane(dot(P3, c) - ${f(FACE)} * r, P3.x * u + P3.y * v - ${f(FACE)} * sh * e);
  plane(dot(P4, c) - ${f(FACE)} * r, P4.x * u + P4.y * v - ${f(FACE)} * sh * e);
  plane(abs(ys) - ry, sign(ys) * (uSide - (h > 0. && h < 1. ? q.w : 0.) * e) - shy * e);
  plane(abs(qs) - ${f(CAP)} * ry, sign(qs) * uBs[k] - ${f(CAP)} * shy * e);
  float pg = max(max(max(dot(P0, c), dot(P1, c)), max(dot(P2, c), dot(P3, c))), dot(P4, c));
  gN = gN1;
  float cs = dot(gN1, gN2), il = inversesqrt(dot(e, e));
  gEdge = min((gV1 - gV2) * inversesqrt(max(1. - cs * cs, .01)), min(min(abs(h), abs(h - 1.)), abs(h - q.x)) * il * .5);
  gEdge = min(gEdge, max(d2, 0.));
  gHit = vec3(pg / (${f(FACE)} * max(r, 1e-4)), ys, ry);
}

// the parts and the bones this pixel's ray passes close to, a bit each
int gParts;
uint gLo, gHi;

// the creature at p on this pixel's ray: only the bones the ray passes; gK is the nearest, gD2 the next
int gK;
float gD2;
// fast: a bone whose section lies surely farther than the nearest so far, or than cap, is skipped (its field is at least a fifth of how far p is beyond it)
float pres(vec4 p, bool fast, float cap){
  float d = cap;
  gD2 = 1e5;
  for (int g = 0; g < uParts; g++) if ((gParts >> g & 1) != 0)
    for (int k = uRange[g].x; k < uRange[g].y; k++) if (((k < 32 ? gLo >> k : gHi >> (k - 32)) & 1u) != 0u) {
      vec4 pa = p - uBa[k], pr = uBp[k];
      float h = dot(pa, uBe[k]), far = sqrt(max(dot(pa, pa) - h * h / dot(uBe[k], uBe[k]), 0.)) - max(max(pr.x, pr.y), pr.z) * ${f(SPAN)};
      if (!fast || far <= 0. || .2 * far < d) {
        float e = bone(p, k);
        if (e < d) { gD2 = d; d = e; gK = k; } else gD2 = min(gD2, e);
      }
    }
  return d;
}

`}// light gathered along a ray from a point of light at L: the integral of 1 / (1 + k r^2), in closed form
float halo(vec4 ro, vec4 rd, float T, vec4 L, float k){
  vec4 d = ro - L;
  float b = dot(d, rd), m = sqrt(max(dot(d, d) - b * b, 0.) + 1. / k);
  return (atan((T + b) / m) - atan(b / m)) / (k * m);
}

struct S {
  int kind, bk;            // 0 the sky, 1 matter, 2 the creature; its bone's kind
  vec4 p, n, sk, rs;       // sk: the sky behind; rs: the sky in the mirror
  float t, facing, aa, hz;
  float cold, warm, ao, crease, edge;
  float gl, fac, fe;       // black glass; a facet's tone, its edge
  float tr, rec;           // tracery: its bars, its dark lights
  float tc, tally, strata, grout, ca, ck, exitl, joint, tone;
  float flame, fmin, glow, core, eyeg, hg, ga, gk;
  float rk, rt, rg, rf;    // the mirror: rock (1) or sky, how far, lamp light, the nearest flame
  float spec, beat, eye, cut, cs, rings, leak, ry, fx, ex;  // fx: a facet lit by what it mirrors; ex: its edges
  bool fl;
};

const vec3 EXIT = vec3(1., .95, .78);

vec3 ramp(float v, vec3 a, vec3 b, vec3 c, vec3 d, vec3 e){
  v = clamp(v, 0., 1.) * 4.;
  return v < 1. ? mix(a, b, v) : v < 2. ? mix(b, c, v - 1.) : v < 3. ? mix(c, d, v - 2.) : mix(d, e, v - 3.);
}
float steps(float v, float n){ v = clamp(v, 0., 1.) * n; return (floor(v) + smoothstep(.3, .7, fract(v))) / n; }

// one grid of brush dabs: two random numbers, the bristles, the distance to the dab's edge
vec4 dab1(vec2 g){
  g.y += hash(vec2(floor(g.x), 3.));
  vec2 id = floor(g), f = fract(g);
  return vec4(hash(id), hash(id + 17.3), noise(vec3(g.x * 7., g.y * .5, 1.)), min(min(f.x, 1. - f.x), min(f.y, 1. - f.y)));
}
// dabs fixed to the surface at c, running along c.y, len times longer than wide, sized to the distance
// a size keeps its seed across a level's border (a sphere about his eye), so no circle is drawn there
vec4 dab(vec2 c, float t, float len){
  float l = log2(max(t, .5) * 90. / (1.3 * min(uRes.x, uRes.y))), m = floor(l), sc = exp2(m);
  vec2 k = vec2(1., 1. / len);
  return mix(dab1(c * k / sc + 5. * m), dab1(c * k / (2. * sc) + 5. * (m + 1.)), smoothstep(.6, 1., fract(l)));
}

// Tidewater, painted: an oil nocturne. Dabs fixed to the stone, values in six steps whose borders are the dabs, cold ramp, warm only at a flame
const vec3 TK = vec3(.012, .013, .022), TP = vec3(.025, .055, .09), TV = vec3(.09, .19, .2), TB = vec3(.47, .56, .47), TW = vec3(.95, .92, .74), TO = vec3(1., .56, .14);
vec3 tideSky(vec4 k, vec4 d){
  float v = steps(k.x * .95 + (d.x - .5) * .14, 7.);
  return ramp(v, vec3(.014, .022, .04), vec3(.05, .085, .11), vec3(.27, .35, .33), vec3(.7, .75, .61), TW) * (.93 + .14 * d.z) + TW * k.y;
}
vec3 tide(S s, vec2 fc){
  vec3 ana = vec3(1., .33, .08), kata = vec3(.2, .8, .85), haze = vec3(.07, .115, .135), col;
  if (s.kind == 0) col = ${O ? 's.sk.rgb' : `tideSky(s.sk, ${P ? 'vec4(.5, .5, .5, 1.)' : 'dab(vec2(s.sk.z * .16, log(s.sk.w + .04) * .5), 1.6, 3.)'})`};
  else if (s.kind == 1) {
    vec4 d = ${P ? 'vec4(.5, .5, .5, 1.)' : 's.fl ? dab(vec2(s.p.z, s.p.x + s.p.w), s.t, 4.) : dab(vec2(s.tc, s.p.y), s.t, 2.5)'};
    if (s.flame > .5) col = TW;
    else if (s.fl) {
      // the mirror: the sky and the black of the hall, laid in long level strokes
      col = s.rk > .5 ? mix(TK, haze, smoothstep(2., 14., s.rt)) * (.7 + .6 * d.x) : ${O ? 's.rs.rgb' : 'tideSky(s.rs, d)'};
      col = col * (.6 + .25 * d.z) + vec3(.55, .75, 1.) * .1 * s.rg + TO * (exp(-s.rf * 9.) + .5 * steps(s.warm, 4.)) + TP * .2 * s.cold * d.y;
      col *= 1. - .45 * s.grout;
      col += ${P ? '.04' : 's.grout'} * (ana * s.ca + kata * s.ck) * .3 * smoothstep(8., 3., s.t);
    } else {
      float alb = mix(${P ? '.66 + .16 * s.tone' : '.55 + .4 * s.tone'}, .1, s.gl)${P ? '' : ' * (1. - .5 * s.joint)'} * (1. - .65 * s.rec);
      float v = 1.5 * s.cold * alb + s.gl * (pow(s.fac, 6.) * .5 + .1 * s.fe) * (.1 + s.cold) + .15 * s.tr * s.cold;
      v = pow(clamp(v * mix(.3, 1., s.ao), 0., 1.), .6);
      col = ramp(steps(v + (d.x - .5) * .16, 6.), TK, TP, TV, TB, TW) * (.88 + .24 * d.z);
      col += TO * steps(s.warm * (.7 + .6 * d.y), 4.) * (.3 + .5 * alb);
      col *= 1. - .35 * s.crease;
      col = mix(col, TB * (.5 + s.cold), .85 * s.tally);
      col = mix(col, TK, .8 * s.strata);
      col += (ana * s.ca + kata * s.ck) * ${P ? '.07' : '(.04 + .7 * max(s.joint, s.fe))'};
    }
    col += TW * .05 * smoothstep(.06, .0, d.w) * s.cold;
    col = mix(col, EXIT, s.exitl);
    col = ${O ? 'mix(col, s.sk.rgb, s.hz)' : 'mix(col, haze * (1. + 4. * s.exitl), s.hz * .9)'};
    col *= .55 + .45 * smoothstep(.0, .012, s.edge);
  } else {
    // black glass: the sky on its rim, one sharp light; colour only where his slice cuts it
    vec3 em = s.cs > 0. ? ana : kata;
    col = TK * .5 + TB * .9 * pow(1. - s.facing, 2.5) * smoothstep(-.4, .5, s.ry) + TW * 2. * s.spec + TB * .7 * s.fx;
    col = mix(col + em * .25 * s.leak, em * (.25 + 1.5 * s.rings), s.cut);
    col = mix(col, mix(TB, TK, s.cut), .55 * s.ex);
    if (s.bk == ${VITAL}) col += vec3(1., .12, .05) * (.1 + 1.3 * s.beat) * (.3 + .7 * s.facing);
    col = mix(col, vec3(.8, 1., .85) * (.3 + .9 * uNear), smoothstep(0., .5, s.eye));
  }
  col += vec3(.5, .72, 1.) * (.06 * s.glow + 3. * s.core) + TO * .9 * exp(-s.fmin * 14.) + vec3(.6, 1., .8) * .2 * s.eyeg + vec3(1., .12, .05) * .35 * s.hg;
  col = mix(col, ana * .45, .35 * (1. - exp(-s.ga * .6)));
  col = mix(col, kata * .35, .35 * (1. - exp(-s.gk * .6)));
  ${P ? 'return col;' : `// linen under the paint
  return col * (.95 + .07 * sin(fc.x * 2.1) * sin(fc.y * 2.1)) + (hash(fc) - .5) * .02;`}
}
${P ? P.anchor : ''}
void main(){
  vec2 fc = gl_FragCoord.xy, uv = (2. * fc - uRes) / min(uRes.x, uRes.y);
  vec3 rd3 = normalize(vec3(uv, 1.3));
  vec4 rd = rd3.x * uR + rd3.y * uU + rd3.z * uF, ro = uPos;
  S s;
  s.kind = 0; s.edge = 1.; s.ga = 0.; s.gk = 0.; s.fmin = 9.;
  float t = .02, last = 1e5, lastT = 1.;${B ? `
  // the slice bent: a step over the path's speed, a landing on its cut, far hits kept within .01 of the surface
  float K = ${B.k}, KS = inversesqrt(1. + K * K), tK = ${B.cut ?? '1e5'}, HC = K > 0. ? .01 : 1e5;` : ''}
${S ? `  ivec2 ip = ivec2(fc);
  vec4 ${slots(pl).map((x, i) => `${x} = texelFetch(uS${i}, ip, 0)`).join(', ')};
  t = A.x; s.kind = int(A.y); s.edge = A.z;
` : `  // which bones the ray passes: inside the sphere of the bone's part, then the tube round the bone; then where it enters the nearest, tC
  vec4 hz = ro - uHz;
  float hq = dot(hz, rd), tC = 1e5;
  bool passes = hq * hq - dot(hz, hz) + uHzR * uHzR > 0.;
  gParts = 0; gLo = 0u; gHi = 0u;
  for (int g = 0; g < (passes ? uParts : 0); g++) {
    vec4 oc = ro - uSph[g];
    float bq = dot(oc, rd);
    if (bq * bq - dot(oc, oc) + uSphR[g] * uSphR[g] > 0.) for (int k = uRange[g].x; k < uRange[g].y; k++) {
      vec4 q = uBq[k], ba = uBe[k] / dot(uBe[k], uBe[k]), w0 = ro - uBa[k], wm = w0 - (.5 + .5 * (q.z - q.y)) * ba;
      float l2 = dot(ba, ba), b = dot(rd, ba), d0 = dot(rd, w0), den = max(l2 - b * b, 1e-4 * l2);
      float R = max(max(uBp[k].x, uBp[k].y), uBp[k].z) * ${f(FAT)} + .06, rs = .5 * sqrt(l2) * (1. + q.y + q.z) + R, h = (dot(ba, w0) - d0 * b) / den, tc = b * h - d0, bm = dot(wm, rd);
      vec4 c = w0 + rd * tc - ba * h;
      float cy = (R * R - dot(c, c)) * l2 / den, sp = bm * bm - dot(wm, wm) + rs * rs;
      vec2 hk = cy > 0. && sp > 0. ? shard(w0, rd, k, tC, ${f(EDGE)}) : vec2(1e5, 0.);
      if (hk.y > 0.) {
        gParts |= 1 << g;
        if (k < 32) gLo |= 1u << k; else gHi |= 1u << (k - 32);
        tC = min(tC, hk.x);
      }
    }
  }
  for (int i = 0; i < ${O?.steps ?? 80}; i++) {
    vec4 p = ${B ? 'SP(ro + rd * t, 0.)' : 'ro + rd * t'};
    float d = seen(p);
    s.fmin = min(s.fmin, gFl);
    // a step that went into the rock (the far wall on a rib's z doubles a shaft's field there) goes back to where the field crossed 0
    if (d < ${B ? 'min(.001 + .0012 * t, HC) * KS' : '.001 + .0012 * t'}) { s.kind = 1; if (d < 0.${B ? ' && (t < tK || lastT > tK)' : ''}) t = mix(lastT, t, last / (last - d)); break; }
    // a silhouette: the ray came near something and left it again
    if (d > last && last < .5 * lastT) s.edge = min(s.edge, last / lastT);
    last = d; lastT = t;
    ${B ? 't = t < tK && t + d * KS > tK ? tK + .001 : t + d * KS;' : 't += d;'}
    if (t >= tC) { t = tC; s.kind = 2; break; }
    if (t > ${f(O?.far ?? 30)} || (p.y > ${f(O?.top ?? 14)} && rd.y > 0.)) { t = ${f(O?.far ?? 30)}; break; }
  }
${P ? `  // two more steps onto the surface: a depth left ragged by the march (in rings about a flame) sends the strokes' colour astray
  if (s.kind == 1) ${pl.shared ? `for (int j = 0; j < 2; j++) t += ${B ? 'seen(SP(ro + rd * t, 0.)) * KS' : 'seen(ro + rd * t)'};` : `{ ${B ? 't += seen(SP(ro + rd * t, 0.)) * KS; t += seen(SP(ro + rd * t, 0.)) * KS;' : 't += seen(ro + rd * t); t += seen(ro + rd * t);'} }`}
` : ''}  // its silhouette: how near the ray came to each bone it passed, where it passed the bone's axis
  if (s.kind != 2) for (int k = 0; k < uN; k++) if (((k < 32 ? gLo >> k : gHi >> (k - 32)) & 1u) != 0u) {
    vec4 ba = uBe[k] / dot(uBe[k], uBe[k]), w0 = ro - uBa[k];
    float l2 = dot(ba, ba), b = dot(rd, ba), d0 = dot(rd, w0), tc = clamp(b * (dot(ba, w0) - d0 * b) / max(l2 - b * b, 1e-4 * l2) - d0, .02, t);
    s.edge = min(s.edge, max(bone(ro + rd * tc, k), 0.) / tc);
  }
  // what of it lies in the two slices beside his: each bone's glow along the ray, in closed form
  for (int k = 0; k < (passes ? uNh.y : 0); k++) {
    vec4 ba = uHb[k] - uHa[k], w0 = ro - uHa[k], q = uHq[k], wm = w0 - .5 * ba;
    float l2 = dot(ba, ba), bm = dot(wm, rd), rs = .5 * sqrt(l2) + max(q.x, q.y) + .5, g = 0.;
    if (dot(wm, wm) - bm * bm < rs * rs) {
      float b = dot(rd, ba), d0 = dot(rd, w0), h = clamp((dot(ba, w0) - d0 * b) / max(l2 - b * b, 1e-6), 0., 1.), tt = b * h - d0;
      vec4 c = w0 + rd * tt - ba * h;
      float r = mix(q.x, q.y, h) * (1. - q.z * 4. * h * (1. - h)), cc = dot(c, c);
      g = (.35 * exp(-6. * max(sqrt(cc) - r, 0.)) + 2. * sqrt(max(r * r - cc, 0.))) * step(0., tt) * step(tt, t);
    }
    if (k < uNh.x) s.ga += g; else s.gk += g;
  }
  if (s.kind == 2) { s.ga *= .2; s.gk *= .2; }
`}  vec4 p = ${B ? 'SP(ro + rd * t, 0.)' : 'ro + rd * t'}, n = vec4(0., 1., 0., 0.);
  const vec2 E = vec2(.004, 0.);
  float fl0 = 9.${pl.shared ? ', c0 = 0.' : ''};
  if (s.kind == 1) {
${S ? '    n = N;\n' : `${pl.shared ? `    // c0, then the field a step along x, y, z and w
    vec4 nd;
    for (int j = 0; j < (p.y > .003 ? 5 : 1); j++) {
      float e = seen(p + (j == 1 ? E.xyyy : j == 2 ? E.yxyy : j == 3 ? E.yyxy : j == 4 ? E.yyyx : E.yyyy));
      if (j == 0) { c0 = e; fl0 = gFl; } else if (j == 1) nd.x = e; else if (j == 2) nd.y = e; else if (j == 3) nd.z = e; else nd.w = e;
    }
    if (p.y > .003) n = normalize(nd - c0);` : `    float c0 = seen(p); fl0 = gFl;
    if (p.y > .003) n = normalize(vec4(seen(p + E.xyyy), seen(p + E.yxyy), seen(p + E.yyxy), seen(p + E.yyyx)) - c0);`}`}
  }
${S ? '' : `  int hit = gK;
  if (s.kind == 2) { pres(p, false, 1e5); hit = gK; facet(p, hit, gD2 - bone(p, hit)); n = gN; }
  vec3 at = gHit;
`}  vec3 ns = vec3(dot(n, uR), dot(n, uU), dot(n, uF));
  s.p = p; s.n = n; s.t = t;
  s.facing = clamp(-dot(normalize(ns + 1e-5), rd3), 0., 1.);
  s.aa = t * 2. / (1.3 * min(uRes.x, uRes.y)) / max(s.facing, .2);
  s.hz = smoothstep(${f(O?.haze[0] ?? 3)}, ${f(O?.haze[1] ?? 12)}, t);
  s.fl = s.kind == 1 && n.y > .5 && p.y < .02;
  s.ao = 1.; s.crease = 0.; s.tally = 0.; s.grout = 0.; s.ca = 0.; s.ck = 0.; s.tc = 0.; s.exitl = 0.; s.joint = 0.; s.tone = .5;
  s.eye = -1.; s.cut = 0.; s.cs = 1.; s.rings = 0.; s.leak = 0.; s.ry = 0.; s.bk = 0; s.fx = 0.; s.ex = 0.;
  s.gl = 0.; s.fac = 0.; s.fe = 0.; s.tr = 0.; s.rec = 0.; s.flame = 0.; s.cold = 0.; s.warm = 0.;
  s.rk = 0.; s.rt = 0.; s.rg = 0.; s.rf = 9.; s.sk = vec4(0.); s.rs = vec4(0.);
  ${O ? 's.sk = vec4(skyCol(rd), 0.);' : 'if (s.kind == 0) s.sk = sky(rd);'}
  // lamps and its eye: points of light in 4D, on the surface and gathered along the ray
  float gas = 0.;
  s.glow = 0.; s.core = 0.;
  s.spec = s.kind == 2 ? pow(s.facing, 120.) / (1. + t * t * .1) : 0.;
  // its heart: two beats, quicker as it nears; a point of light in 4D
  float hb = fract(uTime * (.9 + 1.1 * uNear));
  s.beat = exp(-9. * hb) + .6 * exp(-9. * fract(hb + .72));
  s.hg = s.beat * halo(ro, rd, t, uHeart, 14.);
  for (int i = 0; i < ${LIT}; i++) {
    vec4 l = uLamp[i] - p;
    float d2 = dot(l, l);
    s.glow += uLampK[i] * halo(${B ? 'BRO(uLamp[i])' : 'ro'}, rd, t, uLamp[i], 2.5);
    s.core += uLampK[i] * halo(${B ? 'BRO(uLamp[i])' : 'ro'}, rd, t, uLamp[i], 150.);
    if (s.kind != 0) gas += uLampK[i] * max(dot(n, l) * inversesqrt(d2), 0.) / (1. + .6 * d2);
    if (s.kind == 2) s.spec += uLampK[i] * pow(max(dot(n, normalize(l * inversesqrt(d2) - rd)), 0.), 200.) / (1. + .3 * d2);
  }
  vec4 eye = uHead + uGaze * .2, le = eye - p;
  s.eyeg = halo(ro, rd, t, eye, 5.);
  float eyed = s.kind == 1 ? max(dot(n, le) * inversesqrt(dot(le, le)), 0.) / (1. + 1.4 * dot(le, le)) : 0.;
${S ? '' : `  if (s.kind == 2) {
    s.bk = KIND[int(uBp[hit].w)];
    // the cut: the surface faces the axis he cannot see, and the body goes on behind it into ana or kata
    float na = dot(n, uA), sg = na > 0. ? 1. : -1.;
    float deep = clamp(-pres(p - sg * uA * .2, true, 1e5) / .2, 0., 1.);
    s.cut = smoothstep(.62, .8, abs(na));
    // the cut seen through the glass: light near the face the slice makes, none in the middle of a piece
    float sw = dot(uSide, uA), rho = at.x;
    s.leak = pow(clamp(abs(at.y) / at.z, 0., 1.), 9.) * abs(sw) * (.25 + .75 * s.facing) * (1. - s.cut);
    s.cs = s.cut > .01 ? -sg : -sign(at.y * sw);
    // a section: rings round the bone's axis, a little veined, brightest at its middle where the body is thick through w
    float fine = smoothstep(.25, .08, s.aa / at.z);
    s.rings = mix(.5, .5 + .5 * cos(rho * 25. + 2. * noise(p.xyz * 7. + p.w * 3.)), fine) * (.25 + .75 * deep) * (1.15 - rho) + .8 * pow(max(1. - rho, 0.), 4.);
    s.ry = reflect(rd3, normalize(ns + 1e-5)).y;
    // each facet mirrors one thing: the torn sky above, a jet, or the black of the hall; so one facet is lit beside a black one
    vec4 rf = reflect(rd, n);
    float fx = sky(rf).x * smoothstep(.25, .5, rf.y);
    for (int i = 0; i < ${LIT}; i++) { vec4 l = uLamp[i] - p; fx += uLampK[i] * smoothstep(.9, .96, dot(rf, l) * inversesqrt(dot(l, l))); }
    s.fx = smoothstep(.55, .75, fx) * (1. - s.cut);
    s.ex = 1. - smoothstep(.6 * s.aa, 1.6 * s.aa + .002, gEdge);
    // the eye opens as it nears: a ring round where it looks
    vec4 dh = p - uHead;
    if (length(dh) < ${f(RADII[HEAD] * 1.3)}) s.eye = (1. - abs(dot(normalize(dh), uGaze) - .45) / (.05 + .1 * uNear)) * (1. - s.cut);
  }
`}  float wmix = length(vec3(uR.w, uU.w, uF.w));
  s.strata = (1. - smoothstep(.012, .014 + s.aa, abs(fract(p.w + .5) - .5))) * smoothstep(.03, .2, wmix);
  if (s.kind == 1) {
    s.flame = step(fl0, .03);
${S ? '    s.ao = C.y;\n    s.crease = C.z;\n' : `    s.ao = clamp(seen(p + n * .4) / .4, 0., 1.);
    float ce = .02 + 1.5 * s.aa;
    if (p.y > .003) s.crease = 1. - smoothstep(.55, .95, seen(p + n * ce) / ce);
`}    s.exitl = ${pl.exit};
    // the light of the sky comes down its own 4D way, through the tear
    const vec4 SC = ${v(O ? unit(O.sun) : SC)};
${S ? '    float sun = D.x;\n' : `    float sun = max(dot(n, SC), 0.), ts = .25;
    for (int i = 0; i < 4 && sun > .001; i++) {
      float e = air(p + n * .03 + SC * ts);
      sun = min(sun, 5. * e / ts);
      ts += max(e, .9);
      if (ts > 16.) break;
    }
    sun = max(sun, 0.);
`}    s.cold = .035 + .6 * sun + .22 * (.5 + .5 * n.y) * s.ao + 1.3 * gas + .2 * s.facing / (1. + t * t * .22) + eyed;
    s.warm = 1.3 / (1. + 30. * fl0 * fl0) * step(fl0, 8.);
${O ? '' : `    float yt = tearY(p);
    // stone turns to black glass toward its hall and at the tear, facet by facet
`}    vec3 fq = vec3(dot(p, vec4(.9, .5, .3, .6)), dot(p, vec4(-.4, .8, .55, -.3)), dot(p, vec4(.3, -.35, .9, .5))) * 1.5, ff = abs(fract(fq) - .5);
    s.fac = hash3(floor(fq));
${O ? '' : `    float g = 1. - smoothstep(0., 8., length(max(abs(p - vec4(-5.5, 0., 18., 3.8)) - vec4(1.5, 99., 8., 3.2), 0.)));
    g = .6 * g * g + .8 * smoothstep(yt - 2.5, yt, p.y);
    s.gl = smoothstep(-.04, .04, g - .15 - .85 * mix(noise(p.xyz * .8 + p.w * .6), fract(s.fac * 7.3), .25));
    s.fe = (1. - smoothstep(.0, .008 + 1.5 * s.aa, .5 - max(ff.x, max(ff.y, ff.z)))) * s.gl;
`}    if (s.fl) {
      s.tone = hash(floor(p.xz) + floor(p.w) * 7.);
${O ? '' : `      s.grout = 1. - smoothstep(.02, .02 + s.aa, min(abs(fract(p.x + .5) - .5), abs(fract(p.z + .5) - .5)));
      vec4 q = p + vec4(0., 1., 0., 0.);
      s.ca = step(.2, air(q + uA * 1.2));
      s.ck = step(.2, air(q - uA * 1.2));
`}      // the mirror: one more march, for the shapes and the sky only
      vec4 rr = rd - 2. * n * dot(rd, n);
      float rt = .06;
${S ? '      rt = F.x; s.rk = D.w;\n' : `      for (int i = 0; i < ${O?.mirror ?? 12}; i++) {
        vec4 q2 = ${B ? 'SP(p + rr * rt, 0.)' : 'p + rr * rt'};
        float e = ${O && pl.solid ? 'solid(q2)' : 'air(q2)'};
        if (e < .01 + .01 * rt) { s.rk = 1.; break; }
        rt += e * 1.35${B ? ' * KS' : ''};
        if (rt > ${O ? f(O.far) : '18.'} || q2.y > ${f(O?.top ?? 14)}) break;
      }
`}      s.rt = rt; s.rs = ${O ? 'vec4(skyCol(rr), 0.)' : 'sky(rr)'};
      for (int i = 0; i < ${LIT}; i++) ${B ? '{ vec4 pl = p + vec4(0., 0., 0., SW(uLamp[i]) - p.w); s.rg += uLampK[i] * (halo(pl, rr, rt, uLamp[i], 2.5) + 40. * halo(pl, rr, rt, uLamp[i], 150.)); }' : 's.rg += uLampK[i] * (halo(p, rr, rt, uLamp[i], 2.5) + 40. * halo(p, rr, rt, uLamp[i], 150.));'}
    } else if (abs(n.y) < .5) {
      // marks run left to right for him, right to left for his mirror image
      s.tc = (abs(n.w) > .5 ? (p.x + p.z) * .7071 : dot(p.xyz, cross(vec3(0., 1., 0.), n.xyz)))${P ? '' : ' + p.w'};
${O ? '' : `      float v = (p.y - 1.28) / .3, k = clamp(floor(p.w) + 1., 1., 7.);
      float u = fract(s.tc * .5) * 2. - 1. - .1 * (v - .5);
      float du = abs(u - (clamp(floor(u / .1 + k * .5), 0., k - 1.) - (k - 1.) * .5) * .1);
      s.tally = (1. - smoothstep(.016, .016 + s.aa, du)) * step(0., v) * step(v, 1.) * step(fl0, 8.5) * step(.3, s.facing + .3);
`}      // a wall that is not there a step along the hidden axis
      vec4 q = p - n * .45, h = uA - n * dot(n, uA);
${S ? '      s.ca = D.y; s.ck = D.z;' : `${pl.shared ? `      // the rock at q, then the air .7 and 1.4 along h, then against it
      float rock, a1, a2, k1, k2;
      for (int j = 0; j < 5; j++) {
        float e = air(q + h * (j == 1 ? .7 : j == 2 ? 1.4 : j == 3 ? -.7 : j == 4 ? -1.4 : 0.));
        if (j == 0) rock = step(e, 0.); else if (j == 1) a1 = e; else if (j == 2) a2 = e; else if (j == 3) k1 = e; else k2 = e;
      }
      s.ca = rock * max(step(0., a1), .5 * step(0., a2));
      s.ck = rock * max(step(0., k1), .5 * step(0., k2));` : `      float rock = step(air(q), 0.);
      s.ca = rock * max(step(0., air(q + h * .7)), .5 * step(0., air(q + h * 1.4)));
      s.ck = rock * max(step(0., air(q - h * .7)), .5 * step(0., air(q - h * 1.4)));`}`}
      // ashlar: courses, each stone its own tone
      float cy = p.y / .42, bx = s.tc / .9 + .5 * mod(floor(cy), 2.);
      s.joint = (1. - smoothstep(.008, .014 + s.aa, min(min(fract(cy), 1. - fract(cy)) * .42, min(fract(bx), 1. - fract(bx)) * .9))) * (1. - s.gl);
      s.tone = hash(vec2(floor(cy), floor(bx)));
${O ? '' : `      // blind tracery where the wall stands tall: under the gallery an arcade, over it two lights and an eye in each bay, glazed black
      if (abs(n.y) < .2 && p.y > 1.66 && air(vec4(p.x, 3.4, p.z, p.w) + n * .5) > 0.) {
        float bay = abs(n.x) > .5 ? p.z : abs(n.z) > .5 ? p.x : (p.x + p.z) * .7071, lw = .012 + s.aa, dn = 1., in2 = 0.;
        if (p.y < 2.5) {
          float ax = abs(mod(bay, .5) - .25);
          dn = p.y < 2.05 ? ax - .19 : length(vec2(ax + .19, p.y - 2.05)) - .38;
          dn = min(abs(dn), abs(p.y - 1.69));
        } else if (p.y > 3.25) {
          float bx2 = mod(bay + 1., 2.) - 1., hc = 3.9, ax = abs(abs(bx2) - .31);
          float big = p.y < hc ? abs(bx2) - .62 : length(vec2(abs(bx2) + .62, p.y - hc)) - 1.24;
          float li = p.y < hc - .3 ? ax - .25 : length(vec2(ax + .25, p.y - hc + .3)) - .5;
          float ey = length(vec2(bx2, p.y - hc - .5)) - .2;
          if (big < 0. && p.y > 3.3) { dn = min(abs(big), min(abs(li), abs(ey))); in2 = step(min(li, ey), 0.); }
          else dn = abs(big);
          dn = min(dn, abs(p.y - 3.3) + step(.62, abs(bx2)));
        }
        s.tr = 1. - smoothstep(lw, lw * 1.6 + .004, dn);
        s.rec = in2;
        if (in2 > .5) { s.gl = 1.; s.joint = 0.; s.fe = 1. - smoothstep(.0, .008 + 1.5 * s.aa, .5 - max(ff.x, max(ff.y, ff.z))); }
        s.joint *= 1. - s.tr;
      }
`}    } else { s.tc = p.x + p.w; s.tone = s.fac; }
  }
  vec3 col;
  float out_ = clamp(uOut * .5, 0., 1.), vig = dot(uv, uv) * .25;
  col = tide(s, fc) * (1. - (.3 + .5 * uNear) * vig);
${B ? `  // where the bent slice lies ana of his own w, warm; kata, cold; on it, as it is
  if (s.kind == 1) { float dw = p.w - uPos.w; col = mix(col, dw > 0. ? col * vec3(1.6, .95, .55) + vec3(.05, .02, 0.) : col * vec3(.55, .95, 1.6) + vec3(0., .02, .05), .8 * smoothstep(.03, .8, abs(dw))); }
` : ''}${pl.dress ?? ''}${P ? `  // the stroke on this surface point; against the slice he came from (uWl): d0 > 0 the surface is new here, < 0 it was inside the rock
  vec4 an = s.kind == 0 ? vec4(${O ? O.skyAnchor ?? 'vec2(atan(rd.x, rd.z) * 2., rd.y * 6.)' : 's.sk.z * .16, log(s.sk.w + .04) * .5'}, 1., 1.) : anchor(p, n);
  float d0 = 0., un = -1., tone = 0.;
  if (${B ? 'abs(SWL(p) - SW(p)) > 1e-5' : 'abs(uPos.w - uWl) > 1e-5'}) {
    vec4 back = vec4(0., 0., 0., ${B ? 'SWL(p) - SW(p)' : 'uWl - uPos.w'});
    if (s.kind == 1) d0 = ${S ? 'C.w' : `seen(p + back)${B ? (pl.shared ? ' - c0' : ' - seen(p)') : ''}`};
${S ? '    un = H.x; tone = H.y;\n' : moverSrc(pl)}  }
  vec2 gw = ${P.glow};
  // light is pigment too: the glow goes into the colour the strokes take
  o = vec4(col + vec3(.8, .92, 1.) * gw.y + TO * .6 * min(gw.x, 1.5), d0);
  o1 = vec4(an.xy, s.kind == 0 ? 1.6 : t, an.z);
  o2 = vec4(gw, un, tone);
}` : `${pl.light ? pl.light + '\n' : ''}  col = mix(col * (1. - uFade), EXIT, out_);
  o = vec4(col, 1.);
}`}`; };
/** A point on his ray as the place's slice holds it. */
const at = (pl: Place, x: string): string => (pl.bend ? `SP(${x}, 0.)` : x);

/** The head of a pass: his eye, the place's matter and slice, the rooms alone (air is the least of them and the solid shapes); `ins` textures read into their slots, then t and the hit p; `outs` written. */
const passHead = (pl: Place, ins: number, outs: number): string => `#version 300 es
precision highp float;
uniform vec2 uRes;
uniform vec4 uPos, uR, uU, uF, uA;
uniform float uWl;
${ins ? `uniform highp sampler2D ${slots(pl).slice(0, ins).map((_, i) => `uS${i}`).join(', ')};\n` : ''}${[...Array(outs).keys()].map((i) => `layout(location = ${i}) out vec4 o${i};`).join('\n')}

float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
${NOISE}
#define W(x) (x)
#define WA(q, u, r) (r - length(vec2(q + r, u)))
${AIR(pl)}${pl.bend ? bendSrc(pl.bend) : ''}${seenSrc(pl)}
float room(vec4 p){
  float d = -1e5, far = 1e5, rs = ribs(p), u, v, k; vec4 q;
${roomsSrc(false, pl)}
  return d;
}
${pl.paint ? pl.paint.anchor : ''}
void main(){
  vec2 fc = gl_FragCoord.xy, uv = (2. * fc - uRes) / min(uRes.x, uRes.y);
  vec3 rd3 = normalize(vec3(uv, 1.3));
  vec4 rd = rd3.x * uR + rd3.y * uU + rd3.z * uF, ro = uPos;
  ivec2 ip = ivec2(fc);
  const vec2 E = vec2(.004, 0.);${pl.bend ? `
  float K = ${pl.bend.k}, KS = inversesqrt(1. + K * K), tK = ${pl.bend.cut ?? '1e5'}, HC = K > 0. ? .01 : 1e5;` : ''}
${ins ? `  vec4 ${slots(pl).slice(0, ins).map((x, i) => `${x} = texelFetch(uS${i}, ip, 0)`).join(', ')};
  float t = A.x;
  vec4 p = ${at(pl, 'ro + rd * t')};
` : ''}`;

/** The march: t, kind (0 the sky, 1 matter), the silhouette's edge. */
const marchPass = (pl: Place, O: Open): string => { const B = pl.bend, P = pl.paint, n = O.steps ?? 80; return `${passHead(pl, 0, 1)}  float t = .02, last = 1e5, lastT = 1., edge = 1.;
  int kind = 0, k = 0;
  // the march${P ? ', then two more steps onto the surface, through the same call' : ''}
  for (int i = 0; i < ${n + (P ? 2 : 0)}; i++) {
    vec4 p = ${at(pl, 'ro + rd * t')};
    float d = seen(p);
    if (kind == 1) { t += d${B ? ' * KS' : ''}; if (++k == 2) break; continue; }
    if (d < ${B ? 'min(.001 + .0012 * t, HC) * KS' : '.001 + .0012 * t'}) { kind = 1; if (d < 0.${B ? ' && (t < tK || lastT > tK)' : ''}) t = mix(lastT, t, last / (last - d)); ${P ? 'continue;' : 'break;'} }
    if (d > last && last < .5 * lastT) edge = min(edge, last / lastT);
    last = d; lastT = t;
    ${B ? 't = t < tK && t + d * KS > tK ? tK + .001 : t + d * KS;' : 't += d;'}
    if (t > ${f(O.far)} || (p.y > ${f(O.top)} && rd.y > 0.)) { t = ${f(O.far)}; break; }
    if (i == ${n - 1}) break;
  }
  o0 = vec4(t, float(kind), edge, 0.);
}`; };

/** The probes near the hit through one call of seen: c0 and the field a step along x, y, z and w (c0 alone on the sea), then along n for ao and crease, painted: on the slice he came from (d0). */
const nearPass = (pl: Place): string => { const B = pl.bend, P = pl.paint; return `${passHead(pl, 1, 2)}  vec4 n = vec4(0., 1., 0., 0.), nd;
  float c0 = 0., ao = 1., crease = 0., d0 = 0., ce = 0.;
  if (A.y == 1.) {
    bool up = p.y > .003;${P ? `
    vec4 back = vec4(0., 0., 0., ${B ? 'SWL(p) - SW(p)' : 'uWl - uPos.w'});` : ''}
    for (int j = 0; j < ${P ? 8 : 7}; j++) {
      if (!up && (j > 0 && j < 5 || j == 6)) continue;${P ? `
      if (j == 7 && abs(back.w) <= 1e-5) break;` : ''}
      if (j == 5) {
        if (up) n = normalize(nd - c0);
        vec3 ns = vec3(dot(n, uR), dot(n, uU), dot(n, uF));
        float aa = t * 2. / (1.3 * min(uRes.x, uRes.y)) / max(clamp(-dot(normalize(ns + 1e-5), rd3), 0., 1.), .2);
        ce = .02 + 1.5 * aa;
      }
      float e = seen(j == 0 ? p : j == 1 ? p + E.xyyy : j == 2 ? p + E.yxyy : j == 3 ? p + E.yyxy : j == 4 ? p + E.yyyx : j == 5 ? p + n * .4 : ${P ? 'j == 6 ? p + n * ce : p + back' : 'p + n * ce'});
      if (j == 0) c0 = e; else if (j == 1) nd.x = e; else if (j == 2) nd.y = e; else if (j == 3) nd.z = e; else if (j == 4) nd.w = e;
      else if (j == 5) ao = clamp(e / .4, 0., 1.); else if (j == 6) crease = 1. - smoothstep(.55, .95, e / ce);${P ? ` else d0 = e${B ? ' - c0' : ''};` : ''}
    }
  }
  o0 = n;
  o1 = vec4(c0, ao, crease, d0);
}`; };

/** The probes far from the hit through one call of solid: the sun's way to it, then on the sea the mirror's march, on a wall the air beside it along the hidden axis. */
const farPass = (pl: Place, O: Open): string => { const B = pl.bend, M = O.mirror ?? 12; return `${passHead(pl, 2, 2)}  float sun = 0., ca = 0., ck = 0., rk = 0., rt = .06;
  if (A.y == 1.) {
    const vec4 SC = ${v(unit(O.sun))};
    bool fl = N.y > .5 && p.y < .02, wall = !fl && abs(N.y) < .5;
    vec4 n = N, rr = rd - 2. * n * dot(rd, n), qw = p - n * .45, h = uA - n * dot(n, uA);
    float ts = .25, rock = 0., a1 = 0., a2 = 0., k1 = 0., k2 = 0.;
    sun = max(dot(n, SC), 0.);
    // ph 0 the sun's way, 1 the mirror or the wall
    int ph = sun > .001 ? 0 : 1, j = 0;
    for (int i = 0; i < ${4 + Math.max(M, 5)}; i++) {
      if (ph == 1 && !fl && !wall) break;
      vec4 q = ph == 0 ? p + n * .03 + SC * ts : fl ? ${at(pl, 'p + rr * rt')} : qw + h * (j == 1 ? .7 : j == 2 ? 1.4 : j == 3 ? -.7 : j == 4 ? -1.4 : 0.);
      float sv = solid(q), e = ph == 1 && fl ? sv : min(room(q), sv);
      if (ph == 0) {
        sun = min(sun, 5. * e / ts);
        ts += max(e, .9);
        if (++j == 4 || ts > 16. || sun <= .001) { ph = 1; j = 0; }
      } else if (fl) {
        if (e < .01 + .01 * rt) { rk = 1.; break; }
        rt += e * 1.35${B ? ' * KS' : ''};
        if (rt > ${f(O.far)} || q.y > ${f(O.top)} || ++j == ${M}) break;
      } else {
        if (j == 0) rock = step(e, 0.); else if (j == 1) a1 = e; else if (j == 2) a2 = e; else if (j == 3) k1 = e; else k2 = e;
        if (++j == 5) break;
      }
    }
    sun = max(sun, 0.);
    ca = rock * max(step(0., a1), .5 * step(0., a2));
    ck = rock * max(step(0., k1), .5 * step(0., k2));
  }
  o0 = vec4(sun, ca, ck, rk);
  o1 = vec4(rt, 0., 0., 0.);
}`; };

/** The place's own probe at the hit (p, n): GLSL that sets vec4 pr. */
const probePass = (pl: Place): string => `${passHead(pl, 2, 1)}  vec4 n = N, pr = vec4(0.);
  if (A.y == 1.) {
${pl.probe}
  }
  o0 = pr;
}`;

/** The mover on the slice he came from (painted): un and the tone of its stroke. */
const moverPass = (pl: Place): string => { const B = pl.bend; return `${passHead(pl, 3, 1)}  float d0 = C.w, un = -1., tone = 0.;
  if (${B ? 'abs(SWL(p) - SW(p)) > 1e-5' : 'abs(uPos.w - uWl) > 1e-5'}) {
    vec4 back = vec4(0., 0., 0., ${B ? 'SWL(p) - SW(p)' : 'uWl - uPos.w'});
${moverSrc(pl)}  }
  o0 = vec4(un, tone, 0., 0.);
}`; };

/** A split place's passes before its view, in the order they are drawn (T1878): each a short program, so no link holds the GPU process long; none for a place that is not split. */
export const passes = (pl: Place): Pass[] => {
  const O = pl.open;
  if (!pl.split) return [];
  if (!O || !pl.solid) throw new Error('passes: a split place needs open and solid');
  return [{ frag: marchPass(pl, O), outs: 1 }, { frag: nearPass(pl), outs: 2 }, { frag: farPass(pl, O), outs: 2 },
    ...(pl.probe ? [{ frag: probePass(pl), outs: 1 }] : []), ...(pl.paint ? [{ frag: moverPass(pl), outs: 1 }] : [])];
};

export const FRAG = frag(PILOT);


export const GHOST_UNIFORMS = ['uM', 'uRes', 'uPos', 'uR', 'uU', 'uF', 'uSteps', 'uK', 'uWs', 'uSide', 'uGs', 'uGr', 'uN', 'uMask', 'uBa', 'uBe', 'uBs', 'uBu', 'uBv', 'uBp', 'uBq'];

/** The ghost pass, at a fraction of his view's size: per ghost slice (rgba: two ana, two kata) 1 / the depth of what its ray meets, the level and, as masked, the creature; 0 for the sky. */
export const ghostFrag = (pl: Place): string => { const B = pl.bend, O = pl.open, S = !!pl.split; return `#version 300 es
precision highp float;
uniform vec2 uRes;
uniform vec4 uPos, uR, uU, uF, uSteps, uK, uSide, uGr, uGs[4];
// 1 / how fast w changes within his slice: a wall across w he only grazes no longer starves the march (level: never met)
uniform float uWs;
uniform int uN;
uniform uvec2 uMask[4];
uniform vec4 uBa[${N}], uBe[${N}], uBs[${N}], uBu[${N}], uBv[${N}], uBp[${N}], uBq[${N}];
out vec4 o;
${B ? `// a bent slice: its rays cross w, so w is met as it is
#define W(x) (x)
#define WA(q, u, r) (r - length(vec2(q + r, u)))` : `float W(float x){ return clamp(x * uWs, -1e5, 1e5); }
// a vault pointed over w: in a level slice a flat ceiling, its height in y the distance
float WA(float q, float u, float r){ float a = q + r; return uWs < 1e4 ? r - length(vec2(a, u)) : a < r ? sqrt(r * r - a * a) - u : -1e5; }`}
${AIR(pl)}${S ? '' : SHARD}${B ? bendSrc(B) : ''}
float depth(vec4 ro, vec4 rd, uvec2 m, vec4 sc, float sr){
  float t = .02;${B ? `
  // on the slice, its own step along w beside his
  float K = ${B.k}, KS = inversesqrt(1. + K * K), tK = ${B.cut ?? '1e5'}, sw = ro.w - uPos.w;` : ''}
${S ? `  int k = 0;
  // the march, then two more steps onto the surface through the same call: a ragged depth would draw as lines
  for (int i = 0; i < 46; i++) {
    vec4 p = ${B ? 'SP(ro + rd * t, sw)' : 'ro + rd * t'};
    float d = air(p);
    if (k == 0 && d < .004 + .004 * t) k = 1;
    if (k > 0) { t += d${B ? ' * KS' : ''}; if (++k == 3) break; continue; }
    ${B ? 't = t < tK && t + d * KS > tK ? tK + .001 : t + d * KS;' : 't += d;'}
    if (t > ${f(O?.far ?? 30)} || (p.y > ${f(O?.top ?? 14)} && rd.y > 0.)) { t = 1e5; break; }
    if (i == 43) k = 1;
  }
` : `  for (int i = 0; i < 44; i++) {
    vec4 p = ${B ? 'SP(ro + rd * t, sw)' : 'ro + rd * t'};
    float d = air(p);
    if (d < .004 + .004 * t) break;
    ${B ? 't = t < tK && t + d * KS > tK ? tK + .001 : t + d * KS;' : 't += d;'}
    if (t > ${f(O?.far ?? 30)} || (p.y > ${f(O?.top ?? 14)} && rd.y > 0.)) { t = 1e5; break; }
  }
  // two more steps onto the surface: a ragged depth would draw as lines
  if (t < 1e4) { ${B ? 't += air(SP(ro + rd * t, sw)) * KS; t += air(SP(ro + rd * t, sw)) * KS;' : 't += air(ro + rd * t); t += air(ro + rd * t);'} }
${O ? '' : `  // the torn shell counts as sky: its ragged rim drew most of the noise
  if (t < 1e4 && (ro + rd * t).y > tearY(ro + rd * t) - .3) t = 1e5;
`}  vec4 oc = ro - sc;
  float b = dot(oc, rd);
  if ((m.x | m.y) != 0u && b * b - dot(oc, oc) + sr * sr > 0.)
    for (int k = 0; k < uN; k++) if (((k < 32 ? m.x >> k : m.y >> (k - 32)) & 1u) != 0u) t = min(t, shard(ro - uBa[k], rd, k, t, 0.).x);
`}  return t;
}

void main(){
  vec2 uv = (2. * gl_FragCoord.xy - uRes) / min(uRes.x, uRes.y);
  vec3 rd3 = normalize(vec3(uv, 1.3));
  vec4 rd = rd3.x * uR + rd3.y * uU + rd3.z * uF, c;
  for (int g = 0; g < 4; g++) {
    if (uK[g] <= 0.) { c[g] = 0.; continue; }
    // its eye moved along w, the slide's axis
    float t = depth(uPos + vec4(0., 0., 0., uSteps[g]), rd, uMask[g], uGs[g], uGr[g]);
    c[g] = t < 1e4 ? 1. / (t * rd3.z) : 0.;
  }
  o = c;
}`; };
export const GHOST_FRAG = ghostFrag(PILOT);

export const LINE_UNIFORMS = ['uRes', 'uGhost', 'uGhostK', 'uGhostPx', 'uFade', 'uOut'];

/** The ghost slices over his view, a pass of its own blended on top (premultiplied), so his view's shader stays lean: from their depths (GHOST_FRAG), their strength, one of their texels. */
export const LINES_FRAG = `#version 300 es
precision highp float;
uniform vec2 uRes, uGhostPx;
uniform sampler2D uGhost;
uniform vec4 uGhostK;
uniform float uFade, uOut;
out vec4 o;
${NOISE}
// one thin line per edge in 1 / depth (flat on every plane): a break drawn where its bend changes sign, so once, not on both sides; a crease where it bends with no break; none against the sky
void main(){
  vec2 fc = gl_FragCoord.xy, g = fc / uRes, e = uGhostPx;
  vec4 c = texture(uGhost, g), l = texture(uGhost, g - vec2(e.x, 0.)), r = texture(uGhost, g + vec2(e.x, 0.));
  vec4 d = texture(uGhost, g - vec2(0., e.y)), u = texture(uGhost, g + vec2(0., e.y));
  vec4 bend = l + r + d + u - 4. * c, slope = abs(r - l) + abs(u - d);
  vec4 brk = smoothstep(.15, .3, slope / (c + .02));
  vec4 fw = fwidth(bend), sil = brk * (1. - smoothstep(.3, .9, abs(bend) / (fw + 1e-6))) * smoothstep(.1, .25, fw / (slope + 1e-5));
  vec4 cr = (1. - brk) * smoothstep(.4, .7, abs(bend) / (slope + .004 * c + 1e-5));
  vec4 ln = max(sil, cr) * uGhostK * step(1e-4, min(min(l, r), min(d, u))) * step(e.x, g.x) * step(g.x, 1. - e.x) * step(e.y, g.y) * step(g.y, 1. - e.y);
  float k = (.24 + .1 * noise(vec3(fc * .09, 3.))) * (1. - uFade) * (1. - clamp(uOut * .5, 0., 1.));
  // ana warm, then kata cold over it
  float a = k * max(ln.x, ln.y), b = k * max(ln.z, ln.w);
  o = vec4(vec3(1., .55, .2) * a * (1. - b) + vec3(.35, .85, .9) * b, 1. - (1. - a) * (1. - b));
}`;
