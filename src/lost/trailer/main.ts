/** The trailer's page (T2010): the timeline played on a clock, or frame by frame for the film (`?manual`); nothing reads the keys. */
import { Sound } from '../../sound.ts';
import { TrailerRenderer } from './render.ts';
import { FILM, LIVE } from './shader.ts';
import { TrailerScore } from './score.ts';
import { at, frame, SHOTS, DURATION, FRAMES, FPS, type State } from './timeline.ts';

const $ = <T extends HTMLElement>(id: string): T => document.getElementById(id) as T;
const q = new URLSearchParams(location.search);
const manual = q.has('manual'), film = q.has('film');
const num = (k: string, d: number): number => (q.has(k) ? Number(q.get(k)) : d);
const renderer = new TrailerRenderer($<HTMLCanvasElement>('view'), film ? FILM : LIVE, num('ss', film ? 1.5 : 1), num('scale', film ? 1 : 0.6));
const sound = new Sound<State>($('mute'), $('volume'), manual, new TrailerScore());
renderer.plain = q.has('plain');
const card = $('card');
document.body.classList.toggle('playing', manual);

let shown = -1;
/** One frame: the picture, the card's words. */
function draw(st: State): void {
  renderer.draw(st);
  if (st.shot !== shown) {
    shown = st.shot;
    card.className = SHOTS[st.shot].id;
    card.replaceChildren(...st.card.map((line, i) => { const e = document.createElement(i || st.card.length === 3 ? 'p' : 'h1'); e.textContent = line; return e; }));
  }
  card.style.opacity = st.card.length ? String(1 - st.fade) : '0';
}

if (manual) {
  draw(frame(0));
  Object.assign(window, { trailer: { draw: (n: number) => draw(frame(n)), at: (t: number) => draw(at(t)), FRAMES, FPS, DURATION } });
} else {
  let t0 = 0, last = 0;
  const loop = (now: number): void => {
    const t = (now - t0) / 1000;
    if (t >= DURATION) { document.body.classList.remove('playing'); return; }
    const st = at(t);
    draw(st);
    sound.update(st, false, Math.min(t - last, 0.1));
    last = t;
    requestAnimationFrame(loop);
  };
  draw(at(8));
  $('play').addEventListener('click', () => {
    document.body.classList.add('playing');
    t0 = performance.now(); last = 0;
    requestAnimationFrame(loop);
  });
}
