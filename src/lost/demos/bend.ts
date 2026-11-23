/** The bent slice's proof room (T1830, hidden): the slant room under a bowl about him; hold R for the bowl, Q or E with it tips it. */
import type { Demo } from '../demos.ts';
import type { Frame, Intent } from '../game.ts';
import { SLANT, SPLACE, SPATH, GUIDE, GUIDE_HALO, SlantGame } from '../slant.ts';
import type { Place } from '../shader.ts';

/** The bowl's slope far out, at most; how fast it tips, a second. */
export const KMAX = 0.4, TIP = 0.5;

const g = (x: number): string => (Number.isInteger(x) ? `${x}.` : String(x));
const rooms = SLANT.rooms.map((r, i) => (i ? r : { ...r, line: 'Hold R: the room bends away into w. Q or E with it tips the bend.' }));

export class BendGame extends SlantGame {
  /** The bowl's strength now: ana above 0, kata below. */
  k = 0;
  /** Which way R bends it: the last way Q or E tipped it. */
  private dir = 1;

  constructor(room = 0) { super(room); this.world = { ...SLANT, rooms }; }

  step(i: Intent, dt: number): void {
    if (i.turn && i.slide) this.dir = Math.sign(i.slide);
    const want = i.turn ? this.dir * KMAX : 0;
    this.k += Math.max(-TIP * dt, Math.min(TIP * dt, want - this.k));
    // R is the bowl, not the held look; while it is held Q and E tip it, so he does not slide
    super.step({ ...i, turn: false, slide: i.turn ? 0 : i.slide }, dt);
  }

  /** uM[0]: the bowl's middle, his place; uM[1].x its strength. */
  frame(): Frame {
    const fr = super.frame();
    return { ...fr, m: [...fr.pos, this.k, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0] };
  }
}

const place: Place = { ...SPLACE, m: true, bend: { w: 'bowlW(p, uM[0], uM[1].x)', k: 'abs(uM[1].x)' },
  // the slant room's lights, each seen on the slice's w where it stands
  light: `  col += vec3(.8, .92, 1.) * 1.1 * halo(BRO(vec4(${GUIDE.map(g).join(', ')})), rd, t, vec4(${GUIDE.map(g).join(', ')}), ${g(GUIDE_HALO)}) + TO * 5. * halo(BRO(uLamp[0]), rd, t, uLamp[0], 300.);` };

export const BEND: Demo = {
  id: 'bend', name: 'The bent slice', does: 'Hold R: the room bends away from him into w; Q or E tips it; let go, it is level.', d1: 'keeps',
  built: true, hidden: true, keys: { slide: 'slide', turn: 'bend' }, make: () => new BendGame(), place,
  // bend it ana, tip it kata, let go; then the slant room's way out
  path: [[1.6, { turn: true }], [1.6, { turn: true, slide: -1 }], [1.4, {}], ...SPATH],
};
