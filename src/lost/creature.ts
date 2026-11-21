/** The creature: one connected 4D body on a skeleton of 59 bones, its mass beside the slice it hunts in; a six-legged gait, a hunt, its senses. */
import { type V4, v4, add, sub, scale, dot, len, norm } from '../math4.ts';
import { air } from './level.ts';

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
/** Its hands stay within this ground distance of its root, and this far along w: the arm is what reaches furthest through w. */
export const GRASP = 1.45;
export const GRASP_W = 1.62;
/** The first sighting: this near his slice it stops dead, for this long. */
export const SIGHT = 1.5;
export const SIGHT_T = 1.3;
/** The rush: within this ground distance it crouches (`WIND` s), then covers ground `RUSH` times as fast for `RUSH_T` s, then settles. */
export const NEAR = 3.4;
export const WIND = 0.45;
export const RUSH = 3.2;
export const RUSH_T = 0.7;
export const SETTLE = 0.9;
/** Radians a second its heading turns in the z w plane. */
const TURN = 1;
/** Gait: ground a foot covers in one stance, and the share of the cycle it stands. With six legs, four are always down. */
export const STRIDE = 0.5;
export const DUTY = 2 / 3;
const HALF = 0.42;
/** Its trunk hangs this far from its root along its hidden side: the slice through the root holds only what reaches back. */
export const OFF = 0.7;
/** Per leg: where its foot stands from the root (sideways, along its heading, along its hidden side), and the pole its knee bends to (up, hidden side).
 * Two stand in the root's slice, knees beside it; two hold their knees in it, feet beside it; two brace beyond the trunk. */
const LEGS4: number[][] = [[-0.95, 0.8, -0.05, 1, 0], [0.95, 0.75, 0.9, 1, -1], [0.3, 0.55, OFF + 0.55, 0, 0.3],
  [-0.9, -0.8, 0.9, 1, -1], [0.95, -0.75, -0.06, 1, 0], [-0.3, -0.5, OFF + 0.55, 0, 0.3]];
/** A bone's flat sides: its section is |round|^4 + |hidden|^4 = r^4, so it stays inside a tube `FAT` r wide. */
export const FAT = 1.2;
/** Lost, it finds him again only this near, or where its head points (cosine). */
export const FEEL = 2.2;
export const BLIND = 0.3;
/** North of the nave: the door's stretch of z, the w it is open on, how far in it follows. */
export const DOOR_Z: [number, number] = [25.4, 27.6];
export const DOOR_W: [number, number] = [5.05, 5.9];
export const DEN_Z = 28.8;
/** In there it stops this short of him, and reaches. */
const DEN_GAP = 1.2;

export const G0 = 0, MID = 1, G1 = 2, NECK = 3, HEAD = 4, TAIL = 5, LEG = 7, ARM = 19, BEAK = 23;
export const TAIL2 = 24, MAND = 26, RIB = 28, SPINE = 40, FINGER = 44, HEART = 56, CREST = 58, HOOK = 59;
export const RIBS_N = 6;
export const LEGS = 6;
/** Joints: girdles, spine, neck, head, tail 4, (knee, foot) 6, (elbow, hand) 2, beak, mandibles 2, ribs 6 x 2, dorsal spines 4, fingers 6 x 2, heart 2, the crest of the skull, the hook of the beak. */
export const JOINTS = 60;
/** Kinds of bone, for the looks: trunk, leg, arm, tail, beak or mandible, rib, dorsal spine, finger, heart. */
export const TRUNK = 0, LIMB = 1, ARMS = 2, WHIP = 3, JAW = 4, RIBS = 5, DORSAL = 6, DIGIT = 7, VITAL = 8;

/** The radius of the body at each joint. */
export const RADII: number[] = new Array<number>(JOINTS).fill(0);
/** Bones: joint, joint, length. */
export const BONES: [number, number, number][] = [];
/** Per bone: how much its shaft thins between its ends (a bone is thick at its joints), and its kind. */
export const WAIST: number[] = [], KIND: number[] = [];
const bone = (a: number, b: number, l: number, rb: number, waist: number, kind: number): void => {
  BONES.push([a, b, l]); RADII[b] = rb; WAIST.push(waist); KIND.push(kind);
};
RADII[G0] = 0.3;
bone(G0, MID, 0.45, 0.27, 0.1, TRUNK); bone(MID, G1, 0.45, 0.32, 0.1, TRUNK);
bone(G1, NECK, 0.8, 0.11, 0.3, TRUNK); bone(NECK, HEAD, 0.75, 0.24, 0.3, TRUNK);
bone(G0, TAIL, 0.6, 0.12, 0.2, WHIP); bone(TAIL, TAIL + 1, 0.6, 0.1, 0.1, WHIP);
for (let i = 0; i < LEGS; i++) { bone(i < 3 ? G1 : G0, LEG + 2 * i, 1.2, 0.19, 0.35, LIMB); bone(LEG + 2 * i, LEG + 2 * i + 1, 2.7, 0.1, -0.35, LIMB); }
for (const a of [0, 1]) { bone(G1, ARM + 2 * a, 1.15, 0.11, 0.35, ARMS); bone(ARM + 2 * a, ARM + 2 * a + 1, 1.15, 0.09, -0.2, ARMS); }
bone(HEAD, BEAK, 0.6, 0.07, 0.2, JAW);
bone(TAIL + 1, TAIL2, 0.55, 0.08, 0, WHIP); bone(TAIL2, TAIL2 + 1, 0.5, 0.05, 0, WHIP);
for (const m of [0, 1]) bone(HEAD, MAND + m, 0.42, 0.045, 0.45, JAW);
for (let r = 0; r < RIBS_N; r++) { bone([G0, MID, G1][r >> 1], RIB + 2 * r, 0.5, 0.06, 0.5, RIBS); bone(RIB + 2 * r, RIB + 2 * r + 1, 0.6, 0.045, 0, RIBS); }
/** Dorsal spines: the first is long enough to reach back into the root's slice. */
const DORSAL_L = [0.85, 0.5, 0.6, 0.5];
[G0, MID, G1, NECK].forEach((from, i) => bone(from, SPINE + i, DORSAL_L[i], i ? 0.05 : 0.08, 0.3, DORSAL));
for (let k = 0; k < 6; k++) { bone(ARM + 2 * (k < 3 ? 0 : 1) + 1, FINGER + 2 * k, 0.42, 0.055, 0.1, DIGIT); bone(FINGER + 2 * k, FINGER + 2 * k + 1, 0.36, 0.045, 0, DIGIT); }
bone(MID, HEART, 0.7, 0.17, 0.7, VITAL); bone(HEART, HEART + 1, 0.14, 0.13, -0.15, VITAL);
bone(HEAD, CREST, 0.55, 0.06, -0.1, TRUNK); bone(BEAK, HOOK, 0.32, 0.045, 0, JAW);

/** The radius of bone `k` at `h` along it: thick ends, a thin shaft. */
export const rad = (k: number, h: number): number =>
  (RADII[BONES[k][0]] + (RADII[BONES[k][1]] - RADII[BONES[k][0]]) * h) * (1 - WAIST[k] * 4 * h * (1 - h));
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
  /** What it does now: '' (walks or stands), `sight` (the freeze), `wind`, `rush`, `settle`. */
  act = '';
  joints: V4[] = [];
  /** Where its beak points. */
  gaze: V4 = [0, 0, -1, 0];
  /** `voice`, `foot`, `click`, `breath`, `wet`, since the last read. */
  events: string[] = [];
  /** Feet on the floor. */
  down: boolean[] = PHASE.map(() => true);
  /** 0..1: mandibles apart, fingers spread, body sunk. */
  jaw = 0;
  grip = 0;
  crouch = 0;
  /** 0..1: its head comes down to his as it nears him in his slice. */
  stoop = 0;
  /** It has had him in its slice, and sensed him there. */
  met = false;
  private seen = false;
  private hold = 0;
  private rest = 0;
  private side = 1;
  private time = 0;
  private travel = 0;
  private moving = 0;
  private dir: V4 = [0, 0, 1, 0];
  private hands: V4[] = [];
  private call = 1.5;
  private sigh = 2;
  private cry = 0;

  constructor() { this.pose(null, 0); }

  /** One frame. `him` is where he stands; `inHall`: he is where it can come. It comes when he enters, then follows only what it senses. */
  step(him: V4, inHall: boolean, dt: number): void {
    const p = this.pos, gap = him[3] - p[3], was = this.hunting;
    this.time += dt;
    // a god in his slice: no wall of that slice hides him; an animal in 4D: reach along w, 4D rock, and where it faces limit it
    const eye = this.joints[HEAD], line = sub(him, eye), far = len(line);
    const sense = inHall && Math.abs(gap) < REACH && !walled(eye, him);
    if (!inHall) this.met = this.seen = false;
    else if (sense) this.met = true;
    this.hunting = inHall && (!this.met || (sense && (was || far < FEEL || dot(this.gaze, line) > BLIND * far)));
    if (gap !== 0) this.side = Math.sign(gap);
    let to: V4 = !inHall ? [...HOME] : this.hunting ? [clamp(him[0], XS[0], XS[1]), p[1], him[2] > DOOR_Z[0] ? Math.min(him[2] - DEN_GAP, DEN_Z) : clamp(him[2], ZONE[0], ZONE[1]), him[3]] : p;
    // a 4D wall is a wall to it too: north of the nave it passes only on the door's own w
    if (Math.max(to[2], p[2]) > DOOR_Z[0] && Math.min(to[2], p[2]) < DOOR_Z[1]) {
      const w = clamp(to[3], DOOR_W[0], DOOR_W[1]), inDoor = p[3] >= DOOR_W[0] && p[3] <= DOOR_W[1];
      const z = inDoor ? to[2] : p[2] <= DOOR_Z[0] ? Math.min(to[2], DOOR_Z[0]) : Math.max(to[2], DOOR_Z[1]);
      to = [to[0], to[1], z, w];
    }

    // stillness, then speed: it comes in surges, freezes when it first finds him, crouches before a rush
    if (!this.hunting) { this.act = ''; this.hold = 0; }
    if (this.hunting && !was && this.met) this.events.push('click');
    if (this.hunting && !this.seen && Math.abs(gap) < SIGHT) { this.seen = true; this.act = 'sight'; this.hold = SIGHT_T; this.events.push('click'); }
    this.rest -= dt;
    if (this.hunting && !this.act && this.rest <= 0 && Math.abs(gap) < 0.5 && Math.hypot(him[0] - p[0], him[2] - p[2]) < NEAR
      && Math.hypot(to[0] - p[0], to[2] - p[2]) > 0.3) { this.act = 'wind'; this.hold = WIND; this.events.push('wet'); }
    let k = 1, kw = 1;
    if (this.act) {
      k = this.act === 'rush' ? RUSH : 0;
      kw = this.act === 'rush' ? 1 : 0;
      this.hold -= dt;
      if (this.hold <= 0) {
        if (this.act === 'wind') { this.act = 'rush'; this.hold = RUSH_T; }
        else if (this.act === 'rush') { this.act = 'settle'; this.hold = SETTLE; }
        else { this.rest = this.act === 'settle' ? 1.2 : 0; this.act = ''; }
      }
    } else if (this.hunting && Math.abs(gap) >= SIGHT) k = kw = this.time % 2 < 0.5 ? 0 : 1.4;
    else if (this.hunting) kw = 1.3;

    const d: V4 = [clamp(to[0] - p[0], -X_SPEED * k * dt, X_SPEED * k * dt), 0, clamp(to[2] - p[2], -Z_SPEED * k * dt, Z_SPEED * k * dt),
      clamp(to[3] - p[3], -W_SPEED * kw * dt, W_SPEED * kw * dt)];
    for (const i of [0, 2, 3]) p[i] += d[i];
    // it turns to face him through w: a rotation of its whole body in the z w plane
    let turn = 0;
    if (this.hunting && this.act !== 'sight' && Math.hypot(him[2] - p[2], gap) > 0.4) {
      const want = Math.atan2(him[3] - p[3], him[2] - p[2]);
      turn = clamp(Math.atan2(Math.sin(want - this.phi), Math.cos(want - this.phi)), -TURN * dt, TURN * dt);
      this.phi += turn;
    }
    const moved = len(d);
    this.travel += moved + Math.abs(turn) * 0.5;
    if (moved > 1e-7) this.dir = norm(mix([this.dir, 1], [d, Math.min(1, 4 * dt) / moved]));
    this.moving += ((moved + Math.abs(turn) > 1e-7 ? 1 : 0) - this.moving) * Math.min(1, 4 * dt);
    this.call -= dt;
    this.cry -= dt;
    if (this.call <= 0 && inHall) { this.events.push('voice'); this.call = this.hunting ? 3.4 : 5.6; this.cry = 0.9; }
    // out of his slice it listens
    this.sigh -= dt;
    if (this.sigh <= 0 && inHall && (!this.hunting || this.act === 'sight' || this.act === 'settle')) { this.events.push('breath'); this.sigh = 3.1; }
    const ease = (x: number, t: number, r: number): number => x + (t - x) * Math.min(1, r * dt);
    this.jaw = ease(this.jaw, this.act === 'wind' || this.act === 'rush' ? 1 : this.cry > 0 ? 0.55 : 0, 9);
    this.crouch = ease(this.crouch, this.act === 'wind' ? 1 : this.act === 'sight' ? -0.4 : this.act === 'rush' ? 0.4 : 0, this.act === 'rush' ? 14 : 7);
    const near = this.hunting && Math.abs(gap) < 0.6 ? clamp((6 - Math.hypot(him[0] - p[0], him[2] - p[2])) / 3.5, 0, 1) : 0;
    this.stoop = ease(this.stoop, near, 2);
    this.pose(him, dt);
  }

  /** The skeleton for this frame; every bone keeps its length. */
  private pose(him: V4 | null, dt: number): void {
    const J = this.joints, c = this.pos, t = this.time, cs = Math.cos(this.phi), sn = Math.sin(this.phi);
    // its frame: heading, and the second sideways axis a 4D animal has
    const h: V4 = [0, 0, cs, sn], s2: V4 = [0, 0, -sn, cs];
    const cycle = this.travel * DUTY / STRIDE, still = this.act === 'sight' ? 0 : 1;
    // weight: the body sinks on every footfall, sinks and draws back before a rush
    // its trunk hangs beside the slice of its root: what that slice holds are the parts that reach back
    const body = add(c, mix([UP, 0.03 * still * Math.sin(1.3 * t) - 0.07 * this.moving * Math.abs(Math.sin(cycle * 3 * Math.PI)) - 0.4 * this.crouch],
      [h, -0.3 * this.crouch], [s2, OFF]));
    J[G0] = add(body, scale(h, -HALF));
    [J[MID], J[G1]] = bend(J[G0], add(body, scale(h, HALF)), 0.45, 0.45, mix([UP, 1], [s2, 0.5 * still * Math.sin(0.8 * t)]));

    // head: it looks for him, also through w; out of his slice it listens along w, where he went
    const sweep = 1.2 * Math.sin(0.5 * t), n = Math.floor(t / 2.3), jerk = still * 0.45 * Math.exp(-9 * (t / 2.3 - n));
    let want = this.hunting && him ? norm(sub([him[0], 1.6, him[2], him[3]], J[G1]))
      : this.met ? norm([0.5 * Math.sin(0.37 * t), -0.15, 0.6 * Math.cos(0.5 * t), this.side])
        : norm(mix([h, Math.cos(sweep)], [s2, Math.sin(sweep)], [UP, -0.25]));
    // a twitch that settles
    want = norm(add(want, [jerk * Math.sin(n * 12.9), jerk * Math.sin(n * 78.2), jerk * Math.sin(n * 37.7), jerk * Math.sin(n * 53.1)]));
    this.gaze = norm(mix([this.gaze, 1], [sub(want, this.gaze), Math.min(1, (this.act ? 9 : 3) * dt)]));
    [J[NECK], J[HEAD]] = bend(J[G1], add(J[G1], mix([UP, 0.8 - 0.5 * this.crouch - 1.1 * this.stoop], [h, 0.2 + 0.1 * this.crouch], [this.gaze, 0.3], [s2, -OFF])), 0.8, 0.75, mix([UP, 1], [h, -0.3]));
    J[BEAK] = add(J[HEAD], scale(this.gaze, 0.6));
    // a long skull: a crest behind, a beak that hooks down
    J[CREST] = add(J[HEAD], scale(norm(mix([this.gaze, -1], [UP, 0.45])), 0.55));
    J[HOOK] = add(J[BEAK], scale(norm(mix([this.gaze, 0.3], [UP, -1])), 0.32));
    // mandibles: they open along the axis he cannot see
    let e2 = sub(s2, scale(this.gaze, dot(s2, this.gaze)));
    if (len(e2) < 0.2) e2 = sub(X, scale(this.gaze, this.gaze[0]));
    e2 = norm(e2);
    const open = 0.3 + 1.1 * this.jaw;
    for (const m of [0, 1]) J[MAND + m] = add(J[HEAD], scale(norm(mix([this.gaze, Math.cos(open)], [e2, (m ? 1 : -1) * Math.sin(open)], [UP, -0.3])), 0.42));

    const tail = (k: number, back: number, up: number): V4 => norm(mix([h, back], [UP, up], [s2, -0.55 + 0.25 * Math.sin(0.9 * t - 1.1 * k)], [X, 0.3 * Math.sin(0.6 * t + 1 - k)]));
    J[TAIL] = add(J[G0], scale(tail(0, -0.8, 0.3), 0.6));
    J[TAIL + 1] = add(J[TAIL], scale(tail(1, -0.45, -0.55), 0.6));
    // the whip curls up and over its back, and dips through the slice of its root
    J[TAIL2] = add(J[TAIL + 1], scale(tail(2, 0.15, 0.9), 0.55));
    J[TAIL2 + 1] = add(J[TAIL2], scale(tail(3, 0.8, 0.5), 0.5));

    // ribs under the spine, breathing: faster when it has him; dorsal spines lean ana and kata by turns
    const breath = Math.sin((this.hunting ? 3.4 : 1.7) * t);
    for (let r = 0; r < RIBS_N; r++) {
      const out = scale(X, r % 2 ? 1 : -1), from = J[[G0, MID, G1][r >> 1]], lean = (r >> 1) - 1;
      J[RIB + 2 * r] = add(from, scale(norm(mix([out, 0.9 + 0.25 * breath], [UP, -0.55], [h, 0.25 * lean])), 0.5));
      J[RIB + 2 * r + 1] = add(J[RIB + 2 * r], scale(norm(mix([out, -0.7 + 0.3 * breath], [UP, -1], [h, 0.1 * lean])), 0.6));
    }
    [G0, MID, G1, NECK].forEach((from, i) => {
      J[SPINE + i] = add(J[from], scale(norm(mix([UP, 0.6 + 0.3 * this.crouch], [s2, (i % 2 ? 1 : -1) * (1 + 0.1 * Math.sin(2.3 * t + i))], [h, -0.3])), DORSAL_L[i]));
    });
    // the heart hangs on a stalk from the spine, out into the slice of its root
    J[HEART] = add(J[MID], scale(norm(mix([s2, -1], [UP, -0.25])), 0.7));
    J[HEART + 1] = add(J[HEART], scale(norm(mix([s2, -0.3], [UP, -0.8], [h, 0.2])), 0.14));

    // legs: four stand astride the slice of its root, knees beside it; two brace beyond the trunk
    for (let i = 0; i < LEGS; i++) {
      const fore = i < 3, [gx, gh, gs, pu, ps] = LEGS4[i];
      const ph = frac(cycle + PHASE[i]), stand = ph < DUTY;
      const along = this.moving * STRIDE * (stand ? 0.5 - ph / DUTY : (ph - DUTY) / (1 - DUTY) - 0.5);
      const foot = mix([c, 1], [X, gx], [h, gh], [s2, gs], [this.dir, along]);
      foot[1] = RADII[LEG + 1] + (stand ? 0 : 0.35 * this.moving * Math.sin(Math.PI * (ph - DUTY) / (1 - DUTY)));
      [J[LEG + 2 * i], J[LEG + 2 * i + 1]] = bend(J[fore ? G1 : G0], foot, 1.2, 2.7, mix([X, Math.sign(gx)], [UP, pu], [s2, ps]));
      if (stand && !this.down[i] && dt > 0) this.events.push('foot');
      this.down[i] = stand;
    }

    // arms: elbows beside the trunk, hands hung in the slice of its root; one comes through w at first sight and where it lost him, both take him when near
    let spread = 0.12;
    for (const a of [0, 1]) {
      const side = a ? 1 : -1;
      const hung = add(J[G1], mix([h, 0.45], [X, 0.5 * side], [UP, -1], [s2, -OFF + 0.05 * side]));
      let to = hung;
      if (him && this.hunting) {
        const far = len(sub([him[0], 1.2, him[2], him[3]], J[G1]));
        if (far < 3.4 && Math.abs(him[3] - c[3]) < 0.6 && this.act !== 'wind') to = [him[0] + 0.2 * side, 1.2, him[2], him[3]];
        else if (a === 0 && this.seen && Math.abs(him[3] - c[3]) > 0.7) to = [c[0] + 0.35 * Math.sin(0.9 * t), 1.5, c[2] + 0.3 * Math.sign(him[2] - c[2]), him[3]];
        else if (this.act === 'wind') to = add(J[G1], mix([X, 1.1 * side], [UP, 0.2], [h, -0.2]));
      } else if (a === 1 && this.met && him) to = [c[0] + 0.6 * Math.sin(0.5 * t), 1.2 + 0.3 * Math.sin(0.8 * t), c[2] + 0.8 * Math.cos(0.37 * t), c[3] + 1.5 * this.side];
      const hand = this.hands[a] ?? to, go = sub(to, hand), far = len(go);
      let at = far > 1e-9 ? add(hand, scale(go, Math.min(1, (this.act === 'rush' ? 6 : 2.5) * dt / far))) : hand;
      const g: V4 = [at[0] - c[0], 0, at[2] - c[2], at[3] - c[3]], over = Math.hypot(g[0] / GRASP, g[2] / GRASP, g[3] / GRASP_W);
      if (over > 1) at = add(at, scale(g, 1 / over - 1));
      [J[ARM + 2 * a], J[ARM + 2 * a + 1]] = bend(J[G1], at, 1.15, 1.15, mix([X, side], [UP, 0.3], [s2, 0.5]));
      this.hands[a] = J[ARM + 2 * a + 1];
      const out = len(sub(to, hung)) > 0.2;
      if (out) spread = 1;

      // three fingers, two bones each: they spread to take, and lie in the wrist's own slice of its body
      const wrist = J[ARM + 2 * a + 1], arm = sub(wrist, J[ARM + 2 * a]), lie = sub(arm, scale(s2, dot(arm, s2)));
      const fore = len(lie) > 0.05 ? norm(lie) : scale(UP, -1);
      const flat = clamp((Math.abs(wrist[3] - c[3]) - 0.9) / 0.4, 0, 1), open = out ? this.grip : 0.12;
      for (let f = 0; f < 3; f++) {
        const fan = (f - 1) * (0.25 + 0.75 * open), curl = 0.9 - 0.8 * open + 0.1 * Math.sin(3.1 * t + f + 2 * a);
        const d1 = mix([fore, 1], [X, fan], [UP, -0.5 * curl + (f === 1 ? -0.15 : 0)]);
        d1[3] *= 1 - flat;
        const k = FINGER + 6 * a + 2 * f, e1 = norm(d1), d2 = mix([e1, 1], [UP, -0.9 * curl], [X, 0.3 * fan]);
        J[k] = add(wrist, scale(e1, 0.42));
        J[k + 1] = add(J[k], scale(norm(d2), 0.36));
      }
    }
    this.grip += (spread - this.grip) * Math.min(1, 5 * dt);
  }

}

/** How far beside his slice the two slices lie whose contents haze in his. */
export const BESIDE = 0.7;
/** Parts the shader bounds with one sphere each: head, trunk, ribs, each arm with its hand, each leg bone. */
export const PARTS = 17;
const part = ([a, b]: [number, number, number], k: number): number =>
  KIND[k] === LIMB ? 5 + b - LEG : KIND[k] === ARMS ? 3 + ((b - ARM) >> 1) : KIND[k] === DIGIT ? 3 + Math.floor((b - FINGER) / 6)
    : KIND[k] === RIBS ? 2 : KIND[k] === JAW || b === HEAD || b === CREST || a === NECK ? 0 : 1;
const sphere = (J: V4[], ids: number[], pad: number): number[] => {
  const c = scale(ids.reduce<V4>((s, i) => add(s, J[i]), v4()), 1 / ids.length);
  return [...c, Math.max(...ids.map((i) => len(sub(J[i], c)) + RADII[i])) + pad];
};

/** What his slice can hold of it. Bones in reach of the slice (`n`: ends `a` `b`, then ra rb waist id in `p`), part by part (`ranges`, one sphere x y z w r each in `spheres`); bones in the slice beside it one way (the first `hp`) and the other (to `hn`), moved into his (`ha` `hb` `hq`); a sphere round it all. */
export interface Slice {
  parts: number; ranges: number[]; spheres: number[]; n: number; a: number[]; b: number[]; p: number[];
  hp: number; hn: number; ha: number[]; hb: number[]; hq: number[]; all: number[];
}

/** Cut the skeleton `J` by the slice through `pos` with hidden axis `a`. */
export function inSlice(J: V4[], pos: V4, a: V4): Slice {
  const out: Slice = { parts: 0, ranges: [], spheres: [], n: 0, a: [], b: [], p: [], hp: 0, hn: 0, ha: [], hb: [], hq: [], all: [0, 0, 0, 0, 0] };
  if (len(sub(J[MID], pos)) > 16) return out;
  // how far bone k stays from the slice moved by `by` along a
  const off = (k: number, by: number): number => {
    const [ia, ib] = BONES[k], sa = dot(sub(J[ia], pos), a) - by, sb = dot(sub(J[ib], pos), a) - by;
    return (sa * sb < 0 ? 0 : Math.min(Math.abs(sa), Math.abs(sb))) - Math.max(RADII[ia], RADII[ib]) * (1 + Math.max(0, -WAIST[k])) * FAT;
  };
  const all = BONES.map((_, k) => k), list: number[] = [];
  for (let g = 0; g < PARTS; g++) {
    const near = all.filter((k) => off(k, 0) < 0.02 && part(BONES[k], k) === g);
    if (!near.length) continue;
    out.ranges.push(list.length, list.length + near.length);
    out.spheres.push(...sphere(J, near.flatMap((k) => [BONES[k][0], BONES[k][1]]), 0.14));
    list.push(...near);
    out.parts++;
  }
  out.n = list.length;
  out.a = list.flatMap((k) => J[BONES[k][0]]);
  out.b = list.flatMap((k) => J[BONES[k][1]]);
  out.p = list.flatMap((k) => [RADII[BONES[k][0]], RADII[BONES[k][1]], WAIST[k], k]);
  for (const side of [1, -1]) {
    const by = scale(a, side * BESIDE);
    // only its thick bones haze: the thin ones would not show
    for (const k of all.filter((k) => RADII[BONES[k][1]] > 0.15 && off(k, side * BESIDE) < 0.4)) {
      out.ha.push(...sub(J[BONES[k][0]], by));
      out.hb.push(...sub(J[BONES[k][1]], by));
      out.hq.push(RADII[BONES[k][0]], RADII[BONES[k][1]], WAIST[k], 0);
      out.hn++;
    }
    if (side > 0) out.hp = out.hn;
  }
  out.all = sphere(J, all.flatMap((k) => [BONES[k][0], BONES[k][1]]), 0.6);
  return out;
}

/** Its hidden side, read off the skeleton: square to its spine in the z w plane. */
export function sideOf(J: V4[]): V4 {
  const z = J[G1][2] - J[G0][2], w = J[G1][3] - J[G0][3], l = Math.hypot(z, w);
  return [0, 0, -w / l, z / l];
}

/** One bone's field at p: a capsule from a to b, round in three directions and flat on its two hidden sides `s`; mirrors `bone` in the shader. */
export function sdBone(p: V4, a: V4, b: V4, k: number, s: V4): number {
  let pb = 0, bb = 0;
  for (let i = 0; i < 4; i++) { pb += (p[i] - a[i]) * (b[i] - a[i]); bb += (b[i] - a[i]) ** 2; }
  const h = clamp(pb / bb, 0, 1);
  let qq = 0, qs = 0;
  for (let i = 0; i < 4; i++) { const q = p[i] - a[i] - (b[i] - a[i]) * h; qq += q * q; qs += q * s[i]; }
  const y = qs * qs, x = Math.max(qq - y, 0);
  return Math.sqrt(Math.sqrt(x * x + y * y)) - rad(k, h);
}

/** Signed distance to its body: the nearest of its bones. Never more than the true distance, so a ray may step by it. */
export function sdCreature(p: V4, J: V4[]): number {
  const s = sideOf(J);
  let best = 1e9;
  for (let n = 0; n < BONES.length; n++) best = Math.min(best, sdBone(p, J[BONES[n][0]], J[BONES[n][1]], n, s));
  return best;
}

/** Does 4D rock stand between a and b: rock on every slice its body spans? A wall of one slice alone it looks round, through w. */
export function walled(a: V4, b: V4, solid: (p: V4) => number = air): boolean {
  const d = sub(b, a), n = Math.ceil(len(d) / 0.3);
  for (let i = 1; i < n; i++) {
    const q = add(a, scale(d, i / n));
    let open = false;
    for (let j = -3; j <= 3 && !open; j++) open = solid([q[0], q[1], q[2], q[3] + j * REACH / 3]) > 0;
    if (!open) return true;
  }
  return false;
}
