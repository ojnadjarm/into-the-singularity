/** The pilot's pass: the shared WebGL2 renderer with the pilot's shader and uniforms. */
import { Renderer } from '../render.ts';
import { sub, len } from '../math4.ts';
import { FRAG, UNIFORMS, LIT } from './shader.ts';
import { LAMPS } from './level.ts';
import type { Frame } from './game.ts';

/** A gas jet lights nothing beyond this 4D distance. */
const FAR = 11;

export class LostRenderer extends Renderer {
  constructor(canvas: HTMLCanvasElement, fixedScale?: number) { super(canvas, fixedScale, FRAG, UNIFORMS); }

  paint(fr: Frame, look: number): void {
    const { gl, loc } = this;
    this.resize();
    // the jets nearest him in 4D, each fading out with distance so none pops
    const near = LAMPS.map((l) => ({ l, d: len(sub(l, fr.pos)) })).sort((a, b) => a.d - b.d).slice(0, LIT);
    gl.uniform4fv(loc.uLamp, near.flatMap((n) => n.l));
    gl.uniform1fv(loc.uLampK, near.map((n) => Math.max(0, Math.min(1, (FAR - n.d) / 3))));
    gl.uniform1f(loc.uTime, fr.time);
    gl.uniform1f(loc.uFade, fr.fade);
    gl.uniform1f(loc.uOut, fr.out);
    gl.uniform1f(loc.uNear, fr.near);
    gl.uniform1i(loc.uLook, look);
    gl.uniform4fv(loc.uPos, fr.pos);
    gl.uniform4fv(loc.uR, fr.r);
    gl.uniform4fv(loc.uU, fr.u);
    gl.uniform4fv(loc.uF, fr.f);
    gl.uniform4fv(loc.uA, fr.a);
    gl.uniform4fv(loc.uPres, fr.pres);
    gl.uniform4fv(loc.uJ, fr.joints.flat());
    gl.uniform4fv(loc.uGaze, fr.gaze);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  }
}
