import { test } from 'node:test';
import assert from 'node:assert/strict';
import { DEMOS } from '../src/lost/demos.ts';
import { house } from '../src/lost/house/index.ts';

const SEVEN = ['stake', 'bowl', 'reach', 'cast', 'frame', 'shard', 'cut'];

test('house: plain or painted, a Demo "The House on the Stack", not built yet, with a path', () => {
  for (const plain of [false, true]) {
    const d = house(plain);
    assert.equal(d.id, 'house');
    assert.equal(d.name, 'The House on the Stack');
    assert.equal(d.built, false);
    assert.ok(Array.isArray(d.path) && d.path.length > 0);
  }
});

test('house: not a mechanic on the menu, and the seven demos have no marks', () => {
  assert.ok(DEMOS.every((d) => d.id !== 'house'));
  for (const id of SEVEN) assert.equal(DEMOS.find((d) => d.id === id)?.marks, undefined, id);
});
