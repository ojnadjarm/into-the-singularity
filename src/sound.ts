/** Browser side of the sound: starts on his first gesture, mute and volume remembered. */
import type { Frame } from './render.ts';
import { Score, type Msg } from './score.ts';

const KEY = 'fourd.sound';

/** What turns a frame into sound. */
export interface Scorer<F> { step(fr: F, done: boolean, dt: number): Msg; cue(name: string): void }

export class Sound<F = Frame> {
  private score: Scorer<F>;
  private pref: { on: boolean; vol: number } = { on: true, vol: 0.6 };
  private ctx?: AudioContext;
  private gain?: GainNode;
  private port?: MessagePort;
  /** Every message and the frame behind it, kept when there is no audio device to play it (captures). */
  tape: (Msg & { dt: number; fr: F; done: boolean; ui: string[] })[] | null;
  private ui: string[] = [];
  private btn: HTMLButtonElement;
  private slider: HTMLInputElement;
  private silent: boolean;

  constructor(btn: HTMLButtonElement, slider: HTMLInputElement, silent: boolean, score: Scorer<F> = new Score() as unknown as Scorer<F>) {
    this.score = score;
    this.btn = btn;
    this.slider = slider;
    this.silent = silent;
    this.tape = silent ? [] : null;
    try { Object.assign(this.pref, JSON.parse(localStorage.getItem(KEY) ?? '{}')); } catch { /* defaults */ }
    slider.value = String(Math.round(this.pref.vol * 100));
    const wake = (): void => { if (this.pref.on) void this.start(); };
    addEventListener('pointerdown', wake, true);
    addEventListener('keydown', (e) => { if (e.code === 'KeyM') this.toggle(); else wake(); }, true);
    btn.addEventListener('click', () => this.toggle());
    slider.addEventListener('input', () => { this.pref.vol = Number(slider.value) / 100; this.apply(); });
    slider.addEventListener('pointerup', () => slider.blur()); // arrow keys go back to turning
    document.addEventListener('visibilitychange', () => this.apply());
    this.apply();
  }

  /** Feed the frame the renderer just drew. */
  update(fr: F, done: boolean, dt: number): void {
    const m = this.score.step(fr, done, dt);
    this.tape?.push({ ...m, dt, fr, done, ui: this.ui });
    this.ui = [];
    this.port?.postMessage(m);
  }

  /** An interface sound by name. */
  cue(name: string): void { this.score.cue(name); this.ui.push(name); }

  private toggle(): void {
    this.pref.on = !this.pref.on;
    if (this.pref.on) void this.start();
    this.apply();
  }

  private async start(): Promise<void> {
    if (this.silent || this.ctx) return;
    const ctx = this.ctx = new AudioContext({ latencyHint: 'interactive' });
    this.gain = new GainNode(ctx, { gain: 0 });
    this.gain.connect(ctx.destination);
    await ctx.audioWorklet.addModule('worklet.js');
    const node = new AudioWorkletNode(ctx, 'fourd', { numberOfInputs: 0, outputChannelCount: [2] });
    node.connect(this.gain);
    this.port = node.port;
    this.apply();
  }

  /** Show and save the settings, and bring the audio in line with them. */
  private apply(): void {
    const { on, vol } = this.pref;
    this.btn.setAttribute('aria-pressed', String(on));
    this.slider.disabled = !on;
    try { localStorage.setItem(KEY, JSON.stringify(this.pref)); } catch { /* private mode */ }
    if (!this.ctx || !this.gain) return;
    const live = on && !document.hidden;
    this.gain.gain.setTargetAtTime(live ? vol * vol : 0, this.ctx.currentTime, 0.06);
    if (live) void this.ctx.resume();
    else setTimeout(() => { if (!(this.pref.on && !document.hidden)) void this.ctx?.suspend(); }, 400);
  }
}
