/** The five acts: words, start pose, solid matter, goals. */
import { type V4, v4, sub, sdBox4, sdVault } from './math4.ts';
import { Camera, EYE } from './camera.ts';

export const BODY = 0.3;
export const VAULT_Z = 5;
export const GARDEN_VAULT_Z = -6;

export interface Act {
  title: string;
  say: string;
  hint: string;
  done: string;
  next: string;
}

export const ACTS: Act[] = [
  {
    title: 'Flatland',
    say: 'You are the square. This page is your whole world, and something is passing through it.',
    hint: 'Raise the lift to leave the page.',
    done: 'It never grew. It passed.',
    next: 'One dimension up',
  },
  {
    title: 'Spaceland',
    say: 'Your own world. The same visitor, one dimension up.',
    hint: 'Raise the lift again.',
    done: 'It never grew. It passed.',
    next: 'Go on',
  },
  {
    title: 'The vault',
    say: 'Sealed on every side you can point to. Reach what is inside.',
    hint: 'Lift, then step sideways round the wall.',
    done: 'You are inside. Lower the lift and look around.',
    next: 'Go on',
  },
  {
    title: 'Two sheets',
    say: 'Two flat sheets cross. In your world they would share a line. Here?',
    hint: 'Lift to check.',
    done: 'Each takes its turn as a mere rod. Two directions each, 2 + 2 = 4, none to spare: one point.',
    next: 'Go on',
  },
  {
    title: 'The garden',
    say: 'Everything here has four dimensions. Walk, lift, look.',
    hint: '',
    done: '',
    next: '',
  },
];

export interface State {
  act: number;
  /** Seconds since the act began. */
  t: number;
  /** Seconds spent lifted in this act. */
  lifted: number;
  done: boolean;
  guess: string;
}

export const newState = (act: number): State => ({ act, t: 0, lifted: 0, done: false, guess: '' });

/** Put the walker at the act's start. */
export function place(cam: Camera, act: number): void {
  cam.level();
  cam.pitch = 0;
  cam.F = v4(0, 0, 1, 0);
  cam.R = v4(1, 0, 0, 0);
  cam.pos = act === 0 ? v4(0, 0, -3.4, 0) : act === 3 ? v4(0, EYE, -4.2, 0) : v4(0, EYE, -1, 0);
}

/** Centre of the visiting sphere. */
export function visitor(s: State): V4 {
  if (s.act === 0) return v4(0, -2.6 * Math.cos(0.5 * s.t), 0, 0);
  if (s.act === 1) return v4(0, 1.5, 4, -2.4 * Math.cos(0.35 * s.t));
  return v4(0, 1.5, 3, 2.4 * Math.sin(0.3 * s.t));
}

const VAULT_H: [number, number, number] = [1.5, 1.25, 1.5];

/** Distance to matter he cannot walk through. */
export function solid(act: number, p: V4): number {
  if (act === 1) {
    const q = v4(Math.abs(p[0]) - 3, p[1] - 1.5, Math.abs(p[2] - 4) - 3, p[3]);
    return sdBox4(q, [0.22, 1.5, 0.22, 1.2]) - 0.03;
  }
  if (act === 2) return sdVault(sub(p, v4(0, 1.25, VAULT_Z, 0)), VAULT_H, 0.07, 1);
  if (act === 4) return sdVault(sub(p, v4(0, 1.25, GARDEN_VAULT_Z, 0)), VAULT_H, 0.07, 1);
  return 1e5;
}

export function insideVault(p: V4, z: number): boolean {
  return Math.abs(p[0]) < 1.4 && Math.abs(p[2] - z) < 1.4 && Math.abs(p[3]) < 0.9;
}

/** Push the walker out of matter and keep him in the arena. */
export function collide(act: number, cam: Camera): void {
  if (act === 0) {
    cam.pos = v4(clamp(cam.pos[0], -4.5, 4.5), 0, clamp(cam.pos[2], -4.5, 4.5), 0);
    return;
  }
  for (let i = 0; i < 3; i++) {
    const p = v4(cam.pos[0], 1, cam.pos[2], cam.pos[3]);
    const d = solid(act, p);
    if (d >= BODY) break;
    const e = 1e-3, g = [0, 0, 0, 0];
    for (const k of [0, 2, 3]) {
      const q = [...p] as V4;
      q[k] += e;
      g[k] = (solid(act, q) - d) / e;
    }
    const n = Math.hypot(g[0], g[2], g[3]) || 1;
    for (const k of [0, 2, 3]) cam.pos[k] += (g[k] / n) * (BODY - d);
  }
  cam.pos = v4(clamp(cam.pos[0], -14, 14), EYE, clamp(cam.pos[2], -14, 14), clamp(cam.pos[3], -6, 6));
}

/** Advance the act's clock and goal. */
export function advance(s: State, cam: Camera, dt: number): void {
  s.t += dt;
  if (cam.lift > 0.7) s.lifted += dt;
  if (s.act === 0 || s.act === 1) s.done ||= s.lifted > 3;
  if (s.act === 2) s.done ||= insideVault(cam.pos, VAULT_Z);
  if (s.act === 3) s.done ||= s.guess !== '' && cam.lift > 0.9;
}

const clamp = (x: number, a: number, b: number): number => Math.max(a, Math.min(b, x));
