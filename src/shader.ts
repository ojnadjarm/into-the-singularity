/** GLSL: a ray marcher whose rays live in a 3D slice of a 4D scene. */
export const VERT = `#version 300 es
void main(){ gl_Position = vec4(vec2(gl_VertexID & 1, gl_VertexID >> 1) * 4. - 1., 0., 1.); }`;

export const FRAG = `#version 300 es
precision highp float;
uniform vec2 uRes;
uniform float uTime, uLift;
uniform int uAct;
uniform vec4 uPos, uR, uU, uF, uA, uVis;
out vec4 o;

const vec3 FOG = vec3(.71, .79, .83), ZEN = vec3(.13, .30, .56), FLOOR = vec3(.87, .89, .90);
const vec3 COBALT = vec3(.012, .05, .48), VERM = vec3(.72, .035, .012), INK = vec3(.005, .005, .03);
const vec3 SAFF = vec3(.91, .43, .015), MAG = vec3(.89, .05, .32), CYA = vec3(.01, .48, .54);
const vec4 SUN = vec4(.42, .78, -.46, 0.);
const float GD = .7;

vec2 U(vec2 a, vec2 b){ return a.x < b.x ? a : b; }
void rot(inout float a, inout float b, float t){ float c = cos(t), s = sin(t), x = c * a - s * b; b = s * a + c * b; a = x; }
float box3(vec3 p, vec3 h){ vec3 q = abs(p) - h; return length(max(q, 0.)) + min(max(q.x, max(q.y, q.z)), 0.); }
float box4(vec4 p, vec4 h){ vec4 q = abs(p) - h; return length(max(q, 0.)) + min(max(max(q.x, q.y), max(q.z, q.w)), 0.); }
float vault(vec4 p){ return max(abs(box3(p.xyz, vec3(1.5, 1.25, 1.5))) - .07, abs(p.w) - 1.); }
float gem(vec4 p, float s){ rot(p.x, p.w, uTime * .7); rot(p.y, p.z, uTime * .45); return (abs(p.x) + abs(p.y) + abs(p.z) + abs(p.w) - s) * .5; }

// distance and material of the 4D scene
vec2 map(vec4 p){
  vec2 r = vec2(1e5, 0.);
  if (uAct == 1) {
    r = U(r, vec2(length(p - uVis) - 1.3, 1.));
    vec4 q = vec4(abs(p.x) - 3., p.y - 1.5, abs(p.z - 4.) - 3., p.w);
    r = U(r, vec2(box4(q, vec4(.22, 1.5, .22, 1.2)) - .03, 2.));
  } else if (uAct == 2) {
    r = U(r, vec2(vault(p - vec4(0., 1.25, 5., 0.)), 3.));
    r = U(r, vec2(gem(p - vec4(0., 1.15, 5., 0.), .42), 4.));
  } else if (uAct == 3) {
    float a = max(length(p.zw) - .05, max(abs(p.x) - 4., abs(p.y - 1.6) - 1.6));
    float b = max(length(vec2(p.x, p.y - 1.)) - .05, max(abs(p.z - .75) - 3.25, abs(p.w) - 4.));
    r = U(r, vec2(a, 5.));
    r = U(r, vec2(b, 6.));
    r = U(r, vec2(length(p - vec4(0., 1., 0., 0.)) - .16, 4.));
  } else {
    r = U(r, vec2(length(p - uVis) - 1.3, 1.));
    vec4 q = p - vec4(-4.5, 1.7, 6., 0.);
    rot(q.x, q.w, uTime * .4); rot(q.y, q.z, uTime * .27);
    r = U(r, vec2(box4(q, vec4(.8)) - .03, 7.));
    q = p - vec4(4.5, 1.7, 6., 0.);
    rot(q.y, q.w, uTime * .31); rot(q.x, q.z, uTime * .2);
    r = U(r, vec2(length(vec2(length(q.xy) - .95, length(q.zw) - .95)) - .28, 8.));
    r = U(r, vec2(gem(p - vec4(0., 1.9, 11., 0.), 1.7), 6.));
    r = U(r, vec2(vault(p - vec4(0., 1.25, -6., 0.)), 3.));
    r = U(r, vec2(gem(p - vec4(0., 1.15, -6., 0.), .42), 4.));
  }
  return r;
}

vec4 grad(vec4 p, float d){
  const float e = .003;
  return normalize(vec4(map(p + vec4(e, 0, 0, 0)).x, map(p + vec4(0, e, 0, 0)).x,
                        map(p + vec4(0, 0, e, 0)).x, map(p + vec4(0, 0, 0, e)).x) - d);
}

// light travels in 4D: matter outside the slice still shades it
float shadow(vec4 p){
  float s = 1., t = .06;
  for (int i = 0; i < 14; i++) {
    float d = map(p + SUN * t).x;
    s = min(s, 7. * d / t);
    t += clamp(d, .05, .7);
    if (s < .02 || t > 9.) break;
  }
  return clamp(s, 0., 1.);
}

float gridline(float v, float fw){
  return (1. - smoothstep(0., fw * 1.5 + 1e-5, abs(fract(v - .5) - .5))) * smoothstep(.0004, .003, fw) * (1. - smoothstep(.15, .5, fw));
}

vec3 material(float id){
  if (id < 1.5) return VERM;
  if (id < 2.5) return vec3(.05, .07, .2);
  if (id < 3.5) return vec3(.89, .85, .71);
  if (id < 4.5) return SAFF;
  if (id < 5.5) return COBALT;
  if (id < 6.5) return VERM;
  if (id < 7.5) return COBALT;
  return SAFF;
}

vec3 world4(vec2 uv){
  vec3 rd3 = normalize(vec3(uv, 1.5));
  vec4 rd = rd3.x * uR + rd3.y * uU + rd3.z * uF, ro = uPos;
  float tF = rd.y < -1e-4 ? -ro.y / rd.y : 1e5;
  vec4 pf = ro + rd * min(tF, 200.);
  vec3 fw = vec3(fwidth(pf.x), fwidth(pf.z), fwidth(pf.w));
  float t = .05, hit = 0., ga = 0., gk = 0., tMax = min(tF, 42.), edge = 1.;
  vec2 h = vec2(0.);
  for (int i = 0; i < 80; i++) {
    vec4 p = ro + rd * t;
    h = map(p);
    if (h.x < .0015 * t) { hit = 1.; break; }
    edge = min(edge, h.x / t);
    float da = map(p + uA * GD).x, dk = map(p - uA * GD).x;
    float st = min(h.x * .9, max(min(da, dk), 0.) * .9 + .12);
    ga += smoothstep(0., .3, h.x - da) * exp(-7. * max(da, 0.)) * st;
    gk += smoothstep(0., .3, h.x - dk) * exp(-7. * max(dk, 0.)) * st;
    t += st;
    if (t > tMax) break;
  }
  vec3 col = mix(FOG, ZEN, pow(max(rd3.y * uU.y + rd3.z * uF.y, 0.), .55));
  float dist = 1e5;
  if (hit > .5) {
    vec4 p = ro + rd * t, n = grad(p, h.x);
    vec3 ns = vec3(dot(n, uR), dot(n, uU), dot(n, uF));
    vec3 base = material(h.y);
    float dif = clamp(dot(n, SUN) * .55 + .45, 0., 1.);
    col = base * (.3 + .85 * dif) + FOG * .12 * (.5 + .5 * n.y);
    float rim = pow(1. - clamp(dot(normalize(ns + 1e-5), -rd3), 0., 1.), 3.);
    col += rim * .35 * FOG;
    // lines of equal w: invisible until the slice tilts
    float lw = abs(fract(p.w * 4.) - .5);
    col = mix(col, INK, (1. - smoothstep(.03, .07, lw)) * .55);
    if (h.y > 3.5 && h.y < 4.5) col = SAFF * (1.15 + .35 * sin(uTime * 3.)) + rim;
    dist = t;
  } else if (tF < 1e4) {
    float fade = exp(-tF * .035);
    col = FLOOR;
    float gc = max(gridline(pf.x, fw.x), gridline(pf.z, fw.y));
    float gw = gridline(pf.w, fw.z);
    col = mix(col, COBALT, gc * fade * .85);
    col = mix(col, VERM, gw * fade);
    float sh = shadow(pf + vec4(0., .02, 0., 0.));
    float ao = clamp(map(pf).x / .7, 0., 1.);
    col *= mix(.5, 1., sh) * mix(.72, 1., ao);
    dist = tF;
  }
  float f = 1. - exp(-pow(dist * .04, 2.));
  col = mix(col, mix(FOG, ZEN, pow(max(rd.y, 0.), .55)), dist < 1e4 ? f : 0.);
  col = mix(col, MAG, 1. - exp(-ga * 1.2));
  col = mix(col, CYA, 1. - exp(-gk * 1.2));
  if (hit < .5) col = mix(col, INK, 1. - smoothstep(.004, .007, edge));
  return col;
}

// Flatland: the page from above, the lift tilts the eye out of it
vec3 flatland(vec2 uv, vec2 st){
  const float RAD = 1.6;
  vec3 paper = vec3(.86, .86, .8);
  float ys = uVis.y, rc2 = RAD * RAD - ys * ys;
  float rc = sqrt(max(rc2, 0.));
  vec2 sq = uPos.xz, fwd = normalize(uF.xz + vec2(0., 1e-5)), rgt = vec2(fwd.y, -fwd.x);
  float strip = .12, asp = uRes.x / uRes.y;
  vec2 off = asp > 1. ? vec2(.45 * min(asp - 1., 1.), 2. * strip) : vec2(0., 2. * strip - .35 * min(1. / asp - 1., 1.));
  if (st.y < strip) {
    // what the square sees: one line of light
    float a = (st.x - .5) * 2.0;
    vec2 d = cos(a) * fwd + sin(a) * rgt;
    float b = dot(sq, d), disc = b * b - dot(sq, sq) + rc2;
    vec3 c = paper * .82;
    if (rc2 > 0. && disc > 0. && -b - sqrt(disc) > 0.) {
      float t = -b - sqrt(disc);
      vec2 n = normalize(sq + d * t);
      c = mix(VERM * (.2 + .9 * max(dot(n, -d), 0.)), c, 1. - exp(-t * .08));
    }
    float y = st.y / strip;
    c = mix(paper * .97, c, smoothstep(.2, .26, y) * (1. - smoothstep(.74, .8, y)));
    return mix(c, INK, step(.965, y));
  }
  float el = mix(1.5607, .44, smoothstep(0., 1., uLift)), D = 13.;
  vec3 ro = vec3(0., sin(el) * D, -cos(el) * D), f = normalize(-ro), r = vec3(1., 0., 0.), u = cross(f, r);
  vec3 rd = normalize((uv.x - off.x) * r + (uv.y - off.y) * u + 2.3 * f);
  vec3 col = mix(FOG, ZEN, pow(max(rd.y, 0.), .55));
  float tp = rd.y < -1e-4 ? -ro.y / rd.y : 1e5;
  if (tp < 1e4) {
    vec3 p = ro + rd * tp;
    vec2 fwx = fwidth(p.xz);
    col = paper;
    float edge = max(abs(p.x), abs(p.z)) - 5.;
    col = mix(col, COBALT, max(gridline(p.x, fwx.x), gridline(p.z, fwx.y)) * .22);
    // the square and its field of view
    vec2 q = vec2(dot(p.xz - sq, rgt), dot(p.xz - sq, fwd));
    float fan = step(abs(atan(q.x, q.y)), 1.) * (1. - smoothstep(0., 8., length(q)));
    col = mix(col, SAFF, fan * .16);
    float dsq = max(abs(q.x), abs(q.y)) - .3;
    col = mix(col, INK, 1. - smoothstep(0., .03, dsq));
    col = mix(col, SAFF, 1. - smoothstep(.07, .1, length(q - vec2(0., .2))));
    // the visitor's slice: all the square can ever meet
    if (rc2 > 0.) {
      float dd = length(p.xz) - rc;
      col = mix(col, VERM, 1. - smoothstep(-.02, .02, dd));
      col = mix(col, INK, 1. - smoothstep(.03, .06, abs(dd)));
    }
    float w = fwidth(edge);
    col = mix(col, mix(FOG, ZEN, .15), smoothstep(-w, w, edge));
    col = mix(col, INK, (1. - smoothstep(.0, .05 + w, abs(edge))) * step(edge, .05));
  }
  // the whole sphere, seen only once lifted
  vec3 oc = ro - vec3(0., ys, 0.);
  float b = dot(oc, rd), disc = b * b - dot(oc, oc) + RAD * RAD;
  if (disc > 0.) {
    float ts = -b - sqrt(disc);
    vec3 p = ro + rd * ts;
    if (ts < tp && p.y > 0.) {
      vec3 n = normalize(p - vec3(0., ys, 0.));
      float dif = clamp(dot(n, SUN.xyz) * .55 + .45, 0., 1.);
      vec3 c = VERM * (.3 + .85 * dif) + pow(1. - max(dot(n, -rd), 0.), 3.) * .35 * FOG;
      col = mix(col, c, smoothstep(.03, .45, uLift));
    }
  }
  return col;
}

void main(){
  vec2 uv = (2. * gl_FragCoord.xy - uRes) / min(uRes.x, uRes.y);
  vec3 col = uAct == 0 ? flatland(uv, gl_FragCoord.xy / uRes) : world4(uv);
  col *= 1. - .16 * dot(uv, uv) * .25;
  o = vec4(pow(clamp(col, 0., 1.), vec3(.4545)), 1.);
}`;
