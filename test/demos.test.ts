import { test } from 'node:test';
import assert from 'node:assert/strict';
import { DEMOS, demo } from '../src/lost/demos.ts';
import { frag, ghostFrag } from '../src/lost/shader.ts';
import { walk } from '../src/lost/bot.ts';

const IDS = ['stake', 'bowl', 'reach', 'cast', 'frame', 'shard', 'cut'];

test('demos: the seven ids in the T1819 order, unique, each found by its id', () => {
  const shown = DEMOS.filter((d) => !d.hidden).map((d) => d.id);
  assert.deepEqual(shown, IDS);
  assert.equal(new Set(DEMOS.map((d) => d.id)).size, DEMOS.length);
  for (const d of DEMOS) assert.equal(demo(d.id), d);
});

test('demos: an unknown or absent id is no demo (the page is the pilot)', () => {
  assert.equal(demo('nope'), undefined);
  assert.equal(demo(null), undefined);
  assert.equal(demo(''), undefined);
});

test('demos: every shader within 56000 bytes', () => {
  for (const d of DEMOS) for (const s of [frag(d.place), ghostFrag(d.place)]) assert.ok(s.length <= 56000, `${d.id}: ${s.length} bytes`);
});

test('demos: a built demo\'s bot ends out within 30 s, never caught; a stub says it is not built', () => {
  for (const d of DEMOS) {
    const secs = d.path.reduce((t, [s]) => t + s, 0);
    assert.ok(secs <= 30, `${d.id}: path ${secs} s`);
    assert.ok(d.name && d.does && (d.d1 === 'keeps' || d.d1 === 'bends'), d.id);
    const g = d.make();
    if (!d.built) { assert.ok(g.world.rooms.every((r) => r.line === 'Not built yet.'), d.id); continue; }
    walk(g, d.path);
    assert.ok(g.out, `${d.id}: out at ${g.cam.pos}`);
    assert.equal(g.caught, 0, d.id);
  }
});
