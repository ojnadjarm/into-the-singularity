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

Data flow, each frame: `Input` -> `Camera` (yaw, lift, move) -> `world.collide/advance` -> `Camera.basis()` ->
`Renderer.draw` (uniforms `uPos uR uU uF uA uVis`) -> fragment shader. `world.solid` mirrors the walls in `map`.

## Run
```bash
npm test                       # 4D maths, needs only node 24
npm i && npm run check         # tsc
npm run build                  # dist/
node tools/capture.mjs shots <dir> | video <dir> | fps | peek <dir>
```
Query flags: `?act=0..4`, `?fps`, `?scale=0.3..1`, `?manual` (frames driven by `fourd.frame(dt)`).
