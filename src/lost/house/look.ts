/** The house's look (T1856, plain; T1859 paints it, T1860 lays the dusk): the open sky and sea, the matter, the bend, the dress. */
import type { V4 } from '../../math4.ts';
import type { Place, Open, Paint } from '../shader.ts';
import { box } from '../level.ts';
import { type Group, type Flight, ALLW, groupsGLSL } from '../stair.ts';
import { anchorSrc, LEAN, TOP, WALL } from '../paint.ts';
import { PARTS } from './index.ts';
import { AIR, R, RISE, CORE } from './plan.ts';

const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
/** The post he drives: how high it stands. */
export const POST = 0.9;

/** A tread's tone against his w: below 0 kata of him (cold), above 0 ana (warm), 0 within 0.05, whole a quarter further. */
export const tone = (tw: number, w: number): number => {
  const k = Math.min(1, Math.max(0, (Math.abs(tw - w) - 0.05) / 0.25));
  return k && Math.sign(tw - w) * k;
};

/** Dusk: a low warm band, cold above, a few brown streaks; a ray down meets the horizon's band. */
const SKY = `vec3 skyCol(vec4 rd){
  float y = max(rd.y, 0.), n = noise(vec3(atan(rd.x, rd.z) * 3., y * 9., 1.));
  vec3 c = mix(vec3(.86, .76, .52), vec3(.16, .34, .44), smoothstep(.02, .35, y + .08 * (n - .5)));
  return mix(c, vec3(.46, .32, .2), .45 * smoothstep(.55, .8, n) * smoothstep(.1, .3, y));
}
`;
const OPEN: Open = { far: 70, top: 30, steps: 96, haze: [12, 70], sun: [0.55, 0.5, -0.65, 0], sky: SKY };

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

/** Stone in three tones by the normal; a leaning tread toned by its w against his, a light nosing over a dark riser; the post. */
const STONE = `  if (s.kind == 1 && !s.fl) {
    vec3 an = abs(s.n.xyz);
    col *= an.y > .5 ? 1.2 : an.x > an.z ? .85 : .6;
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
  return a;
}
`,
  // the view under the strokes at 0.6 of the canvas where the render scale is 0.75 (the first lever of the plan's frame cost)
  view: 0.8,
  glow: `vec2(uM[1].y * 5. * halo(BRO(uLamp[0]), rd, t, uLamp[0], 300.) + 1.5 * halo(ro, rd, t, vec4(0., 7., ${g(CORE.lo[2] - 0.1)}, uPos.w), 30.) + .6 * step(abs(col.r - 1.), .001) * step(col.b, .5), .6 * smoothstep(1., 3., length(uPos.xyz - uM[3].xyz)) * halo(BRO(uM[3]), rd, t, uM[3], 4.))`,
});
/** Sky strokes laid level along the horizon; the sea mirrors 6 steps of matter (the plan's second frame-cost lever). */
const POPEN: Open = { ...OPEN, skyAnchor: 'vec2(rd.y * 6., atan(rd.x, rd.z) * 2.)', mirror: 6 };

/** The house's place: plain, or painted (T1859). */
export const hplace = (plain: boolean): Place => ({
  boxes: [box(0, AIR.lo[0], AIR.hi[0], AIR.hi[1], AIR.lo[2], AIR.hi[2], ALLW[0], ALLW[1], 0, '')], over: [],
  solid: solid(PARTS.flatMap((p) => p.groups)), flatW: true, m: true, bend: BEND, open: plain ? OPEN : POPEN, exit: '0.', shared: true, split: true, probe: PROBE,
  dress: STONE + PARTS.map((p) => p.dress ?? '').join('') + GUIDE,
  ...(plain ? {} : { paint: paint(PARTS.flatMap((p) => p.groups).flatMap((gr) => gr.flights ?? [])) }),
});
