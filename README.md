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
A second entry (`lost/`, `src/lost/`, built to `dist/play/`): a sealed place of five rooms, a 4D presence, three looks.
- Survey, movement: Miegakure swaps one seen axis with the fourth at a button and walks (ten Bosch: moving along an
  unseen axis hits walls you cannot see, so turn first); 4D Miner turns the view through w with the wheel and gives a
  compass; 4D Toys only shows slices. 4D Golf was not confirmed by the search (from memory: a free turn of the slice).
- So here: both moves, slide along the hidden axis (blind, the floor says where it is open) and turn the slice (see it).
- Survey, horror: Witch House angles, Beksinski's ochre haze and bone, Ito's line, Signalis' coarse raster and red:
  taken as palette, light and line, never as copies. The dread is geometric: it is beside you where you cannot look.

| File | Job |
|---|---|
| `src/lost/level.ts` | level data: air boxes in x y z w (the rock is the rest), rooms (line, start), `air`, `free`, `marks` |
| `src/lost/presence.ts` | the presence: a 4D ball with ten limbs, six along w; `sdPresence`, `tips`, `REACH`, `presGain` |
| `src/lost/game.ts` | rules, no DOM: `Intent` -> `Game.step` (walk, slide, turn, square, rooms, the hunt, gentle fail) -> `Frame` |
| `src/lost/bot.ts` | one scripted path per room: the tests walk it, the capture films it |
| `src/lost/shader.ts` | GLSL written from `BOXES` (one source for walls), `pres`, cues, the three looks |
| `src/lost/render.ts` `score.ts` `main.ts` | the shared `Renderer`, `Synth` and `Sound` with the pilot's shader, sound mapping and page |

Data flow, each frame: `Input` -> `Intent` -> `Game.step` -> `Game.frame()` -> `LostRenderer.paint(frame, look)` and
`Score.step(frame)` -> `Synth`. Player 4D state: `Camera` (position, frame R F A, turn 0..1). Slice: rays
`pos + t (x R' + y U + z F)`, hidden axis `A'`.

| Room | Move | 4D fact (tested in `test/lost.test.ts`) |
|---|---|---|
| The cell | slide along w (Q E) | a wall across the cell ends at w 1.5: no way past in his slice, a way past through w |
| The fold | turn the slice (R F, lever, wheel) | a 2 x 2 cell is a corridor 6 long along the axis he could not see |
| Two rooms | bearings | the same x y z on another w is another room; rock between them on that spot |
| The hall | leave its slice | its cross-sections are 0, 3, 1, 3, 0 bodies as w passes; heard before seen; it hunts only what its slice holds |
| The way out | all of them | no single slice holds a way out; half a turn through w brings him back mirrored |

Reading w and the turn without numbers: strokes cut in every wall (`marks`: one more per unit of w, slanted the other
way for his mirror image), the colour of light or ink (kata cold, ana warm), lines of equal w that show only when the
slice holds w. Cues: a wall that glows is not there a step along the hidden axis; floor seams glow where he can slide.
Looks (keys 1 2 3): Ossuary (lamp, ribbed bone stone, ember haze), Etching (hatching on paper, ink colour reads w),
Dead Signal (four tones, dither, 300-row raster, red alarm). Sound: fixed chord per room, all tones under 400 Hz, the
presence is two low tones and a sub rumble by its distance along the hidden axis, the bed thins as it nears.

```bash
node tools/lost-capture.mjs peek <dir> [views] | shots <dir> | video <dir> | fps | live
```
Query flags: `?room=0..4`, `?look=1..3`, `?fps`, `?scale=`, `?manual` (frames driven by `lost.frame(dt)`).

## Run
```bash
npm test                       # 4D maths, sound mapping and an offline render, needs only node 24
npm i && npm run check         # tsc
npm run build                  # dist/ (the explainer) and dist/play/ (the pilot)
node tools/capture.mjs shots <dir> | video <dir> | fps | peek <dir> | sound
node tools/tape.mjs <dir>/tape.json out.wav   # the video's sound, rendered offline (nothing plays here)
```
Query flags: `?act=0..4`, `?fps`, `?scale=0.3..1`, `?manual` (frames driven by `fourd.frame(dt)`).
