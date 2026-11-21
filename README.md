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

## Run
```bash
npm test                       # 4D maths, sound mapping and an offline render, needs only node 24
npm i && npm run check         # tsc
npm run build                  # dist/
node tools/capture.mjs shots <dir> | video <dir> | fps | peek <dir> | sound
node tools/tape.mjs <dir>/tape.json out.wav   # the video's sound, rendered offline (nothing plays here)
```
Query flags: `?act=0..4`, `?fps`, `?scale=0.3..1`, `?manual` (frames driven by `fourd.frame(dt)`).
