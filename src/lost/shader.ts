/** GLSL for the pilot: the level's air boxes written out as a 4D distance field, and the three looks. */
import { BOXES, EXIT_Z } from './level.ts';
import { PR, LIMBS } from './presence.ts';

const f = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
const v = (a: number[]): string => `vec4(${a.map(f).join(', ')})`;

/** Names of the looks, in key order 1 2 3. */
export const LOOKS = ['Ossuary', 'Etching', 'Dead Signal'];

export const UNIFORMS = ['uRes', 'uTime', 'uFade', 'uOut', 'uNear', 'uLook', 'uPos', 'uR', 'uU', 'uF', 'uA', 'uPres', 'uTip'];

export const FRAG = `#version 300 es
precision highp float;
uniform vec2 uRes;
uniform float uTime, uFade, uOut, uNear;
uniform int uLook;
uniform vec4 uPos, uR, uU, uF, uA, uPres;
uniform vec4 uTip[${LIMBS}];
out vec4 o;

const float GD = .7;

float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float hash3(vec3 p){ return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p){
  vec3 i = floor(p), u = fract(p); u = u * u * (3. - 2. * u);
  return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), u.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), u.x), u.y),
             mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), u.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), u.x), u.y), u.z);
}
float fbm(vec3 p){ return .5 * noise(p) + .3 * noise(p * 2.3 + 7.) + .2 * noise(p * 5.1 + 3.); }
float bayer(vec2 p){
  ivec2 i = ivec2(p) & 3;
  return (float(int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5)[i.y * 4 + i.x]) + .5) / 16.;
}

// depth into the air (positive) or the rock: the level's boxes
float air(vec4 p){
  float d = 1e5; vec4 q;
${BOXES.map((b) => `  q = abs(p - ${v(b.c)}) - ${v(b.h)}; d = min(d, max(max(q.x, q.y), max(q.z, q.w)));`).join('\n')}
  return -d;
}

float smin(float a, float b, float k){ float h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * k * .25; }

// the presence: a 4D ball with limbs, six of them along w
float pres(vec4 p){
  vec4 q = p - uPres;
  float l = length(q);
  if (l > 3.6) return l - 3.;
  float d = l - ${f(PR)};
  for (int i = 0; i < ${LIMBS}; i++) {
    vec4 t = uTip[i];
    float h = clamp(dot(q, t) / dot(t, t), 0., 1.);
    d = smin(d, length(q - t * h) - (.34 - .18 * h), .45);
  }
  return d;
}

// its skin: bands that crawl as w changes, so it is never the same body twice
float skin(vec4 q){ return q.y * 13. + 2. * sin(q.x * 5. + q.w * 4.) + 2. * sin(q.z * 5. - q.w * 3.) - uTime * .5; }

struct S {
  int kind;            // 0 nothing, 1 rock, 2 the presence
  vec4 p, n;
  float t, facing, aa, lamp, ao, crease, wn, wmix, tc, tally, strata, grout, ca, ck, edge, ga, gk, exitl;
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

// 1 Ossuary: a lamp in umber dark, ribbed bone-coloured stone, ember haze far off; w reads as heat
vec3 ossuary(S s){
  vec3 fog = mix(vec3(.020, .040, .038), vec3(.22, .065, .014), s.wn) * (1. - .6 * uNear);
  vec3 ana = vec3(1., .30, .05), kata = vec3(.20, .80, .70), col = fog;
  float lamp = s.facing / (1. + s.t * s.t * .16);
  if (s.kind == 1) {
    vec3 q = s.p.xyz + s.p.w * vec3(.37, .11, .53);
    float grain = fbm(q * 4.), warp = fbm(q * .7);
    // ribs: tall bone columns, each with a dark gap, tied by sinews
    float x = s.tc * 2. + .55 * warp + .06 * sin(s.p.y * 2.3 + warp * 9.);
    float rib = pow(abs(sin(x * 3.14159)), .6), gap = 1. - smoothstep(.0, .16, abs(sin(x * 3.14159)));
    float sinew = smoothstep(.86, 1., sin(s.p.y * 7. + 2.5 * warp + floor(x) * 2.4)) * rib;
    vec3 base = s.fl ? vec3(.085, .06, .045) * (.5 + grain) : s.ce ? vec3(.035, .026, .022)
      : mix(vec3(.05, .03, .022), vec3(.52, .41, .27), rib * (.55 + .45 * grain)) * (1. - .8 * gap) * (1. + .6 * sinew);
    if (!s.fl && !s.ce) base *= .3 + .7 * smoothstep(-.1, 1., s.p.y) * (1. - .55 * smoothstep(2., 3.2, s.p.y));
    col = base * 1.15 * lamp * mix(.2, 1., s.ao) * vec3(1., .68, .40) + base * fog * 2.5 * mix(.35, 1., s.ao);
    col *= 1. - .9 * s.tally;
    col += vec3(.9, .55, .25) * .05 * s.tally * lamp;
    col = mix(col, vec3(.012, .006, .005), .85 * s.strata);
    float vein = 1. - smoothstep(.0, .045, abs(fbm(q * 1.6 + 11.) - .5));
    if (s.fl) {
      col *= 1. - .6 * s.grout;
      col += s.grout * (ana * s.ca + kata * s.ck) * .3 / (1. + s.t * .12);
    } else col += (ana * s.ca + kata * s.ck) * (.02 + .75 * vein) * (.7 + .3 * sin(uTime * 1.3 + q.y * 2.));
    col = mix(col, EXIT, s.exitl);
  } else if (s.kind == 2) {
    vec4 q = s.p - uPres;
    float rings = pow(.5 + .5 * sin(skin(q)), 2.);
    col = mix(vec3(.02, .008, .006), vec3(.62, .52, .36), pow(s.facing, 1.2) * (.25 + .75 * rings)) * (.08 + .95 * lamp);
    col += vec3(.50, .04, .01) * pow(1. - s.facing, 2.5);
  }
  col = mix(col, fog * (1. + .8 * s.exitl), 1. - exp(-s.t * .09));
  col = mix(col, ana * .45, .35 * (1. - exp(-s.ga * .6)));
  col = mix(col, kata * .35, .35 * (1. - exp(-s.gk * .6)));
  if (s.kind != 2) col *= .4 + .6 * smoothstep(.0, .012, s.edge);
  return col;
}

// 2 Etching: black line on bone paper, tone carried by hatching alone; ink colour reads w
vec3 etching(S s, vec2 fc){
  vec3 paper = vec3(.90, .87, .78) * (.95 + .07 * noise(vec3(fc * .35, 1.)));
  vec3 ink = mix(vec3(.03, .05, .15), vec3(.17, .05, .02), s.wn);
  vec3 ana = vec3(.80, .13, .06), kata = vec3(.05, .26, .58);
  float k = 0., ka = 0., kk = 0.;
  if (s.kind == 1) {
    float tone = (.16 + 1.05 * s.lamp) * mix(.25, 1., s.ao) * (s.ce ? .45 : s.fl ? .8 : 1.) * exp(-s.t * .055);
    tone = clamp(tone + 2. * s.exitl, 0., 1.);
    float c1 = s.fl || s.ce ? s.p.x + s.p.z + s.p.w : s.p.y + .45 * s.tc;
    float c2 = s.fl || s.ce ? s.p.x - s.p.z + s.p.w : s.p.y * .35 - s.tc;
    k = hatch(c1, smoothstep(.0, .75, tone), s.t);
    k = max(k, hatch(c2, smoothstep(.0, .42, tone), s.t));
    k = max(k, max(s.crease, s.tally));
    k = max(k, s.strata * step(.5, fract(s.p.y * 6. + s.p.x * 6. + s.p.z * 6.)));
    k *= 1. - s.exitl;
    if (s.fl) { k = max(k, .6 * s.grout * (1. - max(s.ca, s.ck))); ka = s.grout * s.ca; kk = s.grout * s.ck; }
    else if (!s.ce) {
      ka = s.ca * hatch(s.tc + s.p.w, .55, s.t);
      kk = s.ck * hatch(s.tc + s.p.w + .5 * s.p.y, .55, s.t);
    }
  } else if (s.kind == 2) {
    vec4 q = s.p - uPres;
    k = hatch(length(q) + .04 * sin(q.y * 9. + uTime), .62 * pow(s.facing, 1.6) * s.lamp * 2.2, s.t);
    k = max(k, 1. - smoothstep(.0, .12, s.facing - .1));
  } else k = 1.;
  if (s.kind != 2) k = max(k, 1. - smoothstep(.004, .008, s.edge));
  vec3 col = mix(paper, ink, clamp(k, 0., 1.) * .96);
  col = mix(col, ana, ka * .9);
  col = mix(col, kata, kk * .9);
  float st = hash(floor(fc * .5) + floor(uTime * 8.));
  col = mix(col, ana, step(st + .02, .3 * (1. - exp(-s.ga * .6))));
  col = mix(col, kata, step(st + .02, .3 * (1. - exp(-s.gk * .6))));
  // the plate presses harder as it nears
  col = mix(col, ink, uNear * uNear * step(.93, noise(vec3(fc.x * .012, fc.y * .5, floor(uTime * 9.)))));
  return col;
}

// 3 Dead Signal: four tones and a dither on a coarse raster; red is the only alarm
vec3 signal(S s, vec2 fc){
  vec3 c0 = vec3(.02, .03, .04), c3 = vec3(.84, .88, .76);
  vec3 c1 = mix(vec3(.05, .17, .20), vec3(.21, .09, .07), s.wn);
  vec3 c2 = mix(vec3(.20, .50, .47), vec3(.62, .36, .13), s.wn);
  vec3 ana = vec3(.96, .16, .13), kata = vec3(.50, .90, 1.);
  float b = bayer(fc), lum = 0.;
  vec3 col;
  if (s.kind == 1) {
    lum = (.10 + 1.1 * s.lamp) * mix(.3, 1., s.ao) * exp(-s.t * .085);
    if (s.fl) lum *= .75 * (1. - .6 * s.grout);
    else if (s.ce) lum *= .4;
    else {
      float seam = max(step(abs(fract(s.tc * .5) - .5), .012 + s.aa), step(min(abs(s.p.y - 1.), abs(s.p.y - 2.2)), .014 + s.aa));
      lum *= 1. - .65 * seam;
    }
    lum = max(lum, .95 * max(s.tally, s.strata));
    lum = max(lum, 1.6 * s.exitl);
  } else if (s.kind == 2) lum = .0;
  float q = clamp(lum, 0., .999) * 3.;
  float idx = floor(q + b);
  col = idx < .5 ? c0 : idx < 1.5 ? c1 : idx < 2.5 ? c2 : c3;
  if (s.kind == 1) {
    float stripe = s.fl ? s.grout : step(.5, fract((s.tc + s.p.y + s.p.w) * 2.)) * step(b, .7);
    if (!s.ce) {
      if (s.ca * stripe > b * .9) col = ana;
      else if (s.ck * stripe > b * .9) col = kata;
    }
  } else if (s.kind == 2) col = pow(s.facing, .8) * (.55 + .45 * sin(skin(s.p - uPres))) > b ? ana : c0;
  if (.3 * (1. - exp(-s.ga * .6)) > b) col = ana;
  else if (.3 * (1. - exp(-s.gk * .6)) > b) col = kata;
  col *= .84 + .16 * step(.5, fract(fc.y * .5));
  col += c3 * .5 * step(1. - .25 * uNear * uNear, hash(fc + uTime));
  return col;
}

void main(){
  vec2 fc = gl_FragCoord.xy, uv = (2. * fc - uRes) / min(uRes.x, uRes.y);
  // Dead Signal tears as it nears
  if (uLook == 2) uv.x += (hash(vec2(floor(fc.y / 3.), floor(uTime * 11.))) - .5) * .5 * uNear * uNear
    * step(.8, hash(vec2(floor(fc.y / 9.), floor(uTime * 6.))));
  vec3 rd3 = normalize(vec3(uv, 1.3));
  vec4 rd = rd3.x * uR + rd3.y * uU + rd3.z * uF, ro = uPos;
  S s;
  s.kind = 0; s.edge = 1.; s.ga = 0.; s.gk = 0.;
  float t = .02, last = 1e5, lastT = 1.;
  for (int i = 0; i < 90; i++) {
    vec4 p = ro + rd * t;
    float da = air(p), dp = pres(p), d = min(da, dp), st = d;
    if (d < .001 + .0012 * t) { s.kind = dp < da ? 2 : 1; break; }
    // a silhouette: the ray came near something and left it again
    if (d > last && last < .5 * lastT) s.edge = min(s.edge, last / lastT);
    last = d; lastT = t;
    if (dp < 2.5) {
      // what of it lies in the two slices beside his
      float a = pres(p + uA * GD), k = pres(p - uA * GD);
      st = min(d, max(min(a, k), 0.) * .9 + .12);
      s.ga += smoothstep(0., .3, dp - a) * exp(-6. * max(a, 0.)) * st;
      s.gk += smoothstep(0., .3, dp - k) * exp(-6. * max(k, 0.)) * st;
    }
    t += st;
    if (t > 70.) break;
  }
  if (s.kind == 2) { s.ga *= .2; s.gk *= .2; }
  vec4 p = ro + rd * t, n = vec4(0., 1., 0., 0.);
  const vec2 E = vec2(.004, 0.);
  if (s.kind == 1) n = normalize(vec4(air(p + E.xyyy), air(p + E.yxyy), air(p + E.yyxy), air(p + E.yyyx)) - air(p));
  if (s.kind == 2) n = normalize(vec4(pres(p + E.xyyy), pres(p + E.yxyy), pres(p + E.yyxy), pres(p + E.yyyx)) - pres(p));
  vec3 ns = vec3(dot(n, uR), dot(n, uU), dot(n, uF));
  s.p = p; s.n = n; s.t = t;
  s.facing = clamp(-dot(normalize(ns + 1e-5), rd3), 0., 1.);
  s.aa = t * 2. / (1.3 * min(uRes.x, uRes.y)) / max(s.facing, .2);
  s.lamp = s.facing / (1. + t * t * .03);
  s.fl = n.y > .5; s.ce = n.y < -.5;
  s.wn = clamp(p.w / 6.2, 0., 1.);
  s.wmix = length(vec3(uR.w, uU.w, uF.w));
  s.ao = 1.; s.crease = 0.; s.tally = 0.; s.grout = 0.; s.ca = 0.; s.ck = 0.; s.tc = 0.; s.exitl = 0.;
  s.strata = (1. - smoothstep(.012, .014 + s.aa, abs(fract(p.w + .5) - .5))) * smoothstep(.03, .2, s.wmix);
  if (s.kind == 1) {
    s.ao = clamp(air(p + n * .4) / .4, 0., 1.);
    float ce = .02 + 1.5 * s.aa;
    s.crease = 1. - smoothstep(.55, .95, air(p + n * ce) / ce);
    s.exitl = smoothstep(${f(EXIT_Z - 1.2)}, ${f(EXIT_Z + 1)}, p.z) * step(p.w, 1.);
    if (s.fl) {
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
      s.ca = max(step(0., air(q + h * .7)), .5 * step(0., air(q + h * 1.4)));
      s.ck = max(step(0., air(q - h * .7)), .5 * step(0., air(q - h * 1.4)));
    }
  }
  vec3 col;
  if (uLook == 0) {
    col = ossuary(s);
    col *= 1. - (.22 + .5 * uNear) * dot(uv, uv) * .25;
    col = mix(col * (1. - uFade), EXIT, clamp(uOut * .5, 0., 1.));
    col = pow(clamp(col, 0., 1.), vec3(.4545)) + (hash(fc + uTime) - .5) * .03;
  } else if (uLook == 1) {
    col = etching(s, fc);
    col *= 1. - .12 * dot(uv, uv) * .25;
    col = mix(col, vec3(.03, .03, .06), uFade);
    col = mix(col, vec3(.95, .93, .86), clamp(uOut * .5, 0., 1.));
  } else {
    col = signal(s, fc);
    col = mix(col, vec3(hash(fc * 1.7 + uTime) > .5 ? .02 : .3), uFade);
    col = mix(col, vec3(.84, .88, .76), step(bayer(fc), clamp(uOut * .5, 0., 1.)));
  }
  o = vec4(col, 1.);
}`;
