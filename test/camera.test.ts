import { test } from 'node:test';
import assert from 'node:assert/strict';
import { dot, len, v4 } from '../src/math4.ts';
import { Camera, EYE } from '../src/camera.ts';
import { collide, insideVault, VAULT_Z, visitor, newState } from '../src/world.ts';

const near = (a: number, b: number, e = 1e-9): void => assert.ok(Math.abs(a - b) < e, `${a} vs ${b}`);

test('the slice frame stays orthonormal through many turns and lifts', () => {
  const cam = new Camera();
  for (let i = 0; i < 5000; i++) {
    cam.lift = (Math.sin(i * 0.37) + 1) / 2;
    cam.yaw(Math.sin(i) * 0.2);
    cam.look(Math.cos(i * 1.7) * 0.1);
  }
  const { r, u, f, a } = cam.basis();
  const b = [r, u, f, a];
  for (let i = 0; i < 4; i++) for (let j = 0; j < 4; j++) near(dot(b[i], b[j]), i === j ? 1 : 0, 1e-9);
});

test('fully lifted, a side step is a step along w only', () => {
  const cam = new Camera();
  cam.lift = 1;
  cam.move(1, 0);
  near(cam.pos[3], 1);
  near(cam.pos[0], 0);
  near(len(cam.pos), Math.hypot(1, EYE));
});

test('level returns to a slice with no w', () => {
  const cam = new Camera();
  cam.lift = 0.8;
  cam.yaw(1.1);
  cam.level();
  const { r, f, a } = cam.basis();
  near(r[3], 0);
  near(f[3], 0);
  near(a[3], 1);
});

test('the vault stops a level walk and yields to a walk through w', () => {
  const walk = (cam: Camera, strafe: number, fwd: number, steps: number): void => {
    for (let i = 0; i < steps; i++) { cam.move(strafe * 0.04, fwd * 0.04); collide(2, cam); }
  };
  const straight = new Camera();
  walk(straight, 0, 1, 200);
  assert.ok(!insideVault(straight.pos, VAULT_Z));
  assert.ok(straight.pos[2] < 3.5);

  const cam = new Camera();
  walk(cam, 0, 1, 50);
  cam.lift = 1;
  walk(cam, 1, 0, 45);
  walk(cam, 0, 1, 75);
  walk(cam, -1, 0, 45);
  cam.lift = 0;
  assert.ok(insideVault(cam.pos, VAULT_Z), `at ${cam.pos}`);
});

test('the visitor crosses the slice: absent, present, absent', () => {
  const s = newState(1);
  const w = (t: number): number => { s.t = t; return visitor(s)[3]; };
  assert.ok(Math.abs(w(0)) > 1.3);
  assert.ok(Math.abs(w(Math.PI / 0.7)) < 1e-9);
  assert.ok(Math.abs(w(Math.PI / 0.35)) > 1.3);
  assert.deepEqual(v4(), [0, 0, 0, 0]);
});
