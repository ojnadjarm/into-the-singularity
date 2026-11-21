/** The walker: a 4D position and the 3D slice he sees. */
import { type V4, v4, add, scale, norm, rotatePlane, orthonormalize } from './math4.ts';

export const EYE = 1.6;
const UP: V4 = [0, 1, 0, 0];

export class Camera {
  pos: V4 = v4(0, EYE, 0, 0);
  /** Level frame: right, forward, ana (the hidden direction). */
  R: V4 = v4(1, 0, 0, 0);
  F: V4 = v4(0, 0, 1, 0);
  A: V4 = v4(0, 0, 0, 1);
  pitch = 0;
  /** 0 = his own slice, 1 = right axis fully turned into ana. */
  lift = 0;

  get theta(): number { return this.lift * Math.PI / 2; }

  /** Right axis of the slice he sees. */
  viewR(): V4 {
    return add(scale(this.R, Math.cos(this.theta)), scale(this.A, Math.sin(this.theta)));
  }

  /** The direction he cannot see. */
  viewA(): V4 {
    return add(scale(this.R, -Math.sin(this.theta)), scale(this.A, Math.cos(this.theta)));
  }

  /** Turn within the visible slice. */
  yaw(phi: number): void {
    const u = this.F, v = this.viewR();
    [this.F, this.R, this.A] = orthonormalize(
      [this.F, this.R, this.A].map((x) => rotatePlane(x, u, v, phi)));
  }

  look(dPitch: number): void {
    this.pitch = Math.max(-1.2, Math.min(1.2, this.pitch + dPitch));
  }

  /** Walk in the visible slice; flat ignores the lift (Flatland). */
  move(strafe: number, fwd: number, flat = false): void {
    const r = flat ? this.R : this.viewR();
    this.pos = add(this.pos, add(scale(r, strafe), scale(this.F, fwd)));
  }

  /** Back to a slice that holds no w, keeping his heading where possible. */
  level(): void {
    const f = Math.hypot(this.F[0], this.F[2]) > 1e-3 ? norm([this.F[0], 0, this.F[2], 0]) : v4(0, 0, 1, 0);
    this.F = f;
    this.R = [f[2], 0, -f[0], 0];
    this.A = v4(0, 0, 0, 1);
    this.lift = 0;
  }

  /** Slice basis with pitch applied: right, up, forward, ana. */
  basis(): { r: V4; u: V4; f: V4; a: V4 } {
    const c = Math.cos(this.pitch), s = Math.sin(this.pitch);
    return {
      r: this.viewR(),
      u: add(scale(this.F, -s), scale(UP, c)),
      f: add(scale(this.F, c), scale(UP, s)),
      a: this.viewA(),
    };
  }
}
