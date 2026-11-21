import { test } from 'node:test';
import assert from 'node:assert/strict';
import type { V4 } from '../src/math4.ts';
import { EYE } from '../src/camera.ts';
import { ROOMS, BODY, air, free, seen, hole, tearY } from '../src/lost/level.ts';

const STEP = 0.25;
type P3 = [number, number, number];

/** Every place he can stand, from the first room's start. */
function reach(): P3[] {
  const key = (p: P3): string => p.map((c) => Math.round(c / STEP)).join(',');
  const from = ROOMS[0].start, seenAt = new Set([key(from)]), todo = [from], all: P3[] = [from];
  while (todo.length) {
    const p = todo.pop()!;
    for (const ax of [0, 1, 2]) for (const s of [-STEP, STEP]) {
      const q = [...p] as P3;
      q[ax] += s;
      if (seenAt.has(key(q)) || !free(q[0], q[1], q[2])) continue;
      seenAt.add(key(q));
      todo.push(q);
      all.push(q);
    }
  }
  return all;
}
const places = reach();

test('undertow: nothing added stands where he can be: his eye and his middle are in the seen air everywhere he can walk', () => {
  assert.ok(places.length > 2000);
  for (const [x, z, w] of places) for (const y of [0.3, 1, EYE, 1.9])
    assert.ok(seen([x, y, z, w]) > 0.02, `matter in him at ${[x, y, z, w]}`);
});

test('undertow: what is added hangs on the walls or over his head; the rest of the air is as the rooms have it', () => {
  let n = 0;
  for (const [x, z, w] of places) for (const y of [0.4, 1.2, 2.2]) {
    const p: V4 = [x, y, z, w], a = air(p);
    if (a < BODY + 0.31) continue;
    n++;
    assert.ok(Math.abs(seen(p) - a) <= 0.3 + 1e-9, `the air is changed away from a wall at ${p}`);
  }
  assert.ok(n > 300);
  // a tomb chest stands against the long wall between two ribs, and not across a rib
  assert.ok(seen([1.9, 0.3, 2, 0.5]) < 0 && air([1.9, 0.3, 2, 0.5]) > 0, 'no tomb in the first bay of the cell');
  assert.ok(seen([1.9, 0.3, 2.9, 0.5]) > 0, 'a tomb runs across a rib');
});

test('undertow: the vault is torn open on the sky, the ribs stay, and the tear is 4D', () => {
  /** Does a plumb line from y to 13 stay in the seen air? */
  const open = (x: number, z: number, w: number, y: number): boolean => {
    for (; y < 13; y += 0.05) if (seen([x, y, z, w]) <= 0) return false;
    return true;
  };
  let sky = 0, n = 0, differs = 0; // differs: open at w 3
  for (let z = 15; z < 25.5; z += 0.25) for (let x = -6.5; x <= -4.5; x += 0.5) {
    n++;
    if (open(x, z, 3.6, 2)) sky++;
    if (open(x, z, 3, 2)) differs++;
  }
  assert.ok(sky > 0.25 * n && sky < 0.9 * n, `the nave sees the sky from ${sky} of ${n} places`);
  assert.equal(differs, 0, 'on the w of a rib (odd w) the vault is not whole');
  for (let x = -6.5; x <= -4.5; x += 0.5) assert.ok(!open(x, 17, 3.6, 2), 'a rib is gone (odd z)');
  // under the tear line nothing is torn: the rock holds
  for (const [x, z, w] of places) assert.ok(tearY([x, 0, z, w]) > 5);
  assert.ok(hole([0, 9, 2, 0.5], 5.3) !== hole([0, 9, 2, 1.5], 5.3));
});
