/** The trailer's view (T2010): the well marched in his slice, lit by the sky above and by lanterns that are points in 4D, written for the stroke pass; and the last pass over the painting. */
import { WELL_GLSL, TOP, TIER } from './well.ts';

const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));

/** How dear a frame may be: steps of the march, of a shadow's march. */
export interface Quality { steps: number; shade: number }
export const FILM: Quality = { steps: 220, shade: 32 }, LIVE: Quality = { steps: 110, shade: 14 };

/** A bearer is whole on his own w and a point this far from it. */
export const FIG_W = 1.1;
export const FIGS = 6;
/** Surfaces for the stroke pass: the sky, an underside, a face across w, the bearers, tops by height from TOPS, walls by heading from WALLS, the stairs' own from STAIR. */
export const SKY = 1, UNDER = 6, ACROSS = 7, FIG = 8, TOPS = 16, WALLS = 32, STAIR = 40;

export const VIEW_UNIFORMS = ['uRes', 'uZoom', 'uPos', 'uR', 'uU', 'uF', 'uA', 'uPosL', 'uAL', 'uFig', 'uFigP', 'uLamp', 'uLampK', 'uRing', 'uLag', 'uFigM'];

export const view = (q: Quality): string => `#version 300 es
precision highp float;
uniform vec2 uRes;
uniform float uZoom;
uniform vec4 uPos, uR, uU, uF, uA, uPosL, uAL;
// the bearers: feet in 4D; heading, gait, 1 when there
uniform vec4 uFig[${FIGS}];
uniform vec3 uFigP[${FIGS}];
// each bearer's own across, up and along
uniform mat3 uFigM[${FIGS}];
uniform vec4 uLamp[${FIGS}];
uniform float uLampK[${FIGS}];
// the lantern the stroke pass rings
uniform int uRing;
// how far the slice has moved in the stroke pass's memory
uniform float uLag;
// for the stroke pass: o colour and the air here on the slice he came from; o1 the stroke's anchor, depth, surface; o2 the lantern's glow, -1, the stroke's tone
layout(location = 0) out vec4 o;
layout(location = 1) out vec4 o1;
layout(location = 2) out vec4 o2;

float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float hash3(vec3 p){ return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p){
  vec3 i = floor(p), u = fract(p); u = u * u * (3. - 2. * u);
  return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), u.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), u.x), u.y),
             mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), u.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), u.x), u.y), u.z);
}
float fbm(vec3 p){ return .5 * noise(p) + .3 * noise(p * 2.3 + 7.) + .2 * noise(p * 5.1 + 3.); }
vec2 rot2(vec2 v, float a){ return vec2(cos(a) * v.x - sin(a) * v.y, sin(a) * v.x + cos(a) * v.y); }
float smin(float a, float b, float k){ float h = clamp(.5 + .5 * (b - a) / k, 0., 1.); return mix(b, a, h) - k * h * (1. - h); }
float cap(vec3 p, vec3 a, vec3 b, float r){ vec3 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0., 1.)) - r; }

${WELL_GLSL}
// a bearer: cloak, hood, an arm, two feet, the lantern's case (lan); pointed in w: whole on his w, a point ${g(FIG_W)} from it
float gLan;
float figure(vec4 p, int i, bool lan){
  vec4 d = p - uFig[i];
  d.xyz = uFigM[i] * d.xyz;
  float s = 1. - abs(d.w) / ${g(FIG_W)};
  gLan = 1e5;
  if (uFigP[i].z < .5 || s < .03) return length(vec3(max(length(d.xz) - .5, 0.), max(abs(d.y - .9) - 1., 0.), max(abs(d.w) - ${g(FIG_W)}, 0.))) + .03;
  float a = uFigP[i].x, gt = uFigP[i].y * 3.14159, sw = sin(gt);
  vec3 q = vec3(d.x * cos(a) + d.z * sin(a), d.y, -d.x * sin(a) + d.z * cos(a)) / s;
  q.y -= .025 * abs(sw);
  float h = clamp(q.y / 1.3, 0., 1.);
  float e = length(q - vec3(.05 * h * abs(sw), h * 1.3, 0.)) - mix(.27, .13, h);
  e = max(e, .06 - q.y);
  e = smin(e, length(q - vec3(.04, 1.5, 0.)) - .135, .09);
  e = min(e, cap(q, vec3(.04, 1.24, .17), vec3(.2, 1.12, .29), .045));
  e = min(e, min(length(q - vec3(.13 * sw, .05 + .05 * max(sw, 0.), .09)) - .07, length(q - vec3(-.13 * sw, .05 + .05 * max(-sw, 0.), -.09)) - .07));
  if (lan) {
    vec3 b = abs(q - vec3(.22, .98, .3)) - vec3(.045, .075, .045);
    gLan = (length(max(b, 0.)) + min(max(b.x, max(b.y, b.z)), 0.)) * s * .6;
    e = min(e, cap(q, vec3(.22, 1.06, .3), vec3(.2, 1.12, .29), .012));
  }
  return min(e * s * .6, gLan);
}
// what was nearest: 0 the shell, 1 stairs on every w, 2 stairs with a w of their own, 3 + i a bearer, 9 a lantern
float gWhat;
float map(vec4 p, bool lan){
  float d = well(p);
  gWhat = gKind;
  for (int i = 0; i < ${FIGS}; i++) {
    float e = figure(p, i, lan);
    if (e < d) { d = e; gWhat = lan && gLan <= e ? 9. : 3. + float(i); }
  }
  return d;
}
// light gathered along a ray from a point of light at L: the integral of 1 / (1 + k r^2), in closed form
float halo(vec4 ro, vec4 rd, float T, vec4 L, float k){
  vec4 d = ro - L;
  float b = dot(d, rd), m = sqrt(max(dot(d, d) - b * b, 0.) + 1. / k);
  return (atan((T + b) / m) - atan(b / m)) / (k * m);
}
// how open the sky is at a height
float sky(float y){ return mix(.07, 1., pow(clamp(y / ${g(TOP)}, 0., 1.), 1.7)); }

void main(){
  vec2 fc = gl_FragCoord.xy, uv = (2. * fc - uRes) / min(uRes.x, uRes.y);
  vec3 rd3 = normalize(vec3(uv, uZoom));
  vec4 rd = rd3.x * uR + rd3.y * uU + rd3.z * uF, ro = uPos, p;
  float t = .05, d = 0., last = 1e5, lastT = 0.;
  int kind = 0;
  for (int i = 0; i < ${q.steps}; i++) {
    p = ro + rd * t;
    d = map(p, true);
    if (d < .0008 + .0007 * t) { kind = 1; if (d < 0.) t = mix(lastT, t, last / (last - d)); break; }
    last = d; lastT = t;
    t += d * .92;
    if (t > 90. || (p.y > ${g(TOP + 3)} && rd.y > 0.)) break;
  }
  p = ro + rd * t;
  const vec2 E = vec2(.003, 0.);
  // how much of the ground shows through stone the slice has just reached
  const float WET = .3;
  const vec4 SUN = vec4(.4215, .8643, .2746, 0.);
  const vec3 SKYC = vec3(.8, .88, 1.), FOG = vec3(.105, .165, .24), WARM = vec3(1., .5, .16);
  vec3 col = rd.y > .2 ? vec3(.62, .72, .8) : FOG * .3;
  vec4 n = vec4(0., 1., 0., 0.), an = vec4(atan(rd.x, rd.z) * 3., rd.y * 6., ${g(SKY)}, 1.);
  float d0 = 0., what = 0., tone = .5;
  if (kind == 1) {
    // c0, the field a step along x, y, z and w, then out along the normal for the hollows and the edges
    vec4 nd; float c0 = 0., ao = 1., edge = 0.;
    float occ = 0.;
    for (int j = 0; j < 11; j++) {
      float hh = j == 5 ? .07 : j == 6 ? .2 : j == 7 ? .45 : j == 8 ? .9 : 1.7;
      float e = map(p + (j == 1 ? E.xyyy : j == 2 ? E.yxyy : j == 3 ? E.yyxy : j == 4 ? E.yyyx : j == 10 ? -n * .035 : j > 4 ? n * hh : E.yyyy), true);
      if (j == 0) { c0 = e; what = gWhat; } else if (j == 1) nd.x = e; else if (j == 2) nd.y = e; else if (j == 3) nd.z = e; else if (j == 4) { nd.w = e; n = normalize(nd - c0); }
      else if (j < 10) { occ += max(hh - e, 0.) / hh * (j == 5 ? .3 : .22); if (j == 5) edge = e / hh; }
      else edge = clamp((1. + e / .035) * 1.5, 0., 1.) - clamp((1. - edge) * 1.2, 0., 1.);
    }
    ao = clamp(1. - occ, 0., 1.); ao *= ao;
    // the face as his slice holds it
    vec4 ns = n - uA * dot(n, uA);
    float l3 = length(ns.xyz), ny = l3 > .05 ? ns.y / l3 : 0.;
    // the sky's light comes straight down the shaft
    float sun = max(dot(n, SUN), 0.), ts = .15, shd = 1.;
    for (int i = 0; i < ${q.shade} && sun > .002; i++) {
      float e = map(p + n * .04 + SUN * ts, false);
      shd = min(shd, 2.5 * e / ts);
      if (shd < .01) break;
      ts += clamp(e, .08, 2.);
      if (ts > 45. || p.y + SUN.y * ts > ${g(TOP)}) break;
    }
    sun *= smoothstep(0., 1., shd);
    // each lantern: a point of light in 4D, its way to the stone marched through 4D
    vec3 lamp = vec3(0.);
    for (int k = 0; k < ${FIGS}; k++) {
      vec4 l = uLamp[k] - p;
      float d2 = dot(l, l), ld = sqrt(d2), lit = max(dot(n, l) / ld, 0.) * uLampK[k] * uFigP[k].z / (1. + (k < 2 ? .3 : 1.2) * d2 + .02 * d2 * d2);
      if (what == 9.) lit = 0.;
      float tl = .06, sh = 1.;
      for (int i = 0; i < ${Math.round(q.shade * 0.6)} && k < 2 && lit > .002 && tl < ld - .12; i++) {
        float e = map(p + n * .02 + l / ld * tl, false);
        sh = min(sh, 9. * e / tl);
        if (sh < .01) break;
        tl += clamp(e, .04, 1.5);
      }
      lamp += WARM * 7. * lit * clamp(sh, 0., 1.);
    }
    // stone: courses of ashlar on the shell, a tone a block; each tread its own tone; warm where the rock is ochre
    float open = sky(p.y), u = abs(ny) < .6 ? dot(p.xyz, cross(vec3(0., 1., 0.), ns.xyz / max(l3, .05))) : p.x;
    float cy = p.y / ${g(TIER / 10)}, bx = u / 1.15 + .5 * mod(floor(cy), 2.);
    float px = t * 2. / (uZoom * min(uRes.x, uRes.y));
    float joint = abs(ny) < .6 && what == 0. ? 1. - smoothstep(.012, .02 + 1.5 * px, min(min(fract(cy), 1. - fract(cy)) * ${g(TIER / 10)}, min(fract(bx), 1. - fract(bx)) * 1.15)) : 0.;
    tone = what == 0. ? (abs(ny) < .6 ? hash(vec2(floor(cy), floor(bx))) : hash(floor(p.xz * .9))) : hash(vec2(floor(p.y * 5. + .5), what));
    float och = smoothstep(.45, .75, fbm(p.xyz * .23 + p.w * .11));
    vec3 alb = mix(vec3(.56, .57, .56), vec3(.66, .58, .44), .6 * och) * (.9 + .15 * tone) * (1. - .45 * joint);
    if (what >= 1. && what < 3.) alb *= ny > .6 ? 1.12 : .9;
    if (what >= 3.) alb = vec3(.085, .07, .06);
    // a recess takes less of the sky the deeper it goes
    float rec = 1. - .88 * smoothstep(0., 1.6, max(abs(p.x), abs(p.z)) - ${g(7)});
    vec3 lightIn = vec3(1., .93, .8) * .75 * sun * (.25 + .75 * open) + SKYC * open * .5 * (.5 + .5 * n.y) * ao * rec + vec3(.07, .11, .17) * ao * rec * (.3 + .7 * open) + lamp * (.5 + .5 * ao);
    col = alb * lightIn;
    // edges worn pale, hollows dark
    col *= 1. + .5 * max(edge, 0.) + .5 * min(edge, 0.);
    if (what == 9.) col = vec3(2.6, 1.5, .5) * uLampK[0];
    // the air of the shaft: blue, thicker below
    float fog = 1. - exp(-t * (.006 + .03 * (1. - open)));
    col = mix(col, FOG * (.35 + .65 * sky(.5 * (p.y + ro.y))), fog);
    // its stroke: where on its 4D surface, which surface
    vec3 pp = p.xyz;
    if (what >= 3. && what < 9.) { pp = uFigM[int(what) - 3] * (pp - uFig[int(what) - 3].xyz); an = vec4(vec2(atan(pp.z, pp.x) * .3, pp.y) * 9., ${g(FIG)}, 1.); }
    else if (what == 9.) an = vec4(pp.xy * 9., ${g(FIG + 1)}, 1.);
    else if (l3 < .05) an = vec4((p.x + p.z) * 2., p.y * 2.8, ${g(ACROSS)}, 1.);
    else if (ny > .6) an = vec4(rot2(p.xz, what == 0. ? .5 : .12) * (what == 0. ? 2.6 : 4.), ${g(TOPS)} + mod(floor(p.y * 5. + .5), 16.), 1.);
    else if (ny < -.6) an = vec4(p.zx * 3., ${g(UNDER)}, 1.);
    else {
      vec2 e2 = normalize(ns.xz), b = floor(e2 * 1.9 + 2.5);
      an = vec4(rot2(vec2(p.y, u), .09) * (what == 0. ? 2.6 : 4.), (what == 0. ? ${g(WALLS)} : ${g(STAIR)}) + mod(b.x + 5. * b.y, 8.), 1.);
    }
    // the air here on the slice he came from: over 0 this face is new, under 0 it stood inside the stone
    float s = -dot(p - uPosL, uAL) / dot(uA, uAL);
    if (abs(s) > 1e-4) d0 = clamp(map(p + uA * s, true) - c0, -1., 1.) * WET * (.55 * uLag + .03);
  }
  // the lanterns' glow in the air
  float gl = 0., ring = 0.;
  for (int k = 0; k < ${FIGS}; k++) {
    float on = uLampK[k] * uFigP[k].z;
    gl += (k < 2 ? 1. : .35) * on * halo(ro, rd, t, uLamp[k], 5.);
    if (k == uRing) ring = on * 5. * halo(ro, rd, t, uLamp[k], 300.);
  }
  col += WARM * .16 * gl;
  // to the picture's values
  col = 1. - exp(-col * 1.75);
  col = pow(col, vec3(.4545));
  o = vec4(col + WARM * .5 * min(ring, 1.5), d0);
  o1 = vec4(an.xy, kind == 0 ? 1.6 : t, an.z);
  o2 = vec4(ring, 0., -1., .5 + .2 * (tone - .5));
}`;

export const POST_UNIFORMS = ['uRes', 'uTex', 'uFade', 'uSeed'];
/** The painting to the screen: the picture's edges darker, shadows a little bluer, a grain, the fade. */
export const POST = `#version 300 es
precision highp float;
uniform vec2 uRes;
uniform sampler2D uTex;
uniform float uFade, uSeed;
out vec4 o;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void main(){
  vec2 fc = gl_FragCoord.xy, g = fc / uRes, c = g - .5;
  vec3 col = texture(uTex, g).rgb;
  float l = dot(col, vec3(.3, .55, .15));
  col = mix(col, col * vec3(.86, .97, 1.12), .5 * (1. - smoothstep(0., .5, l)));
  col = mix(vec3(l), col, 1.08);
  col = col * col * (3. - 2. * col) * .35 + col * .65;
  col *= 1. - .55 * dot(c, c) * (1. + 1.5 * dot(c, c));
  col += (hash(fc + uSeed) - .5) * .012;
  o = vec4(col * (1. - uFade), 1.);
}`;
