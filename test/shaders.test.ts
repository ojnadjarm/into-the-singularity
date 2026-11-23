import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { FRAG, GHOST_FRAG, LINES_FRAG } from '../src/lost/shader.ts';
import { slantShaders } from '../src/lost/slant.ts';
import { paintShaders, PAINT_FRAG } from '../src/lost/paint.ts';

const h = (s: string): string => createHash('sha256').update(s).digest('hex').slice(0, 16);

test('shaders: the pilot, the slant room and the painted room are byte for byte as at d9f4614', () => {
  const [sv, sg] = slantShaders(), [pv, pg] = paintShaders();
  assert.deepEqual(
    { FRAG: h(FRAG), GHOST_FRAG: h(GHOST_FRAG), LINES_FRAG: h(LINES_FRAG), slant0: h(sv), slant1: h(sg), paint0: h(pv), paint1: h(pg), PAINT_FRAG: h(PAINT_FRAG) },
    { FRAG: 'c69f7757c049b02a', GHOST_FRAG: 'a5e2e99462e8956f', LINES_FRAG: '3eaf497961d3acad', slant0: '1d67ab6a316b9a14', slant1: 'e66e6a2468139092', paint0: 'df30be2cae2827cd', paint1: 'e66e6a2468139092', PAINT_FRAG: 'f1dd0cdcc41cb9aa' },
  );
});
