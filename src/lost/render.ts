/** The pilot's pass: the shared WebGL2 renderer with the pilot's shader and uniforms. */
import { Renderer } from '../render.ts';
import { VERT } from '../shader.ts';
import { sub, len } from '../math4.ts';
import { FRAG, UNIFORMS, LIT, GHOST_FRAG, GHOST_UNIFORMS } from './shader.ts';
import { LAMPS } from './level.ts';
import { HEAD, HEART, sideOf } from './creature.ts';
import { STEPS, ghostBones } from './ghost.ts';
import type { Frame } from './game.ts';

/** A gas jet lights nothing beyond this 4D distance. */
const FAR = 11;

/** The ghost pass draws at this fraction of his view's size, each way. */
const GHOST_RES = 0.4;

/** The ghost slices' depths into a float texture; compiled once his view is up, never blocking. */
class GhostPass {
  tex: WebGLTexture;
  private prog: WebGLProgram | null = null;
  private loc: Record<string, WebGLUniformLocation | null> = {};
  private fbo: WebGLFramebuffer;
  private linked = false;
  private ok: boolean;
  w = 0;
  h = 0;

  private gl: WebGL2RenderingContext;
  /** Full floats where they filter, else half. */
  private full: boolean;

  constructor(gl: WebGL2RenderingContext) {
    this.gl = gl;
    this.ok = !!gl.getExtension('EXT_color_buffer_float');
    this.full = !!gl.getExtension('OES_texture_float_linear');
    this.tex = gl.createTexture()!;
    this.fbo = gl.createFramebuffer()!;
  }

  ready(): boolean {
    if (this.linked || !this.ok) return this.linked;
    const { gl } = this, par = gl.getExtension('KHR_parallel_shader_compile');
    if (!this.prog) {
      const prog = this.prog = gl.createProgram()!;
      for (const [type, src] of [[gl.VERTEX_SHADER, VERT], [gl.FRAGMENT_SHADER, GHOST_FRAG]] as const) {
        const sh = gl.createShader(type)!;
        gl.shaderSource(sh, src);
        gl.compileShader(sh);
        gl.attachShader(prog, sh);
      }
      gl.linkProgram(prog);
      return false;
    }
    if (par && !gl.getProgramParameter(this.prog, par.COMPLETION_STATUS_KHR)) return false;
    if (!gl.getProgramParameter(this.prog, gl.LINK_STATUS)) { this.ok = false; console.error('ghosts:', gl.getProgramInfoLog(this.prog)); return false; }
    for (const k of GHOST_UNIFORMS) this.loc[k] = gl.getUniformLocation(this.prog, k);
    this.linked = true;
    return true;
  }

  /** Draw the four ghosts' depths for a view of w x h. */
  draw(fr: Frame, w: number, h: number): void {
    const { gl, loc } = this;
    const gw = Math.max(2, Math.round(w * GHOST_RES)), gh = Math.max(2, Math.round(h * GHOST_RES));
    if (gw !== this.w || gh !== this.h) {
      this.w = gw; this.h = gh;
      gl.bindTexture(gl.TEXTURE_2D, this.tex);
      gl.texImage2D(gl.TEXTURE_2D, 0, this.full ? gl.RGBA32F : gl.RGBA16F, gw, gh, 0, gl.RGBA, this.full ? gl.FLOAT : gl.HALF_FLOAT, null);
      for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]]) gl.texParameteri(gl.TEXTURE_2D, k, v);
      gl.bindFramebuffer(gl.FRAMEBUFFER, this.fbo);
      gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, this.tex, 0);
    }
    gl.useProgram(this.prog);
    gl.bindFramebuffer(gl.FRAMEBUFFER, this.fbo);
    gl.viewport(0, 0, gw, gh);
    const gb = ghostBones(fr);
    gl.uniform2f(loc.uRes, gw, gh);
    gl.uniform4fv(loc.uPos, fr.pos); gl.uniform4fv(loc.uR, fr.r); gl.uniform4fv(loc.uU, fr.u); gl.uniform4fv(loc.uF, fr.f);
    gl.uniform4fv(loc.uSteps, STEPS);
    gl.uniform4fv(loc.uSide, gb.side);
    gl.uniform4fv(loc.uGs, gb.spheres);
    gl.uniform4fv(loc.uGr, gb.radii);
    gl.uniform1i(loc.uN, gb.n);
    gl.uniform2uiv(loc.uMask, new Uint32Array(gb.mask));
    if (gb.n) {
      gl.uniform4fv(loc.uBa, gb.a); gl.uniform4fv(loc.uBp, gb.p); gl.uniform4fv(loc.uBe, gb.e); gl.uniform4fv(loc.uBs, gb.s);
      gl.uniform4fv(loc.uBu, gb.u); gl.uniform4fv(loc.uBv, gb.v); gl.uniform4fv(loc.uBq, gb.q);
    }
    gl.drawArrays(gl.TRIANGLES, 0, 3);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
  }
}

export class LostRenderer extends Renderer {
  private ghosts: GhostPass;
  constructor(canvas: HTMLCanvasElement, fixedScale?: number) {
    super(canvas, fixedScale, FRAG, UNIFORMS);
    this.ghosts = new GhostPass(this.gl);
  }

  paint(fr: Frame): void {
    if (!this.ready()) return;
    const { gl, loc, canvas } = this, main = gl.getParameter(gl.CURRENT_PROGRAM) as WebGLProgram;
    this.resize();
    // the ghosts, eased; their pass first, into its texture
    const k = fr.ghost * fr.ghost * (3 - 2 * fr.ghost), ghosts = this.ghosts.ready() && k > 0.002;
    if (ghosts) {
      this.ghosts.draw(fr, canvas.width, canvas.height);
      gl.useProgram(main);
      gl.viewport(0, 0, canvas.width, canvas.height);
      gl.activeTexture(gl.TEXTURE0);
      gl.bindTexture(gl.TEXTURE_2D, this.ghosts.tex);
      gl.uniform1i(loc.uGhost, 0);
      gl.uniform2f(loc.uGhostPx, 1 / this.ghosts.w, 1 / this.ghosts.h);
    }
    gl.uniform1f(loc.uGhostK, ghosts ? k : 0);
    // the jets nearest him in 4D, each fading out with distance so none pops
    const near = LAMPS.map((l) => ({ l, d: len(sub(l, fr.pos)) })).sort((a, b) => a.d - b.d).slice(0, LIT);
    gl.uniform4fv(loc.uLamp, near.flatMap((n) => n.l));
    gl.uniform1fv(loc.uLampK, near.map((n) => Math.max(0, Math.min(1, (FAR - n.d) / 3))));
    gl.uniform1f(loc.uTime, fr.time);
    gl.uniform1f(loc.uFade, fr.fade);
    gl.uniform1f(loc.uOut, fr.out);
    gl.uniform1f(loc.uNear, fr.near);
    gl.uniform4fv(loc.uPos, fr.pos);
    gl.uniform4fv(loc.uR, fr.r);
    gl.uniform4fv(loc.uU, fr.u);
    gl.uniform4fv(loc.uF, fr.f);
    gl.uniform4fv(loc.uA, fr.a);
    const bs = fr.bones;
    gl.uniform1i(loc.uParts, bs.parts);
    gl.uniform1i(loc.uN, bs.n);
    gl.uniform2i(loc.uNh, bs.hp, bs.hn);
    if (bs.n) {
      gl.uniform2iv(loc.uRange, bs.ranges);
      gl.uniform4fv(loc.uSph, bs.spheres.filter((_, i) => i % 5 < 4));
      gl.uniform1fv(loc.uSphR, bs.spheres.filter((_, i) => i % 5 === 4));
      gl.uniform4fv(loc.uBa, bs.a); gl.uniform4fv(loc.uBp, bs.p);
      gl.uniform4fv(loc.uBe, bs.e); gl.uniform4fv(loc.uBs, bs.s); gl.uniform4fv(loc.uBu, bs.u); gl.uniform4fv(loc.uBv, bs.v); gl.uniform4fv(loc.uBq, bs.q);
    }
    if (bs.hn) { gl.uniform4fv(loc.uHa, bs.ha); gl.uniform4fv(loc.uHb, bs.hb); gl.uniform4fv(loc.uHq, bs.hq); }
    gl.uniform4fv(loc.uHz, bs.all.slice(0, 4));
    gl.uniform1f(loc.uHzR, bs.all[4]);
    gl.uniform4fv(loc.uHead, fr.joints[HEAD]);
    gl.uniform4fv(loc.uHeart, fr.joints[HEART]);
    gl.uniform4fv(loc.uGaze, fr.gaze);
    gl.uniform4fv(loc.uSide, sideOf(fr.joints));
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  }
}
