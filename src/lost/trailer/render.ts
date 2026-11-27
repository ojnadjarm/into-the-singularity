/** The trailer's passes (T2010): the view into three textures, the stroke table and its sums, the strokes (the living painting's own, T1808), the last pass to the canvas. */
import { VERT } from '../../shader.ts';
import { sub, dot, len } from '../../math4.ts';
import { PAINT_FRAG, PAINT_UNIFORMS, TABLE, STRIDE, SUM_STRIDE, TABLE_VERT, TABLE_FRAG, TABLE_UNIFORMS, SUM_VERT, SUM_FRAG, SUM_UNIFORMS } from '../paint.ts';
import { view, POST, VIEW_UNIFORMS, POST_UNIFORMS, FIGS, type Quality } from './shader.ts';
import type { State } from './timeline.ts';

type Locs = Record<string, WebGLUniformLocation | null>;

export class TrailerRenderer {
  private gl: WebGL2RenderingContext;
  private canvas: HTMLCanvasElement;
  private progs: WebGLProgram[];
  private locs: Locs[];
  /** The view's three textures, the table's three, its sums, the painting, an empty one where the ghosts would be. */
  private gtex: WebGLTexture[];
  private ttex: WebGLTexture[];
  private stex: WebGLTexture;
  private ptex: WebGLTexture;
  private none: WebGLTexture;
  private gfbo: WebGLFramebuffer;
  private tfbo: WebGLFramebuffer;
  private sfbo: WebGLFramebuffer;
  private pfbo: WebGLFramebuffer;
  private w = 0;
  private h = 0;
  /** The painting is laid at `ss` times the canvas each way, his view under it at `scale` of that. */
  ss: number;
  scale: number;
  /** His view as it is, no strokes. */
  plain = false;

  constructor(canvas: HTMLCanvasElement, q: Quality, ss = 1, scale = 1) {
    const gl = canvas.getContext('webgl2', { antialias: false, alpha: false, preserveDrawingBuffer: true });
    if (!gl) throw new Error('WebGL2 is not available');
    if (!gl.getExtension('EXT_color_buffer_float')) throw new Error('no float render targets');
    this.gl = gl; this.canvas = canvas; this.ss = ss; this.scale = scale;
    const build = (vert: string, frag: string): WebGLProgram => {
      const prog = gl.createProgram()!;
      const shs = ([[gl.VERTEX_SHADER, vert], [gl.FRAGMENT_SHADER, frag]] as const).map(([type, src]) => {
        const sh = gl.createShader(type)!;
        gl.shaderSource(sh, src); gl.compileShader(sh); gl.attachShader(prog, sh);
        return sh;
      });
      gl.linkProgram(prog);
      if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) throw new Error(shs.map((sh) => gl.getShaderInfoLog(sh)).join('\n') + gl.getProgramInfoLog(prog));
      return prog;
    };
    this.progs = [build(VERT, view(q)), build(TABLE_VERT, TABLE_FRAG), build(SUM_VERT, SUM_FRAG), build(VERT, PAINT_FRAG), build(VERT, POST)];
    this.locs = [VIEW_UNIFORMS, TABLE_UNIFORMS, SUM_UNIFORMS, PAINT_UNIFORMS, POST_UNIFORMS].map((names, i) => Object.fromEntries(names.map((k) => [k, gl.getUniformLocation(this.progs[i], k)])));
    const tex = (): WebGLTexture => gl.createTexture()!;
    this.gtex = [tex(), tex(), tex()]; this.ptex = tex(); this.none = tex();
    [this.gfbo, this.tfbo, this.sfbo, this.pfbo] = [0, 1, 2, 3].map(() => gl.createFramebuffer()!);
    gl.bindTexture(gl.TEXTURE_2D, this.none);
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, 1, 1, 0, gl.RGBA, gl.UNSIGNED_BYTE, new Uint8Array(4));
    // the stroke table: colour, check and anchor, slide state; depth keeps the texel nearest a stroke's centre
    gl.bindFramebuffer(gl.FRAMEBUFFER, this.tfbo);
    const fixed = (f: number): WebGLTexture => {
      const t = tex();
      gl.bindTexture(gl.TEXTURE_2D, t);
      gl.texStorage2D(gl.TEXTURE_2D, 1, f, TABLE, TABLE);
      for (const k of [gl.TEXTURE_MIN_FILTER, gl.TEXTURE_MAG_FILTER]) gl.texParameteri(gl.TEXTURE_2D, k, gl.NEAREST);
      return t;
    };
    this.ttex = [gl.RGBA16F, gl.RGBA32F, gl.RG16F].map((f, i) => { const t = fixed(f); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0 + i, gl.TEXTURE_2D, t, 0); return t; });
    const depth = gl.createRenderbuffer()!;
    gl.bindRenderbuffer(gl.RENDERBUFFER, depth);
    gl.renderbufferStorage(gl.RENDERBUFFER, gl.DEPTH_COMPONENT16, TABLE, TABLE);
    gl.framebufferRenderbuffer(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.RENDERBUFFER, depth);
    gl.drawBuffers([gl.COLOR_ATTACHMENT0, gl.COLOR_ATTACHMENT1, gl.COLOR_ATTACHMENT2]);
    gl.bindFramebuffer(gl.FRAMEBUFFER, this.sfbo);
    this.stex = fixed(gl.RGBA16F);
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, this.stex, 0);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
  }

  /** The textures at the canvas's size: the painting pw x ph, his view vw x vh. */
  private size(pw: number, ph: number, vw: number, vh: number): void {
    const { gl } = this;
    if (pw === this.w && ph === this.h) return;
    this.w = pw; this.h = ph;
    const set = (t: WebGLTexture, f: number, w: number, h: number, fmt: number, type: number, filter: number): void => {
      gl.bindTexture(gl.TEXTURE_2D, t);
      gl.texImage2D(gl.TEXTURE_2D, 0, f, w, h, 0, fmt, type, null);
      for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, filter], [gl.TEXTURE_MAG_FILTER, filter], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]]) gl.texParameteri(gl.TEXTURE_2D, k, v);
    };
    gl.bindFramebuffer(gl.FRAMEBUFFER, this.gfbo);
    this.gtex.forEach((t, i) => {
      // anchors are world coordinates: full floats, never filtered
      set(t, i === 1 ? gl.RGBA32F : gl.RGBA16F, vw, vh, gl.RGBA, i === 1 ? gl.FLOAT : gl.HALF_FLOAT, i === 1 ? gl.NEAREST : gl.LINEAR);
      gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0 + i, gl.TEXTURE_2D, t, 0);
    });
    gl.drawBuffers([gl.COLOR_ATTACHMENT0, gl.COLOR_ATTACHMENT1, gl.COLOR_ATTACHMENT2]);
    gl.bindFramebuffer(gl.FRAMEBUFFER, this.pfbo);
    set(this.ptex, gl.RGBA8, pw, ph, gl.RGBA, gl.UNSIGNED_BYTE, gl.LINEAR);
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, this.ptex, 0);
  }

  /** One frame of the trailer onto the canvas. */
  draw(st: State): void {
    const { gl, canvas, locs } = this;
    const cw = canvas.clientWidth, ch = canvas.clientHeight;
    if (canvas.width !== cw || canvas.height !== ch) { canvas.width = cw; canvas.height = ch; }
    const pw = Math.round(cw * this.ss), ph = Math.round(ch * this.ss), vw = Math.max(2, Math.round(pw * this.scale)), vh = Math.max(2, Math.round(ph * this.scale));
    this.size(pw, ph, vw, vh);
    if (st.fade < 1 && st.figs.length) {
      // his view
      let loc = locs[0];
      gl.useProgram(this.progs[0]);
      gl.bindFramebuffer(gl.FRAMEBUFFER, this.gfbo);
      gl.viewport(0, 0, vw, vh);
      gl.uniform2f(loc.uRes, vw, vh);
      gl.uniform1f(loc.uZoom, st.zoom);
      gl.uniform4fv(loc.uPos, st.pos); gl.uniform4fv(loc.uR, st.r); gl.uniform4fv(loc.uU, st.u); gl.uniform4fv(loc.uF, st.f); gl.uniform4fv(loc.uA, st.a);
      gl.uniform4fv(loc.uPosL, st.posL); gl.uniform4fv(loc.uAL, st.aL);
      const n = Math.min(FIGS, st.figs.length), pad = (a: number[], k: number): number[] => [...a, ...new Array<number>(FIGS * k).fill(0)].slice(0, FIGS * k);
      gl.uniform4fv(loc.uFig, pad(st.figs.slice(0, n).flat(), 4));
      gl.uniform3fv(loc.uFigP, pad(st.figs.slice(0, n).flatMap((_, i) => [st.face[i], st.gait[i], 1]), 3));
      gl.uniform4fv(loc.uLamp, pad(st.lamps.slice(0, n).flat(), 4));
      gl.uniform1fv(loc.uLampK, pad(st.lampK.slice(0, n), 1));
      // the lantern nearest his eye in 4D is the one the strokes ring
      const ring = st.lamps.map((l, i) => [len(sub(l, st.pos)), i]).sort((a, b) => a[0] - b[0])[0][1];
      gl.uniform1i(loc.uRing, ring);
      // rows in, columns out
      gl.uniformMatrix3fv(loc.uFigM, true, pad(st.fm.slice(0, n).flat(), 9));
      gl.uniform1f(loc.uLag, st.lag);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      [...this.gtex, this.none, ...this.ttex, this.stex].forEach((t, i) => { gl.activeTexture(gl.TEXTURE0 + i); gl.bindTexture(gl.TEXTURE_2D, t); });
      gl.activeTexture(gl.TEXTURE0);
      // the stroke table: one texel in STRIDE each way, three stroke sizes a texel
      loc = locs[1];
      gl.bindFramebuffer(gl.FRAMEBUFFER, this.tfbo);
      gl.viewport(0, 0, TABLE, TABLE);
      gl.clearBufferfv(gl.COLOR, 1, [-1, 0, 0, 0]);
      gl.clearBufferfv(gl.DEPTH, 0, [1]);
      gl.enable(gl.DEPTH_TEST);
      gl.useProgram(this.progs[1]);
      gl.uniform1i(loc.uG0, 0); gl.uniform1i(loc.uG1, 1); gl.uniform1i(loc.uG2, 2);
      const gw = Math.ceil(vw / STRIDE), gh = Math.ceil(vh / STRIDE);
      gl.uniform1i(loc.uGW, gw);
      gl.drawArrays(gl.POINTS, 0, 3 * gw * gh);
      gl.disable(gl.DEPTH_TEST);
      // each stroke's colours about its centre, summed with their weights
      loc = locs[2];
      gl.bindFramebuffer(gl.FRAMEBUFFER, this.sfbo);
      gl.clearBufferfv(gl.COLOR, 0, [0, 0, 0, 0]);
      gl.useProgram(this.progs[2]);
      gl.uniform1i(loc.uG0, 0); gl.uniform1i(loc.uG1, 1); gl.uniform1i(loc.uT1, 5); gl.uniform1i(loc.uT2, 6);
      gl.enable(gl.BLEND);
      gl.blendFunc(gl.ONE, gl.ONE);
      SUM_STRIDE.forEach((sd, k) => {
        const sw = Math.ceil(vw / sd);
        gl.uniform1i(loc.uGW, sw); gl.uniform1i(loc.uK, k); gl.uniform1i(loc.uS, sd);
        gl.drawArrays(gl.POINTS, 0, sw * Math.ceil(vh / sd));
      });
      gl.disable(gl.BLEND);
      // the strokes
      loc = locs[3];
      gl.bindFramebuffer(gl.FRAMEBUFFER, this.pfbo);
      gl.viewport(0, 0, pw, ph);
      gl.useProgram(this.progs[3]);
      gl.uniform1i(loc.uG0, 0); gl.uniform1i(loc.uG1, 1); gl.uniform1i(loc.uG2, 2); gl.uniform1i(loc.uGhost, 3); gl.uniform1i(loc.uT0, 4); gl.uniform1i(loc.uT1, 5); gl.uniform1i(loc.uT2, 6); gl.uniform1i(loc.uT3, 7);
      gl.uniform2f(loc.uRes, pw, ph);
      gl.uniform2f(loc.uGRes, vw, vh);
      gl.uniform2f(loc.uGhostPx, 1, 1);
      gl.uniform4fv(loc.uGhostK, [0, 0, 0, 0]);
      // where the ringed lantern stands on the painting
      const d = sub(st.lamps[ring], st.pos), z = dot(d, st.f), m = Math.min(pw, ph);
      gl.uniform3fv(loc.uLight, z > 0.02 ? [(dot(d, st.r) / z * st.zoom * m + pw) / 2, (dot(d, st.u) / z * st.zoom * m + ph) / 2, 1] : [0, 0, 0]);
      gl.uniform1f(loc.uFade, 0); gl.uniform1f(loc.uOut, 0);
      gl.uniform1f(loc.uLag, st.lag); gl.uniform1f(loc.uW, st.pos[3]); gl.uniform1f(loc.uWl, st.posL[3]);
      gl.uniform1i(loc.uMode, 0);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
    }
    // to the canvas
    const loc = locs[4];
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
    gl.viewport(0, 0, cw, ch);
    gl.useProgram(this.progs[4]);
    gl.activeTexture(gl.TEXTURE0);
    gl.bindTexture(gl.TEXTURE_2D, this.plain ? this.gtex[0] : this.ptex);
    gl.uniform1i(loc.uTex, 0);
    gl.uniform2f(loc.uRes, cw, ch);
    gl.uniform1f(loc.uFade, st.figs.length ? st.fade : 1);
    gl.uniform1f(loc.uSeed, Math.round(st.t * 30) % 64);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  }
}
