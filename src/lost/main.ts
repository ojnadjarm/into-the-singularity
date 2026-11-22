/** The pilot's loop and page: input -> game -> renderer and sound; the room's line, the legend. */
import { Input } from '../input.ts';
import { Sound } from '../sound.ts';
import { Game, idle, type Frame } from './game.ts';
import { ROOMS } from './level.ts';
import { LostRenderer } from './render.ts';
import { Score } from './score.ts';
import { PATHS } from './bot.ts';
import { SROOMS, SPATH, SlantGame, slantShaders } from './slant.ts';
import { MODES, PaintGame, paintShaders } from './paint.ts';

const $ = <T extends HTMLElement>(id: string): T => document.getElementById(id) as T;
const q = new URLSearchParams(location.search);
const manual = q.has('manual');
/** The slant room (T1807): `?slant`, or a page marked `data-world="slant"`. */
/** The living painting (T1808): the slant room through the stroke pass, `?paint` or `data-world="paint"`; `?t=1..3` picks the transition. */
const paint = q.has('paint') || document.documentElement.dataset.world === 'paint';
const slant = paint || q.has('slant') || document.documentElement.dataset.world === 'slant';
const rooms = slant ? SROOMS : ROOMS;

const canvas = $<HTMLCanvasElement>('view');
const room = Math.max(0, Math.min(rooms.length - 1, Number(q.get('room') ?? 0)));
const painted = paint ? new PaintGame(room, Math.max(0, Math.min(MODES.length - 1, Number(q.get('t') ?? 1) - 1))) : null;
const game = painted ?? (slant ? new SlantGame(room) : new Game(room));
const [view, ghost] = paint ? paintShaders() : slant ? slantShaders() : [];
const renderer = new LostRenderer(canvas, q.has('scale') ? Number(q.get('scale')) : undefined, view, ghost, paint);
const input = new Input(canvas, null);
const sound = new Sound<Frame>($('mute'), $('volume'), manual, new Score());
let awake = manual;
document.body.classList.toggle('manual', manual);
document.body.classList.toggle('asleep', !awake);
/** What he has done once: the legend stops asking for it. */
const did = { look: false, walk: false, slide: false, turn: false };

let shown = '';
/** The room's one line and the legend; words are rewritten only when they change. */
function hud(fr: Frame): void {
  const ask = !did.look ? 'look' : !did.walk ? 'walk' : fr.room === 0 && !did.turn && !slant ? 'turn' : fr.room === 0 && !did.slide ? 'slide' : '';
  const line = fr.out > 0 ? 'Out.' : rooms[fr.room].line;
  const key = [line, ask, fr.out > 0, awake, Object.values(did).join()].join('|');
  if (key !== shown) {
    shown = key;
    $('line').textContent = line;
    $('room').textContent = fr.out > 0 ? '' : rooms[fr.room].name;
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
  i.turn = input.keys.has('KeyR');
  did.look ||= Math.abs(i.yaw) > 0.002;
  did.walk ||= did.look && (i.strafe !== 0 || i.fwd !== 0);
  did.slide ||= i.slide !== 0;
  did.turn ||= game.cam.lift > 0.5;
  game.step(i, dt);
  const fr = game.frame();
  renderer.paint(fr);
  sound.update(fr, fr.out > 0, dt);
  hud(fr);
}

// touch: hold to slide along w, hold to turn
for (const [id, code] of [['kata', 'KeyQ'], ['ana', 'KeyE'], ['turn', 'KeyR']] as const) {
  const b = $(id);
  b.addEventListener('pointerdown', (e) => { b.setPointerCapture(e.pointerId); input.keys.add(code); });
  for (const ev of ['pointerup', 'pointercancel'] as const) b.addEventListener(ev, () => input.keys.delete(code));
}
if (painted) {
  // the transition: keys 1 2 3, or a tap on its name
  const li = document.createElement('li'), b = document.createElement('button');
  li.id = 'k-paint';
  li.innerHTML = '<kbd class="desk">1 2 3</kbd> ';
  li.append(b);
  $('keys').append(li);
  const pick = (m: number): void => { painted.mode = m; b.textContent = MODES[m]; };
  pick(painted.mode);
  b.addEventListener('click', () => pick((painted.mode + 1) % MODES.length));
  addEventListener('keydown', (e) => { const m = ['Digit1', 'Digit2', 'Digit3'].indexOf(e.code); if (m >= 0) pick(m); });
}
$('again').addEventListener('click', () => { game.place(0); sound.cue('tick'); });
addEventListener('pointerdown', () => { awake = true; }, { once: true });
addEventListener('keydown', () => { awake = true; }, { once: true });
document.addEventListener('click', (e) => { if ((e.target as Element).closest('button')) sound.cue('tick'); });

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

Object.assign(window, { lost: { game, input, renderer, sound, frame, did, PATHS, SPATH, slant } });
