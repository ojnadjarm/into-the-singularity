/** WebGL2 full-screen pass with a render scale that follows the frame time. */
import { VERT, FRAG } from './shader.ts';
import type { V4 } from './math4.ts';

export interface Frame {
  act: number;
  time: number;
  lift: number;
  pos: V4; r: V4; u: V4; f: V4; a: V4; vis: V4;
}

export class Renderer {
  private gl: WebGL2RenderingContext;
  private loc: Record<string, WebGLUniformLocation | null> = {};
  private canvas: HTMLCanvasElement;
  scale: number;
  private fixed: boolean;
  private acc = 0;
  private n = 0;
  fps = 0;

  constructor(canvas: HTMLCanvasElement, fixedScale?: number) {
    const gl = canvas.getContext('webgl2', { antialias: false, alpha: false });
    if (!gl) throw new Error('WebGL2 is not available');
    this.gl = gl;
    this.canvas = canvas;
    this.fixed = fixedScale !== undefined;
    this.scale = fixedScale ?? 0.6;
    const prog = gl.createProgram()!;
    for (const [type, src] of [[gl.VERTEX_SHADER, VERT], [gl.FRAGMENT_SHADER, FRAG]] as const) {
      const sh = gl.createShader(type)!;
      gl.shaderSource(sh, src);
      gl.compileShader(sh);
      if (!gl.getShaderParameter(sh, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(sh) ?? 'shader');
      gl.attachShader(prog, sh);
    }
    gl.linkProgram(prog);
    if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(prog) ?? 'link');
    gl.useProgram(prog);
    for (const k of ['uRes', 'uTime', 'uLift', 'uAct', 'uPos', 'uR', 'uU', 'uF', 'uA', 'uVis'])
      this.loc[k] = gl.getUniformLocation(prog, k);
  }

  /** Feed a measured frame time (seconds); the scale chases 40 fps. */
  tune(dt: number): void {
    this.acc += dt;
    if (++this.n < 20) return;
    const avg = this.acc / this.n;
    this.fps = 1 / avg;
    this.acc = this.n = 0;
    if (this.fixed) return;
    if (avg > 0.026) this.scale = Math.max(0.3, this.scale * 0.88);
    else if (avg < 0.0175) this.scale = Math.min(1, this.scale * 1.05);
  }

  draw(fr: Frame): void {
    const { gl, canvas, loc } = this;
    const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
    const w = Math.max(2, Math.round(canvas.clientWidth * dpr * this.scale));
    const h = Math.max(2, Math.round(canvas.clientHeight * dpr * this.scale));
    if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
    gl.viewport(0, 0, w, h);
    gl.uniform2f(loc.uRes, w, h);
    gl.uniform1f(loc.uTime, fr.time);
    gl.uniform1f(loc.uLift, fr.lift);
    gl.uniform1i(loc.uAct, fr.act);
    gl.uniform4fv(loc.uPos, fr.pos);
    gl.uniform4fv(loc.uR, fr.r);
    gl.uniform4fv(loc.uU, fr.u);
    gl.uniform4fv(loc.uF, fr.f);
    gl.uniform4fv(loc.uA, fr.a);
    gl.uniform4fv(loc.uVis, fr.vis);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  }
}
