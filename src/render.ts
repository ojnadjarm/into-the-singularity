/** WebGL2 full-screen pass with a render scale that follows the frame time. */
import { VERT, FRAG } from './shader.ts';
import type { V4 } from './math4.ts';

export interface Frame {
  act: number;
  time: number;
  lift: number;
  pos: V4; r: V4; u: V4; f: V4; a: V4; vis: V4;
}

/** A flat still drawn while the place compiles (T1877): the ground below the horizon, the low sky, the high sky. */
const STILL = `#version 300 es
precision mediump float;
uniform vec2 uRes;
uniform vec3 uStill[3];
out vec4 o;
void main(){
  float y = gl_FragCoord.y / uRes.y;
  o = vec4(y < .42 ? uStill[0] * (.55 + y) : mix(uStill[1], uStill[2], smoothstep(.42, .95, y)), 1.);
}`;

/** One program of a Loader: done once linked or failed (error then holds the log). */
export class Piece {
  prog: WebGLProgram | null = null;
  done = false;
  error = '';
  stage = 0;
  shaders: WebGLShader[] = [];
  src: [string, string];
  constructor(vert: string, frag: string) { this.src = [vert, frag]; }
}

/** Programs built one at a time, one step a frame (compile, link, ask), so a driver that compiles on the GPU process's own thread holds it for one link at most (T1877). */
export class Loader {
  private gl: WebGL2RenderingContext;
  private par: KHR_parallel_shader_compile | null;
  private queue: Piece[] = [];
  private armed = true;

  constructor(gl: WebGL2RenderingContext) {
    this.gl = gl;
    this.par = gl.getExtension('KHR_parallel_shader_compile');
  }

  /** A program built after those asked for before it. */
  add(vert: string, frag: string): Piece {
    const p = new Piece(vert, frag);
    this.queue.push(p);
    return p;
  }

  /** The next step of the first unfinished piece, at most once a frame; a program's status is read only once the driver says it is done. */
  step(): void {
    const p = this.queue.find((q) => !q.done);
    if (!p || !this.armed) return;
    this.armed = false;
    requestAnimationFrame(() => { this.armed = true; });
    const { gl } = this;
    if (p.stage === 0) {
      p.shaders = ([gl.VERTEX_SHADER, gl.FRAGMENT_SHADER] as const).map((type, i) => {
        const sh = gl.createShader(type)!;
        gl.shaderSource(sh, p.src[i]);
        gl.compileShader(sh);
        return sh;
      });
    } else if (p.stage === 1) {
      p.prog = gl.createProgram()!;
      for (const sh of p.shaders) gl.attachShader(p.prog, sh);
      gl.linkProgram(p.prog);
    } else {
      if (this.par && !gl.getProgramParameter(p.prog!, this.par.COMPLETION_STATUS_KHR)) return;
      if (!gl.getProgramParameter(p.prog!, gl.LINK_STATUS)) p.error = p.shaders.map((sh) => gl.getShaderInfoLog(sh)).join('\n') + (gl.getProgramInfoLog(p.prog!) ?? 'link');
      p.done = true;
    }
    p.stage++;
  }
}

export class Renderer {
  protected gl: WebGL2RenderingContext;
  protected loc: Record<string, WebGLUniformLocation | null> = {};
  protected canvas: HTMLCanvasElement;
  scale: number;
  private fixed: boolean;
  private acc = 0;
  private n = 0;
  /** Every program of the page, built in turn: the still first, then the view, then what a subclass adds. */
  protected loader: Loader;
  protected main: Piece;
  private still: Piece;
  private stillLoc: (WebGLUniformLocation | null)[] = [];
  private stillCol: number[];
  private uniforms: string[];
  private linked = false;
  fps = 0;

  /** `still`: the loading still's ground, low sky and high sky (rgb 0..1 each), black when left out. */
  constructor(canvas: HTMLCanvasElement, fixedScale?: number, frag = FRAG,
    uniforms = ['uRes', 'uTime', 'uLift', 'uAct', 'uPos', 'uR', 'uU', 'uF', 'uA', 'uVis'], still = [0, 0, 0, 0, 0, 0, 0, 0, 0]) {
    const gl = canvas.getContext('webgl2', { antialias: false, alpha: false });
    if (!gl) throw new Error('WebGL2 is not available');
    this.gl = gl;
    this.canvas = canvas;
    this.fixed = fixedScale !== undefined;
    this.scale = fixedScale ?? 0.6;
    this.uniforms = uniforms;
    this.stillCol = still;
    this.loader = new Loader(gl);
    this.still = this.loader.add(VERT, STILL);
    this.main = this.loader.add(VERT, frag);
  }

  /** True once the view's program is linked; never blocks while the driver still compiles. */
  ready(): boolean {
    this.loader.step();
    if (this.linked) return true;
    if (!this.main.done) return false;
    if (this.main.error) throw new Error(this.main.error);
    const { gl } = this, prog = this.main.prog!;
    gl.useProgram(prog);
    for (const k of this.uniforms) this.loc[k] = gl.getUniformLocation(prog, k);
    this.linked = true;
    return true;
  }

  /** The loading still, once its own small program is linked: a frame on screen while the view compiles. */
  protected wait(): void {
    const { gl, still } = this;
    if (!still.done || still.error) return;
    if (!this.stillLoc.length) this.stillLoc = ['uRes', 'uStill'].map((k) => gl.getUniformLocation(still.prog!, k));
    gl.useProgram(still.prog);
    const [w, h] = this.fit();
    gl.uniform2f(this.stillLoc[0], w, h);
    gl.uniform3fv(this.stillLoc[1], this.stillCol);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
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
    const [w, h] = this.fit(rows);
    this.gl.uniform2f(this.loc.uRes, w, h);
  }

  /** The drawing buffer's size and viewport for the render scale, `rows` capping its height. */
  private fit(rows = 1e9): [number, number] {
    const { gl, canvas } = this;
    const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
    const k = Math.min(dpr * this.scale, rows / canvas.clientHeight);
    const w = Math.max(2, Math.round(canvas.clientWidth * k));
    const h = Math.max(2, Math.round(canvas.clientHeight * k));
    if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
    gl.viewport(0, 0, w, h);
    return [w, h];
  }

  draw(fr: Frame): void {
    if (!this.ready()) { this.wait(); return; }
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
