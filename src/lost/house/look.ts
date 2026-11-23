/** The house's look (T1856, plain; T1859 paints it, T1860 lays the dusk): the open sky and sea, the matter, the bend, the dress. */
import type { Place, Open } from '../shader.ts';
import { box } from '../level.ts';
import { type Group, ALLW, groupsGLSL } from '../stair.ts';
import { PARTS } from './index.ts';
import { AIR, R, RISE } from './plan.ts';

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
    float tw = gTread(s.p);
    if (tw < 1e4) {
      // a tread on every w (the rock steps) has no tone
      if (matter(s.p - s.n * .02 + vec4(0., 0., 0., 1.)) > 0.) {
        float dw = tw - uPos.w, tn = sign(dw) * clamp((abs(dw) - .05) / .25, 0., 1.);
        col = mix(col, tn > 0. ? vec3(.95, .5, .18) : vec3(.25, .65, .9), .75 * abs(tn));
      }
      if (an.y < .5) col *= fract(s.p.y / ${g(RISE)}) > .8 ? 1.7 : .55;
    }
    if (uM[1].y > .5 && length(s.p.xz - uM[0].xz) < .1 && s.p.y < uM[0].y + ${g(POST + 0.05)}) col = vec3(.3, .2, .12);
  }
`;
/** The guide at his station's goal: sharp on its w, a faint glow two away; it fades as he reaches it. */
const GUIDE = `  col += vec3(.8, .92, 1.) * 1.1 * smoothstep(1., 3., length(uPos.xyz - uM[3].xyz)) * halo(BRO(uM[3]), rd, s.t, uM[3], 4.);
`;

/** The house's place; plain and painted are the same until T1859. */
export const hplace = (plain: boolean): Place => {
  void plain;
  const bend = BEND;
  return {
    boxes: [box(0, AIR.lo[0], AIR.hi[0], AIR.hi[1], AIR.lo[2], AIR.hi[2], ALLW[0], ALLW[1], 0, '')], over: [],
    solid: solid(PARTS.flatMap((p) => p.groups)), flatW: true, m: true, bend, open: OPEN, exit: '0.',
    dress: STONE + PARTS.map((p) => p.dress ?? '').join('') + GUIDE,
  };
};
