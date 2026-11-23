/** The pilot's rules: one intent per frame in, the walker, the room and the creature out. No DOM. */
import { type V4, v4, add, sub, scale, dot, len } from '../math4.ts';
import { Camera, EYE } from '../camera.ts';
import { type Room, ROOMS, HALL, EXIT_Z, free, roomAt } from './level.ts';
import { Creature, TOUCH, REACH, DEN_Z, sdCreature, inSlice, type Slice } from './creature.ts';
import { ghostSides, GHOST_ALWAYS } from './ghost.ts';
import { STEP } from './stair.ts';

export const WALK = 2.4;
export const SLIDE = 1.2;
/** The held look's swing, in quarter turns a second, eased at both ends. */
export const TURN = 0.8;
/** How fast he falls, units a second. */
export const FALL = 9;
/** How fast his eye follows his feet over a step, a second. */
const EASE = 12;

export interface Intent {
  strafe: number;
  fwd: number;
  /** Along the hidden axis: +1 ana, -1 kata. */
  slide: number;
  /** Radians this frame. */
  yaw: number;
  pitch: number;
  /** The look through w, held: the slice swings to it and back to level on release. */
  turn: boolean;
  /** Keys F and G, held: a demo's own two verbs. */
  use?: boolean;
  alt?: boolean;
}

/** A place to walk: its rooms, where he can stand, the room that holds a point, where he is out, whether the creature lives there. */
export interface World {
  rooms: Room[];
  /** y: his feet (0 when left out). */
  free: (x: number, z: number, w: number, y?: number) => boolean;
  roomAt: (p: V4) => number;
  exitZ: number;
  creature: boolean;
  /** The top he stands on at x z w (`stair.ts` ground); without it the world is flat at 0. */
  ground?: (x: number, z: number, w: number, feet: number) => number;
  /** A walked step whose ground lies more than this under his feet is refused. */
  drop?: number;
  /** Feet at or under it: put back at his room's start, `fell` counts it. */
  sea?: number;
}
export const PILOT: World = { rooms: ROOMS, free: (x, z, w) => free(x, z, w), roomAt, exitZ: EXIT_Z, creature: true };

/** What his slice holds of a creature that is not there. */
const NONE: Slice = { parts: 0, ranges: [], spheres: [], n: 0, a: [], b: [], p: [], e: [], s: [], u: [], v: [], q: [], hp: 0, hn: 0, ha: [], hb: [], hq: [], all: [0, 0, 0, 0, 0] };

export const idle = (): Intent => ({ strafe: 0, fwd: 0, slide: 0, yaw: 0, pitch: 0, turn: false });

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
  /** The ghost slices' strength, 0..1: the stronger side, then ana and kata. */
  ghost: number;
  ana: number;
  kata: number;
  events: string[];
  /** Lights of a place that has its own (else the gas jets nearest him), and their strengths. */
  lamps?: V4[];
  lampK?: number[];
  /** A demo's numbers for its shaders: 16 floats, `uM[4]`. */
  m?: number[];
  /** The ghost slices' 4 steps along w (default `STEPS`). */
  steps?: number[];
}

const clamp = (x: number, a: number, b: number): number => Math.max(a, Math.min(b, x));

export class Game {
  world: World;
  cam = new Camera();
  room = 0;
  time = 0;
  /** How far the held look has swung, 0..1, before easing. */
  swing = 0;
  creature = new Creature();
  fade = 0;
  /** The ghost slices' strength, and whether they stay at rest. */
  ghost = 0;
  ana = 0;
  kata = 0;
  ghostAlways = GHOST_ALWAYS;
  caught = 0;
  /** The height of his feet, and how often he fell into the sea. */
  feet = 0;
  fell = 0;
  out = false;
  private outT = 0;
  private speed = 0;
  private stuck = false;
  private inSlice = false;
  protected events: string[] = [];

  /** The creature's root. */
  get pres(): V4 { return this.creature.pos; }

  constructor(room = 0, world = PILOT) { this.world = world; this.place(room); }

  /** Put him at a room's start, level, facing +z. */
  place(room: number): void {
    const [x, z, w] = this.world.rooms[room].start;
    this.cam = new Camera();
    this.cam.pos = v4(x, EYE, z, w);
    this.room = room;
    this.feet = 0;
    this.swing = 0;
    this.creature = new Creature();
    this.out = false;
    this.outT = 0;
  }

  step(i: Intent, dt: number): void {
    const cam = this.cam;
    this.time += dt;
    this.fade = Math.max(0, this.fade - dt / 1.5);
    [this.ana, this.kata] = ghostSides(this.ana, this.kata, i.slide, i.turn, dt, this.ghostAlways);
    this.ghost = Math.max(this.ana, this.kata);
    if (this.out) { this.outT += dt; this.speed = 0; return; }

    // he walks and turns his heading only on a level slice, so R and F never hold w and A is w itself
    const level = cam.lift === 0;
    if (level) cam.yaw(i.yaw);
    cam.look(i.pitch);
    this.swing = clamp(this.swing + (i.turn ? 1 : -1) * TURN * dt, 0, 1);
    cam.lift = this.swing * this.swing * (3 - 2 * this.swing);

    // walk in the level slice, slide along w; each world axis is tried alone, so walls are slid along
    const k = Math.max(1, Math.hypot(i.strafe, i.fwd)), wk = level ? WALK * dt / k : 0;
    const d = add(add(scale(cam.R, i.strafe * wk), scale(cam.F, i.fwd * wk)), scale(cam.A, i.slide * SLIDE * dt));
    let moved = 0;
    const ground = this.world.ground, drop = this.world.drop;
    for (const ax of [0, 2, 3]) {
      const q = [...cam.pos] as V4;
      q[ax] += d[ax];
      const l = this.land(q);
      if (!ground) {
        if (this.world.free(l[0], l[2], l[3])) { cam.pos = l; moved += d[ax] * d[ax]; }
        continue;
      }
      // a walk never steps off an edge higher than drop; a slide may take the ground away
      const h = ground(l[0], l[2], l[3], this.feet);
      if ((ax !== 3 && drop !== undefined && h < this.feet - drop) || !this.world.free(l[0], l[2], l[3], Math.max(h, this.feet))) continue;
      cam.pos = l; moved += d[ax] * d[ax];
      if (h > this.feet) this.feet = h;
    }
    if (ground) {
      const h = ground(cam.pos[0], cam.pos[2], cam.pos[3], this.feet);
      // a step down sets him down; deeper he falls, held where his body would sink into an edge he leans over
      const down = h >= this.feet - STEP, f = down ? h : Math.max(h, this.feet - FALL * dt);
      if (down || this.world.free(cam.pos[0], cam.pos[2], cam.pos[3], f)) this.feet = f;
      if (this.world.sea !== undefined && this.feet <= this.world.sea) { this.fell++; this.events.push('fell'); this.place(this.room); return; }
      cam.pos[1] += (this.feet + EYE - cam.pos[1]) * (dt > 0 ? 1 - Math.exp(-EASE * dt) : 1);
    }
    moved = Math.sqrt(moved);
    const want = len(d);
    if (dt > 0) this.speed = moved / dt;
    if (want > 1e-6 && moved < 0.2 * want) {
      if (!this.stuck) this.events.push('blocked');
      this.stuck = true;
    } else this.stuck = false;

    const r = this.world.roomAt([cam.pos[0], this.feet + 1, cam.pos[2], cam.pos[3]]);
    if (r >= 0 && r !== this.room) { this.room = r; this.events.push('room'); }
    if (cam.pos[2] > this.world.exitZ) { this.out = true; this.events.push('out'); }
    if (!this.world.creature) return;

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

  /** Where a step lands: a level slice leaves q as it is. */
  protected land(q: V4): V4 { return q; }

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
    const b = this.cam.basis(), here = this.world.creature, [dw, ds] = here ? this.offset() : [1e3, 1e3];
    const events = this.events;
    this.events = [];
    // none here: its body far under the floor, so no light of it reaches him
    const joints = here ? this.creature.joints : this.creature.joints.map((j): V4 => [j[0], j[1] - 1e3, j[2], j[3]]);
    return {
      room: this.room, time: this.time, lift: this.cam.lift,
      pos: this.cam.pos, r: b.r, u: b.u, f: b.f, a: b.a,
      pres: this.pres, joints, bones: here ? inSlice(joints, this.cam.pos, b.a) : NONE, gaze: this.creature.gaze, hunting: here && this.creature.hunting, dw, ds,
      near: here ? clamp(1 - this.touch() / 4, 0, 1) : 0,
      fade: this.fade, out: this.outT, speed: this.speed, ghost: this.ghost, ana: this.ana, kata: this.kata, events,
    };
  }
}
