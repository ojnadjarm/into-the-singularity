import { test } from 'node:test';
import assert from 'node:assert/strict';
import { frag, ghostFrag, passes } from '../src/lost/shader.ts';
import { hplace } from '../src/lost/house/look.ts';

/** Inlined copies of the house's matter a program links: its main's calls of the functions that hold it. */
const copies = (s: string): number => (s.slice(s.indexOf('void main')).match(/\b(seen|solid|matter|air)\(/g) ?? []).length;

test('house-split a: the house is drawn in short programs, each with at most one copy of its matter (T1878)', () => {
  for (const plain of [false, true]) {
    const pl = hplace(plain), ps = passes(pl);
    assert.equal(ps.length, plain ? 4 : 5, 'passes');
    for (const p of ps) {
      assert.ok(p.frag.length < 20000, `pass ${p.frag.length} B`);
      assert.ok(copies(p.frag) <= 1, `pass copies ${copies(p.frag)}`);
    }
    assert.ok(copies(frag(pl)) === 0, `view copies ${copies(frag(pl))}`);
    assert.ok(!ghostFrag(pl).includes('shard('), 'ghost without shards');
  }
});
