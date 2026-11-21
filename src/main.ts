/** Loop and HUD: input -> camera -> world -> renderer. */
import { Camera } from './camera.ts';
import { Input } from './input.ts';
import { Renderer } from './render.ts';
import { Sound } from './sound.ts';
import { ACTS, type State, newState, place, visitor, collide, advance } from './world.ts';

const $ = <T extends HTMLElement>(id: string): T => document.getElementById(id) as T;
const q = new URLSearchParams(location.search);
const manual = q.has('manual');

const canvas = $<HTMLCanvasElement>('view');
const cam = new Camera();
const renderer = new Renderer(canvas, q.has('scale') ? Number(q.get('scale')) : undefined);
const input = new Input(canvas, $('lever'), () => cam.lift);
const sound = new Sound($('mute'), $('volume'), manual);
let state: State = newState(0);
let clock = 0;

function setAct(i: number): void {
  state = newState(Math.max(0, Math.min(ACTS.length - 1, i)));
  place(cam, state.act);
  document.body.classList.toggle('flat', state.act === 0);
  document.querySelectorAll<HTMLButtonElement>('#acts button').forEach((b, k) =>
    b.setAttribute('aria-current', String(k === state.act)));
  hud('');
}

let shown = '';
/** Rewrite the words only when they change. */
function hud(fpsText: string): void {
  const a = ACTS[state.act];
  const asking = state.act === 3 && state.guess === '';
  const verdict = state.act === 3 && state.guess ? (state.guess === 'point' ? 'A point. ' : 'Not a line. ') : '';
  const line = state.done ? verdict + a.done : asking ? '' : a.hint;
  const key = [state.act, line, asking, state.done].join('|');
  if (key !== shown) {
    shown = key;
    $('title').textContent = a.title;
    $('say').textContent = a.say;
    $('hint').textContent = line;
    $('hint').classList.toggle('won', state.done);
    $('guess').hidden = !asking;
    $('next').hidden = !(state.done && a.next);
    $('next').textContent = a.next;
  }
  $('knob').style.bottom = `${cam.lift * 100}%`;
  $('needle').setAttribute('transform', `rotate(${-cam.lift * 90} 24 24)`);
  $('w').textContent = state.act === 0 ? '' : `w ${cam.pos[3] >= 0 ? '+' : '−'}${Math.abs(cam.pos[3]).toFixed(1)}`;
  if (fpsText) $('fps').textContent = fpsText;
}

function frame(dt: number): void {
  clock += dt;
  const walk = 2.4 * dt;
  const [dx, dy] = input.takeLook();
  cam.yaw(dx * 0.005 + input.axis(['ArrowRight'], ['ArrowLeft']) * 1.7 * dt);
  if (state.act !== 0) cam.look(-dy * 0.004);
  if (input.liftTo !== null) { cam.lift = input.liftTo; input.liftTo = null; }
  cam.lift = Math.max(0, Math.min(1, cam.lift + input.axis(['KeyE'], ['KeyQ']) * 0.45 * dt));
  if (input.keys.has('KeyR')) cam.level();
  if (state.act !== 3)
    cam.move((input.axis(['KeyD'], ['KeyA']) + input.stickX) * walk,
      (input.axis(['KeyW', 'ArrowUp'], ['KeyS', 'ArrowDown']) + input.stickY) * walk, state.act === 0);
  collide(state.act, cam);
  advance(state, cam, dt);
  const b = cam.basis();
  const fr = { act: state.act, time: clock, lift: cam.lift, pos: cam.pos, r: b.r, u: b.u, f: b.f, a: b.a, vis: visitor(state) };
  renderer.draw(fr);
  sound.update(fr, state.done, dt);
  hud(q.has('fps') ? `${renderer.fps.toFixed(0)} fps, scale ${renderer.scale.toFixed(2)}` : '');
}

document.querySelectorAll<HTMLButtonElement>('#acts button').forEach((b, k) => b.addEventListener('click', () => setAct(k)));
$('next').addEventListener('click', () => setAct(state.act + 1));
$('level').addEventListener('click', () => cam.level());
document.addEventListener('click', (e) => { if ((e.target as Element).closest('button')) sound.cue('tick'); });
document.querySelectorAll<HTMLButtonElement>('#guess button').forEach((b) =>
  b.addEventListener('click', () => { state.guess = b.value; }));

setAct(Number(q.get('act') ?? 0));

if (manual) {
  frame(0);
} else {
  let last = performance.now();
  const loop = (now: number): void => {
    const real = (now - last) / 1000;
    last = now;
    renderer.tune(real);
    frame(Math.min(real, 0.05));
    requestAnimationFrame(loop);
  };
  requestAnimationFrame(loop);
}

Object.assign(window, { fourd: { cam, input, renderer, sound, setAct, frame, get state() { return state; } } });
