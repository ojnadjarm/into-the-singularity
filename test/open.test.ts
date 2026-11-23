import { test } from 'node:test';
import assert from 'node:assert/strict';
import { frag, ghostFrag, FRAG, GHOST_FRAG, type Place, type Open } from '../src/lost/shader.ts';
import { SPLACE } from '../src/lost/slant.ts';
import { PPLACE } from '../src/lost/paint.ts';
import { OPEN, OpenGame, rock, NEAR, TOP_W, TOP_Y } from '../src/lost/demos/open.ts';
import { walk } from '../src/lost/bot.ts';

const SKY = 'vec3 skyCol(vec4 rd){ return vec3(.123, .456, .789) + .01 * rd.y; }\n';
const open: Open = { far: 70, top: 30, steps: 96, haze: [8, 60], sun: [0.3, 0.25, 1, 0], sky: SKY };
const DRESS = '  col.r += .0123456;\n';
/** The ruin's parts by the token that draws each: the tear, the black glass by height, tallies, tracery, floor joints, floor seam glow. */
const RUIN = ['tearY(', 'hole(', 'smoothstep(yt - 2.5, yt, p.y)', 's.tally = (1.', 's.tr = 1.', 's.grout = 1.', 's.ca = step(.2, air(q + uA * 1.2))'];
const count = (s: string, x: string): number => s.split(x).length - 1;

test('open: the pilot holds every part of the ruin (the tokens are real)', () => {
  for (const r of RUIN) assert.ok(FRAG.includes(r), r);
  assert.ok(GHOST_FRAG.includes('tearY('));
});

test('open: a place under the open sky holds none of the ruin and holds its far, top, steps, haze and skyCol', () => {
  const s = frag({ ...SPLACE, open });
  for (const r of RUIN) assert.ok(!s.includes(r), r);
  for (const x of ['i < 96;', 't > 70.', 'p.y > 30.', 'smoothstep(8., 60., t)', SKY]) assert.ok(s.includes(x), x);
});

test('open: painted, the same, and its sky stroke takes skyAnchor (the default when left out)', () => {
  const s = frag({ ...PPLACE, open });
  for (const r of RUIN) assert.ok(!s.includes(r), r);
  for (const x of ['i < 96;', 't > 70.', 'p.y > 30.', 'smoothstep(8., 60., t)', SKY, 'vec2(atan(rd.x, rd.z) * 2., rd.y * 6.)']) assert.ok(s.includes(x), x);
  assert.ok(frag({ ...PPLACE, open: { ...open, skyAnchor: 'vec2(rd.x * 9., rd.y * 3.)' } }).includes('vec2(rd.x * 9., rd.y * 3.)'));
});

test('open: dress runs once in each path, after the tide and the bend\'s tint', () => {
  const bend = { w: 'uPos.w', k: '0.', was: 'uPos.w' };
  for (const pl of [{ ...SPLACE, open, dress: DRESS }, { ...PPLACE, open, dress: DRESS }, { ...SPLACE, m: true, bend, open, dress: DRESS }, { ...PPLACE, m: true, bend, dress: DRESS }] as Place[]) {
    const s = frag(pl), at = s.indexOf(DRESS);
    assert.equal(count(s, DRESS), 1);
    assert.ok(at > s.indexOf('col = tide(s, fc)'));
    if (pl.bend) assert.ok(at > s.indexOf('dw > 0. ? col * vec3(1.6'));
  }
});

test('open: both strings within 56000 bytes at far 70 and 96 steps', () => {
  for (const s of [frag({ ...SPLACE, open, dress: DRESS }), frag({ ...PPLACE, open, dress: DRESS }), frag(OPEN.place), ghostFrag(OPEN.place)])
    assert.ok(s.length <= 56000, `${s.length} bytes`);
});

test('open: the ghost march ends at the same far and top, no torn shell', () => {
  const s = ghostFrag({ ...SPLACE, open });
  for (const x of ['t > 70.', 'p.y > 30.']) assert.ok(s.includes(x), x);
  assert.ok(!s.includes('tearY('));
});

test('open: without open and dress every string is as today', () => {
  for (const pl of [SPLACE, PPLACE]) {
    assert.equal(frag({ ...pl, open: undefined, dress: undefined }), frag(pl));
    assert.equal(ghostFrag({ ...pl, open: undefined, dress: undefined }), ghostFrag(pl));
  }
});

test('open proof: hidden, open, dressed; the near stack\'s top is there only ana of him', () => {
  assert.equal(OPEN.id, 'open');
  assert.ok(OPEN.hidden && OPEN.place.open && OPEN.place.dress);
  const top = (w: number): [number, number, number, number] => [NEAR[0], TOP_Y - 0.5, NEAR[1], w];
  assert.ok(rock(top(0)) > 0, 'air at his w');
  assert.ok(rock(top(TOP_W)) < 0, 'rock ana');
  assert.ok(rock(top(-TOP_W)) > 0, 'air kata');
});

test('open proof: the bot walks to the near stack, slides ana, ends out; without the slide it does not', () => {
  const g = OPEN.make();
  walk(g, OPEN.path);
  assert.ok(g.out, `out at ${g.cam.pos}`);
  const h = new OpenGame();
  walk(h, OPEN.path.map(([s, m]) => [s, { ...m, slide: 0 }]));
  assert.ok(!h.out, 'out without the slide');
});
