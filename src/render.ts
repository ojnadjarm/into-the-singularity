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
  protected gl: WebGL2RenderingContext;
  protected loc: Record<string, WebGLUniformLocation | null> = {};
  protected canvas: HTMLCanvasElement;
  scale: number;
  private fixed: boolean;
  private acc = 0;
  private n = 0;
  private prog: WebGLProgram | null = null;
  private shaders: WebGLShader[] = [];
  private uniforms: string[];
  private frag: string;
  private asks = 0;
  private parallel: KHR_parallel_shader_compile | null;
  private linked = false;
  fps = 0;

  constructor(canvas: HTMLCanvasElement, fixedScale?: number, frag = FRAG,
    uniforms = ['uRes', 'uTime', 'uLift', 'uAct', 'uPos', 'uR', 'uU', 'uF', 'uA', 'uVis']) {
    const gl = canvas.getContext('webgl2', { antialias: false, alpha: false });
    if (!gl) throw new Error('WebGL2 is not available');
    this.gl = gl;
    this.canvas = canvas;
    this.fixed = fixedScale !== undefined;
    this.scale = fixedScale ?? 0.6;
    this.uniforms = uniforms;
    this.frag = frag;
    this.parallel = gl.getExtension('KHR_parallel_shader_compile');
  }

  /** True once the program is linked; never blocks while the driver still compiles. */
  ready(): boolean {
    if (this.linked) return true;
    const { gl } = this;
    // asked first in the page's first frame: the compile starts on the next, once the page has painted
    if (!this.prog) {
      if (this.asks++ > 0) this.prog = this.compile();
      return false;
    }
    const prog = this.prog;
    if (this.parallel && !gl.getProgramParameter(prog, this.parallel.COMPLETION_STATUS_KHR)) return false;
    if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) {
      throw new Error(this.shaders.map((sh) => gl.getShaderInfoLog(sh)).join('\n') + (gl.getProgramInfoLog(prog) ?? 'link'));
    }
    gl.useProgram(prog);
    for (const k of this.uniforms) this.loc[k] = gl.getUniformLocation(prog, k);
    this.linked = true;
    return true;
  }

  /** Compile and link without asking how it went, so a slow driver works in the background (KHR_parallel_shader_compile). */
  private compile(): WebGLProgram {
    const { gl } = this, prog = gl.createProgram()!;
    for (const [type, src] of [[gl.VERTEX_SHADER, VERT], [gl.FRAGMENT_SHADER, this.frag]] as const) {
      const sh = gl.createShader(type)!;
      gl.shaderSource(sh, src);
      gl.compileShader(sh);
      gl.attachShader(prog, sh);
      this.shaders.push(sh);
    }
    gl.linkProgram(prog);
    return prog;
  }

  /** Feed a measured frame time (seconds); the scale chases 40 fps. */
  tune(dt: number): void {
    if (!this.linked) return;
    this.acc += dt;
    if (++this.n < 20) return;
    const avg = this.acc / this.n;
    this.fps = 1 / avg;
    this.acc = this.n = 0;
    if (this.fixed) return;
    if (avg > 0.026) this.scale = Math.max(0.3, this.scale * 0.88);
    else if (avg < 0.0175) this.scale = Math.min(1, this.scale * 1.05);
  }

  /** Size the drawing buffer to the canvas and the render scale; `rows` caps its height. */
  protected resize(rows = 1e9): void {
    const { gl, canvas, loc } = this;
    const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
    const k = Math.min(dpr * this.scale, rows / canvas.clientHeight);
    const w = Math.max(2, Math.round(canvas.clientWidth * k));
    const h = Math.max(2, Math.round(canvas.clientHeight * k));
    if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
    gl.viewport(0, 0, w, h);
    gl.uniform2f(loc.uRes, w, h);
  }

  draw(fr: Frame): void {
    if (!this.ready()) return;
    const { gl, loc } = this;
    this.resize();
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
