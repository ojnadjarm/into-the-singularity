/** The pilot's rules: one intent per frame in, the walker, the room and the creature out. No DOM. */
import { type V4, v4, add, sub, scale, dot, len, norm } from '../math4.ts';
import { Camera, EYE } from '../camera.ts';
import { ROOMS, HALL, EXIT_Z, free, roomAt } from './level.ts';
import { Creature, TOUCH, REACH, DEN_Z, sdCreature, inSlice, type Slice } from './creature.ts';

export const WALK = 2.4;
export const SLIDE = 1.2;
/** Slice turn, in quarter turns a second. */
export const TURN = 0.8;

export interface Intent {
  strafe: number;
  fwd: number;
  /** Along the hidden axis: +1 ana, -1 kata. */
  slide: number;
  /** Radians this frame. */
  yaw: number;
  pitch: number;
  /** Turn rate -1..1, or an absolute turn 0..1 from the lever. */
  turn: number;
  turnTo: number | null;
  square: boolean;
}

export const idle = (): Intent => ({ strafe: 0, fwd: 0, slide: 0, yaw: 0, pitch: 0, turn: 0, turnTo: null, square: false });

/** What the renderer draws and the score hears. */
export interface Frame {
  room: number;
  time: number;
  lift: number;
  pos: V4; r: V4; u: V4; f: V4; a: V4;
  /** The creature: its root, its joints, where its eye points, whether it hunts. */
  pres: V4;
  joints: V4[];
  /** What his slice can hold of it: see `inSlice`. */
  bones: Slice;
  gaze: V4;
  hunting: boolean;
  /** Its offset along his hidden axis, and its distance within his slice. */
  dw: number;
  ds: number;
  /** 0 far, 1 touching. */
  near: number;
  fade: number;
  /** Seconds since he got out, 0 while inside. */
  out: number;
  /** His speed, units a second. */
  speed: number;
  mirrored: boolean;
  events: string[];
}

const clamp = (x: number, a: number, b: number): number => Math.max(a, Math.min(b, x));

/** Has he come back as his own mirror image? True when his hidden axis points kata. */
export const mirrored = (cam: Camera): boolean => cam.viewA()[3] < 0;

/** Snap to the nearest slice that holds no w, keeping his handedness. */
export function square(cam: Camera): void {
  const r = cam.viewR(), a = cam.viewA();
  const flat = (v: V4): V4 => [v[0], 0, v[2], 0];
  const f = len(flat(cam.F)) > 0.5 ? norm(flat(cam.F)) : norm(flat(r));
  const up = Math.abs(a[3]) > 0.3 ? Math.sign(a[3]) : Math.abs(r[3]) > 0.3 ? Math.sign(r[3]) : 1;
  // det[R, F, A] in x, z, w is +1 for every pose he can reach
  cam.F = f;
  cam.R = scale([f[2], 0, -f[0], 0], up);
  cam.A = v4(0, 0, 0, up);
  cam.lift = 0;
}

export class Game {
  cam = new Camera();
  room = 0;
  time = 0;
  creature = new Creature();
  fade = 0;
  caught = 0;
  out = false;
  private outT = 0;
  private speed = 0;
  private stuck = false;
  private inSlice = false;
  private events: string[] = [];

  /** The creature's root. */
  get pres(): V4 { return this.creature.pos; }

  constructor(room = 0) { this.place(room); }

  /** Put him at a room's start, level, facing +z. */
  place(room: number): void {
    const [x, z, w] = ROOMS[room].start;
    this.cam = new Camera();
    this.cam.pos = v4(x, EYE, z, w);
    this.room = room;
    this.creature = new Creature();
    this.out = false;
    this.outT = 0;
  }

  step(i: Intent, dt: number): void {
    const cam = this.cam;
    this.time += dt;
    this.fade = Math.max(0, this.fade - dt / 1.5);
    if (this.out) { this.outT += dt; this.speed = 0; return; }

    cam.yaw(i.yaw);
    cam.look(i.pitch);
    cam.lift = clamp(i.turnTo ?? cam.lift + i.turn * TURN * dt, 0, 1);
    if (i.square) square(cam);

    // walk in the slice, slide along the hidden axis; each world axis is tried alone, so walls are slid along
    const k = Math.max(1, Math.hypot(i.strafe, i.fwd));
    const d = add(add(scale(cam.viewR(), i.strafe / k * WALK * dt), scale(cam.F, i.fwd / k * WALK * dt)),
      scale(cam.viewA(), i.slide * SLIDE * dt));
    let moved = 0;
    for (const ax of [0, 2, 3]) {
      const q = [...cam.pos] as V4;
      q[ax] += d[ax];
      if (free(q[0], q[2], q[3])) { cam.pos = q; moved += d[ax] * d[ax]; }
    }
    moved = Math.sqrt(moved);
    const want = len(d);
    if (dt > 0) this.speed = moved / dt;
    if (want > 1e-6 && moved < 0.2 * want) {
      if (!this.stuck) this.events.push('blocked');
      this.stuck = true;
    } else this.stuck = false;

    const r = roomAt([cam.pos[0], 1, cam.pos[2], cam.pos[3]]);
    if (r >= 0 && r !== this.room) { this.room = r; this.events.push('room'); }
    if (cam.pos[2] > EXIT_Z) { this.out = true; this.events.push('out'); }

    // once it has had him, the cell north of the nave is no shelter: closed in his slice, open to it through w
    const den = this.room === HALL + 1 && this.creature.met && cam.pos[2] < DEN_Z + 0.5;
    this.creature.step([cam.pos[0], 1.2, cam.pos[2], cam.pos[3]], this.room === HALL || den, dt);
    this.events.push(...this.creature.events.splice(0));
    if (this.touch() < TOUCH) {
      // gentle fail: back to the hall's door
      this.caught++;
      this.fade = 1;
      this.events.push('caught');
      this.place(HALL);
    }
    const [dw, ds] = this.offset();
    const inSlice = Math.abs(dw) < REACH && ds < 12;
    if (inSlice !== this.inSlice) this.events.push(inSlice ? 'enter' : 'leave');
    this.inSlice = inSlice;
  }

  /** Distance from his body to the creature. */
  touch(): number {
    const p = this.cam.pos;
    return Math.min(...[0.4, 1.3].map((y) => sdCreature([p[0], y, p[2], p[3]], this.creature.joints)));
  }

  /** The creature from where he stands: along the hidden axis, and within the slice. */
  private offset(): [number, number] {
    const d = sub(this.pres, this.cam.pos), a = this.cam.viewA(), dw = dot(d, a);
    return [dw, len(sub(d, scale(a, dw)))];
  }

  /** The frame to draw and to score; takes the events since the last one. */
  frame(): Frame {
    const b = this.cam.basis(), [dw, ds] = this.offset();
    const events = this.events;
    this.events = [];
    return {
      room: this.room, time: this.time, lift: this.cam.lift,
      pos: this.cam.pos, r: b.r, u: b.u, f: b.f, a: b.a,
      pres: this.pres, joints: this.creature.joints, bones: inSlice(this.creature.joints, this.cam.pos, b.a), gaze: this.creature.gaze, hunting: this.creature.hunting, dw, ds,
      near: clamp(1 - this.touch() / 4, 0, 1),
      fade: this.fade, out: this.outT, speed: this.speed, mirrored: mirrored(this.cam), events,
    };
  }
}
