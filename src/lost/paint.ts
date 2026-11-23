/** The living painting (T1808): brush strokes that live on the 4D surfaces of the slant room, so a slide moves them by the maths. No DOM. */
import { type V4, sub, dot } from '../math4.ts';
import { type Frame, type Intent } from './game.ts';
import { frag, ghostFrag, type Place } from './shader.ts';
import { PILLARS, RING_R, RING_W, RING_Y, LAMP, PED_R, PED_Y, GUIDE, GUIDE_HALO, SPLACE, SlantGame, sair } from './slant.ts';

/** The three ways the painting becomes the next one during a slide (keys 1 2 3, `?t=`), each read from the same 4D motion. */
export const MODES = ['Wet Ground', 'Knife Drag', 'Echo Strokes'];

/** New paint settles in this many seconds: the slice he came from is the one he stood on that long ago. */
export const SETTLE = 0.9;
/** His w over the last SETTLE seconds. */
export class Trail {
  private ts = [0];
  private ws: number[];
  private t = 0;

  constructor(w: number) { this.ws = [w]; }

  /** dt later he stands on w: the w he stood on SETTLE ago (his own, exactly, once he has been still that long). */
  step(w: number, dt: number): number {
    this.t += dt;
    this.ts.push(this.t); this.ws.push(w);
    const at = this.t - SETTLE;
    while (this.ts.length > 2 && this.ts[1] <= at) { this.ts.shift(); this.ws.shift(); }
    const [t0, t1] = this.ts, [w0, w1] = this.ws;
    return at <= t0 || w0 === w1 ? w0 : w0 + (w1 - w0) * (at - t0) / (t1 - t0);
  }
}

/** Strokes lean this much from the upright on a wall, the other way on a face that leans in w. */
export const LEAN = 0.42;
/** Surfaces: the sky, the floor, a face that leans in w, a top, the vault, a wall across w, the pillars from PILLAR, the pedestal, the walls from WALL by their heading. */
export const SKY = 1, FLOOR = 2, LEANT = 4, TOP = 5, VAULT = 6, ACROSS = 7, PILLAR = 8, PED = 16, WALL = 20;
/** A round surface in x z w (a pillar, a pedestal): its middle, radius, top and surface id. */
export type Round = [x: number, z: number, w: number, r: number, top: number, id: number];
const ROUND: Round[] = [
  ...PILLARS.map(([x, z], k): Round => [x, z, RING_W, RING_R, RING_Y, PILLAR + k]),
  [LAMP[0], LAMP[2], LAMP[3], PED_R, PED_Y, PED],
];

const rot = (x: number, y: number, a: number): [number, number] => [Math.cos(a) * x - Math.sin(a) * y, Math.sin(a) * x + Math.cos(a) * y];

/** A stroke's place on its 4D surface at p (normal n): across and along the stroke in world units, and the surface. It is the same for one point of the surface on every slice (`carry`). */
export function anchorOf(p: V4, n: V4): [number, number, number] {
  const [x, y, z, w] = p;
  // the face as his slice holds it: a vault that spans w is still a vault
  const l3 = Math.hypot(n[0], n[1], n[2]);
  if (l3 < 0.05) return [(x + z) * Math.SQRT1_2, y, ACROSS];
  const ny = n[1] / l3;
  if (Math.abs(ny) < 0.5) for (const [cx, cz, cw, r, top, id] of ROUND) {
    // round in x z w: the meridian through the point, fixed as he slides
    if (y < top - 0.004 && Math.abs(Math.hypot(x - cx, z - cz, w - cw) - r) < 0.05) return [Math.atan2(x - cx, z - cz) * r, y, id];
  }
  if (ny > 0.5) return y < 0.02 ? [z, x, FLOOR] : [...rot(x, z, 0.5), TOP];
  if (ny < -0.5) return [z, x, VAULT];
  const l = Math.hypot(n[0], n[2]);
  const ex = n[0] / l, ez = n[2] / l;
  if (Math.abs(n[3]) > 0.2) return [...rot(x * ez - z * ex, y, -LEAN), LEANT];
  // across a wall along its heading's bin, not its exact heading: on a round shaft or candle the exact one swings with every pixel
  const bx = Math.floor(ex * 1.9 + 2.5), bz = Math.floor(ez * 1.9 + 2.5), bl = Math.hypot(bx - 2, bz - 2);
  return [...rot((x * (bz - 2) - z * (bx - 2)) / bl, y, LEAN), WALL + bx + 5 * bz];
}

const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
/** The same in GLSL, for the rounds of a place (the slant room's when left out). */
export const anchorSrc = (round: Round[] = ROUND): string => `vec2 rot2(vec2 v, float a){ return vec2(cos(a) * v.x - sin(a) * v.y, sin(a) * v.x + cos(a) * v.y); }
// a stroke's place on its 4D surface: xy across and along the stroke, z the surface; mirrors anchorOf
vec4 anchor(vec4 p, vec4 n){
  vec3 d;
  float l3 = length(n.xyz);
  if (l3 < .05) return vec4((p.x + p.z) * .7071, p.y, ${g(ACROSS)}, 1.);
  float ny = n.y / l3;
  if (abs(ny) < .5) {
${round.map(([x, z, w, r, top, id]) => `    d = vec3(p.x - ${g(x)}, p.z - ${g(z)}, p.w - ${g(w)}); if (p.y < ${g(top - 0.004)} && abs(length(d) - ${g(r)}) < .05) return vec4(atan(d.x, d.y) * ${g(r)}, p.y, ${g(id)}, 1.);`).join('\n')}
  }
  if (ny > .5) return p.y < .02 ? vec4(p.z, p.x, ${g(FLOOR)}, 1.) : vec4(rot2(p.xz, .5), ${g(TOP)}, 1.);
  if (ny < -.5) return vec4(p.z, p.x, ${g(VAULT)}, 1.);
  vec2 e = normalize(n.xz);
  if (abs(n.w) > .2) return vec4(rot2(vec2(p.x * e.y - p.z * e.x, p.y), ${g(-LEAN)}), ${g(LEANT)}, 1.);
  vec2 b = floor(e * 1.9 + 2.5), eb = normalize(b - 2.);
  return vec4(rot2(vec2(p.x * eb.y - p.z * eb.x, p.y), ${g(LEAN)}), ${g(WALL)} + b.x + 5. * b.y, 1.);
}
`;
const ANCHOR = anchorSrc();

/** The slant room, painted: the same shapes; the guide's halo and the lamp's flame go to the stroke pass as light to be painted. */
export const PPLACE: Place = { ...SPLACE, light: undefined, paint: { anchor: ANCHOR,
  glow: `vec2(5. * halo(ro, rd, t, uLamp[0], 300.), 1.1 * halo(ro, rd, t, vec4(${GUIDE.map(g).join(', ')}), ${g(GUIDE_HALO)}))` } };
export const paintShaders = (): [string, string] => [frag(PPLACE), ghostFrag(PPLACE)];

/** The room's 4D normal (out of the rock) at a point of its surface. */
export function normalAt(p: V4, f: (p: V4) => number = sair): V4 {
  const e = 1e-4, c = f(p), n = [0, 1, 2, 3].map((i) => { const q = [...p] as V4; q[i] += e; return f(q) - c; }), l = Math.hypot(...n);
  return n.map((x) => x / l) as V4;
}

/** The same 4D feature of the surface on the slice s further along w: the point that keeps its anchor. Null where the surface does not reach that slice (the stroke has died). */
export function carry(p: V4, n: V4, s: number, f: (p: V4) => number = sair): V4 | null {
  const id = anchorOf(p, n)[2];
  const round = ROUND.find((r) => r[5] === id);
  if (round) {
    const [cx, cz, cw, r] = round, dw = p[3] + s - cw;
    if (Math.abs(dw) >= r) return null;
    const a = Math.atan2(p[0] - cx, p[2] - cz), rho = Math.sqrt(r * r - dw * dw);
    return [cx + rho * Math.sin(a), p[1], cz + rho * Math.cos(a), p[3] + s];
  }
  // a wall gives way along its own heading, the floor, a top and the vault along y: the anchor's two numbers do not change
  const l = Math.hypot(n[0], n[2]), l3 = Math.hypot(n[0], n[1], n[2]);
  if (l3 < 0.05) return null;
  const m: V4 = Math.abs(n[1]) > 0.5 * l3 ? [0, 1, 0, 0] : [n[0] / l, 0, n[2] / l, 0];
  const q: V4 = [p[0], p[1], p[2], p[3] + s];
  // back onto the surface along m, by Newton
  for (let i = 0; i < 12; i++) {
    const d = f(q), k = dot(normalAt(q, f), m);
    if (Math.abs(d) < 1e-9) break;
    if (Math.abs(k) < 1e-3) return null;
    for (let j = 0; j < 4; j++) q[j] -= m[j] * d / k;
  }
  return Math.abs(f(q)) < 1e-6 ? q : null;
}

/** A 4D point of his slice on the canvas (w x h pixels, y up as the shader's), and its depth ahead of him; null behind him. */
export function project(p: V4, fr: Pick<Frame, 'pos' | 'r' | 'u' | 'f'>, w: number, h: number): [number, number, number] | null {
  const d = sub(p, fr.pos), z = dot(d, fr.f), m = Math.min(w, h);
  if (z < 0.02) return null;
  return [(dot(d, fr.r) / z * 1.3 * m + w) / 2, (dot(d, fr.u) / z * 1.3 * m + h) / 2, z];
}

/** The ray of a canvas pixel: mirrors the shader's. */
export function ray(x: number, y: number, fr: Pick<Frame, 'r' | 'u' | 'f'>, w: number, h: number): V4 {
  const m = Math.min(w, h), ux = (2 * x - w) / m, uy = (2 * y - h) / m, l = Math.hypot(ux, uy, 1.3);
  return [0, 1, 2, 3].map((i) => (ux * fr.r[i] + uy * fr.u[i] + 1.3 * fr.f[i]) / l) as V4;
}

/** What the painting adds to a frame: the slice he came from, the transition; `lag`: how far the far part of his slice moved in SETTLE (|pos.w - wl| when left out). */
export interface PaintFrame extends Frame { wl: number; mode: number; lag?: number }

export class PaintGame extends SlantGame {
  /** The w he came from. */
  wl: number;
  mode: number;
  private trail: Trail;

  constructor(room = 0, mode = 0) { super(room); this.mode = mode; this.wl = this.cam.pos[3]; this.trail = new Trail(this.wl); }

  place(room: number): void { super.place(room); this.wl = this.cam.pos[3]; this.trail = new Trail(this.wl); }

  step(i: Intent, dt: number): void {
    super.step(i, dt);
    this.wl = this.trail.step(this.cam.pos[3], dt);
  }

  /** A still room is a finished painting: nothing in the frame runs on the clock. */
  frame(): PaintFrame { return { ...super.frame(), time: 0, wl: this.wl, mode: this.mode }; }
}

/** Where the lamp stands on the canvas (x, y in pixels, 1 when ahead of him), for the strokes that ring its flame. */
export function lightsOn(fr: Frame, w: number, h: number): number[] {
  const q = project(fr.lamps![0], fr, w, h);
  return q ? [q[0], q[1], 1] : [0, 0, 0];
}

export const PAINT_UNIFORMS = ['uRes', 'uGRes', 'uG0', 'uG1', 'uG2', 'uGhost', 'uGhostPx', 'uGhostK', 'uLight', 'uFade', 'uOut', 'uLag', 'uW', 'uWl', 'uMode', 'uT0', 'uT1', 'uT2', 'uT3'];

/** The stroke table is TABLE x TABLE slots, one a stroke (T1820); one texel of his view in STRIDE each way writes to it; to its weighted colours (T1821) one in SUM_STRIDE[k] for the broad, middle and fine size, so each stroke gets about as many. */
export const TABLE = 512, STRIDE = 4, SUM_STRIDE = [4, 3, 2];
// the stroke grid, shared by the stroke pass and the stroke table
const GRID = `// a stroke is this many times longer than wide; the middle layer's strokes are about PX of the canvas's short side wide
const float LEN = 3.2, PX = .075;

float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p){
  vec2 i = floor(p), u = fract(p); u = u * u * (3. - 2. * u);
  return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
// a stroke's slot in the table (x) and its check (y), from its cell, size and surface
uvec2 slot(vec2 id, float seed, float surf){
  uvec3 v = uvec3(ivec3(id, seed * 64. + surf) + 1048576);
  uint h = v.x * 0x8da6b343u ^ v.y * 0xd8163841u ^ v.z * 0xcb1ab31fu;
  h ^= h >> 16; h *= 0x7feb352du; h ^= h >> 15; h *= 0x846ca68bu; h ^= h >> 16;
  return uvec2(h & ${TABLE * TABLE - 1}u, h >> 18);
}
`;

/** The stroke table (T1820): texels of his view, once a stroke size, writes the view's colour into its stroke's slot; the depth test keeps the one nearest the stroke's centre, so a stroke whose centre is hidden (under a ledge) takes the nearest of it that shows, one colour for all its pixels. */
/** With `sum` (T1821), once the nearest is known: each texel of the stroke on the nearest's surface adds its colour, weighted by nearness to the centre, so the colour moves smoothly as texels come and go instead of jumping with the nearest. */
const tableVert = (sum: boolean): string => `#version 300 es
precision highp float;
precision highp int;
uniform sampler2D uG1${sum ? ', uT1, uT2' : ''};
uniform int uGW${sum ? ', uK, uS' : ''};
flat out ivec2 vT;
flat out float vKey, vD;
${GRID}
void main(){
${sum ? `  int i = gl_VertexID, k = uK;
  vT = uS * ivec2(i % uGW, i / uGW);` : `  int i = gl_VertexID / 3, k = gl_VertexID - 3 * i;
  vT = ${STRIDE} * ivec2(i % uGW, i / uGW);`}
  vec4 a = texelFetch(uG1, vT, 0);
  float s = floor(log2(a.z * PX * 1.54)) + 1. - float(k), W = exp2(s);
  // the cell as the stroke pass finds it
  vec2 q = a.xy + W * .7 * (vec2(noise(a.xy / W * .4 + s), noise(a.xy / W * .4 + s + 31.)) - .5), g = q / (W * vec2(1., LEN));
  g.y += hash(vec2(floor(g.x), s));
  vec2 id = floor(g);
  uvec2 h = slot(id, s, a.w);
  vKey = float(h.y);
  gl_PointSize = 1.;
  ivec2 ts = ivec2(h.x % ${TABLE}u, h.x / ${TABLE}u);
  // depth: how far from the stroke's centre, along the surface, in its widths
  float d = vD = length((id + .5 - g) * vec2(1., LEN));
${sum ? `  // its weight; none for another stroke in the slot, another surface than the nearest's (as the stroke pass checks it), or far beyond the nearest
  vec4 t1 = texelFetch(uT1, ts, 0);
  vKey = pow(.04 / (d * d + .04), 2.);
  if (d > texelFetch(uT2, ts, 0).y + .5 || t1.x != float(h.y) || abs(t1.w - a.z) > 1.5 * length(t1.yz - a.xy) + .02 + .02 * a.z) vKey = 0.;
  gl_Position = vec4((vec2(ts) + .5) / ${TABLE}. * 2. - 1., 0., vKey > 0. ? 1. : -1.);` : `  gl_Position = vec4((vec2(ts) + .5) / ${TABLE}. * 2. - 1., d * .5 - 1., 1.);`}
}`;
export const TABLE_VERT = tableVert(false), SUM_VERT = tableVert(true);
export const TABLE_FRAG = `#version 300 es
precision highp float;
uniform sampler2D uG0, uG1, uG2;
flat in ivec2 vT;
flat in float vKey, vD;
layout(location = 0) out vec4 o0;
layout(location = 1) out vec4 o1;
layout(location = 2) out vec4 o2;
// the view's colour; the stroke's check, the texel's anchor and depth; its slide state, and how far it lies from the centre
void main(){ o0 = texelFetch(uG0, vT, 0); o1 = vec4(vKey, texelFetch(uG1, vT, 0).xyz); o2 = vec4(texelFetch(uG2, vT, 0).z, vD, 0., 0.); }`;
export const TABLE_UNIFORMS = ['uG0', 'uG1', 'uG2', 'uGW'];
export const SUM_FRAG = `#version 300 es
precision highp float;
uniform sampler2D uG0;
flat in ivec2 vT;
flat in float vKey, vD;
out vec4 o;
// the view's colour, weighted
void main(){ o = vec4(texelFetch(uG0, vT, 0).rgb, 1.) * vKey; }`;
export const SUM_UNIFORMS = ['uG0', 'uG1', 'uT1', 'uT2', 'uGW', 'uK', 'uS'];

/** The stroke pass: from the view's colour, anchors and slide state, the canvas. No clock: the same frame gives the same painting. */
export const PAINT_FRAG = `#version 300 es
precision highp float;
precision highp int;
// the canvas, and his view's textures (smaller: the march is the dear part, the strokes are laid at the canvas's own size); the stroke table
uniform vec2 uRes, uGRes, uGhostPx;
uniform sampler2D uG0, uG1, uG2, uGhost, uT0, uT1, uT2, uT3;
uniform vec4 uGhostK;
uniform vec3 uLight;
uniform float uFade, uOut, uLag, uW, uWl;
uniform int uMode;
out vec4 o;

const vec3 GROUND = vec3(.15, .078, .045), TB = vec3(.47, .56, .47), TW = vec3(.95, .92, .74), TO = vec3(1., .56, .14), EXIT = vec3(1., .95, .78);
${GRID}
// this pixel's surface: anchor, depth, id; canvas pixels per unit of anchor, inverted, and 0 where it does not hold (its 2 x 2 pixels not all on one smooth piece)
vec4 gA;
mat2 gJi;
// the height of the paint so far
float gH;
// anchor units a canvas pixel across the strokes (T1821)
float gPx;

// how bare the canvas is at a stroke's centre (x: 0 painted, 1 ground) and how wet its paint (y), from the slice he came from
vec2 state(vec4 c0, vec4 c2){
  // a face that has moved: its newest part is laid thin and wet
  float fresh = clamp(abs(c0.a) / (.55 * uLag + .03), 0., 1.) * smoothstep(0., .06, uLag);
  if (c2.z < 0.) return vec2(.65 * fresh, fresh);
  float young = pow(1. - c2.z, .6) * smoothstep(0., .04, uLag);
  return vec2(uMode == 0 ? young : uMode == 2 ? .85 * young : 0., young * young);
}

// one layer of strokes W wide on this surface, laid at weight a: rgb the paint, a its cover
vec4 strokes(vec2 fc, float W, float seed, float late, float a){
  vec2 q = gA.xy + W * .7 * (vec2(noise(gA.xy / W * .4 + seed), noise(gA.xy / W * .4 + seed + 31.)) - .5);
  vec2 cell = W * vec2(1., LEN), g = q / cell;
  float lane = floor(g.x), shift = hash(vec2(lane, seed));
  g.y += shift;
  vec2 id = floor(g), f = fract(g);
  float h1 = hash(id + seed), h2 = hash(id + seed + 7.7), h3 = hash(id + seed + 3.1);
  // bristles run the length of the stroke; it lands full, and breaks up along them toward its dry tail
  // bristles thinner than a pixel or two fade to their mean: undersampled, they shimmer as he moves (a wall seen edge on)
  float br = mix(.5, noise(vec2(g.x * 9., id.y * 3.1 + seed)), smoothstep(1.5, 3., W / (9. * gPx))), x = abs(f.x - .5) * 2.;
  float body = 1. - smoothstep(.78 + .16 * br, 1., x + .1 * h2);
  float head = smoothstep(0., .05 + .08 * br, f.y), tail = 1. - smoothstep(.55 + .3 * h3, 1.02, f.y + .5 * br * f.y * f.y);
  float cov = body * head * tail * a;
  // one colour a stroke: the table's, the view nearest its centre that shows (T1820), when that can lie on this pixel's surface (no further off in depth than along it)
  uvec2 k = slot(id, seed, gA.w);
  ivec2 ts = ivec2(k.x % ${TABLE}u, k.x / ${TABLE}u);
  vec4 t1 = texelFetch(uT1, ts, 0), c0, c2;
  if (gJi != mat2(0.) && t1.x == float(k.y) && abs(t1.w - gA.z) <= 1.5 * length(t1.yz - gA.xy) + .02 + .02 * gA.z) {
    vec4 t3 = texelFetch(uT3, ts, 0);
    c0 = texelFetch(uT0, ts, 0);
    if (t3.a > 0.) c0.rgb = t3.rgb / t3.a;
    c2 = texelFetch(uT2, ts, 0).rrrr;
  } else {
    // else the view at its centre, when its centre lies on this surface
    vec2 c = (id + .5 - vec2(0., shift)) * cell, off = gJi * (c - q);
    off *= min(1., .12 * uRes.y / (length(off) + 1e-3));
    vec2 at = (fc + off) / uRes;
    vec4 c1 = texture(uG1, at);
    if (c1.w != gA.w || abs(c1.z - gA.z) > .2 * gA.z + .05) at = fc / uRes;
    c0 = texture(uG0, at); c2 = texture(uG2, at);
  }
  vec2 st = state(c0, c2);
  // laid stroke by stroke: the broad ones first
  cov *= smoothstep(-.06, .06, h1 * .8 + .1 * late + .1 - st.x * 1.2);
  vec3 col = c0.rgb * (.86 + .28 * h2) + TB * .012 * (h3 - .3);
  // wet paint: loaded, lighter, standing higher
  col *= 1. + .45 * st.y;
  float lum = dot(col, vec3(.3, .5, .2));
  gH = mix(gH, (.35 + .65 * br) * (.5 + 1.6 * sqrt(lum) + .8 * st.y), cov);
  return vec4(col, cov);
}

// the strokes that ring a light, on the canvas about where it stands: light is lighter, thicker pigment; fewer and thinner as it fades
vec4 ring(vec2 fc, vec3 L, float own, int ch, vec3 dim, vec3 lit, float w){
  if (L.z < .5 || own < .02) return vec4(0.);
  vec2 d = fc - L.xy;
  float an = atan(d.y, d.x), r = length(d) / w * (1. + .1 * sin(an * 3. + 1.)) + .5, k = floor(r);
  float n = max(1., floor(6.283 * k / 2.6)), turn = hash(vec2(k, 5.)), ph = an / 6.283 + .5 + turn;
  float j = floor(ph * n), fy = fract(ph * n), fx = abs(fract(r) - .5) * 2., ac = ((j + .5) / n - .5 - turn) * 6.283;
  float h = hash(vec2(j, k + 9.)), h2 = hash(vec2(j + 3., k)), br = noise(vec2(r * 9., j * 3.7));
  vec2 c = L.xy + k * w * vec2(cos(ac), sin(ac));
  float v = min(texture(uG2, c / uRes)[ch], 1.6 * own) * (.75 + .5 * h);
  float cov = (1. - smoothstep(.55 + .3 * br, .95, fx + .15 * h2)) * (k < .5 ? 1. : smoothstep(0., .1, fy) * (1. - smoothstep(.55 + .35 * h2, 1., fy + .4 * br * fy)));
  cov *= smoothstep(0., .06, v - .3 - .5 * h2);
  gH = mix(gH, 1.5 + 1.5 * min(v, 1.) + .6 * br, cov);
  return vec4(mix(dim, lit, clamp(v * 1.1 - .15, 0., 1.)), cov * clamp(.12 + .9 * v, 0., 1.));
}

void main(){
  vec2 fc = gl_FragCoord.xy;
  vec4 g0 = texture(uG0, fc / uRes), g2 = texture(uG2, fc / uRes);
  // the anchor between his view's texels, where the four about this pixel lie on one surface; else the nearest's
  vec2 gp = fc / uRes * uGRes - .5, gf = fract(gp);
  ivec2 ic = ivec2(floor(gp));
  vec4 a0 = texelFetch(uG1, ic, 0), a1 = texelFetch(uG1, ic + ivec2(1, 0), 0), a2 = texelFetch(uG1, ic + ivec2(0, 1), 0), a3 = texelFetch(uG1, ic + 1, 0);
  gA = texelFetch(uG1, ivec2(fc / uRes * uGRes), 0);
  float sm = 0.;
  if (a0.w == a1.w && a0.w == a2.w && a0.w == a3.w && max(max(a0.z, a1.z), max(a2.z, a3.z)) - min(min(a0.z, a1.z), min(a2.z, a3.z)) < .08 * a0.z) {
    gA = vec4(mix(mix(a0.xyz, a1.xyz, gf.x), mix(a2.xyz, a3.xyz, gf.x), gf.y), a0.w);
    sm = 1.;
  }
  vec2 dx = dFdx(gA.xy), dy = dFdy(gA.xy);
  float det = dx.x * dy.y - dx.y * dy.x;
  gPx = max(abs(dx.x), abs(dy.x)) + 1e-6;
  // a stroke's centre is found through these: across an edge they point anywhere, and its colour would be read from anywhere (a speckle)
  gJi = abs(det) > 1e-12 && sm * (1. - fwidth(sm)) > .5 ? mat2(dy.y, -dx.y, -dy.x, dx.x) / det : mat2(0.);
  // linen, and a warm ground under everything
  float weave = sin(fc.x * 2.1) * sin(fc.y * 2.1), tooth = hash(fc);
  vec3 ground = GROUND * (.9 + .16 * weave + .1 * tooth);
  vec2 own = state(g0, g2);
  // the lay-in: thin paint over the ground (the weave only on bare canvas: under paint its regular grid of the screen's pixels reads as a dither)
  vec3 col = mix(ground, g0.rgb, (1. - own.x) * (1. - own.x) * .86);
  gH = 0.;
  // three sizes of stroke, sized to the distance: as he nears, the broad ones stay and finer ones are laid over them
  // a size keeps its seed and weight across a level's border (a sphere about his eye), so no circle is drawn there
  float l = log2(gA.z * PX * 1.54), m = floor(l), K = exp2(m), F = fract(l);
  vec4 s = strokes(fc, 2. * K, m + 1., 0., smoothstep(0., .5, F));
  col = mix(col, s.rgb, s.a);
  s = strokes(fc, K, m, .5, 1.);
  col = mix(col, s.rgb, s.a);
  s = strokes(fc, .5 * K, m - 1., 1., 1. - smoothstep(.5, 1., F));
  col = mix(col, s.rgb, s.a);
  float bare = own.x;
  if (g2.z >= 0. && uLag > 0.) {
    float young = (1. - g2.z) * smoothstep(0., .04, uLag);
    if (uMode == 1) {
      // Knife Drag: the mover's own strokes pulled across what it leaves, each as far as its load lasts
      float a = smoothstep(-.12, .12, g2.w * 1.25 - g2.z) * sqrt(young);
      col = mix(col, g0.rgb * (.55 + 1.5 * g2.w) + TB * .1 * g2.w, a * .9);
      gH = mix(gH, 1. + 2.5 * g2.w, a);
    } else if (uMode == 2) {
      // Echo Strokes: where the mover's face stood at each step of w, left as a line of its paint
      float wc = mix(uW, uWl, g2.z) / .11, e = abs(fract(wc) - .5) * 2.;
      float a = smoothstep(.62, .8, e + .25 * (g2.w - .5)) * young;
      col = mix(col, TB * (.35 + .9 * dot(g0.rgb, vec3(.6)) + .4 * g2.w), a);
      gH = mix(gH, 2.6, a);
    }
  }
  // the underdrawing: the next slice in chalk, under the paint (the ghost slices' edges: one line per break or crease in 1 / depth)
  if (uGhostK.x + uGhostK.z > 0.) {
    vec2 g = fc / uRes, e = uGhostPx;
    vec4 c = texture(uGhost, g), lf = texture(uGhost, g - vec2(e.x, 0.)), rt = texture(uGhost, g + vec2(e.x, 0.));
    vec4 dn = texture(uGhost, g - vec2(0., e.y)), up = texture(uGhost, g + vec2(0., e.y));
    vec4 bend = lf + rt + dn + up - 4. * c, slope = abs(rt - lf) + abs(up - dn);
    vec4 brk = smoothstep(.15, .3, slope / (c + .02));
    vec4 fw = fwidth(bend), sil = brk * (1. - smoothstep(.3, .9, abs(bend) / (fw + 1e-6))) * smoothstep(.1, .25, fw / (slope + 1e-5));
    vec4 cr = (1. - brk) * smoothstep(.4, .7, abs(bend) / (slope + .004 * c + 1e-5));
    vec4 ln = max(sil, cr) * uGhostK * step(1e-4, min(min(lf, rt), min(dn, up))) * step(e.x, g.x) * step(g.x, 1. - e.x) * step(e.y, g.y) * step(g.y, 1. - e.y);
    // chalk skips on the weave; paint over it lets a little through
    float k = (.5 + .5 * tooth) * (.3 + .7 * bare);
    col = mix(col, vec3(.8, .42, .26), k * ln.x);
    col = mix(col, vec3(.62, .74, .76), k * ln.z);
  }
  // the lamp's flame: a few thick strokes about it
  vec4 h = ring(fc, uLight, g2.x, 0, TO * .8, TW * 1.1, .02 * uRes.y);
  col = mix(col, h.rgb, h.a);
  // raking light on the paint's relief
  float rel = clamp(dot(vec2(dFdx(gH), dFdy(gH)), vec2(-.6, .8)) * .5, -1., 1.);
  col *= 1. + .3 * rel;
  col += TW * .035 * max(rel, 0.);
  col += (tooth - .5) * .02;
  o = vec4(mix(col * (1. - uFade), EXIT, clamp(uOut * .5, 0., 1.)), 1.);
}`;
