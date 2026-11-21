import type { V4 } from '../src/math4.ts';
import { sdCreature } from '../src/lost/creature.ts';

/** Separate pieces of the creature in the slice w = at: its distance field on a grid, flood-filled. */
export function pieces(J: V4[], at: number): number {
  const h = 0.04, lo = [J[0][0] - 1.8, 0, J[0][2] - 1.8], n = [90, 100, 90];
  const inside = new Uint8Array(n[0] * n[1] * n[2]);
  for (let i = 0; i < n[0]; i++) for (let j = 0; j < n[1]; j++) for (let k = 0; k < n[2]; k++)
    inside[(i * n[1] + j) * n[2] + k] = sdCreature([lo[0] + i * h, lo[1] + j * h, lo[2] + k * h, at], J) < 0 ? 1 : 0;
  let count = 0;
  for (let s = 0; s < inside.length; s++) {
    if (inside[s] !== 1) continue;
    count++;
    const todo = [s];
    inside[s] = 2;
    while (todo.length) {
      const a = todo.pop()!, i = Math.floor(a / n[2] / n[1]), j = Math.floor(a / n[2]) % n[1], k = a % n[2];
      for (const [x, y, z] of [[i - 1, j, k], [i + 1, j, k], [i, j - 1, k], [i, j + 1, k], [i, j, k - 1], [i, j, k + 1]]) {
        if (x < 0 || y < 0 || z < 0 || x >= n[0] || y >= n[1] || z >= n[2]) continue;
        const b = (x * n[1] + y) * n[2] + z;
        if (inside[b] === 1) { inside[b] = 2; todo.push(b); }
      }
    }
  }
  return count;
}
