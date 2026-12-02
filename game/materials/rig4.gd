class_name Rig4
extends Node3D
## The hall's light rig (pack/rig.json, from film/hall/rig.py) in pack coordinates: its lights, the lamps' flames,
## their glow, the dust in the shaft; air() is its lit haze.

const DUST := preload("res://materials/dust.gdshader")
const BEAM := preload("res://materials/beam.gdshader")
## A room shaft's light in the air, as haze and as strokes (the strokes take what the haze gives up).
const HAZE_SHARE := 0.9
const STROKES := 0.075
## Lights of these names keep their shadow; the lamps' cages cast none here.
const SHADOWED := ["beam", "shaft", "moon", "rake", "wall"]
## Turns a slide's shadow redraws take, one a frame: one each SHADOWED light, the last his lamp's (share).
const TURNS := 6
## An area light's watts as a spot's: it sends all its light one way.
const AREA := PI
## A fitting stands along y: pack up is z.
const _UP := Basis(Vector3.RIGHT, PI / 2.0)
## m past which a lamp of 1 W lights nothing, by the root of its watts (a spot: twice that); each m of it costs
## frame time over all it covers (31 lamps: 9 ms at 0.9, 2 ms at 0.45; 0.35 another 0.8 ms, the tail it cuts under the
## grade's black but 0.1 % of the hall's pixels, T2169).
const REACH := 0.35
## Lamp omnis light what moves only this near the camera, fading out past it.
const NEAR := 12.0
## Not built: his own lamp is the player's (Look4.lamp); the two area lights stay under the grade's black; the rim
## lights only the bearer's cloak.
const SKIPPED := ["own", "sky", "back", "rim"]
const MOTES := 1400
## m across a flame's glow.
const HALO := 0.8
## Godot's fog energy for a unit of the film's haze factor: matched on the approved still's shaft.
const HAZE := 0.23

var data: Dictionary
## Shadows off: the bench's cost line.
var shadows := true

func _init(path := "res://pack/rig.json") -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string(path))

func _ready() -> void:
	for l: Dictionary in data.lights:
		if l.name not in SKIPPED:
			add_child(light(l))
	add_child(_flames())
	add_child(_cages())
	add_child(_halos())
	add_child(_dust())

## A rig light as a Godot light, seen whole from every w.
func light(l: Dictionary) -> Light3D:
	var energy := Light4.energy_of(l.watts)
	var out: Light3D
	if l.kind == "point":
		var o := OmniLight3D.new()
		o.omni_range = REACH * sqrt(l.watts)
		o.omni_attenuation = 2.0
		# what moves: the still stone has their light baked in (Loft4.BAKED)
		o.light_cull_mask = 1
		o.distance_fade_enabled = true
		o.distance_fade_begin = NEAR
		o.distance_fade_length = Loft4.FADE * 2.0
		out = o
	else:
		var s := SpotLight3D.new()
		var way := _v(l.way)
		var area: bool = l.kind == "area"
		s.spot_angle = 80.0 if area else rad_to_deg(l.cone) / 2.0
		# Godot's edge 1 - rim^e meets Blender's blend half way out
		s.spot_angle_attenuation = 1.0 if area else minf(-log(1.0 - minf(smoothstep(0.0, 1.0, 0.5 / l.blend), 0.996)) / log(2.0), 8.0)
		s.spot_attenuation = 2.0
		s.spot_range = minf(2.0 * REACH * sqrt(l.watts), 400.0)
		s.basis = Basis.looking_at(way, Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.UP)
		if area:
			energy *= AREA
		out = s
	out.name = l.name
	out.position = _v(l.pos)
	out.light_color = Look4.shown(Color(l.color[0], l.color[1], l.color[2]))
	out.light_volumetric_fog_energy = l.haze * HAZE
	out.shadow_enabled = shadows and l.name in SHADOWED
	if not l.only.is_empty():
		out.light_cull_mask = 0
		for m in l.only:
			out.light_cull_mask |= Look4.LAYER[m]
	var l4 := Light4.new(0.0, energy, INF)
	if out.shadow_enabled:
		l4.every = TURNS
		l4.turn = SHADOWED.find(l.name)
	out.add_child(l4)
	if l.haze > 0.0 and out is SpotLight3D:
		var a: Dictionary = data.air
		var top := out.position.distance_to(_v(a.breach))
		out.add_child(beam(out, energy, top * 0.8, top + 1.15 * _v(a.breach).distance_to(_v(a.shaft_at)), a.shaft_r / top, 0.18 * STROKES, 30.0, 0.0))
	return out

## The painted card (beam.gdshader) of a spot's shaft of that energy, from from to to m down its axis, spread wide a
## m of it, rays strokes across, thinning toward the light under reach m.
static func beam(light: SpotLight3D, energy: float, from: float, to: float, spread: float, gain: float, rays := 16.0, reach := 3.0) -> MeshInstance3D:
	var v := PackedVector3Array()
	for d in [from, to]:
		v.append(Vector3(-d * spread, 0, -d))
		v.append(Vector3(d * spread, 0, -d))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 2, 1, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = AABB(Vector3(-to * spread, -to * spread, -to), Vector3(2.0 * to * spread, 2.0 * to * spread, to - from))
	var mat := ShaderMaterial.new()
	mat.shader = BEAM
	mat.set_shader_parameter("spread", spread)
	mat.set_shader_parameter("gain", gain)
	var c := light.light_color.srgb_to_linear() * energy
	mat.set_shader_parameter("light", Vector3(c.r, c.g, c.b))
	mat.set_shader_parameter("decay", light.spot_attenuation)
	mat.set_shader_parameter("rays", rays)
	mat.set_shader_parameter("reach", reach)
	mesh.surface_set_material(0, mat)
	var out := MeshInstance3D.new()
	out.name = "beam"
	out.mesh = mesh
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out

## His lamp takes the last turn: a slide redraws one shadow a frame.
static func share(lamp: Light4) -> void:
	lamp.every = TURNS
	lamp.turn = TURNS - 1

## The world's haze in env, lit only by the lights that light the air.
func air(env: Environment) -> void:
	var a: Dictionary = data.air
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = a.haze
	env.volumetric_fog_albedo = Look4.shown(Color(a.haze_color[0], a.haze_color[1], a.haze_color[2]))
	env.volumetric_fog_anisotropy = a.anisotropy
	env.volumetric_fog_length = 64.0
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_gi_inject = 0.0

func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

func _flames() -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Lantern4.flame_mesh()
	mm.instance_count = data.flames.size()
	for i in data.flames.size():
		mm.set_instance_transform(i, Transform3D(_UP, _v(data.flames[i]) + Vector3(0, 0, Lantern4.FOOT)))
	var out := MultiMeshInstance3D.new()
	out.name = "flames"
	out.multimesh = mm
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out

## Each flame's cage lantern on its chain.
func _cages() -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Lantern4.cage_mesh()
	mm.instance_count = data.flames.size()
	for i in data.flames.size():
		mm.set_instance_transform(i, Transform3D(_UP, _v(data.flames[i])))
	var out := MultiMeshInstance3D.new()
	out.name = "cages"
	out.multimesh = mm
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out

## Each flame's glow as a soft disc facing the eye (the environment's glow costs 3.7 ms a frame).
func _halos() -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Lantern4.halo_mesh(HALO)
	mm.instance_count = data.flames.size()
	for i in data.flames.size():
		mm.set_instance_transform(i, Transform3D(Basis(), _v(data.flames[i])))
	var out := MultiMeshInstance3D.new()
	out.name = "halos"
	out.multimesh = mm
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out

## Motes about the shaft's axis, from the breach down to where it lands.
func _dust() -> MultiMeshInstance3D:
	var a: Dictionary = data.air
	var top := _v(a.breach)
	var axis := _v(a.shaft_at) - top
	var side := axis.cross(Vector3.RIGHT).normalized()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2155
	var quad := QuadMesh.new()
	quad.size = Vector2(0.03, 0.03)
	var mat := ShaderMaterial.new()
	mat.shader = DUST
	mat.set_shader_parameter("tint", Look4.shown(Color(1.0, 0.7, 0.42)))
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = MOTES
	for i in MOTES:
		var r: float = a.dust_r * sqrt(rng.randf())
		var p := top + axis * rng.randf_range(0.0, 1.15) + (side * r).rotated(axis.normalized(), rng.randf() * TAU)
		mm.set_instance_transform(i, Transform3D(Basis(), p))
	var out := MultiMeshInstance3D.new()
	out.name = "dust"
	out.multimesh = mm
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out
