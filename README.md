# fourd: a walk in four dimensions (T1782)

A browser piece where you live in a 3D slice of a true 4D world. Five acts: Flatland (the square meets a
sphere), Spaceland (the same event one dimension up), the vault (sealed in 3D, open through w), two sheets
(two planes that share one point), the garden (free play).

## What exists, what this adds
- 4D Toys and Miegakure (ten Bosch) slice 4D meshes and move the slice; 4D Golf (CodeParade) lets you turn the
  slice; HyperRogue is curved, not 4D; shader 4D ray marchers mostly show a tesseract turning.
- Here the rays themselves live in the slice (`origin + t * (x R + y U + z F)`, all 4-vectors) and march one 4D
  distance field, so every body, shadow and rotation is 4D with no mesh slicing.
- Added: the Flatland scene first with the same lever, haze from the two neighbouring slices (magenta ana, cyan
  kata), lines of equal w on every body, and a counting puzzle where the picture fails.

## Modules
| File | Job |
|---|---|
| `src/math4.ts` | 4-vectors, rotation in a plane, Gram-Schmidt, distances (sphere, box, vault, 16-cell) |
| `src/camera.ts` | position + level frame (R, F, A); yaw turns inside the visible slice, lift turns R into A |
| `src/world.ts` | acts: words, start pose, visitor path, solid matter, collision, goals |
| `src/shader.ts` | GLSL: 4D scene `map`, slice ray march, 4D normals and shadows, haze, Flatland view |
| `src/render.ts` | WebGL2 pass, uniforms, render scale that follows the frame time |
| `src/input.ts` | keys, mouse, touch stick, lever, wheel |
| `src/main.ts` | loop and HUD |
| `src/score.ts` | sound mapping: the renderer's frame -> synth parameters and one-shots (pure) |
| `src/synth.ts` | the instrument: per-sample DSP, soft ceiling at -1 dBFS (pure, runs in node too) |
| `src/worklet.ts` | `Synth` on the audio thread |
| `src/sound.ts` | first-gesture start, mute, volume (`localStorage` `fourd.sound`) |

Data flow, each frame: `Input` -> `Camera` (yaw, lift, move) -> `world.collide/advance` -> `Camera.basis()` ->
`Renderer.draw` (uniforms `uPos uR uU uF uA uVis`) -> fragment shader. `world.solid` mirrors the walls in `map`.

## Sound (T1783)
- Survey: 4D Toys scores only collisions, 4D Golf and the Miegakure trailers use a soundtrack and ordinary effects;
  none found that lets you hear w. Sonification gives the tools: pitch and brightness for a position, loudness and
  detune for nearness (parking sensor, Doppler), Shepard and overtone sweeps for an angle.
- All synthesis, no samples: Web Audio only carries it (`AudioWorklet` -> gain -> output).
- Data flow, each frame: the `Frame` given to `Renderer.draw` -> `Score.step(frame, done, dt)` -> `{p, pings}` ->
  worklet port -> `Synth.set/play` -> `Synth.render`. Tests and `tools/tape.mjs` run the same `Score` and `Synth` in node.
- Calm (T1784): no pitch moves with w or the lever; a pitch changes only at an act change, under a fade of the
  held layers. No detune, slow attacks (0.3 s), energy above 2 kHz kept 12 dB or more under the energy below 500 Hz.

| Heard | Fed by | Law |
|---|---|---|
| bed, one chord per act, every tone under 400 Hz | `pos.w`, lift | low-pass `wCutoff(w)`: kata dark, ana a little brighter; lift widens and opens it |
| w voice | `pos.w` | one held fifth of the root: `wPan` (kata left, ana right), louder and brighter away from w = 0 |
| lever | lift angle, its speed | `leverPartial`: overtone 2, 3, 4 of the root in steps, crossfaded; a low breath while it moves |
| bodies | centre minus `pos`, split along the hidden axis `a` | `bodyGain`: heard out of the slice, loudest at the crossing; `bodyBright`: opens as it nears; pan in the slice; a chord tone, fixed |
| wall | `pos.w` near a vault | low noise that rises a little and thins until the wall is gone; the gem inside is muffled by it |
| air, steps | his speed | quiet noise |
| one-shots (`EVENTS`) | state changes | `enter` `leave` (a body crosses), `open` (wall gone), `inside`, `meet` (the two sheets), `done`, `act`, `step`/`slide`, `tick` |

## The pilot: Lost in the 4th Dimension (T1785)
A second entry (`lost/`, `src/lost/`, built to `dist/play/`): a sealed place of five rooms, a 4D creature, one treatment (Tidewater).
- Survey, movement: Miegakure swaps one seen axis with the fourth at a button and walks (ten Bosch: moving along an
  unseen axis hits walls you cannot see, so turn first); 4D Miner turns the view through w with the wheel and gives a
  compass; 4D Toys only shows slices. 4D Golf was not confirmed by the search (from memory: a free turn of the slice).
- So here: both moves, slide along the hidden axis (blind, the floor says where it is open) and turn the slice (see it).
- T1803 (owner, D1): walking never changes w; the slide (Q E) is the one move along w. The turn is a look held on R
  (touch: hold): the slice swings to it eased and back to level on release; turned, walking and heading are ignored.
- Survey, horror: Witch House angles, Beksinski's ochre haze and bone, Ito's line, Signalis' coarse raster and red:
  taken as palette, light and line, never as copies. The dread is geometric: it is beside you where you cannot look.

| File | Job |
|---|---|
| `src/lost/level.ts` | level data: air boxes in x y z w (the rock is the rest), rooms (line, start), `air`, `free`, `marks`, `seen` |
| `src/lost/creature.ts` | the creature: 4D skeleton, gait, hunt (`Creature.step`), `sdCreature`, its senses (`walled`), `REACH`, `presGain` |
| `src/lost/game.ts` | rules, no DOM: `Intent` -> `Game.step` (walk, slide, held look, rooms, the hunt, gentle fail) -> `Frame` |
| `src/lost/bot.ts` | one scripted path per room: the tests walk it, the capture films it |
| `src/lost/shader.ts` | GLSL written from `BOXES` and `BONES` (one source for walls and body), the sky, cues, the Tidewater treatment |
| `src/lost/ghost.ts` | ghost slices (T1805, T1806): the slice 0.6 along w, one thin line per edge; sliding shows the side he moves toward, the held look one each side (in 0.15 s, out over 1 s); `GHOST_ALWAYS`, `GHOST_CREATURE`, `GHOST_FAR` (the slices at 1.2) |
| `src/lost/slant.ts` | the slant room (T1807): shapes slanted and round in w, their GLSL, `SlantGame`, the bot's path |
| `src/lost/paint.ts` | the living painting (T1808): 4D stroke anchors (`anchorOf`, GLSL `ANCHOR`), `carry`, `Trail`, `PaintGame`, the stroke pass `PAINT_FRAG`, three transitions `MODES` |
| `src/lost/render.ts` `score.ts` `main.ts` | the shared `Renderer`, `Synth` and `Sound` with the pilot's shader, sound mapping and page |

Data flow, each frame: `Input` -> `Intent` -> `Game.step` -> `Game.frame()` -> `LostRenderer.paint(frame)` and
`Score.step(frame)` -> `Synth`. Player 4D state: `Camera` (position, frame R F A, turn 0..1). Slice: rays
`pos + t (x R' + y U + z F)`, hidden axis `A'`.

| Room | Move | 4D fact (tested in `test/lost.test.ts`) |
|---|---|---|
| The cell | slide along w (Q E) | a wall across the cell ends at w 1.5: no way past in his slice, a way past through w |
| The fold | hold the look (R), slide along it | a 2 x 2 cell is a corridor 6 long along the axis he could not see |
| Two rooms | bearings | the same x y z on another w is another room; rock between them on that spot |
| The hall | leave its slice | the creature's cross-sections are 0, 2, 3, 10, 1, 0 pieces as w passes; heard before seen; it hunts only what its slice holds |
| The way out | all of them | no single slice holds a way out |

Reading w and the turn without numbers: strokes cut in every wall (`marks`: one more per unit of w, slanted the other
way for his mirror image), the colour of light or ink (kata cold, ana warm), lines of equal w that show only when the
slice holds w. Cues: a wall that glows is not there a step along the hidden axis; floor seams glow where he can slide.
Sound: fixed chord per room, all tones under 400 Hz; the creature's voice (two fixed low notes and breath) and its
footfalls are scaled by its distance along the hidden axis (`presGain`), so it is heard before any of it is seen.

### Victorian gothic looks and a 4D creature (T1791)
- Survey, look: Doré's London and Dante plates (black block, light as white line), Piranesi's Carceri and John Martin
  (vaults too large for the figure), Grimshaw's gaslit fog and moonlight, Pugin and the Sainte-Chapelle (painted, gilt
  Gothic Revival), Haeckel and the natural-history plate (a specimen drawn banded, labelled, calm).
- Survey, 4D bodies: ten Bosch (4D Toys, Miegakure) slices tetrahedral meshes of rigid bodies turned by bivectors;
  4D Miner slices mesh creatures; neither needs joints. Here the repo already ray-marches distance fields in a slice,
  so the body is a 4D skeleton of capsules: joints are points in x y z w, a pose is rotations in planes that hold w.
- Nothing is taken from Bloodborne or any game: mood and era only.

Gothic form (`level.ts`): every air box stands under a pointed vault, two arcs per span axis (x, z or w) of radius
`(1 + e) h` from the springing `ys`; ribs are slabs let down on odd z and odd w above the corbel. A vault that spans w
is a 4D fact: its crown comes down as he slides towards the hidden wall. All of it is above head height: the floor plan,
and so every path, is as it was. `LAMPS` are gas jets, points in 4D: one beside him in w is dim in his slice.

The creature (`creature.ts`), one animal, at first 24 joints, 23 bones (tapered 4D capsules, `BONES`, `RADII`):
- Skeleton: spine of two girdles, neck, head, beak, tail of two; six legs (knee, foot), three round each girdle, four
  of them with knees that bend in planes holding w; two arms (elbow, hand).
- Pose: `bend(a, b, la, lb, pole)` is two-bone IK in 4D with a pole vector, lengths exact; the body turns by the angle
  `phi` in the z-w plane; the head and beak follow `gaze`, the direction to him in 4D.
- Gait: duty 2/3, so four feet are always down (a 4D walker on a 3D floor needs four); each foot steps `STRIDE`.
- Behaviour: it walks its beat; when the hall holds him it turns through w into his slice and comes, arms reaching
  inside `GRASP`; it never leaves `ZONE`, so the gallery (z under `GALLERY_Z`) is safe: stand there, turn the slice.
- Slice: `sdCreature(p, J)` is the one field for the shader and for `Game.touch`; the pieces a slice holds are counted
  by a voxel flood fill (`test/pieces.ts`).

### The creature, made to frighten (T1793)
Bible: `~/drop/T1793/creature.md`; sources: `~/agent-work/research/2026-11-21/T1793/refs.md`. The T1791 animal, pushed:
- Skeleton: 60 joints, 59 bones. Added: tail of four, hooked beak, two mandibles, crest, three rib pairs, four dorsal
  spines (ana and kata by turns), three fingers a hand, a heart hung inside the trunk. `bone(a, b, l, rb, waist, kind)`
  builds `BONES`, `RADII`, `WAIST`, `KIND`; `rad(k, h)` is a bone's radius along it (thin shaft, thick ends).
- 4D horror: the heart is closed in 3D and open along w (a slice beside the trunk holds it bare); hands and shins
  stand in his slice with nothing joining them; the ring eye is whole on one slice only.
- Behaviour (`Creature.step`, `act`): surges and rests; one first sighting (`sight`: dead still for `SIGHT_T`); in his
  slice `wind`, `rush`, `settle`; it stoops its head to him; out of its slice it stands where it lost him, breathes,
  and feels for him along w with one hand. One-shots `breath`, `click`, `wet` (`score.ts`), all under 400 Hz.
- Cost: `inSlice(J, pos, a)` cuts the skeleton each frame: the bones his slice can hold, part by part with a sphere
  each, and the bones of the two slices beside it, moved into his. The shader marks, per ray, the bones whose tube it
  passes (a bit each, no arrays: Mesa makes an indexed local array an if-ladder) and marches only those between the
  first tube and the last; the haze of the slices beside is closed form. Hall, 1366x768, Iris Xe: 26 fps at scale 0.75
  before, 46 to 50 after.

### Severance: one 4D body, loose pieces in his slice (T1797)
Bible: `~/drop/T1797/creature.md`. The same 60 joints, as one connected 4D body whose mass is beside the slice it hunts in.
- Body: the trunk hangs `OFF` (0.7) from the root along its hidden side `s2`; the root's slice holds only what reaches
  back: two shins, two knees, both hands, skull, heart, a spine, the tail (`LEGS4`). Pieces by w offset from the root,
  at rest: -0.3: 1, -0.15: 7, 0: 10, 0.15: 11, 0.3: 10, 0.7: 3, 1.3: 2. `test/severance.test.ts` flood-fills the body in
  4D (every joint reached) and counts the slices.
- Field: `sdBone` is a capsule round in three directions and flat on its two hidden sides (|round|^4 + |hidden|^4 = r^4,
  inside a tube `FAT` r), so a limb leaving his slice is cut square. `sideOf(J)` gives the shader the hidden side.
- Material: black glass; the cut (normal along his hidden axis) glows in rings about the bone's axis, brighter where
  the body runs deep along w; ember where it goes on into ana, cold into kata. The old `sections` predictor is gone.
- Senses: it knows him wherever he is in its slice unless `walled` (rock on every slice within `REACH`); a wall of one
  slice it looks round. Lost, it finds him again only where its head points (`BLIND`) or within `FEEL`. It follows him
  north only through the door's own w (`DOOR_Z`, `DOOR_W`), as far as `DEN_Z`: the closed cell there does not save him.
- Cost: only bones thicker than 0.15 haze from the slices beside. Bench at 0.75, Gaslight: gallery 9.1 ms (was 13.9).

### Shards (T1801, T1802)
- Field: a bone is a five-faced prism of black glass (`POLY`, `FACE`), flat on its hidden sides, kinked and pointed past
  its joints: four convex pieces along it, every face a plane (`sdBone`, `bone` in the shader).
- Cost (T1802): the march no longer steps toward the creature. Per ray, each bone whose tube it passes is clipped by a
  prism round it (its largest radius, widened by `EDGE` a unit of distance for the silhouette), then the ray is clipped
  by the planes of its four pieces: the exact entry; the march of the walls stops there. `inSlice` keeps a bone only
  when that prism, also held by its hidden half-width, reaches his slice (`gap`). Hall at 0.75, Iris Xe: 36-37 fps
  (T1801) to 48-50.

### Undertow: one world, three treatments (T1799)
Sources: `~/agent-work/research/2026-11-21/T1799/refs.md`. The three T1791 looks are gone; the world is one.
- Two fields (`level.ts`, the shader writes the same): `air` is the rooms, and all the game reads; `seen` is what is
  drawn: `air`, the torn shell, the furniture. Nothing in `seen` stands where he can be (`test/undertow.test.ts`).
- Torn vault: above `tearY` the rock is a shell `TORN` thick, eaten by `hole`, a 4D noise, more toward the hall; the
  ribs stay as bones. `OVER` are openings only `seen` has.
- Wrong sky: a whorl on the sphere of 4D directions about `SC`, a centre off his slice: it reads his w and the w part
  of each ray, so it shifts as he slides and swings as he turns. It is the cold light, with a soft shadow through `air`.
- Mirror floor: a second, short march of `air` and the sky. Stone turns to faceted black glass toward the hall.
- Density by repetition, in distance from the walls: ringed shafts under every rib; along the long walls of the tall
  rooms a tomb chest, a weeper and two candles a bay, a pierced gallery parapet; blind tracery painted on the wall.
- Cost: rooms are culled by their bounds before their boxes are read; far from a wall the furniture is skipped.

Treatment (T1804, owner: "100% Tidewater"; the other two and the switch are gone): `tide`, a GLSL function of the hit `S`,
and the CSS `:root` block.
| Treatment | Edge, stroke | Palette, light | Type |
|---|---|---|---|
| Tidewater, painted | dabs anchored on the stone, sized by distance; no line | stepped cold values of the sky, warm only at flames | IM Fell italic |

```bash
node tools/lost-capture.mjs peek <dir> [views] | shots <dir> | evidence <dir> <prefix> [view] | slices <dir> | turn <dir> | video <dir> | fps [scale] | bench [scale] | live | steps <dir>
```
Query flags: `?room=0..4`, `?fps`, `?scale=`, `?manual` (frames driven by `lost.frame(dt)`).

### The slant room (T1807): sliding that moves the place
Owner, after the pilot: "it still feels like just changing the scenario". Every pilot wall is a box with flat ends in w,
so a slide swaps the scene at a threshold. This room (`?slant`, built to `dist/slant/`) is made only of shapes slanted or
round in w, so everything in his slice moves, grows or shrinks while he slides.
- Survey: Miegakure slices tilted and round 4D solids, so a step in w moves a cross-section a little, never swaps it;
  4D Toys' balls and shapes persist and shrink to a point as their centre leaves the slice; 4D Golf (CodeParade) plays
  on terrain shaped in w with a ball and flag that persist. Fit for a slice view with D1 controls: slanted walls, round
  pillars and one carried object (all read by the slide alone); 4D Golf's free turn of the slice does not (D1).
- Shapes (`src/lost/slant.ts`), each a true 4D distance (Lipschitz 1, zero on the surface; `test/slant.test.ts`):
  a wall leaning in x-w (half-space `x >= x0 + k w`, distance `(x0 + k w - x) / sqrt(1 + k^2)`, so its edge crosses his
  slice at `x0 + k w`, moving linearly); pillars round in x z w (`|(dx, dz, dw)| - r`: a disc of radius `sqrt(r^2 - dw^2)`
  in his slice, a point at `dw = r`); a pedestal the same; a screen less two bores, one leaning in x-w (`|x - k (w - w*)| - h`
  over `sqrt(1 + k^2)`), one straight: they meet only at `w*`. Bounded by `max` (intersection) and `min` (union).
- Field: `solid(p)` is subtracted from the room's air (`sair = min(air, solid)`); the shader gets the same shapes as GLSL
  through `Place` (`shader.ts`: `frag`, `ghostFrag`; the pilot's shaders are byte for byte as before), so the view, the
  ghosts, shadows and cues all see them. `flatW` drops the ribs and shafts on odd w (they pop); `light` adds the guide's halo
  and the lamp's flame.
- Collision: `shapes(p, true)` / `screen(p, true)` are the same shapes cut by his own slice (no w thickness): his body
  keeps BODY from the wall and pillars, and a 5 x 5 grid of it stays out of the screen; the cut and the 4D field hold the
  same rock at every w (tested), so what he sees is what stops him.
- Play (`World` in `game.ts`: rooms, `free`, `roomAt`, exit, no creature; `SlantGame`): a. the wall blocks his start w,
  sliding ana moves it aside; b. the ring is closed on every w where the wall is open, sliding kata shrinks the pillars to
  points; c. the lamp rides in his hand on his w (`lamp()`), the leaning bore walks along the screen as he slides, and
  lines up with the straight one on the guide's w; d. the guide is a point of light in 4D at the way out: wide and faint
  two units of w away, sharp and bright on its w.

```bash
node tools/lost-capture.mjs speek <dir> [views] | sshots <dir> | svideo <dir> | compare <dir> | sfps [scale]
```

### The living painting (T1808): one painting, repainted by the slide
The slant room as one oil painting he stands in (`?paint`, built to `dist/paint/`; Tidewater's pigments, ground and edge).
The strokes belong to the 4D surfaces, so a slide (Q/E) drags and repaints them; walking only changes the view.
- Survey: Meier 1996 (Disney) pins stroke particles to the surfaces and draws each as a 2D brush mark, which ends the
  "shower door" of screen-fixed strokes; image filters (Kuwahara, Kyprianidis' anisotropic one, stroke fields) hold in
  motion only where a surface flow carries them; the oil-paint skill seeds strokes in each plane's own pixels (Meier), one
  colour per stroke, relief from paint height. Painted films repaint between frames on the same support: Petrov smears wet
  paint on glass, Loving Vincent overpaints one canvas, so the old frame stays under the new. A 4D anchor adds what neither
  has: the stroke keeps its place through a slide, when the slice itself changes, and paint is born or dies only where a
  surface enters or leaves the slice.
- Where strokes live: on the 4D surface, in two coordinates of that surface that do not depend on his slice or his eye
  (`anchor(p, n)` in GLSL, `anchorOf` in TS, one id per surface): pillars and pedestal by meridian arc and height, floor
  and vault by (z, x), walls by a frame turned `LEAN` so strokes run down the form, the leaning wall by its own in-plane
  axis (the same value on every w). `carry(p, n, s)` is the same feature on the slice `w + s`.
- Two passes (`render.ts` `PaintPass`): the view pass (render scale) writes colour, anchor, depth and surface id, light
  glow and the slide state; the stroke pass (canvas size, `PAINT_FRAG`) lays three sizes of stroke on a grid of the anchor
  (size by depth octave), each one colour sampled at its centre, with bristle streaks, impasto relief and the warm ground
  in the gaps. Between them a stroke table (T1820): one view texel in `STRIDE` each way writes its colour, for each of the
  three sizes, to its stroke's slot in a `TABLE`-square hash, depth-tested so the texel nearest the stroke's centre wins;
  the stroke pass reads that one colour per stroke, so a stroke whose centre hides behind a shelf lip is not sliced into
  scan lines (it keeps the old per-pixel pick where the slot is empty or the winner lies off this surface). The colour it
  reads (T1821) is not the winner's alone but a weighted sum: a second pass (`SUM_VERT`, one texel in `SUM_STRIDE[k]` per
  size) adds each texel of the stroke on the winner's surface, weighted by nearness to the centre, so as he moves the colour
  slides with the texels that come and go instead of jumping when the winner changes; bristles under a pixel or two fade
  to their mean (a wall seen edge on). Lamp and guide are paint: lighter, thicker pigment, a ring of strokes round the flame. The ghost slices
  are drawn under the paint as chalk underdrawing (sanguine ana, pale blue kata).
- Born and dies: `Trail` keeps the w he stood on `SETTLE` (0.9 s) ago (`uWl`). A point whose surface was not on that
  slice is new: bare ground first, strokes laid broad to fine as its w ages, settled 0.9 s after the slide ends. A
  surface that left the slice takes its strokes with it. Three transitions on that same state (keys 1 2 3, `?t=1..3`):
  Wet Ground (ground then lay-in), Knife Drag (the mover's own strokes dragged over the bared canvas), Echo Strokes (a
  line where the mover's face stood at each step of w).
- Still at rest: the stroke pass has no clock, the frame's time is 0, `uWl` equals his w once settled; two frames a
  second apart are the same pixels (`pstill`). Walking moves the eye, never an anchor.

```bash
node tools/lost-capture.mjs ppeek <dir> [views] [t] | pcrop <dir> <view> [t] | pstills <dir> | pshots <dir> | pvideo <dir> | ptrans <dir> | pcompare <dir> | pstill | sfps 0.75 paint
node tools/lost-capture.mjs pdisc <dir> [prefix] [paint|pilot|slant] | pdiscvideo <dir>   # T1814, T1815: no circle where the stroke or dab size steps (a size keeps its seed and weight)
node tools/lost-capture.mjs partifacts <dir>   # T1818, T1820: each artifact class against its bound; ledge1..3 count 1-2 px slices under three shelf lips (`band`)
node tools/lost-capture.mjs pflicker <dir> [walk,turn,slide]   # T1821: flicker as he walks, turns, slides: % of pixels a frame whose colour no camera move explains (bounds); MASKS=1 marks them
node tools/lost-capture.mjs pflickervideo <dir> | pbench   # T1821: the evidence path at 60 frames a second; ms a frame at rest and sliding
node tools/lost-capture.mjs cdisc <dir> [prefix]   # T1817: no dark disc on the cell's far wall (a march step into the rock goes back to where the field crossed 0)
```

### Mechanic demos (T1826)
Seven small rooms, one per way to play with the slice (T1819), picked by `?m=<id>` (unknown or absent: the pilot as
before) and listed on `play/demos.html`. Plan: `~/agent-work/research/2026-11-23/T1826/plan.md`; lane rules:
`~/agent-work/briefs/T1826-common.md`. A demo is one file; no demo edits a shared file.

| File | Job |
|---|---|
| `src/lost/demos.ts` | `Demo` (id, name, what he does, D1 kept or bent, built, keys' words, `make`, `place`, bot `path`), `DEMOS`, `demo(id)`, `stub(...)`: the slant room saying "Not built yet." |
| `src/lost/demos/{stake,bowl,reach,cast,frame,shard,cut}.ts` | one `Demo` each; a stub until its ticket builds it |
| `src/lost/game.ts` | seams: `Intent.use` `Intent.alt` (F and G held, a touch button each), `Frame.m` (16 floats), `Frame.steps` (the ghost slices' steps along w) |
| `src/lost/shader.ts` `render.ts` | `Place.m`: `uniform vec4 uM[4]` before `solid` in the view and ghost shaders, fed from `Frame.m` |
| `test/shaders.test.ts` | the pilot's, the slant room's and the painted room's 8 shader strings, pinned by hash |
| `test/demos.test.ts` | the registry: 7 ids in order, shaders within 56000 bytes, a built demo's bot ends out in 30 s, never caught |

```bash
OUT=out/T<n> npm run build                                    # own build folder; <OUT>/play/demos.html from DEMOS
DIST=out/T<n>/play node tools/lost-capture.mjs demo <id> <dir>   # ms a frame at rest and along the path, then the first 15 s of the path to <dir>/<id>.mp4; exit 1 not out, an error, over 12 ms
DIST=out/T<n>/play node tools/lost-capture.mjs menu <dir> [id]   # demos.html and one demo page at 400..2560 px; exit 1 on a side scroll
tools/ship.sh ~/drop/T1829/play                                # the live page
```
Ship rule: the live page is built only from the committed HEAD, in a clean copy, one shipper at a time
(`/tmp/fourd-ship.lock`); `VERSION` holds the commit. `load` covers the pilot, `?slant`, `?paint` and every `?m=<id>`.
The house (T1850): `?house` (`&look=plain` for the plain look) opens `house(plain)` from `src/lost/house/index.ts`, live at `~/drop/T1850/play/?house`; `load` covers both looks.
- Link: https://darksaddlermachine.tail2ea32e.ts.net:8470/T1850/play/?house (he lands on the slip, looking up at the house).
- Keys: drag looks, W A S D walk, Q E slide along w, F drives or pulls the stake, hold R for the bowl (Q E tip it), 1 2 3 pick the painting's transition.
- Two looks, one dusk (T1860, `src/lost/house/look.ts`): `?house` the living painting, `?house&look=plain` the same tones without the strokes.
Its capture: `DIST=out/T<n>/play node tools/lost-capture.mjs walk <query> <dir> <tag> [mark]` films 15 s of the page's path from `marks[mark]`, stills `<tag>-1..3.png` at 0, 7, 14 s, ms a frame; exit 1 not out, an error, over 15.5 ms.

### The Well: a trailer (T2010)

A 86 s reveal trailer of a game that does not exist, run by the engine with no input: `dist/trailer/`. A stone
shaft of arcades and stairs (`src/lost/trailer/well.ts`, one 4D field for the tests and the eye); a timeline that
makes every frame a pure function of its time (`timeline.ts`: camera, w, the slice's turn of x into w, the bearers);
its own view (`shader.ts`) feeding the living painting's stroke passes (`render.ts`); the sound from the same
timeline through the Synth (`score.ts`). The twists are the field's own: a stair whose treads have each a span of w,
a bridge that shears with w, a second lantern on another w whose light is marched through 4D, stairs that climb
along w and only stand whole when the slice turns.
No one down (Amendment 1): flights on the four walls and under the landings (`OTHERWISE`, a `Steps` with its own
`up`), walkers each upright to his own gravity (`frameOf`).

- Live: `dist/trailer/` (Play). Film, headless and offline: `node tools/trailer.mjs film <dir>`, `tape <dir>`,
  `mux <dir> <out.mp4>`; stills: `still <dir> <seconds,...>`.
- Tests: `test/trailer.test.ts`.

## Run
```bash
npm test                       # 4D maths, sound mapping and an offline render, needs only node 24
npm i && npm run check         # tsc
npm run build                  # dist/ (the explainer) and dist/play/ (the pilot)
node tools/capture.mjs shots <dir> | video <dir> | fps | peek <dir> | sound
node tools/tape.mjs <dir>/tape.json out.wav   # the video's sound, rendered offline (nothing plays here)
```
Query flags: `?act=0..4`, `?fps`, `?scale=0.3..1`, `?manual` (frames driven by `fourd.frame(dt)`).
