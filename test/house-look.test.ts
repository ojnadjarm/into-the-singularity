import { test } from 'node:test';
import assert from 'node:assert/strict';
import type { V4 } from '../src/math4.ts';
import { frag, ghostFrag, passes } from '../src/lost/shader.ts';
import { normalAt } from '../src/lost/paint.ts';
import { type Group, sdGroups, treadW } from '../src/lost/stair.ts';
import { RUN, RISE, FLIGHT_A } from '../src/lost/house/plan.ts';
import { hplace, hanchor, GUIDE } from '../src/lost/house/look.ts';
import { PARTS, house } from '../src/lost/house/index.ts';

const GS: Group[] = PARTS.flatMap((p) => p.groups);
const air = (p: V4): number => sdGroups(p, GS);

test('house-look a: plain has no paint and no stroke output; painted has paint, the bend\'s was and a sky anchor; one dress', () => {
  const plain = hplace(true), painted = hplace(false);
  assert.equal(plain.paint, undefined);
  assert.ok(!frag(plain).includes('o1 = vec4(an.xy'));
  assert.ok(painted.paint?.anchor && painted.paint.glow);
  assert.ok(painted.bend?.was && frag(painted).includes('SWL('));
  assert.ok(painted.open?.skyAnchor && frag(painted).includes(painted.open.skyAnchor));
  assert.ok(frag(painted).includes('o1 = vec4(an.xy'));
  assert.ok(plain.dress && plain.dress === painted.dress);
});

test('house-look b: both shaders within 56000 bytes', () => {
  for (const pl of [hplace(true), hplace(false)]) for (const s of [frag(pl), ghostFrag(pl)]) assert.ok(s.length <= 56000, `${s.length} bytes`);
});

test('house-look c: the painted string still holds the tread tone and the guide light', () => {
  const s = frag(hplace(false));
  assert.ok(passes(hplace(false)).some((p) => p.frag.includes('gTread(p)')) && s.includes('probe.x') && s.includes('vec3(.95, .5, .18)') && s.includes('vec3(.25, .65, .9)'), 'tone');
  assert.ok(s.includes(GUIDE), 'guide');
});

test('house-look d: a tread\'s top and its riser have different anchors; a tread\'s anchor is the same whatever his w', () => {
  const [fx, fy, fz] = FLIGHT_A.foot;
  const ids = new Set<number>();
  for (let i = 0; i < 16; i++) {
    const tw = treadW(FLIGHT_A, i);
    // flight A climbs along -x: tread i's top in its middle, its riser facing +x
    const top: V4 = [fx - (i + 0.5) * RUN, fy + (i + 1) * RISE, fz + 0.2, tw], riser: V4 = [fx - i * RUN, fy + (i + 0.5) * RISE, fz - 0.3, tw];
    assert.ok(Math.abs(air(top)) < 1e-6 && Math.abs(air(riser)) < 1e-6, `tread ${i} on its surface`);
    const at = hanchor(top, normalAt(top, air)), ar = hanchor(riser, normalAt(riser, air));
    assert.notEqual(at[2], ar[2], `tread ${i}: top and riser`);
    ids.add(at[2]);
    for (const dw of [-0.25, -0.1, 0.1, 0.25]) {
      const t2: V4 = [top[0], top[1], top[2], tw + dw], r2: V4 = [riser[0], riser[1], riser[2], tw + dw];
      assert.deepEqual(hanchor(t2, normalAt(t2, air)), at, `tread ${i}'s top at w ${tw + dw}`);
      assert.deepEqual(hanchor(r2, normalAt(r2, air)), ar, `tread ${i}'s riser at w ${tw + dw}`);
    }
  }
  assert.ok(ids.size > 1, 'neighbouring treads are their own surfaces');
});

test('house-look e: ?house is painted, ?house&look=plain is not', () => {
  assert.ok(house(false).place.paint);
  assert.equal(house(true).place.paint, undefined);
});
