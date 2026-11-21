/** Audio thread: the synth behind a message port. */
import { Synth } from './synth.ts';
import type { Msg } from './score.ts';

declare const sampleRate: number;
declare class AudioWorkletProcessor { readonly port: MessagePort; }
declare function registerProcessor(name: string, ctor: unknown): void;

class Fourd extends AudioWorkletProcessor {
  private synth = new Synth(sampleRate);

  constructor() {
    super();
    this.port.onmessage = (e: MessageEvent<Msg>) => {
      this.synth.set(e.data.p);
      for (const p of e.data.pings) this.synth.play(p);
    };
  }

  process(_in: Float32Array[][], out: Float32Array[][]): boolean {
    this.synth.render(out[0][0], out[0][1]);
    return true;
  }
}

registerProcessor('fourd', Fourd);
