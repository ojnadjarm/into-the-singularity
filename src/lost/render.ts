/** The pilot's pass: the shared WebGL2 renderer with the pilot's shader and uniforms. */
import { Renderer } from '../render.ts';
import { FRAG, UNIFORMS } from './shader.ts';
import type { Frame } from './game.ts';

/** Dead Signal is drawn on a raster this many rows high. */
const ROWS = 300;

export class LostRenderer extends Renderer {
  constructor(canvas: HTMLCanvasElement, fixedScale?: number) { super(canvas, fixedScale, FRAG, UNIFORMS); }

  paint(fr: Frame, look: number): void {
    const { gl, loc } = this;
    this.resize(look === 2 ? ROWS : undefined);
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
    gl.uniform4fv(loc.uTip, fr.tips.flat());
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  }
}
