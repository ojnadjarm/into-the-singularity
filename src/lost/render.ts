/** The pilot's pass: the shared WebGL2 renderer with the pilot's shader and uniforms. */
import { Renderer } from '../render.ts';
import { VERT } from '../shader.ts';
import { sub, len } from '../math4.ts';
import { FRAG, UNIFORMS, LIT, GHOST_FRAG, GHOST_UNIFORMS, LINES_FRAG, LINE_UNIFORMS, type Paint } from './shader.ts';
import { LAMPS } from './level.ts';
import { HEAD, HEART, sideOf } from './creature.ts';
import { STEPS, GHOST_FAR, ghostBones } from './ghost.ts';
import type { Frame } from './game.ts';
import { PAINT_FRAG, PAINT_UNIFORMS, TABLE, STRIDE, SUM_STRIDE, TABLE_VERT, TABLE_FRAG, TABLE_UNIFORMS, SUM_VERT, SUM_FRAG, SUM_UNIFORMS, lightsOn, type PaintFrame } from './paint.ts';

/** A gas jet lights nothing beyond this 4D distance. */
const FAR = 11;

/** The ghost pass draws at this fraction of his view's size, each way. */
const GHOST_RES = 0.4;

/** The ghost slices' depths into a float texture, then their lines over his view; compiled once his view is up, never blocking. */
class GhostPass {
  tex: WebGLTexture;
  private progs: WebGLProgram[] = [];
  private loc: Record<string, WebGLUniformLocation | null> = {};
  private lineLoc: Record<string, WebGLUniformLocation | null> = {};
  private fbo: WebGLFramebuffer;
  private linked = false;
  private ok: boolean;
  w = 0;
  h = 0;
  /** The frame each side (ana, kata) was last drawn: with both on, one side a frame, the stalest first. */
  private last = [0, 0];
  private n = 0;

  private gl: WebGL2RenderingContext;
  /** Full floats where they filter, else half. */
  private full: boolean;

  private frag: string;

  constructor(gl: WebGL2RenderingContext, frag: string) {
    this.gl = gl;
    this.frag = frag;
    this.ok = !!gl.getExtension('EXT_color_buffer_float');
    this.full = !!gl.getExtension('OES_texture_float_linear');
    this.tex = gl.createTexture()!;
    this.fbo = gl.createFramebuffer()!;
  }

  ready(): boolean {
    if (this.linked || !this.ok) return this.linked;
    const { gl } = this, par = gl.getExtension('KHR_parallel_shader_compile');
    if (!this.progs.length) {
      for (const frag of [this.frag, LINES_FRAG]) {
        const prog = gl.createProgram()!;
        for (const [type, src] of [[gl.VERTEX_SHADER, VERT], [gl.FRAGMENT_SHADER, frag]] as const) {
          const sh = gl.createShader(type)!;
          gl.shaderSource(sh, src);
          gl.compileShader(sh);
          gl.attachShader(prog, sh);
        }
        gl.linkProgram(prog);
        this.progs.push(prog);
      }
      return false;
    }
    if (par && this.progs.some((p) => !gl.getProgramParameter(p, par.COMPLETION_STATUS_KHR))) return false;
    const bad = this.progs.find((p) => !gl.getProgramParameter(p, gl.LINK_STATUS));
    if (bad) { this.ok = false; console.error('ghosts:', gl.getProgramInfoLog(bad)); return false; }
    for (const k of GHOST_UNIFORMS) this.loc[k] = gl.getUniformLocation(this.progs[0], k);
    for (const k of LINE_UNIFORMS) this.lineLoc[k] = gl.getUniformLocation(this.progs[1], k);
    this.linked = true;
    return true;
  }

  /** The lines over his view, k their strength per ghost, blended onto what is drawn. */
  lines(fr: Frame, k: number[], w: number, h: number): void {
    const { gl, lineLoc: loc } = this;
    gl.useProgram(this.progs[1]);
    gl.activeTexture(gl.TEXTURE0);
    gl.bindTexture(gl.TEXTURE_2D, this.tex);
    gl.uniform1i(loc.uGhost, 0);
    gl.uniform2f(loc.uRes, w, h);
    gl.uniform2f(loc.uGhostPx, 1 / this.w, 1 / this.h);
    gl.uniform4fv(loc.uGhostK, k);
    gl.uniform1f(loc.uFade, fr.fade);
    gl.uniform1f(loc.uOut, fr.out);
    gl.enable(gl.BLEND);
    gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
    gl.disable(gl.BLEND);
  }

  /** Draw one side's ghost depths for a view of w x h, the other side's channels kept; a ghost of strength 0 is skipped. */
  draw(fr: Frame, k: number[], w: number, h: number): void {
    const { gl, loc } = this;
    const side = k[2] + k[3] === 0 || (k[0] + k[1] > 0 && this.last[0] <= this.last[1]) ? 0 : 1;
    this.last[side] = ++this.n;
    const gw = Math.max(2, Math.round(w * GHOST_RES)), gh = Math.max(2, Math.round(h * GHOST_RES));
    if (gw !== this.w || gh !== this.h) {
      this.w = gw; this.h = gh;
      gl.bindTexture(gl.TEXTURE_2D, this.tex);
      gl.texImage2D(gl.TEXTURE_2D, 0, this.full ? gl.RGBA32F : gl.RGBA16F, gw, gh, 0, gl.RGBA, this.full ? gl.FLOAT : gl.HALF_FLOAT, null);
      for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]]) gl.texParameteri(gl.TEXTURE_2D, k, v);
      gl.bindFramebuffer(gl.FRAMEBUFFER, this.fbo);
      gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, this.tex, 0);
    }
    gl.useProgram(this.progs[0]);
    gl.bindFramebuffer(gl.FRAMEBUFFER, this.fbo);
    gl.viewport(0, 0, gw, gh);
    const gb = ghostBones(fr);
    gl.uniform2f(loc.uRes, gw, gh);
    gl.uniform4fv(loc.uPos, fr.pos); gl.uniform4fv(loc.uR, fr.r); gl.uniform4fv(loc.uU, fr.u); gl.uniform4fv(loc.uF, fr.f);
    gl.uniform4fv(loc.uSteps, fr.steps ?? STEPS);
    if (fr.m) gl.uniform4fv(loc.uM, fr.m);
    gl.uniform4fv(loc.uK, side ? [0, 0, k[2], k[3]] : [k[0], k[1], 0, 0]);
    gl.uniform1f(loc.uWs, 1 / Math.max(Math.hypot(fr.r[3], fr.u[3], fr.f[3]), 1e-5));
    gl.uniform4fv(loc.uSide, gb.side);
    gl.uniform4fv(loc.uGs, gb.spheres);
    gl.uniform4fv(loc.uGr, gb.radii);
    gl.uniform1i(loc.uN, gb.n);
    gl.uniform2uiv(loc.uMask, new Uint32Array(gb.mask));
    if (gb.n) {
      gl.uniform4fv(loc.uBa, gb.a); gl.uniform4fv(loc.uBp, gb.p); gl.uniform4fv(loc.uBe, gb.e); gl.uniform4fv(loc.uBs, gb.s);
      gl.uniform4fv(loc.uBu, gb.u); gl.uniform4fv(loc.uBv, gb.v); gl.uniform4fv(loc.uBq, gb.q);
    }
    gl.colorMask(!side, !side, !!side, !!side);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
    gl.colorMask(true, true, true, true);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
  }
}

/** The stroke pass (T1808): his view drawn into three textures (colour, anchors, slide state), then painted onto the canvas from them. */
class PaintPass {
  private prog: WebGLProgram | null = null;
  private loc: Record<string, WebGLUniformLocation | null> = {};
  private fbo: WebGLFramebuffer;
  private tex: WebGLTexture[];
  /** The stroke table (T1820): its program, colour and check textures, framebuffer with depth. */
  private tprog: WebGLProgram | null = null;
  private tloc: Record<string, WebGLUniformLocation | null> = {};
  private ttex: WebGLTexture[];
  private tfbo: WebGLFramebuffer;
  /** Its weighted colours (T1821): program, texture, framebuffer. */
  private sprog: WebGLProgram | null = null;
  private sloc: Record<string, WebGLUniformLocation | null> = {};
  private stex: WebGLTexture;
  private sfbo: WebGLFramebuffer;
  private linked = false;
  private w = 0;
  private h = 0;
  private gl: WebGL2RenderingContext;

  constructor(gl: WebGL2RenderingContext) {
    this.gl = gl;
    gl.getExtension('EXT_color_buffer_float');
    this.fbo = gl.createFramebuffer()!;
    this.tex = [0, 1, 2].map(() => gl.createTexture()!);
    this.tfbo = gl.createFramebuffer()!;
    gl.bindFramebuffer(gl.FRAMEBUFFER, this.tfbo);
    this.ttex = [gl.RGBA16F, gl.RGBA32F, gl.RG16F].map((f, i) => {
      const t = gl.createTexture()!;
      gl.bindTexture(gl.TEXTURE_2D, t);
      gl.texStorage2D(gl.TEXTURE_2D, 1, f, TABLE, TABLE);
      for (const k of [gl.TEXTURE_MIN_FILTER, gl.TEXTURE_MAG_FILTER]) gl.texParameteri(gl.TEXTURE_2D, k, gl.NEAREST);
      gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0 + i, gl.TEXTURE_2D, t, 0);
      return t;
    });
    const depth = gl.createRenderbuffer()!;
    gl.bindRenderbuffer(gl.RENDERBUFFER, depth);
    gl.renderbufferStorage(gl.RENDERBUFFER, gl.DEPTH_COMPONENT16, TABLE, TABLE);
    gl.framebufferRenderbuffer(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.RENDERBUFFER, depth);
    gl.drawBuffers([gl.COLOR_ATTACHMENT0, gl.COLOR_ATTACHMENT1, gl.COLOR_ATTACHMENT2]);
    this.sfbo = gl.createFramebuffer()!;
    gl.bindFramebuffer(gl.FRAMEBUFFER, this.sfbo);
    this.stex = gl.createTexture()!;
    gl.bindTexture(gl.TEXTURE_2D, this.stex);
    gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA16F, TABLE, TABLE);
    for (const k of [gl.TEXTURE_MIN_FILTER, gl.TEXTURE_MAG_FILTER]) gl.texParameteri(gl.TEXTURE_2D, k, gl.NEAREST);
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, this.stex, 0);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
  }

  ready(): boolean {
    if (this.linked) return true;
    const { gl } = this, par = gl.getExtension('KHR_parallel_shader_compile');
    if (!this.prog || !this.tprog || !this.sprog) {
      const link = (vert: string, frag: string): WebGLProgram => {
        const prog = gl.createProgram()!;
        for (const [type, src] of [[gl.VERTEX_SHADER, vert], [gl.FRAGMENT_SHADER, frag]] as const) {
          const sh = gl.createShader(type)!;
          gl.shaderSource(sh, src);
          gl.compileShader(sh);
          gl.attachShader(prog, sh);
        }
        gl.linkProgram(prog);
        return prog;
      };
      this.prog = link(VERT, PAINT_FRAG);
      this.tprog = link(TABLE_VERT, TABLE_FRAG);
      this.sprog = link(SUM_VERT, SUM_FRAG);
      return false;
    }
    for (const prog of [this.prog, this.tprog, this.sprog]) {
      if (par && !gl.getProgramParameter(prog, par.COMPLETION_STATUS_KHR)) return false;
      if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) throw new Error('paint: ' + gl.getProgramInfoLog(prog));
    }
    for (const k of PAINT_UNIFORMS) this.loc[k] = gl.getUniformLocation(this.prog, k);
    for (const k of TABLE_UNIFORMS) this.tloc[k] = gl.getUniformLocation(this.tprog, k);
    for (const k of SUM_UNIFORMS) this.sloc[k] = gl.getUniformLocation(this.sprog, k);
    this.linked = true;
    return true;
  }

  /** His view goes to the three textures, w x h; the canvas is cw x ch. */
  begin(w: number, h: number): void {
    const { gl } = this;
    gl.bindFramebuffer(gl.FRAMEBUFFER, this.fbo);
    if (w !== this.w || h !== this.h) {
      this.w = w; this.h = h;
      this.tex.forEach((t, i) => {
        gl.bindTexture(gl.TEXTURE_2D, t);
        // anchors are world coordinates: full floats, never filtered
        gl.texImage2D(gl.TEXTURE_2D, 0, i === 1 ? gl.RGBA32F : gl.RGBA16F, w, h, 0, gl.RGBA, i === 1 ? gl.FLOAT : gl.HALF_FLOAT, null);
        const f = i === 1 ? gl.NEAREST : gl.LINEAR;
        for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, f], [gl.TEXTURE_MAG_FILTER, f], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]]) gl.texParameteri(gl.TEXTURE_2D, k, v);
        gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0 + i, gl.TEXTURE_2D, t, 0);
      });
      gl.drawBuffers([gl.COLOR_ATTACHMENT0, gl.COLOR_ATTACHMENT1, gl.COLOR_ATTACHMENT2]);
    }
    gl.viewport(0, 0, w, h);
  }

  /** The canvas from the textures; the ghost slices' depths, strength k, as underdrawing. */
  end(fr: PaintFrame, ghost: GhostPass, k: number[], w: number, h: number): void {
    const { gl, loc, tloc, sloc } = this;
    [...this.tex, ghost.tex, ...this.ttex, this.stex].forEach((t, i) => { gl.activeTexture(gl.TEXTURE0 + i); gl.bindTexture(gl.TEXTURE_2D, t); });
    gl.activeTexture(gl.TEXTURE0);
    // the stroke table: one texel in STRIDE each way, three stroke sizes a texel
    gl.bindFramebuffer(gl.FRAMEBUFFER, this.tfbo);
    gl.viewport(0, 0, TABLE, TABLE);
    gl.clearBufferfv(gl.COLOR, 1, [-1, 0, 0, 0]);
    gl.clearBufferfv(gl.DEPTH, 0, [1]);
    gl.enable(gl.DEPTH_TEST);
    gl.useProgram(this.tprog);
    gl.uniform1i(tloc.uG0, 0); gl.uniform1i(tloc.uG1, 1); gl.uniform1i(tloc.uG2, 2);
    const gw = Math.ceil(this.w / STRIDE), gh = Math.ceil(this.h / STRIDE);
    gl.uniform1i(tloc.uGW, gw);
    gl.drawArrays(gl.POINTS, 0, 3 * gw * gh);
    gl.disable(gl.DEPTH_TEST);
    // then each stroke's colours about its centre, summed with their weights (T1821)
    gl.bindFramebuffer(gl.FRAMEBUFFER, this.sfbo);
    gl.clearBufferfv(gl.COLOR, 0, [0, 0, 0, 0]);
    gl.useProgram(this.sprog);
    gl.uniform1i(sloc.uG0, 0); gl.uniform1i(sloc.uG1, 1); gl.uniform1i(sloc.uT1, 5); gl.uniform1i(sloc.uT2, 6);
    gl.enable(gl.BLEND);
    gl.blendFunc(gl.ONE, gl.ONE);
    SUM_STRIDE.forEach((st, k) => {
      const sw = Math.ceil(this.w / st);
      gl.uniform1i(sloc.uGW, sw); gl.uniform1i(sloc.uK, k); gl.uniform1i(sloc.uS, st);
      gl.drawArrays(gl.POINTS, 0, sw * Math.ceil(this.h / st));
    });
    gl.disable(gl.BLEND);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
    gl.viewport(0, 0, w, h);
    gl.useProgram(this.prog);
    gl.uniform1i(loc.uG0, 0); gl.uniform1i(loc.uG1, 1); gl.uniform1i(loc.uG2, 2); gl.uniform1i(loc.uGhost, 3); gl.uniform1i(loc.uT0, 4); gl.uniform1i(loc.uT1, 5); gl.uniform1i(loc.uT2, 6); gl.uniform1i(loc.uT3, 7);
    gl.uniform2f(loc.uRes, w, h);
    gl.uniform2f(loc.uGRes, this.w, this.h);
    gl.uniform2f(loc.uGhostPx, 1 / Math.max(ghost.w, 1), 1 / Math.max(ghost.h, 1));
    gl.uniform4fv(loc.uGhostK, k);
    gl.uniform3fv(loc.uLight, lightsOn(fr, w, h));
    gl.uniform1f(loc.uFade, fr.fade);
    gl.uniform1f(loc.uOut, fr.out);
    // a bent slice gives its own lag: its old slice is read per point, the echoes span the lag
    gl.uniform1f(loc.uLag, fr.lag ?? Math.abs(fr.pos[3] - fr.wl));
    gl.uniform1f(loc.uW, fr.pos[3]);
    gl.uniform1f(loc.uWl, fr.lag === undefined ? fr.wl : fr.pos[3] + fr.lag);
    gl.uniform1i(loc.uMode, fr.mode);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  }
}

export class LostRenderer extends Renderer {
  private ghosts: GhostPass;
  private strokes: PaintPass | null;
  private view: number;
  /** The pilot's shaders unless a place brings its own; `paint`: the place is drawn for the stroke pass (its Paint, or true). */
  constructor(canvas: HTMLCanvasElement, fixedScale?: number, frag = FRAG, ghost = GHOST_FRAG, paint: boolean | Paint = false) {
    super(canvas, fixedScale, frag, [...UNIFORMS, 'uM', ...(paint ? ['uWl'] : [])]);
    this.ghosts = new GhostPass(this.gl, ghost);
    this.strokes = paint ? new PaintPass(this.gl) : null;
    this.view = (typeof paint === 'object' && paint.view) || 1;
  }

  ready(): boolean {
    const view = super.ready();
    return (!this.strokes || this.strokes.ready()) && view;
  }

  paint(fr: Frame): void {
    if (!this.ready()) return;
    const { gl, loc, canvas } = this, main = gl.getParameter(gl.CURRENT_PROGRAM) as WebGLProgram;
    // painted: the canvas at its full size for the strokes, his view at the render scale into textures of vw x vh
    const sc = this.scale, vs = sc * this.view;
    if (this.strokes) this.scale = 1;
    this.resize();
    this.scale = sc;
    const vw = this.strokes ? Math.max(2, Math.round(canvas.width * vs)) : canvas.width, vh = this.strokes ? Math.max(2, Math.round(canvas.height * vs)) : canvas.height;
    if (this.strokes) gl.uniform2f(loc.uRes, vw, vh);
    // the ghosts, eased, per side (ana near, far, kata near, far); their depths first, into their texture, their lines last, over his view
    const e = (x: number): number => (x < 0.002 ? 0 : x * x * (3 - 2 * x)), far = GHOST_FAR ? 0.4 : 0;
    const k = [e(fr.ana), e(fr.ana) * far, e(fr.kata), e(fr.kata) * far], ghosts = this.ghosts.ready() && Math.max(...k) > 0;
    if (ghosts) {
      this.ghosts.draw(fr, k, vw, vh);
      gl.useProgram(main);
      gl.viewport(0, 0, vw, vh);
    }
    // the jets nearest him in 4D, each fading out with distance so none pops
    const near = LAMPS.map((l) => ({ l, d: len(sub(l, fr.pos)) })).sort((a, b) => a.d - b.d).slice(0, LIT);
    gl.uniform4fv(loc.uLamp, fr.lamps ? fr.lamps.flat() : near.flatMap((n) => n.l));
    gl.uniform1fv(loc.uLampK, fr.lampK ?? near.map((n) => Math.max(0, Math.min(1, (FAR - n.d) / 3))));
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
    if (fr.m) gl.uniform4fv(loc.uM, fr.m);
    if (this.strokes) {
      const pf = fr as PaintFrame;
      gl.uniform1f(loc.uWl, pf.wl);
      this.strokes.begin(vw, vh);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      this.strokes.end(pf, this.ghosts, ghosts ? k : [0, 0, 0, 0], canvas.width, canvas.height);
      gl.useProgram(main);
      return;
    }
    gl.drawArrays(gl.TRIANGLES, 0, 3);
    if (ghosts) { this.ghosts.lines(fr, k, canvas.width, canvas.height); gl.useProgram(main); }
  }
}
