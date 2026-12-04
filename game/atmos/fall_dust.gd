class_name FallDust
extends RefCounted
## T2309: what drifts in a room's air is dust on the fall (fall_dust.gdshader): one stream toward the great hole over
## the whole walk, slow and red by its depth; a mood sets its tint, count (by the tier), gain, flicker and least size.

const SHADER := preload("res://atmos/fall_dust.gdshader")
## Specks per mood mote, by tier (LensPass.tier).
const PER := {"low": 1, "medium": 3, "high": 5}
const SEED := 2309

## The mood m's dust: one mesh, its specks' seeds from SEED (the same seed, the same frame).
static func dress(m: Dictionary) -> MeshInstance3D:
	var d: Dictionary = m.motes
	var mesh := specks(int(d.n) * int(PER.get(LensPass.tier, 3)))
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("tint", Look4.shown(d.tint))
	mat.set_shader_parameter("gain", d.gain)
	mat.set_shader_parameter("flicker", d.flicker)
	mat.set_shader_parameter("px", d.px)
	mesh.surface_set_material(0, mat)
	var out := MeshInstance3D.new()
	out.name = "drift"
	out.mesh = mesh
	out.custom_aabb = AABB(Vector3.ONE * -1e4, Vector3.ONE * 2e4)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out

## n quads, each its seed (0..1 cube) at its four corners, UV the corner.
static func specks(n: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	var tris := PackedInt32Array()
	for i in n:
		var p := Vector3(rng.randf(), rng.randf(), rng.randf())
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			at.append(p)
			uv.append(c)
		tris.append_array([4 * i, 4 * i + 1, 4 * i + 2, 4 * i, 4 * i + 2, 4 * i + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = tris
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
