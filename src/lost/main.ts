/** The pilot's loop and page: input -> game -> renderer and sound; the room's line, the looks, the legend. */
import { Input } from '../input.ts';
import { Sound } from '../sound.ts';
import { Game, idle, type Frame } from './game.ts';
import { ROOMS } from './level.ts';
import { LostRenderer } from './render.ts';
import { LOOKS } from './shader.ts';
import { Score } from './score.ts';
import { PATHS } from './bot.ts';

const $ = <T extends HTMLElement>(id: string): T => document.getElementById(id) as T;
const q = new URLSearchParams(location.search);
const manual = q.has('manual');
const LOOK_KEY = 'fourd.lost.look';

const canvas = $<HTMLCanvasElement>('view');
const game = new Game(Math.max(0, Math.min(ROOMS.length - 1, Number(q.get('room') ?? 0))));
const renderer = new LostRenderer(canvas, q.has('scale') ? Number(q.get('scale')) : undefined);
const input = new Input(canvas, $('lever'), () => game.cam.lift);
const sound = new Sound<Frame>($('mute'), $('volume'), manual, new Score());
let look = 0;
let awake = manual;
document.body.classList.toggle('manual', manual);
document.body.classList.toggle('asleep', !awake);
/** What he has done once: the legend stops asking for it. */
const did = { look: false, walk: false, slide: false, turn: false };

function setLook(i: number): void {
  look = Math.max(0, Math.min(LOOKS.length - 1, i));
  document.body.dataset.look = String(look + 1);
  document.querySelectorAll<HTMLButtonElement>('#looks button').forEach((b, k) => b.setAttribute('aria-pressed', String(k === look)));
  try { localStorage.setItem(LOOK_KEY, String(look)); } catch { /* private mode */ }
}

let shown = '';
/** The room's one line, the legend and the lever; words are rewritten only when they change. */
function hud(fr: Frame): void {
  const ask = !did.look ? 'look' : !did.walk ? 'walk' : fr.room === 0 && !did.slide ? 'slide' : fr.room === 1 && !did.turn ? 'turn' : '';
  const line = fr.out > 0 ? (fr.mirrored ? 'Out. Look at your hands: you came back mirrored.' : 'Out.') : ROOMS[fr.room].line;
  const key = [line, ask, fr.out > 0, awake, Object.values(did).join()].join('|');
  if (key !== shown) {
    shown = key;
    $('line').textContent = line;
    $('room').textContent = fr.out > 0 ? '' : ROOMS[fr.room].name;
    $('room').dataset.n = ['I', 'II', 'III', 'IV', 'V'][fr.room];
    document.body.dataset.ask = ask;
    document.body.classList.toggle('out', fr.out > 0);
    document.body.classList.toggle('asleep', !awake);
    for (const [k, v] of Object.entries(did)) $(`k-${k}`).classList.toggle('did', v);
  }
  const loading = !renderer.ready();
  document.body.classList.toggle('loading', loading);
  // drawn by this loop, so it moving shows the page is free while the driver compiles
  if (loading) $('wait').textContent = 'Opening the place' + '.'.repeat(1 + Math.floor(performance.now() / 400) % 3);
  $('knob').style.bottom = `${fr.lift * 100}%`;
  if (q.has('fps')) $('fps').textContent = `${renderer.fps.toFixed(0)} fps, scale ${renderer.scale.toFixed(2)}`;
}

function frame(dt: number): void {
  const i = idle();
  const [dx, dy] = input.takeLook();
  i.yaw = dx * 0.005 + input.axis(['ArrowRight'], ['ArrowLeft']) * 1.7 * dt;
  i.pitch = -dy * 0.004;
  i.strafe = input.axis(['KeyD'], ['KeyA']) + input.stickX;
  i.fwd = input.axis(['KeyW', 'ArrowUp'], ['KeyS', 'ArrowDown']) + input.stickY;
  i.slide = input.axis(['KeyE'], ['KeyQ']);
  i.turn = input.axis(['KeyR'], ['KeyF']);
  i.turnTo = input.liftTo;
  i.square = input.keys.has('Space');
  input.liftTo = null;
  did.look ||= Math.abs(i.yaw) > 0.002;
  did.walk ||= did.look && (i.strafe !== 0 || i.fwd !== 0);
  did.slide ||= i.slide !== 0;
  did.turn ||= game.cam.lift > 0.5;
  game.step(i, dt);
  const fr = game.frame();
  renderer.paint(fr, look);
  sound.update(fr, fr.out > 0, dt);
  hud(fr);
}

document.querySelectorAll<HTMLButtonElement>('#looks button').forEach((b, k) => {
  b.textContent = LOOKS[k];
  b.addEventListener('click', () => { setLook(k); b.blur(); });
});
addEventListener('keydown', (e) => {
  const k = ['Digit1', 'Digit2', 'Digit3'].indexOf(e.code);
  if (k >= 0) setLook(k);
  if (e.code === 'Space') e.preventDefault();
});
// touch: hold to slide along w
for (const [id, code] of [['kata', 'KeyQ'], ['ana', 'KeyE']] as const) {
  const b = $(id);
  b.addEventListener('pointerdown', (e) => { b.setPointerCapture(e.pointerId); input.keys.add(code); });
  for (const ev of ['pointerup', 'pointercancel'] as const) b.addEventListener(ev, () => input.keys.delete(code));
}
$('square').addEventListener('click', () => { input.keys.add('Space'); setTimeout(() => input.keys.delete('Space'), 60); });
$('again').addEventListener('click', () => { game.place(0); sound.cue('tick'); });
addEventListener('pointerdown', () => { awake = true; }, { once: true });
addEventListener('keydown', () => { awake = true; }, { once: true });
document.addEventListener('click', (e) => { if ((e.target as Element).closest('button')) sound.cue('tick'); });

setLook(Number(q.get('look') ?? (manual ? 1 : Number(localStorage.getItem(LOOK_KEY) ?? 0) + 1)) - 1);

if (manual) {
  frame(0);
} else {
  let last = performance.now();
  const loop = (now: number): void => {
    const real = (now - last) / 1000;
    last = now;
    renderer.tune(real);
    frame(awake && renderer.ready() ? Math.min(real, 0.05) : 0);
    requestAnimationFrame(loop);
  };
  requestAnimationFrame(loop);
}

Object.assign(window, { lost: { game, input, renderer, sound, setLook, frame, did, PATHS } });
