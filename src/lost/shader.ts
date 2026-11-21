/** GLSL for the pilot: the level's vaulted boxes and the creature's bones written out as 4D distance fields, and the three looks. */
import { type Box, BOXES, EXIT_Z, RIB, RIB_W, CORBEL } from './level.ts';
import { BONES, RADII, KIND, PARTS, BESIDE, FAT, HEAD, VITAL } from './creature.ts';

const f = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
const v = (a: number[]): string => `vec4(${a.map(f).join(', ')})`;

/** Names of the looks, in key order 1 2 3. */
export const LOOKS = ['Gaslight', 'Black Plate', 'Vespers'];
/** Gas jets the shader lights at once: the nearest to him. */
export const LIT = 4;

export const UNIFORMS = ['uRes', 'uTime', 'uFade', 'uOut', 'uNear', 'uLook', 'uPos', 'uR', 'uU', 'uF', 'uA', 'uParts', 'uN', 'uNh', 'uRange', 'uSph', 'uSphR', 'uBa', 'uBb', 'uBp', 'uHa', 'uHb', 'uHq', 'uHz', 'uHzR', 'uHead', 'uHeart', 'uGaze', 'uSide', 'uLamp', 'uLampK'];

/** One box of air: walls, one pointed arch per spanned axis, floor and cap, ribs. */
const boxSrc = (b: Box): string => {
  const arch = ['x', 'z', 'w'].map((a, i) => {
    const r = f((1 + b.e[i]) * b.h[[0, 2, 3][i]]);
    return b.e[i] >= 0 ? ` v = min(v, ${r} - length(vec2(q.${a} + ${r}, u)));` : '';
  }).join('');
  return `  q = abs(p - ${v(b.c)}) - ${v(b.h)}; u = max(p.y - ${f(b.ys)}, 0.); v = -max(q.x, max(q.z, q.w));${arch} k = min(v, -q.y);`
    + (b.rib ? ` k = min(k, max(max(v - ${f(RIB)}, rs), ${f(b.ys - CORBEL)} - p.y));` : '') + ' d = max(d, k);';
};
const N = BONES.length;

export const FRAG = `#version 300 es
precision highp float;
uniform vec2 uRes;
uniform float uTime, uFade, uOut, uNear;
uniform int uLook;
uniform vec4 uPos, uR, uU, uF, uA, uGaze, uSide;
uniform vec4 uLamp[${LIT}], uHead, uHeart, uHz;
uniform float uLampK[${LIT}], uHzR;
// what his slice can hold of the creature: uN bones (two ends, then ra rb waist id), part by part, a sphere and a run of bones each
uniform int uParts, uN;
uniform ivec2 uRange[${PARTS}], uNh;
uniform vec4 uSph[${PARTS}];
uniform float uSphR[${PARTS}];
uniform vec4 uBa[${N}], uBb[${N}], uBp[${N}];
// the bones of the slice beside his one way (the first uNh.x) and the other (to uNh.y), moved into his
uniform vec4 uHa[${2 * N}], uHb[${2 * N}], uHq[${2 * N}];
const int KIND[${N}] = int[${N}](${KIND.join(', ')});
out vec4 o;

const float GD = ${f(BESIDE)};

float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float hash3(vec3 p){ return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p){
  vec3 i = floor(p), u = fract(p); u = u * u * (3. - 2. * u);
  return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), u.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), u.x), u.y),
             mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), u.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), u.x), u.y), u.z);
}
float fbm(vec3 p){ return .5 * noise(p) + .3 * noise(p * 2.3 + 7.) + .2 * noise(p * 5.1 + 3.); }

// distance out of the nearest rib's slab: ribs sit on odd z and odd w
float ribs(vec4 p){ return min(abs(mod(p.z, 2.) - 1.), abs(mod(p.w, 2.) - 1.)) - ${f(RIB_W)}; }

// depth into the air (positive) or the rock: the level's boxes, each under its pointed vault
float air(vec4 p){
  float d = -1e5, rs = ribs(p), u, v, k; vec4 q;
${BOXES.map(boxSrc).join('\n')}
  return d;
}

// a bone: a capsule in 4D, round in three directions and flat on its two hidden sides uSide, thick at its joints, thinner by c along its shaft
// gX is the squared distance from its axis in the round directions, gS the distance along the hidden side, gR its radius there
float gX, gS, gR;
float bone(vec4 p, vec4 a, vec4 b, float ra, float rb, float c){
  vec4 pa = p - a, ba = b - a;
  float h = clamp(dot(pa, ba) / dot(ba, ba), 0., 1.);
  vec4 q = pa - ba * h;
  gS = dot(q, uSide);
  gR = mix(ra, rb, h) * (1. - c * 4. * h * (1. - h));
  float y = gS * gS, x = max(dot(q, q) - y, 0.);
  gX = x;
  return sqrt(sqrt(x * x + y * y)) - gR;
}

// the parts and the bones this pixel's ray passes close to, a bit each
int gParts;
uint gLo, gHi;

// the creature at p on this pixel's ray: only the bones the ray passes; gK is the nearest, gHit what its bone told (gX, gS, gR)
int gK;
vec3 gHit;
float pres(vec4 p){
  float d = 1e5;
  for (int g = 0; g < uParts; g++) if ((gParts >> g & 1) != 0)
    for (int k = uRange[g].x; k < uRange[g].y; k++) if (((k < 32 ? gLo >> k : gHi >> (k - 32)) & 1u) != 0u) {
      float e = bone(p, uBa[k], uBb[k], uBp[k].x, uBp[k].y, uBp[k].z);
      if (e < d) { d = e; gK = k; gHit = vec3(gX, gS, gR); }
    }
  return d;
}

// light gathered along a ray from a point of light at L: the integral of 1 / (1 + k r^2), in closed form
float halo(vec4 ro, vec4 rd, float T, vec4 L, float k){
  vec4 d = ro - L;
  float b = dot(d, rd), m = sqrt(max(dot(d, d) - b * b, 0.) + 1. / k);
  return (atan((T + b) / m) - atan(b / m)) / (k * m);
}

struct S {
  int kind, bid;       // 0 nothing, 1 rock, 2 the creature; its bone
  vec4 p, n;
  float t, facing, aa, lamp, ao, crease, wn, wmix, tc, tally, strata, grout, ca, ck, edge, ga, gk, exitl;
  int bk; float spec, beat, skull, hg; // its bone's kind, the highlight, the heartbeat, on the skull, the heart's glow
  float eye;           // its eye, a ring round the root of its beak: 1 on the ring's middle, under 0 off it
  float cut, cs, rings, leak, ry, band; // where his slice cuts it: how much, into ana (1) or kata (-1), the section's rings, light in the glass; the hall mirrored: up, a window
  float win, wd, lead; // a lancet window: inside, distance to its edge, its leading
  float rib, joint, tone;        // on a rib; mortar; each stone's own tone
  float gas, glow, core, eyed, eyeg; // gas jets: on the surface, in the fog, the flame; the eye's light likewise
  vec2 wuv;
  bool fl, ce;
};

// burin lines along c: the spacing follows the distance in steps, the width swells as the tone falls
float hatch(float c, float tone, float t){
  float px = 2. / (1.3 * min(uRes.x, uRes.y));
  float l = log2(max(t, .4) * px * 700.), fr = fract(l), sp = exp2(floor(l)) * .01;
  float x = c / sp, w = (1. - tone) * .5, a = .5 * t * px / sp + .02;
  float de = abs(fract(x * .5 + .5) - .5) * 2., od = abs(fract(x * .5) - .5) * 2.;
  float we = w * (1. + fr), wo = w * (1. - fr);
  return max((1. - smoothstep(we - a, we + a, de)) * step(.001, we), (1. - smoothstep(wo - a, wo + a, od)) * step(.001, wo));
}

const vec3 EXIT = vec3(1.9, 1.6, 1.15);

// 1 Gaslight: soot-black ashlar, gas jets in a sulphur fog, moon in the lancets; iron ribs, wet flags
vec3 gaslight(S s){
  vec3 gas = vec3(1., .72, .32), moon = vec3(.20, .34, .40), ana = vec3(1., .5, .1), kata = vec3(.2, .8, .78);
  float fk = .9 + .1 * sin(uTime * 13.) * sin(uTime * 5.7);
  vec3 fog = vec3(.007, .011, .012) * (1. - .6 * uNear), col = fog;
  vec3 light = vec3(1., .8, .58) * .7 * s.lamp + gas * 3.4 * s.gas * fk + vec3(.7, 1., .82) * 2. * s.eyed
    + moon * (.07 + .2 * smoothstep(1., 6., s.p.y));
  if (s.kind == 1) {
    vec3 q = s.p.xyz + s.p.w * vec3(.37, .11, .53), base;
    float grime = fbm(q * vec3(3., .6, 3.));
    if (s.fl) base = vec3(.06, .064, .07) * (.5 + .9 * s.tone) * (1. - .7 * s.grout);
    else {
      base = mix(vec3(.022, .025, .032), vec3(.13, .13, .135), s.tone * s.tone * .8 + .2 * grime) * (1. - .8 * s.joint);
      base *= mix(1., .4, smoothstep(1.4, 5., s.p.y)) * (.55 + .9 * grime);
      base = mix(base, vec3(.016, .017, .02), .8 * s.rib);
    }
    col = base * light * mix(.2, 1., s.ao);
    // wet stone: the lights lie on the flags
    if (s.fl) col += (gas * 2. * s.gas * fk + vec3(1., .8, .58) * .5 * s.lamp + moon * .25) * .3 * smoothstep(.5, 1., s.tone + .5 * grime);
    col *= 1. - .6 * (1. - smoothstep(.0, .06, s.wd)) * (1. - s.win);
    col = mix(col, moon * (.7 + .9 * grime) * (1. - .85 * s.lead), s.win);
    col = mix(col, vec3(.55, .52, .45) * (.12 + light), .85 * s.tally);
    col = mix(col, vec3(.004), .85 * s.strata);
    if (s.fl) col += s.grout * (ana * s.ca + kata * s.ck) * .3 / (1. + s.t * .12);
    else col += (ana * s.ca + kata * s.ck) * (.03 + .8 * s.joint) * (.75 + .25 * sin(uTime * 1.3 + q.y * 2.));
    col = mix(col, EXIT, s.exitl);
  } else if (s.kind == 2) {
    // black glass: the hall mirrored in it, one sharp light; colour only where his slice cuts it
    vec3 em = s.cs > 0. ? ana : kata;
    vec3 env = mix(fog, moon * (.15 + 1.6 * s.band), smoothstep(-.1, .6, s.ry)) + gas * .2 * s.gas * fk;
    col = vec3(.001, .0015, .003) * (1. + 2. * s.facing * s.facing) + env * (.015 + .7 * pow(1. - s.facing, 5.)) + vec3(1., .9, .72) * 3. * s.spec;
    col = mix(col + em * .22 * s.leak, em * (.2 + 1.5 * s.rings), s.cut);
    if (s.bk == ${VITAL}) col += vec3(1., .1, .04) * (.1 + 1.3 * s.beat) * (.3 + .7 * s.facing);
    col = mix(col, vec3(.75, 1., .82) * (.25 + .9 * uNear), smoothstep(0., .5, s.eye));
  }
  col = mix(col, fog * (1. + 3. * s.exitl), 1. - exp(-s.t * .09));
  col += gas * fk * (.07 * s.glow + 4. * s.core) + vec3(.6, 1., .8) * .2 * s.eyeg + vec3(1., .12, .05) * .35 * s.hg;
  col = mix(col, ana * .45, .35 * (1. - exp(-s.ga * .6)));
  col = mix(col, kata * .35, .35 * (1. - exp(-s.gk * .6)));
  if (s.kind != 2) col *= .45 + .55 * smoothstep(.0, .012, s.edge);
  return col;
}

// 2 Black Plate: a wood engraving cut in the dark: black block, light is white line alone; ink colour reads w
vec3 plate(S s, vec2 fc){
  vec3 paper = vec3(.93, .90, .80) * (.94 + .08 * noise(vec3(fc * .4, 1.))), ink = vec3(.025, .024, .03);
  vec3 ana = vec3(.86, .16, .08), kata = vec3(.16, .42, .82);
  float k = 0., ka = 0., kk = 0.;
  float L = .8 * s.lamp + 1.8 * s.gas + 1.6 * s.eyed;
  if (s.kind == 1) {
    float tone = (.02 + L) * mix(.2, 1., s.ao) * (s.fl ? .8 : 1.) * (1. - .5 * s.rib) * (.55 + .6 * s.tone);
    tone = clamp(tone + 2. * s.exitl, 0., 1.);
    float c1 = s.fl ? s.p.x + s.p.z + s.p.w : s.p.y + .3 * s.tc, c2 = s.fl ? s.p.x - s.p.z + s.p.w : s.tc - .2 * s.p.y;
    k = hatch(c1, 1. - .8 * smoothstep(.0, .9, tone), s.t);
    k = max(k, hatch(c2, 1. - .8 * smoothstep(.5, 1.2, tone), s.t));
    k *= 1. - max(s.joint, s.fl ? s.grout : 0.) * (1. - s.exitl);
    k *= smoothstep(.0, .05, s.wd);
    k = max(k, s.win * (1. - s.lead));
    k = max(k, s.tally);
    k = max(k, s.strata * step(.5, fract(s.p.y * 6. + s.p.x * 6. + s.p.z * 6.)));
    if (s.fl) { ka = s.grout * s.ca; kk = s.grout * s.ck; }
    else {
      ka = s.ca * hatch(s.tc + s.p.w, .72, s.t);
      kk = s.ck * hatch(s.tc + s.p.w + .5 * s.p.y, .72, s.t);
    }
  } else if (s.kind == 2) {
    // black glass in a black block: a white rim, one white light; the cut faces ringed in the inks of w
    k = max(1. - smoothstep(.14, .24, s.facing), step(.2, s.spec));
    if (s.bk == ${VITAL}) k = max(k, hatch(s.p.y * 3., 1. - min(s.beat, 1.), s.t));
    k = max(k, smoothstep(0., .2, s.eye)) * (1. - s.cut);
    ka = s.cs > 0. ? s.cut * step(.42, s.rings) : 0.;
    kk = s.cs > 0. ? 0. : s.cut * step(.42, s.rings);
  }
  if (s.kind == 1) k = max(k, (1. - smoothstep(.004, .008, s.edge)) * smoothstep(.0, .25, L + .1));
  // lamplight in the fog: level lines that swell toward the flame
  float g = clamp(.07 * s.glow + 3. * s.core + .15 * s.eyeg + .2 * s.hg, 0., 1.);
  k = max(k, 1. - smoothstep(g - .12, g + .12, abs(fract(fc.y / max(4., uRes.y / 190.)) - .5) * 2. + .12));
  vec3 col = mix(ink, paper, clamp(k, 0., 1.));
  col = mix(col, ana, ka * .95);
  col = mix(col, kata, kk * .95);
  float st = hash(floor(fc * .5) + floor(uTime * 8.));
  col = mix(col, ana, step(st + .02, .3 * (1. - exp(-s.ga * .6))));
  col = mix(col, kata, step(st + .02, .3 * (1. - exp(-s.gk * .6))));
  // the block is bitten as it nears
  col = mix(col, paper, uNear * uNear * step(.93, noise(vec3(fc.x * .012, fc.y * .5, floor(uTime * 9.)))));
  return col;
}

// 3 Vespers: painted Gothic Revival: oxblood dado and gilt diaper, a blue vault of gold stars, encaustic tiles, stained glass
vec3 vespers(S s){
  vec3 gold = vec3(1., .70, .22), ruby = vec3(.85, .03, .08), ana = vec3(1., .62, .15), kata = vec3(.35, .8, 1.);
  float fk = .88 + .12 * sin(uTime * 9.) * sin(uTime * 6.1);
  vec3 fog = vec3(.014, .004, .018) * (1. - .5 * uNear), col = fog;
  vec3 light = vec3(1., .78, .5) * 1.1 * s.lamp + gold * 3. * s.gas * fk + ruby * 3. * s.eyed
    + vec3(.05, .035, .11) * (.3 + .7 * smoothstep(0., 6., s.p.y));
  float lum = dot(light, vec3(.4));
  if (s.kind == 1) {
    vec3 base;
    float gilt = 0., y = s.p.y;
    vec2 g = vec2(s.tc, y) * 4.;
    float u = g.x + g.y, v = g.x - g.y;
    float lat = 1. - smoothstep(.015, .03 + 4. * s.aa, min(abs(fract(u) - .5), abs(fract(v) - .5)));
    float bud = 1. - smoothstep(.1, .13 + 4. * s.aa, length(vec2(abs(fract(u + .5) - .5), abs(fract(v + .5) - .5))));
    if (s.fl) {
      vec2 c = fract(s.p.xz * 2.) - .5, id = floor(s.p.xz * 2.);
      float chk = mod(id.x + id.y, 2.), qf = min(length(abs(c) - vec2(.17, 0.)), length(abs(c) - vec2(0., .17))) - .13;
      base = mix(vec3(.12, .016, .018), vec3(.035, .028, .03), chk);
      base = mix(base, mix(vec3(.30, .21, .09), vec3(.14, .018, .02), chk), 1. - smoothstep(-.01, .01, qf));
      base *= .25 + .75 * smoothstep(.0, .03, .5 - max(abs(c.x), abs(c.y)));
    } else if (s.n.y < -.12) {
      // the vault: ultramarine, sown with gold stars
      vec2 sg = vec2(s.tc, y + .5 * (s.p.x + s.p.z)) * 2.4, sc = fract(sg) - .5;
      base = vec3(.03, .065, .40) * (.7 + .5 * s.tone);
      gilt = step(hash(floor(sg)), .6) * (1. - smoothstep(.06, .08, length(sc) * (1. + .4 * cos(5. * atan(sc.y, sc.x)))));
    } else {
      base = y < 1.15 ? vec3(.17, .014, .026) : y < 1.7 ? vec3(.016, .018, .024) : vec3(.010, .035, .04);
      gilt = y < 1.15 ? max(.6 * lat, bud) : y < 1.7 ? step(y, 1.19) + step(1.66, y) : bud * step(.5, fract(u * .5)) * step(.5, fract(v * .5));
      base *= 1. - .5 * s.joint;
    }
    if (s.rib > .5) { base = vec3(.16, .015, .03); gilt = step(fract(y * 2.), .1); }
    col = base * light * mix(.2, 1., s.ao);
    col = mix(col, gold * (.03 + 1.3 * lum + 1.5 * pow(s.facing, 10.) * s.lamp) * mix(.3, 1., s.ao), clamp(gilt, 0., 1.) * .92);
    // stained glass: quarries of ruby, cobalt, amber and green, a pale rose at the head
    float hq = hash(floor(vec2(s.wuv.x + s.wuv.y, s.wuv.x - s.wuv.y) * 6.) + 3.);
    vec3 glass = hq < .3 ? vec3(.95, .04, .06) : hq < .58 ? vec3(.05, .16, 1.) : hq < .82 ? vec3(1., .58, .06) : vec3(.04, .62, .25);
    glass = mix(glass, vec3(1., .93, .75), 1. - smoothstep(.09, .11, length(s.wuv - vec2(0., 2.62))));
    col *= 1. - .6 * (1. - smoothstep(.0, .06, s.wd)) * (1. - s.win);
    col = mix(col, glass * 1.3 * (1. - .95 * s.lead), s.win);
    col = mix(col, gold * (.25 + 1.6 * lum), .9 * s.tally);
    col = mix(col, vec3(.004), .85 * s.strata);
    if (s.fl) col += s.grout * (ana * s.ca + kata * s.ck) * .35 / (1. + s.t * .12);
    else col += (ana * s.ca + kata * s.ck) * (.04 + .8 * max(lat, s.joint)) * (.75 + .25 * sin(uTime * 1.3 + y * 2.));
    col = mix(col, EXIT, s.exitl);
  } else if (s.kind == 2) {
    // obsidian: the gilt and the glass of the hall mirrored in it; the cut faces ruby (ana) and sapphire (kata)
    vec3 em = s.cs > 0. ? vec3(1., .16, .1) : vec3(.15, .4, 1.);
    vec3 env = mix(fog, vec3(.3, .12, .5) * (.15 + 1.6 * s.band), smoothstep(-.1, .6, s.ry)) + gold * .2 * s.gas * fk;
    col = vec3(.002, .001, .003) * (1. + 2. * s.facing * s.facing) + env * (.015 + .7 * pow(1. - s.facing, 5.)) + gold * 3. * s.spec;
    col = mix(col + em * .22 * s.leak, em * (.2 + 1.6 * s.rings) + gold * .3 * s.rings * s.rings, s.cut);
    if (s.bk == ${VITAL}) col += ruby * (.15 + 2. * s.beat) * (.3 + .7 * s.facing);
    col = mix(col, vec3(1., .12, .1) * 2., smoothstep(0., .3, s.eye));
  }
  col = mix(col, fog * (1. + 3. * s.exitl), 1. - exp(-s.t * .08));
  col += gold * fk * (.06 * s.glow + 4. * s.core) + ruby * (.3 * s.eyeg + .4 * s.hg);
  col = mix(col, ana * .45, .35 * (1. - exp(-s.ga * .6)));
  col = mix(col, kata * .35, .35 * (1. - exp(-s.gk * .6)));
  if (s.kind != 2) col *= .45 + .55 * smoothstep(.0, .012, s.edge);
  return col;
}

void main(){
  vec2 fc = gl_FragCoord.xy, uv = (2. * fc - uRes) / min(uRes.x, uRes.y);
  vec3 rd3 = normalize(vec3(uv, 1.3));
  vec4 rd = rd3.x * uR + rd3.y * uU + rd3.z * uF, ro = uPos;
  S s;
  s.kind = 0; s.edge = 1.; s.ga = 0.; s.gk = 0.;
  float t = .02, last = 1e5, lastT = 1.;
  // which bones the ray passes: inside the sphere of the bone's part, then the tube round the bone; near any of them from tA to tB
  vec4 hz = ro - uHz;
  float hq = dot(hz, rd), tA = 1e5, tB = -1e5;
  bool passes = hq * hq - dot(hz, hz) + uHzR * uHzR > 0.;
  gParts = 0; gLo = 0u; gHi = 0u;
  for (int g = 0; g < (passes ? uParts : 0); g++) {
    vec4 oc = ro - uSph[g];
    float bq = dot(oc, rd);
    if (bq * bq - dot(oc, oc) + uSphR[g] * uSphR[g] > 0.) for (int k = uRange[g].x; k < uRange[g].y; k++) {
      vec4 ba = uBb[k] - uBa[k], w0 = ro - uBa[k], wm = w0 - .5 * ba;
      float l2 = dot(ba, ba), b = dot(rd, ba), d0 = dot(rd, w0), den = max(l2 - b * b, 1e-4 * l2);
      float R = max(uBp[k].x, uBp[k].y) * (1. + max(-uBp[k].z, 0.)) * ${f(FAT)} + .06, rs = .5 * sqrt(l2) + R, h = (dot(ba, w0) - d0 * b) / den, tc = b * h - d0, bm = dot(wm, rd);
      vec4 c = w0 + rd * tc - ba * h;
      float cy = (R * R - dot(c, c)) * l2 / den, sp = bm * bm - dot(wm, wm) + rs * rs;
      if (cy > 0. && sp > 0.) {
        gParts |= 1 << g;
        if (k < 32) gLo |= 1u << k; else gHi |= 1u << (k - 32);
        tA = min(tA, max(tc - sqrt(cy), -bm - sqrt(sp)));
        tB = max(tB, min(tc + sqrt(cy), -bm + sqrt(sp)));
      }
    }
  }
  for (int i = 0; i < 100; i++) {
    vec4 p = ro + rd * t;
    float da = air(p), dp = 1e5, lim = 1e5;
    if (t < tA) lim = tA - t + .02;
    else if (t < tB) dp = pres(p);
    float d = min(da, dp);
    if (d < .001 + .0012 * t) { s.kind = dp < da ? 2 : 1; break; }
    // a silhouette: the ray came near something and left it again
    if (d > last && last < .5 * lastT) s.edge = min(s.edge, last / lastT);
    last = d; lastT = t;
    t += min(d, lim);
    if (t > 70.) break;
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
  vec4 p = ro + rd * t, n = vec4(0., 1., 0., 0.);
  const vec2 E = vec2(.004, 0.);
  if (s.kind == 1) n = normalize(vec4(air(p + E.xyyy), air(p + E.yxyy), air(p + E.yyxy), air(p + E.yyyx)) - air(p));
  if (s.kind == 2) {
    vec4 g = vec4(pres(p + E.xyyy), pres(p + E.yxyy), pres(p + E.yyxy), pres(p + E.yyyx));
    n = normalize(g - pres(p));
  }
  int hit = gK;
  vec3 at = gHit;
  vec3 ns = vec3(dot(n, uR), dot(n, uU), dot(n, uF));
  s.p = p; s.n = n; s.t = t;
  s.facing = clamp(-dot(normalize(ns + 1e-5), rd3), 0., 1.);
  s.aa = t * 2. / (1.3 * min(uRes.x, uRes.y)) / max(s.facing, .2);
  s.lamp = s.facing / (1. + t * t * .22);
  s.fl = n.y > .5; s.ce = n.y < -.5;
  s.wn = clamp(p.w / 6.2, 0., 1.);
  s.wmix = length(vec3(uR.w, uU.w, uF.w));
  s.ao = 1.; s.crease = 0.; s.tally = 0.; s.grout = 0.; s.ca = 0.; s.ck = 0.; s.tc = 0.; s.exitl = 0.;
  s.bid = 0; s.eye = -1.; s.cut = 0.; s.cs = 1.; s.rings = 0.; s.leak = 0.; s.ry = 0.; s.band = 0.; s.win = 0.; s.wd = 1.; s.lead = 0.; s.wuv = vec2(0.); s.rib = 0.; s.joint = 0.; s.tone = .5;
  // gas jets and its eye: points of light in 4D, on the surface and gathered along the ray
  s.gas = 0.; s.glow = 0.; s.core = 0.; s.bk = 0; s.skull = 0.;
  s.spec = s.kind == 2 ? pow(s.facing, 120.) / (1. + t * t * .1) : 0.;
  // its heart: two beats, quicker as it nears; a point of light in 4D
  float hb = fract(uTime * (.9 + 1.1 * uNear));
  s.beat = exp(-9. * hb) + .6 * exp(-9. * fract(hb + .72));
  s.hg = s.beat * halo(ro, rd, t, uHeart, 14.);
  for (int i = 0; i < ${LIT}; i++) {
    vec4 l = uLamp[i] - p;
    float d2 = dot(l, l);
    s.glow += uLampK[i] * halo(ro, rd, t, uLamp[i], 2.5);
    s.core += uLampK[i] * halo(ro, rd, t, uLamp[i], 150.);
    if (s.kind != 0) s.gas += uLampK[i] * max(dot(n, l) * inversesqrt(d2), 0.) / (1. + .6 * d2);
    if (s.kind == 2) s.spec += uLampK[i] * pow(max(dot(n, normalize(l * inversesqrt(d2) - rd)), 0.), 200.) / (1. + .3 * d2);
  }
  vec4 eye = uHead + uGaze * .2, le = eye - p;
  s.eyeg = halo(ro, rd, t, eye, 5.);
  s.eyed = s.kind == 1 ? max(dot(n, le) * inversesqrt(dot(le, le)), 0.) / (1. + 1.4 * dot(le, le)) : 0.;
  if (s.kind == 2) {
    s.bid = int(uBp[hit].w);
    s.bk = KIND[s.bid];
    // the cut: the surface faces the axis he cannot see, and the body goes on behind it into ana or kata
    float na = dot(n, uA), sg = na > 0. ? 1. : -1.;
    float deep = clamp(-pres(p - sg * uA * .2) / .2, 0., 1.);
    s.cut = smoothstep(.62, .8, abs(na));
    // the cut seen through the glass: light near the face the slice makes, none in the middle of a piece
    float sw = dot(uSide, uA), rho = sqrt(at.x) / at.z;
    s.leak = pow(clamp(abs(at.y) / at.z, 0., 1.), 9.) * abs(sw) * (.25 + .75 * s.facing) * (1. - s.cut);
    s.cs = s.cut > .01 ? -sg : -sign(at.y * sw);
    // a section: rings round the bone's axis, a little veined, brightest at its middle where the body is thick through w
    float fine = smoothstep(.25, .08, s.aa / at.z);
    s.rings = mix(.5, .5 + .5 * cos(rho * 25. + 2. * noise(p.xyz * 7. + p.w * 3.)), fine) * (.25 + .75 * deep) * (1.15 - rho) + .8 * pow(max(1. - rho, 0.), 4.);
    // the hall mirrored in the glass: dark below, the lancets above
    vec3 r3 = reflect(rd3, normalize(ns + 1e-5));
    s.ry = r3.y;
    s.band = smoothstep(.55, .9, sin(atan(r3.x, r3.z) * 5.)) * smoothstep(.0, .4, r3.y);
    // the eye opens as it nears
    if (length(p - uHead) < ${f(RADII[HEAD] * FAT + 0.02)}) { s.skull = 1.; s.eye = (1. - abs(dot(n, uGaze) - .45) / (.05 + .1 * uNear)) * (1. - s.cut); }
  }
  s.strata = (1. - smoothstep(.012, .014 + s.aa, abs(fract(p.w + .5) - .5))) * smoothstep(.03, .2, s.wmix);
  if (s.kind == 1) {
    s.ao = clamp(air(p + n * .4) / .4, 0., 1.);
    float ce = .02 + 1.5 * s.aa;
    s.crease = 1. - smoothstep(.55, .95, air(p + n * ce) / ce);
    s.exitl = smoothstep(${f(EXIT_Z - 1.2)}, ${f(EXIT_Z + 1)}, p.z) * step(p.w, 1.);
    s.rib = step(ribs(p), .01) * step(1.85, p.y);
    if (s.fl) {
      s.tone = hash(floor(p.xz) + floor(p.w) * 7.);
      s.grout = 1. - smoothstep(.02, .02 + s.aa, min(abs(fract(p.x + .5) - .5), abs(fract(p.z + .5) - .5)));
      vec4 q = p + vec4(0., 1., 0., 0.);
      s.ca = step(.2, air(q + uA * 1.2));
      s.ck = step(.2, air(q - uA * 1.2));
    } else if (!s.ce) {
      // marks run left to right for him, right to left for his mirror image
      s.tc = (abs(n.w) > .5 ? (p.x + p.z) * .7071 : dot(p.xyz, cross(vec3(0., 1., 0.), n.xyz))) + p.w;
      float v = (p.y - 1.28) / .3, k = clamp(floor(p.w) + 1., 1., 7.);
      float u = fract(s.tc * .5) * 2. - 1. - .1 * (v - .5);
      float du = abs(u - (clamp(floor(u / .1 + k * .5), 0., k - 1.) - (k - 1.) * .5) * .1);
      s.tally = (1. - smoothstep(.016, .016 + s.aa, du)) * step(0., v) * step(v, 1.);
      // a wall that is not there a step along the hidden axis
      vec4 q = p - n * .3, h = uA - n * dot(n, uA);
      float rock = step(air(q), 0.);
      s.ca = rock * max(step(0., air(q + h * .7)), .5 * step(0., air(q + h * 1.4)));
      s.ck = rock * max(step(0., air(q - h * .7)), .5 * step(0., air(q - h * 1.4)));
      // ashlar: courses, each stone its own tone
      float cy = p.y / .42, bx = s.tc / .9 + .5 * mod(floor(cy), 2.);
      s.joint = 1. - smoothstep(.008, .014 + s.aa, min(min(fract(cy), 1. - fract(cy)) * .42, min(fract(bx), 1. - fract(bx)) * .9));
      s.tone = hash(vec2(floor(cy), floor(bx)));
      // lancets between the ribs, where the wall stands tall enough
      if (abs(n.y) < .2 && p.y > 1.85 && p.y < 3.2) {
        vec2 wv = vec2(mod((abs(n.x) > .5 ? p.z : abs(n.z) > .5 ? p.x : (p.x + p.z) * .7071) + 1., 2.) - 1., p.y);
        float dn = wv.y < 2.5 ? max(abs(wv.x) - .32, 1.95 - wv.y) : length(vec2(abs(wv.x) + .32, wv.y - 2.5)) - .64;
        if (dn < .06 && air(vec4(p.x, 3.3, p.z, p.w) + n * .08) > 0.) {
          s.wd = max(dn, 0.); s.win = 1. - smoothstep(-s.aa, s.aa, dn); s.wuv = wv;
          s.lead = max(1. - smoothstep(.012, .012 + s.aa, abs(wv.x)),
            1. - smoothstep(.04, .04 + 5. * s.aa, min(abs(fract((wv.x + wv.y) * 6.) - .5), abs(fract((wv.x - wv.y) * 6.) - .5))));
          s.joint *= 1. - s.win; s.tally = 0.;
        }
      }
    }
  }
  vec3 col;
  if (uLook == 1) {
    col = plate(s, fc);
    col *= 1. - .1 * dot(uv, uv) * .25;
    col = mix(col, vec3(.02), uFade);
    col = mix(col, vec3(.95, .93, .86), clamp(uOut * .5, 0., 1.));
  } else {
    col = uLook == 0 ? gaslight(s) : vespers(s);
    col *= 1. - (.22 + .5 * uNear) * dot(uv, uv) * .25;
    col = mix(col * (1. - uFade), EXIT, clamp(uOut * .5, 0., 1.));
    col = pow(clamp(col * 1.5, 0., 1.), vec3(.74)) + (hash(fc + uTime) - .5) * .025;
  }
  o = vec4(col, 1.);
}`;
