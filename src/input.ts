/** Keys, mouse and touch folded into one intent per frame. */
export class Input {
  keys = new Set<string>();
  /** Look deltas in pixels since the last read. */
  dx = 0;
  dy = 0;
  /** Touch stick, each axis -1..1. */
  stickX = 0;
  stickY = 0;
  /** Lift set by the lever or wheel, or null when untouched this frame. */
  liftTo: number | null = null;

  /** With no lever, the wheel turns nothing either. */
  constructor(canvas: HTMLCanvasElement, lever: HTMLElement | null, getLift: () => number = () => 0) {
    addEventListener('keydown', (e) => { if (!e.metaKey && !e.ctrlKey) this.keys.add(e.code); });
    addEventListener('keyup', (e) => this.keys.delete(e.code));
    addEventListener('blur', () => this.keys.clear());

    const ptr = new Map<number, { x: number; y: number; stick: boolean; ox: number; oy: number }>();
    canvas.addEventListener('pointerdown', (e) => {
      canvas.setPointerCapture(e.pointerId);
      const stick = e.pointerType === 'touch' && e.clientX < innerWidth * 0.45;
      ptr.set(e.pointerId, { x: e.clientX, y: e.clientY, stick, ox: e.clientX, oy: e.clientY });
    });
    canvas.addEventListener('pointermove', (e) => {
      const p = ptr.get(e.pointerId);
      if (!p) return;
      if (p.stick) {
        const r = Math.min(innerWidth, innerHeight) * 0.14;
        this.stickX = clamp((e.clientX - p.ox) / r);
        this.stickY = clamp((p.oy - e.clientY) / r);
      } else {
        this.dx += e.clientX - p.x;
        this.dy += e.clientY - p.y;
      }
      p.x = e.clientX;
      p.y = e.clientY;
    });
    const up = (e: PointerEvent) => {
      if (ptr.get(e.pointerId)?.stick) this.stickX = this.stickY = 0;
      ptr.delete(e.pointerId);
    };
    canvas.addEventListener('pointerup', up);
    canvas.addEventListener('pointercancel', up);
    if (!lever) return;
    canvas.addEventListener('wheel', (e) => {
      e.preventDefault();
      this.liftTo = clamp01(getLift() - e.deltaY * 0.0012);
    }, { passive: false });

    const drag = (e: PointerEvent) => {
      const b = lever.getBoundingClientRect();
      this.liftTo = clamp01(1 - (e.clientY - b.top) / b.height);
    };
    lever.addEventListener('pointerdown', (e) => { lever.setPointerCapture(e.pointerId); drag(e); });
    lever.addEventListener('pointermove', (e) => { if (lever.hasPointerCapture(e.pointerId)) drag(e); });
  }

  axis(pos: string[], neg: string[]): number {
    return (pos.some((k) => this.keys.has(k)) ? 1 : 0) - (neg.some((k) => this.keys.has(k)) ? 1 : 0);
  }

  /** Read and clear the look deltas. */
  takeLook(): [number, number] {
    const d: [number, number] = [this.dx, this.dy];
    this.dx = this.dy = 0;
    return d;
  }
}

const clamp = (x: number): number => Math.max(-1, Math.min(1, x));
const clamp01 = (x: number): number => Math.max(0, Math.min(1, x));
