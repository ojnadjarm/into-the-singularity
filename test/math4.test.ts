import { test } from 'node:test';
import assert from 'node:assert/strict';
import { type V4, v4, add, scale, dot, len, norm, rotatePlane, orthonormalize, sliceRadius, sdSphere4, sdBox4, sdVault, det4 } from '../src/math4.ts';

let seed = 7;
const rnd = (): number => ((seed = (seed * 16807) % 2147483647) / 2147483647) * 2 - 1;
const rv = (): V4 => [rnd(), rnd(), rnd(), rnd()];
const near = (a: number, b: number, e = 1e-9): void => assert.ok(Math.abs(a - b) < e, `${a} vs ${b}`);

test('a plane rotation keeps lengths and angles', () => {
  for (let i = 0; i < 200; i++) {
    const [u, v] = orthonormalize([rv(), rv()]);
    const x = rv(), y = rv(), phi = rnd() * 7;
    near(len(rotatePlane(x, u, v, phi)), len(x));
    near(dot(rotatePlane(x, u, v, phi), rotatePlane(y, u, v, phi)), dot(x, y));
  }
});

test('a plane rotation turns u into v and fixes the other two directions', () => {
  const [u, v, a, b] = orthonormalize([rv(), rv(), rv(), rv()]);
  const r = rotatePlane(u, u, v, Math.PI / 2);
  near(dot(r, v), 1);
  for (const fixed of [a, b]) near(len(add(rotatePlane(fixed, u, v, 1.3), scale(fixed, -1))), 0);
});

test('a hypersphere slice is a ball of radius sqrt(r^2 - d^2)', () => {
  const r = 1.3;
  for (const d of [0, 0.4, 0.9, 1.29]) {
    const rho = sliceRadius(r, d);
    near(rho, Math.sqrt(r * r - d * d));
    for (let i = 0; i < 50; i++) {
      const dir = norm([rnd(), rnd(), rnd(), 0]);
      near(sdSphere4(add(scale(dir, rho), v4(0, 0, 0, d)), r), 0);
    }
  }
  assert.equal(sliceRadius(r, 1.3), 0);
  assert.equal(sliceRadius(r, -2), 0);
});

test('a tilted slice of a hypersphere is still a ball', () => {
  const [a, b, c, n] = orthonormalize([rv(), rv(), rv(), rv()]);
  const d = 0.5, rho = sliceRadius(1.3, d);
  for (let i = 0; i < 50; i++) {
    const [x, y, z] = norm([rnd(), rnd(), rnd(), 0]);
    const p = add(scale(n, d), scale(add(add(scale(a, x), scale(b, y)), scale(c, z)), rho));
    near(sdSphere4(p, 1.3), 0);
  }
});

test('box distance: inside negative, face and corner exact', () => {
  const h: V4 = [1, 1, 1, 1];
  near(sdBox4(v4(), h), -1);
  near(sdBox4(v4(3, 0, 0, 0), h), 2);
  near(sdBox4(v4(2, 2, 2, 2), h), 2);
});

test('the vault is sealed in its slice and open along w', () => {
  const h: [number, number, number] = [1.5, 1.25, 1.5];
  const d = (p: V4): number => sdVault(p, h, 0.07, 1);
  for (let i = 0; i <= 100; i++) {
    const dir = norm([rnd(), 0, rnd(), 0]);
    let crossed = false;
    for (let t = 0; t < 4; t += 0.01) crossed ||= d(scale(dir, t)) < 0;
    assert.ok(crossed, 'every level path out of the vault meets a wall');
  }
  for (let w = 0; w <= 3; w += 0.01) assert.ok(d(v4(0, 0, 0, w)) > 0.3, 'the path along w is free');
});

test('two planes in 4D meet in exactly one point', () => {
  const sheetA: V4[] = [v4(0, 0, 1, 0), v4(0, 0, 0, 1)];
  const sheetB: V4[] = [v4(1, 0, 0, 0), v4(0, 1, 0, 0)];
  assert.notEqual(det4([...sheetA, ...sheetB]), 0);
  assert.equal(det4([v4(0, 0, 1, 0), v4(0, 0, 0, 1), v4(0, 0, 1, 1), v4(1, 0, 0, 0)]), 0);
});
