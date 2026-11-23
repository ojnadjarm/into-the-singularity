import { test } from 'node:test';
import assert from 'node:assert/strict';
import { frag } from '../src/lost/shader.ts';
import { hplace } from '../src/lost/house/look.ts';

/** Copies of the house's matter the compiler inlines: calls of solid, seen and air, their definitions left out. */
const copies = (s: string): number => (s.match(/\b(solid|seen|air)\(/g) ?? []).length - (s.match(/float (solid|seen|air)\(vec4 p\)/g) ?? []).length;

test('house-compile a: the painted view holds at most 4 copies of the matter more than the plain one (T1876: 11 before)', () => {
  const plain = copies(frag(hplace(true))), painted = copies(frag(hplace(false)));
  assert.ok(painted - plain <= 4, `painted ${painted}, plain ${plain}`);
});
