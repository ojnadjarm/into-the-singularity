/** The creature: one animal with a 4D body: a skeleton of 23 bones, a six-legged gait on a 3D floor, a beak that finds him. */
import { type V4, v4, add, sub, scale, dot, len, norm } from '../math4.ts';

/** Beyond this distance along w his slice holds none of it. */
export const REACH = 1.8;
/** Where it waits: x, the height of its spine, z, w. */
export const HOME: V4 = [-5.5, 2.1, 19, 1];
/** The stretch of nave it keeps, and how far it sidesteps: the gallery is out of its grasp. */
export const ZONE: [number, number] = [16, 22.5];
export const XS: [number, number] = [-5.9, -5.1];
export const W_SPEED = 0.25;
export const Z_SPEED = 0.8;
export const X_SPEED = 0.5;
/** It has him when this close. */
export const TOUCH = 0.25;
/** Its hands stay within this ground distance of its root. */
export const GRASP = 1.45;
/** Radians a second its heading turns in the z w plane. */
const TURN = 1;
/** Gait: ground a foot covers in one stance, and the share of the cycle it stands. With six legs, four are always down. */
export const STRIDE = 0.5;
export const DUTY = 2 / 3;
const FOOT = 1.15;
const HALF = 0.42;

export const G0 = 0, MID = 1, G1 = 2, NECK = 3, HEAD = 4, TAIL = 5, LEG = 7, ARM = 19, BEAK = 23;
export const LEGS = 6;
/** Joints: hind girdle, spine, fore girdle, neck, head, tail 2, (knee, foot) 6, (elbow, hand) 2, the tip of the beak. */
export const JOINTS = 24;
/** The radius of the body at each joint; a bone tapers from one to the next. */
export const RADII: number[] = [0.2, 0.17, 0.22, 0.1, 0.23, 0.09, 0.07,
  ...Array.from({ length: LEGS }, () => [0.1, 0.07]).flat(), 0.085, 0.07, 0.085, 0.07, 0.07];
/** Bones: joint, joint, length. Fore legs and arms hang from the fore girdle, hind legs from the hind one. */
export const BONES: [number, number, number][] = [
  [G0, MID, 0.45], [MID, G1, 0.45], [G1, NECK, 0.8], [NECK, HEAD, 0.75], [G0, TAIL, 0.6], [TAIL, TAIL + 1, 0.6],
  ...Array.from({ length: LEGS }, (_, i) => [[i < 3 ? G1 : G0, LEG + 2 * i, 1.2], [LEG + 2 * i, LEG + 2 * i + 1, 2.7]] as [number, number, number][]).flat(),
  ...[0, 1].map((a) => [[G1, ARM + 2 * a, 1], [ARM + 2 * a, ARM + 2 * a + 1, 1.1]] as [number, number, number][]).flat(),
  [HEAD, BEAK, 0.6],
];
/** Where in the cycle each leg is: neighbours round the ring never swing together. */
const PHASE = [0, 2 / 6, 4 / 6, 3 / 6, 5 / 6, 1 / 6];

const clamp = (x: number, a: number, b: number): number => Math.max(a, Math.min(b, x));
const frac = (x: number): number => x - Math.floor(x);
const UP: V4 = [0, 1, 0, 0];
const X: V4 = [1, 0, 0, 0];
const mix = (...t: [V4, number][]): V4 => t.reduce<V4>((s, [v, k]) => add(s, scale(v, k)), v4());

/** Two bones from a toward b, bent toward the pole: the middle joint and the end (pulled in when b is out of reach). */
export function bend(a: V4, b: V4, l1: number, l2: number, pole: V4): [V4, V4] {
  const ab = sub(b, a), d0 = len(ab), e: V4 = d0 > 1e-9 ? scale(ab, 1 / d0) : [0, -1, 0, 0];
  const d = clamp(d0, Math.abs(l1 - l2) + 1e-3, l1 + l2 - 1e-3);
  const x = (l1 * l1 - l2 * l2 + d * d) / (2 * d), y = Math.sqrt(Math.max(l1 * l1 - x * x, 0));
  let n = sub(pole, scale(e, dot(pole, e)));
  if (len(n) < 1e-6) n = sub(X, scale(e, e[0]));
  if (len(n) < 1e-6) n = sub(UP, scale(e, e[1]));
  return [add(a, mix([e, x], [norm(n), y])), add(a, scale(e, d))];
}

/** How loud it is at dw along the hidden axis: heard well before its first limb shows, loudest at its centre. */
export const presGain = (dw: number): number => 1 / (1 + (dw / 2.2) ** 2);

export class Creature {
  /** Its root: the middle of its spine. */
  pos: V4 = [...HOME];
  /** Heading, an angle in the z w plane: 0 faces +z, a quarter turn faces ana. */
  phi = 0;
  /** It hunts him: he is in the hall and has not left its slice. */
  hunting = false;
  joints: V4[] = [];
  /** Where its beak points. */
  gaze: V4 = [0, 0, -1, 0];
  /** `voice` and `foot`, since the last read. */
  events: string[] = [];
  /** Feet on the floor. */
  down: boolean[] = PHASE.map(() => true);
  private met = false;
  private time = 0;
  private travel = 0;
  private moving = 0;
  private dir: V4 = [0, 0, 1, 0];
  private hands: V4[] = [];
  private call = 1.5;

  constructor() { this.pose(null, 0); }

  /** One frame. `him` is where he stands. It comes for him when he enters the hall, then follows only while its slice holds him. */
  step(him: V4, inHall: boolean, dt: number): void {
    const p = this.pos, gap = him[3] - p[3];
    this.time += dt;
    if (!inHall) this.met = false;
    else if (Math.abs(gap) < REACH) this.met = true;
    this.hunting = inHall && (!this.met || Math.abs(gap) < REACH);
    const to: V4 = !inHall ? HOME : this.hunting ? [clamp(him[0], XS[0], XS[1]), p[1], clamp(him[2], ZONE[0], ZONE[1]), him[3]] : p;
    const d: V4 = [clamp(to[0] - p[0], -X_SPEED * dt, X_SPEED * dt), 0, clamp(to[2] - p[2], -Z_SPEED * dt, Z_SPEED * dt),
      clamp(to[3] - p[3], -W_SPEED * dt, W_SPEED * dt)];
    for (const i of [0, 2, 3]) p[i] += d[i];
    // it turns to face him through w: a rotation of its whole body in the z w plane
    let turn = 0;
    if (this.hunting && Math.hypot(him[2] - p[2], gap) > 0.4) {
      const want = Math.atan2(him[3] - p[3], him[2] - p[2]);
      turn = clamp(Math.atan2(Math.sin(want - this.phi), Math.cos(want - this.phi)), -TURN * dt, TURN * dt);
      this.phi += turn;
    }
    const moved = len(d);
    this.travel += moved + Math.abs(turn) * 0.5;
    if (moved > 1e-7) this.dir = norm(mix([this.dir, 1], [d, Math.min(1, 4 * dt) / moved]));
    this.moving += ((moved + Math.abs(turn) > 1e-7 ? 1 : 0) - this.moving) * Math.min(1, 4 * dt);
    this.call -= dt;
    if (this.call <= 0 && inHall) { this.events.push('voice'); this.call = this.hunting ? 3.4 : 5.6; }
    this.pose(him, dt);
  }

  /** The skeleton for this frame; every bone keeps its length. */
  private pose(him: V4 | null, dt: number): void {
    const J = this.joints, c = this.pos, t = this.time, cs = Math.cos(this.phi), sn = Math.sin(this.phi);
    // its frame: heading, and the second sideways axis a 4D animal has
    const h: V4 = [0, 0, cs, sn], s2: V4 = [0, 0, -sn, cs];
    const cycle = this.travel * DUTY / STRIDE;
    const body = add(c, scale(UP, 0.04 * Math.sin(1.3 * t) + 0.04 * this.moving * Math.sin(cycle * 6 * Math.PI)));
    J[G0] = add(body, scale(h, -HALF));
    [J[MID], J[G1]] = bend(J[G0], add(body, scale(h, HALF)), 0.45, 0.45, mix([UP, 1], [s2, 0.5 * Math.sin(0.8 * t)]));

    // head: it looks for him, also through w
    const want = this.hunting && him ? norm(sub([him[0], 1.6, him[2], him[3]], J[G1]))
      : norm(mix([h, Math.cos(1.2 * Math.sin(0.5 * t))], [s2, Math.sin(1.2 * Math.sin(0.5 * t))], [UP, -0.25]));
    this.gaze = norm(mix([this.gaze, 1], [sub(want, this.gaze), Math.min(1, 3 * dt)]));
    [J[NECK], J[HEAD]] = bend(J[G1], add(J[G1], mix([UP, 1.1], [h, 0.15], [this.gaze, 0.35])), 0.8, 0.75, mix([UP, 1], [h, -0.6]));
    J[BEAK] = add(J[HEAD], scale(this.gaze, 0.6));

    J[TAIL] = add(J[G0], scale(norm(mix([h, -0.8], [UP, 0.3], [s2, 0.5 * Math.sin(0.9 * t)], [X, 0.25 * Math.sin(0.6 * t + 1)])), 0.6));
    J[TAIL + 1] = add(J[TAIL], scale(norm(mix([h, -0.45], [UP, -0.55], [s2, 0.7 * Math.sin(0.9 * t - 1.1)], [X, 0.3 * Math.sin(0.6 * t)])), 0.6));

    // legs: two rings of three round the heading, so four of six knees bend in planes that hold w
    for (let i = 0; i < LEGS; i++) {
      const fore = i < 3, th = ((fore ? 90 : 270) + 120 * (i % 3)) * Math.PI / 180;
      const out = mix([X, Math.cos(th)], [s2, Math.sin(th)]), ph = frac(cycle + PHASE[i]), stand = ph < DUTY;
      const along = this.moving * STRIDE * (stand ? 0.5 - ph / DUTY : (ph - DUTY) / (1 - DUTY) - 0.5);
      const foot = mix([c, 1], [h, fore ? HALF : -HALF], [out, FOOT], [this.dir, along]);
      foot[1] = RADII[LEG + 1] + (stand ? 0 : 0.35 * this.moving * Math.sin(Math.PI * (ph - DUTY) / (1 - DUTY)));
      [J[LEG + 2 * i], J[LEG + 2 * i + 1]] = bend(J[fore ? G1 : G0], foot, 1.2, 2.7, mix([UP, 1], [out, 0.8]));
      if (stand && !this.down[i] && dt > 0) this.events.push('foot');
      this.down[i] = stand;
    }

    // arms: folded, elbows out along w; they reach for him when he is near, as far as they go
    for (const a of [0, 1]) {
      const side = a ? 1 : -1;
      let to = add(J[G1], mix([h, 0.4], [X, 0.3 * side], [UP, -0.75]));
      if (this.hunting && him && len(sub([him[0], 1.2, him[2], him[3]], J[G1])) < 3.4) to = [him[0] + 0.2 * side, 1.2, him[2], him[3]];
      const hand = this.hands[a] ?? to, go = sub(to, hand), far = len(go);
      let at = far > 1e-9 ? add(hand, scale(go, Math.min(1, 2.5 * dt / far))) : hand;
      const g: V4 = [at[0] - c[0], 0, at[2] - c[2], at[3] - c[3]];
      if (len(g) > GRASP) at = add(at, scale(g, GRASP / len(g) - 1));
      [J[ARM + 2 * a], J[ARM + 2 * a + 1]] = bend(J[G1], at, 1, 1.1, mix([s2, side], [UP, 0.4]));
      this.hands[a] = J[ARM + 2 * a + 1];
    }
  }
}

/** Signed distance to its body: every bone a tapered capsule in 4D; mirrors `pres` in the shader. */
export function sdCreature(p: V4, J: V4[]): number {
  let best = 1e9;
  for (const [ia, ib] of BONES) {
    const a = J[ia], b = J[ib];
    let pb = 0, bb = 0;
    for (let i = 0; i < 4; i++) { pb += (p[i] - a[i]) * (b[i] - a[i]); bb += (b[i] - a[i]) ** 2; }
    const k = clamp(pb / bb, 0, 1);
    let d = 0;
    for (let i = 0; i < 4; i++) d += (p[i] - a[i] - (b[i] - a[i]) * k) ** 2;
    best = Math.min(best, Math.sqrt(d) - (RADII[ia] + (RADII[ib] - RADII[ia]) * k));
  }
  return best;
}

/** How many separate pieces of it the slice w = `at` holds, told from the skeleton alone: each bone's section, joined where sections meet. */
export function sections(J: V4[], at: number, n = 48): number {
  // a bone cuts the slice as a row of balls: centre in x y z, radius
  const cut = BONES.map(([ia, ib]) => {
    const balls: number[][] = [];
    for (let s = 0; s <= n; s++) {
      const k = s / n, q = add(scale(J[ia], 1 - k), scale(J[ib], k)), r = RADII[ia] + (RADII[ib] - RADII[ia]) * k, dw = q[3] - at;
      if (Math.abs(dw) < r) balls.push([q[0], q[1], q[2], Math.sqrt(r * r - dw * dw)]);
    }
    return balls;
  });
  const group = cut.map((_, i) => i);
  const find = (i: number): number => (group[i] === i ? i : (group[i] = find(group[i])));
  for (let i = 0; i < cut.length; i++) for (let j = i + 1; j < cut.length; j++) {
    if (find(i) !== find(j) && cut[i].some((a) => cut[j].some((b) => Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]) < a[3] + b[3])))
      group[find(i)] = find(j);
  }
  return new Set(cut.flatMap((b, i) => (b.length ? [find(i)] : []))).size;
}
