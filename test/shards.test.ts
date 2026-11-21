import { test } from 'node:test';
import assert from 'node:assert/strict';
import type { V4 } from '../src/math4.ts';
import { Creature, HOME, sdCreature } from '../src/lost/creature.ts';

/** Per piece of the slice w = at: how many directions hold 90% of its sampled surface normals (cosine 0.995 apart). */
export function facets(J: V4[], at: number): number[] {
  const h = 0.04, lo = [J[0][0] - 1.8, 0, J[0][2] - 1.8], n = [90, 100, 90];
  const P = (i: number, j: number, k: number): V4 => [lo[0] + i * h, lo[1] + j * h, lo[2] + k * h, at];
  const id = (i: number, j: number, k: number): number => (i * n[1] + j) * n[2] + k;
  const label = new Int32Array(n[0] * n[1] * n[2]);
  for (let i = 0; i < n[0]; i++) for (let j = 0; j < n[1]; j++) for (let k = 0; k < n[2]; k++) label[id(i, j, k)] = sdCreature(P(i, j, k), J) < 0 ? -1 : 0;
  const near = (i: number, j: number, k: number): number[][] => [[i - 1, j, k], [i + 1, j, k], [i, j - 1, k], [i, j + 1, k], [i, j, k - 1], [i, j, k + 1]]
    .filter(([x, y, z]) => x >= 0 && y >= 0 && z >= 0 && x < n[0] && y < n[1] && z < n[2]);
  const out: number[] = [];
  let piece = 0;
  for (let s = 0; s < label.length; s++) {
    if (label[s] !== -1) continue;
    piece++;
    const todo = [s], rim: number[][] = [];
    label[s] = piece;
    while (todo.length) {
      const a = todo.pop()!, c = [Math.floor(a / n[2] / n[1]), Math.floor(a / n[2]) % n[1], a % n[2]];
      let edge = false;
      for (const [x, y, z] of near(c[0], c[1], c[2])) {
        const b = id(x, y, z);
        if (label[b] === -1) { label[b] = piece; todo.push(b); } else if (label[b] === 0) edge = true;
      }
      if (edge) rim.push(c);
    }
    if (rim.length < 20) continue;
    // the normal at each rim cell: the gradient of the field in his slice
    const e = 1e-5, dirs: { d: number[]; n: number }[] = [];
    for (const [i, j, k] of rim) {
      const p = P(i, j, k), g = [0, 1, 2].map((ax) => {
        const a = [...p] as V4, b = [...p] as V4;
        a[ax] += e; b[ax] -= e;
        return sdCreature(a, J) - sdCreature(b, J);
      }), l = Math.hypot(...g);
      if (l < 1e-12) continue;
      const d = g.map((v) => v / l), hit = dirs.find((o) => o.d[0] * d[0] + o.d[1] * d[1] + o.d[2] * d[2] > 0.995);
      if (hit) hit.n++; else dirs.push({ d, n: 1 });
    }
    const total = dirs.reduce((s, o) => s + o.n, 0);
    dirs.sort((x, y) => y.n - x.n);
    let held = 0, count = 0;
    while (held < 0.9 * total) held += dirs[count++].n;
    out.push(count);
  }
  return out;
}

test('shards: the pieces in his slice are flat-faced, their normals fall into few directions', () => {
  const J = new Creature().joints, per = facets(J, HOME[3]);
  assert.ok(per.length >= 7, `${per.length} pieces sampled`);
  const mid = [...per].sort((a, b) => a - b)[per.length >> 1];
  assert.ok(Math.max(...per) <= 32 && mid <= 16, `normal directions per piece: ${per.join(' ')}`);
});
