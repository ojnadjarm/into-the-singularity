/** The house's look (T1856, plain; T1859 paints it, T1860 lays the dusk): the open sky and sea, the matter, the bend, the dress. */
import type { V4 } from '../../math4.ts';
import type { Place, Open, Paint } from '../shader.ts';
import { box } from '../level.ts';
import { type Group, type Flight, ALLW, groupsGLSL } from '../stair.ts';
import { anchorSrc, LEAN, TOP, WALL } from '../paint.ts';
import { PARTS } from './index.ts';
import { AIR, R, RISE, CORE, ROCK, HOUSE1, HOUSE2, WB } from './plan.ts';

const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
/** The post he drives: how high it stands. */
export const POST = 0.9;

/** A tread's tone against his w: below 0 kata of him (cold), above 0 ana (warm), 0 within 0.05, whole a quarter further. */
export const tone = (tw: number, w: number): number => {
  const k = Math.min(1, Math.max(0, (Math.abs(tw - w) - 0.05) / 0.25));
  return k && Math.sign(tw - w) * k;
};

/** Far stacks, flat against the band: where each stands (x, z of its heading), its half-width and its height as seen. */
const STACKS: [number, number, number, number][] = [[-0.758, 0.652, 0.05, 0.19], [0.717, 0.697, 0.042, 0.27], [0.802, 0.598, 0.05, 0.17]];
/** Dusk (T1860): a pale gold band low, a cold field above going dark, long umber clouds, a wide sun going under on his left, far stacks with one lit window each; a ray down meets the sea that mirrors it. */
const SKY = `const vec3 SUN = vec3(-.673, .05, .738);
vec3 dusk(vec3 d){
  vec2 h = normalize(d.xz + 1e-5);
  float y = d.y, n = noise(vec3(h * 2.2, (y - .1 * h.x) * 10.)), ca = max(dot(d, SUN), 0.);
  vec3 c = mix(vec3(.95, .8, .47), vec3(.72, .56, .34), smoothstep(0., .13, y));
  c = mix(c, vec3(.11, .28, .39), smoothstep(.07, .36, y + .1 * (n - .5)));
  c = mix(c, vec3(.02, .07, .13), smoothstep(.3, .9, y));
  c = mix(c, mix(vec3(.3, .21, .16), vec3(.7, .44, .2), ca * ca), .62 * smoothstep(.5, .7, n) * smoothstep(.08, .26, y));
  c += vec3(.55, .36, .12) * pow(ca, 20.) + vec3(1., .85, .5) * smoothstep(.9985, .9992, ca);
  float el = y / max(length(d.xz), .001), st = 0., wn = 0., q;
${STACKS.map(([x, z, hw, ht]) => `  q = dot(h, vec2(${g(x)}, ${g(z)}));
  st = max(st, max(smoothstep(${g(Math.cos(hw))}, ${g(Math.cos(hw) + 2e-4)}, q) * step(el, ${g(0.72 * ht)}), smoothstep(${g(Math.cos(0.6 * hw))}, ${g(Math.cos(0.6 * hw) + 2e-4)}, q) * step(el, ${g(ht)})));
  wn += step(${g(Math.cos(0.011))}, q) * step(abs(el - ${g(0.84 * ht)}), .012);
`).join('')}  return mix(c, vec3(.06, .1, .14), .9 * st) + vec3(1., .8, .42) * wn;
}
// the sea at a ray going down: a mirror where it grazes, dark and green at his feet, the sun's path on it
vec3 sea(vec3 refl, vec3 d){
  float f = pow(1. - clamp(-d.y, 0., 1.), 4.);
  return mix(vec3(.025, .075, .095), refl * vec3(.78, .86, .84), .35 + .65 * f) + vec3(1., .74, .36) * pow(max(dot(normalize(d.xz + 1e-5), normalize(SUN.xz)), 0.), 160.) * (.1 + .5 * f);
}
vec3 skyCol(vec4 rd){
  vec3 c = dusk(vec3(rd.x, abs(rd.y), rd.z));
  return rd.y < 0. ? sea(c, rd.xyz) : c;
}
`;
/** The march ends before the air's own walls (60 out): past it the sea is the sky's. */
const OPEN: Open = { far: 40, top: 30, steps: 96, haze: [14, 40], sun: [0.55, 0.5, -0.65, 0], sky: SKY };

/** The slice: the tent about the stake while it is driven (uM[0], the rest's w uM[1].x), else the bowl about him (slope uM[1].z, level at 0); the same SETTLE ago from uM[2]. */
const BEND = {
  w: `uM[1].y > .5 ? tentW(p, uM[1].x, uM[0], ${g(R)}) : bowlW(p, uPos, uM[1].z)`,
  k: `uM[1].y > .5 ? abs(uM[0].w - uM[1].x) / ${g(R)} : uM[1].z`,
  was: `uM[1].y > .5 ? tentW(p, uM[2].y, vec4(uM[0].xyz, uM[2].x), ${g(R)}) : bowlW(p, vec4(uPos.xyz, uM[2].w), uM[2].z)`,
};

/** The house's matter, and the stake's post while it is driven. */
const solid = (gs: Group[]): string => `${groupsGLSL(gs, 'matter')}// the house's matter and the stake's post
float solid(vec4 p){
  float d = matter(p);
  return uM[1].y > .5 ? min(d, max(max(length(p.xz - uM[0].xz) - .05, abs(p.y - uM[0].y - ${g(POST / 2)}) - ${g(POST / 2)}), abs(p.w - uM[0].w) - .3)) : d;
}
`;

/** The sea; stone in the picture's values (the rock darker than the house, a cold light side, the sun's side warm), the haze, the bend's tint as the view lays it; a leaning tread toned by its w against his, a light nosing over a dark riser; the post. */
const STONE = `  if (s.kind == 1 && s.fl) col = mix(sea(s.rk > .5 ? mix(vec3(.02, .04, .055), s.rs.rgb, .12) : s.rs.rgb, rd.xyz), s.sk.rgb, s.hz);
  if (s.kind == 1 && !s.fl) {
    vec3 an = abs(s.n.xyz);
    bool rock = s.p.y < ${g(ROCK[1].hi[1] + 0.01)} || (s.p.y < ${g(ROCK[2].hi[1] + 0.01)} && an.y < .5 && abs(s.p.x) < ${g(ROCK[2].hi[0] + 0.05)} && s.p.z < ${g(ROCK[2].hi[2] + 0.05)});
    float v = smoothstep(.25, .95, pow(clamp(1.5 * s.cold * mix(.3, 1., s.ao), 0., 1.), .6));
    col = rock ? mix(vec3(.035, .055, .075), vec3(.15, .21, .24), v) : mix(vec3(.05, .08, .11), vec3(.21, .29, .34), v);
    col += vec3(.5, .3, .1) * max(dot(s.n.xyz, SUN), 0.) * s.ao * (rock ? .35 : .7);
    col *= (.9 + .2 * s.tone) * (1. - .3 * s.joint) * (1. - .35 * s.crease) * (.55 + .45 * smoothstep(0., .012, s.edge));
    col += (vec3(1., .33, .08) * s.ca + vec3(.2, .8, .85) * s.ck) * .07;
    col = mix(col, mix(vec3(.24, .33, .38), s.sk.rgb, .3), .55 * s.hz);
    float bw = s.p.w - uPos.w;
    col = mix(col, bw > 0. ? col * vec3(1.6, .95, .55) + vec3(.05, .02, 0.) : col * vec3(.55, .95, 1.6) + vec3(0., .02, .05), .8 * smoothstep(.03, .8, abs(bw)));
    col += vec3(.5, .72, 1.) * (.06 * s.glow + 3. * s.core);
    float tw = probe.x;
    if (tw < 1e4) {
      // a tread on every w (the rock steps) has no tone
      if (probe.y > 0.) {
        float dw = tw - uPos.w, tn = sign(dw) * clamp((abs(dw) - .05) / .25, 0., 1.);
        col = mix(col, tn > 0. ? vec3(.95, .5, .18) : vec3(.25, .65, .9), .75 * abs(tn));
      }
      if (an.y < .5) col *= fract(s.p.y / ${g(RISE)}) > .8 ? 1.7 : .55;
    }
    if (uM[1].y > .5 && length(s.p.xz - uM[0].xz) < .1 && s.p.y < uM[0].y + ${g(POST + 0.05)}) col = vec3(.3, .2, .12);
  }
`;
const v3 = (a: number[]): string => `vec3(${a.slice(0, 3).map(g).join(', ')})`;
/** Each house's walls, and the core's above the first flight, in rows of sashes (T1860), a dark frame about each, some lit: the first house's pale, the second's a deeper gold; a pane stands whole on its wall. */
const WINDOWS = `  if (s.kind == 1 && abs(s.n.y) < .5 && s.p.y > 6.9) {
    float hs = 0.; vec3 a, b;
${[HOUSE1, HOUSE2].flatMap((h, i) => [h.tower, h.wing].map((sl) => `    if (s.p.w >= ${g(sl.lo[3])} && s.p.w <= ${g(sl.hi[3])} && all(greaterThan(s.p.xyz, ${v3(sl.lo.map((l) => l - 0.25))})) && all(lessThan(s.p.xyz, ${v3(sl.hi.map((x) => x + 0.25))}))) { hs = ${g(i + 1)}; a = ${v3(sl.lo)}; b = ${v3(sl.hi)}; }
`)).join('')}    if (hs == 0. && all(greaterThan(s.p.xyz, ${v3(CORE.lo.map((l) => l - 0.25))})) && all(lessThan(s.p.xyz, ${v3(CORE.hi.map((x) => x + 0.25))}))) { hs = s.p.w < ${g(WB)} ? 3. : 4.; a = vec3(-3.6, 9., ${g(CORE.lo[2])}); b = vec3(3.6, ${g(CORE.hi[1])}, ${g(CORE.hi[2])}); }
    bool sx = abs(s.n.x) > abs(s.n.z);
    vec2 c = vec2((sx ? s.p.z : s.p.x) / 1.8, (s.p.y - 6.6) / 3.2), k = floor(c), f = (c - k - .5) * vec2(1.8, 3.2);
    float uc = (k.x + .5) * 1.8;
    if (hs > 0. && 6.9 + k.y * 3.2 > a.y && uc - .52 > (sx ? a.z : a.x) && uc + .52 < (sx ? b.z : b.x) && 8.2 + k.y * 3.2 + 1.3 < b.y && abs(f.x) < .5 && abs(f.y) < .97)
      col = abs(f.x) > .37 || abs(f.y) > .84 || abs(f.x) < .03 || abs(f.y - .12) < .03 ? vec3(.03, .04, .05) : hash(k + hs * 7.3) > .45 ? (mod(hs, 2.) > .5 ? vec3(1., .86, .48) : vec3(1., .72, .34)) : col * .3;
  }
`;
/** STONE's probes in a pass of their own (T1878): the w of the tread at the hit, and the matter one w on from it. */
const PROBE = `    if (!(n.y > .5 && p.y < .02)) { pr.x = gTread(p); if (pr.x < 1e4) pr.y = matter(p - n * .02 + vec4(0., 0., 0., 1.)); }`;
/** The guide at his station's goal: sharp on its w, a faint glow two away; it fades as he reaches it. */
export const GUIDE = `  col += vec3(.8, .92, 1.) * 1.1 * smoothstep(1., 3., length(uPos.xyz - uM[3].xyz)) * halo(BRO(uM[3]), rd, s.t, uM[3], 4.);
`;

/** A tread's top is the surface TREAD + 2 k, its riser TREAD + 1 + 2 k, k its height in rises (mod 4): a stroke never crosses a nosing. */
const TREAD = 60;
const mod4 = (k: number): number => ((k % 4) + 4) % 4;

/** A stroke's place on a tread of the house at p (normal n), mirroring the painted anchor's tread branch: across, along, surface; no w in it. */
export const hanchor = (p: V4, n: V4): [number, number, number] => {
  const k = p[1] / RISE;
  if (n[1] > 0.5 * Math.hypot(n[0], n[1], n[2])) {
    const a = 0.5;
    return [Math.cos(a) * p[0] - Math.sin(a) * p[2], Math.sin(a) * p[0] + Math.cos(a) * p[2], TREAD + 2 * mod4(Math.floor(k + 0.5))];
  }
  const l = Math.hypot(n[0], n[2]), u = (p[0] * n[2] - p[2] * n[0]) / l, a = LEAN;
  return [Math.cos(a) * u - Math.sin(a) * p[1], Math.sin(a) * u + Math.cos(a) * p[1], TREAD + 1 + 2 * mod4(Math.floor(k))];
};

/** A flight's room in x y z as GLSL (a riser's face in it, its sides 0.01 out of it): cheaper to compile than its field. */
const lane = (f: Flight): string => {
  const [x, y, z] = f.foot, l = f.n * f.run, w = f.width / 2 - 0.01, d = f.axis[1] === '+' ? 1 : -1;
  const [a0, a1] = [f.axis[0] === 'x' ? x : z, (f.axis[0] === 'x' ? x : z) + d * l].sort((u, v) => u - v), c = f.axis[0] === 'x' ? z : x;
  const lo = [a0 - 0.01, y - f.th - 0.01, c - w], hi = [a1 + 0.01, y + f.n * f.rise + 0.01, c + w];
  const [lx, lz, hx, hz] = f.axis[0] === 'x' ? [lo[0], lo[2], hi[0], hi[2]] : [lo[2], lo[0], hi[2], hi[0]];
  return `all(greaterThan(p.xyz, vec3(${[lx, lo[1], lz].map(g).join(', ')}))) && all(lessThan(p.xyz, vec3(${[hx, hi[1], hz].map(g).join(', ')})))`;
};

/** The painted look: the slabs, the sea and the sky as anchorSrc lays them, every tread's top and riser a surface of its own; the stake's light, the door and what the dress lit (red 1: windows, door frames) warm, the guide cold. */
const paint = (fs: Flight[]): Paint => ({
  anchor: `${anchorSrc([]).replace('vec4 anchor(', 'vec4 anchor0(')}// a tread's top and its riser: surfaces of their own, numbered by height
vec4 anchor(vec4 p, vec4 n){
  vec4 a = anchor0(p, n);
  if ((a.z == ${g(TOP)} || a.z >= ${g(WALL)}) && (${fs.map(lane).join(' || ')})) {
    float k = p.y / ${g(RISE)};
    a.z = a.z == ${g(TOP)} ? ${g(TREAD)} + 2. * mod(floor(k + .5), 4.) : ${g(TREAD + 1)} + 2. * mod(floor(k), 4.);
  }
  // the house's walls in strokes a third of the rock's size: a window holds its shape
  else if (a.z >= ${g(WALL)} && p.y > ${g(ROCK[2].hi[1] + 0.01)}) a.xy *= 3.;
  return a;
}
`,
  // the view under the strokes at 0.6 of the canvas where the render scale is 0.75 (the first lever of the plan's frame cost)
  view: 0.8,
  glow: `vec2(uM[1].y * 5. * halo(BRO(uLamp[0]), rd, t, uLamp[0], 300.) + 1.5 * halo(ro, rd, t, vec4(0., 7., ${g(CORE.lo[2] - 0.1)}, uPos.w), 30.) + .6 * step(abs(col.r - 1.), .001) * step(col.b, .5), .6 * smoothstep(1., 3., length(uPos.xyz - uM[3].xyz)) * halo(BRO(uM[3]), rd, t, uM[3], 4.))`,
});
/** Sky strokes laid along the clouds; the sea mirrors 6 steps of matter (the plan's second frame-cost lever). */
const POPEN: Open = { ...OPEN, skyAnchor: 'vec2((rd.y - .1 * rd.x) * 6., atan(rd.x, rd.z) * 2.)', mirror: 6 };

/** The house's place: plain, or painted (T1859). */
export const hplace = (plain: boolean): Place => ({
  boxes: [box(0, AIR.lo[0], AIR.hi[0], AIR.hi[1], AIR.lo[2], AIR.hi[2], ALLW[0], ALLW[1], 0, '')], over: [],
  solid: solid(PARTS.flatMap((p) => p.groups)), flatW: true, m: true, bend: BEND, open: plain ? OPEN : POPEN, exit: '0.', shared: true, split: true, probe: PROBE,
  // the houses' windows are WINDOWS here, not the selves part's own
  dress: STONE + WINDOWS + PARTS.map((p) => (p.mark === 'selves' ? '' : p.dress ?? '')).join('') + GUIDE,
  ...(plain ? {} : { paint: paint(PARTS.flatMap((p) => p.groups).flatMap((gr) => gr.flights ?? [])) }),
});
