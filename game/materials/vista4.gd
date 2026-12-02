class_name Vista4
extends MeshInstance3D
## The far view (T2232; b unless FOURD_VISTA=a|c|none; b's mist in the painted sky about it on every side, T2239): the void's far pieces of the Well raised
## out of the dark, a: under the Well's mouth, a breach of cold light, b: against veils of mist, c: about a pillar of light with a stair fanned round
## it (one mesh, materials/vista.gdshader, in pack coordinates about the room's start), each tread at its own w.

const SHADER := preload("res://materials/vista.gdshader")
const LIGHT := preload("res://materials/vista_light.gdshader")
## Linear colours; alpha: how much a face glows.
const STONE := Color(0.2, 0.215, 0.25, 0.0)
const STEP := Color(0.3, 0.31, 0.33, 0.0)
const IRON := Color(0.06, 0.06, 0.07, 0.0)
const FLAME := Color(1.0, 0.75, 0.45, 1.0)
const BOX := [0, 2, 6, 0, 6, 4, 1, 3, 7, 1, 7, 5, 0, 1, 5, 0, 5, 4, 2, 3, 7, 2, 7, 6, 0, 1, 3, 0, 3, 2, 4, 5, 7, 4, 7, 6]
## A direction's sky: the far stone's lift, the glow from below, the mist, the Well's mouth (its middle and radius by its
## height, pack; its light).
const DIRECTIONS := {
	"a": {"lift": 30.0, "deep": 0.03, "mist": Vector3(0.0, 0.0, 0.0), "mouth": Vector4(0.2, 0.9, 0.24, 0.2)},
	"b": {"lift": 17.0, "deep": 0.0, "mist": Vector3(0.0, 0.0, 0.0), "sky": 0.34},
	"c": {"lift": 20.0, "deep": 0.015, "mist": Vector3(0.0, 0.0, 0.0), "pillar": true},
}
## The pillar's stair: the pillar's light and the m it halves in, light from below and above, a lamp's and its pool (m),
## the air and its m.
const STAIR := {"key": Vector3(9.0, 6.2, 3.0), "below": Vector3(0.012, 0.016, 0.05), "above": Vector3(0.01, 0.012, 0.03), "warm": Vector3(1.6, 0.75, 0.25),
	"pool": 12.0, "air": Vector3(0.004, 0.003, 0.01), "air_m": 1100.0}
const REACH := 150.0
## The pillar's axis from the room (pack xy).
const AXIS := Vector2(220.0, 600.0)
## m across half the pillar; a tread: m from the axis to its inner end, its length.
const PILLAR := 46.0
const INNER := 62.0
const TREAD := 120.0

static var mode := OS.get_environment("FOURD_VISTA").to_lower() if OS.has_environment("FOURD_VISTA") else "b"

## A place's faces, about its own middle, z up: boxes; its lamp.
class Part:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()
	var lamp := Vector3.ZERO
	var base := Transform3D()
	var rng := RandomNumberGenerator.new()

	func box(at: Vector3, size: Vector3, col: Color, turn := Basis()) -> void:
		var t := base * Transform3D(turn, at)
		var n := v.size()
		for k in 8:
			v.append(t * ((Vector3(k & 1, k >> 1 & 1, k >> 2) - Vector3(0.5, 0.5, 0.5)) * size))
			c.append(col)
		for f: int in BOX:
			i.append(n + f)

	## n steps up +x from at, the last loose of them drifting off.
	func flight(at: Transform3D, n: int, wide: float, loose := 0) -> void:
		for k in n:
			var s := at * Transform3D(Basis(), Vector3(k * 1.3, 0, k * 0.75))
			var j := k - (n - loose) + 1
			if j > 0:
				s = s * Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.25, 0.25), rng.randf_range(-0.25, 0.25)) * j),
					Vector3(j * 0.6, rng.randf_range(-0.5, 0.5) * j, j * 0.5))
			box(s.origin, Vector3(1.5, wide, 0.75), STEP, s.basis)

	## A lantern on its chain from at down, lit: the place's lamp.
	func lantern(at: Vector3, chain: float) -> void:
		box(at + Vector3(0, 0, -chain * 0.5), Vector3(0.12, 0.12, chain), IRON)
		box(at + Vector3(0, 0, -chain - 0.45), Vector3(0.7, 0.7, 0.9), FLAME)
		lamp = at + Vector3(0, 0, -chain - 0.45)

## Stairs every way up: off a landing a flight up, one hung under it, one on its side, one turned from a second landing.
static func stairs() -> Part:
	var p := Part.new()
	p.rng.seed = 2232
	p.box(Vector3.ZERO, Vector3(9, 9, 1.2), STONE)
	for x in [-3.6, 3.6]:
		for y in [-3.6, 3.6]:
			p.box(Vector3(x, y, -3.5), Vector3(1.1, 1.1, 6), STONE)
	p.flight(Transform3D(Basis(), Vector3(5.2, 0, 0.4)), 13, 6.0, 3)
	p.flight(Transform3D(Basis(Vector3(0, 1, 0), PI), Vector3(-5.2, 0, -0.4)), 12, 6.0, 4)
	p.flight(Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0) * Basis(Vector3(0, 0, 1), -PI / 2.0), Vector3(0, -5.2, 0)), 11, 5.0, 3)
	p.box(Vector3(22, 0, 9.6), Vector3(8, 8, 1.1), STONE)
	p.flight(Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0) * Basis(Vector3(1, 0, 0), -PI / 2.0), Vector3(22, 4.6, 10)), 9, 5.0, 4)
	p.box(Vector3(3.6, 3.6, 2.6), Vector3(0.3, 0.3, 4.2), IRON)
	p.box(Vector3(3.0, 3.6, 4.6), Vector3(1.5, 0.2, 0.2), IRON)
	p.lantern(Vector3(2.4, 3.6, 4.6), 1.0)
	return p

## The pillar's stair: [part (0 stairs every way up, 1 a tread), where, its w, half its thickness along w]: treads fanned
## about the pillar, a place hung off every 14th; the lit arc climbs with w.
static func layout() -> Array:
	var out := []
	for k in 420:
		var a := 0.085 * k
		var out_ := Vector3(cos(a), sin(a), 0)
		var at := Vector3(AXIS.x, AXIS.y, (k - 210) * 3.7)
		var w := -3.5 + 0.02 * k
		out.append([1, Transform3D(Basis(out_, Vector3(-sin(a), cos(a), 0), Vector3(0, 0, 1)), at + out_ * (INNER + TREAD * 0.5)), w, 2.2])
		if k % 14 == 7:
			var turn := Basis(Vector3(0, 0, 1), a) * Basis.from_euler(Vector3(k * 1.3, k * 0.7, 0))
			out.append([0, Transform3D(turn.scaled(Vector3.ONE * 3.6), at + out_ * (INNER + TREAD + 46.0)), w, 2.2])
	return out

## The direction dir on env's void; c: its pillar and stair about at (pack) under stage. Nothing for no direction.
static func hang(stage: Node3D, env: Environment, at: Vector3, dir := mode) -> void:
	if not DIRECTIONS.has(dir) or env.sky == null:
		return
	var d: Dictionary = DIRECTIONS[dir]
	var sky := env.sky.sky_material as ShaderMaterial
	for k in ["lift", "deep", "mist"]:
		sky.set_shader_parameter(k, d[k])
	if d.has("mouth"):
		var m: Vector4 = d.mouth
		var mid := Pack4.TO_GODOT * Vector3(m.x, m.y, 0.0)
		sky.set_shader_parameter("mouth", Vector4(mid.x, mid.z, m.z, m.w))
	if d.has("sky") and not Void4.painted().is_empty():
		sky.set_shader_parameter("dome", Void4.painted()[0])
		sky.set_shader_parameter("dome_under", Void4.painted()[1])
		sky.set_shader_parameter("dome_level", d.sky)
		for k: String in Void4.veils():
			sky.set_shader_parameter(k, Void4.veils()[k])
		sky.set_shader_parameter("hub", Pack4.TO_GODOT * at)
		Void4.deepen(sky)
	if not d.has("pillar"):
		return
	var tread := Part.new()
	tread.box(Vector3.ZERO, Vector3(TREAD, 17.0, 3.0), STONE)
	var all: Array[Part] = [stairs(), tread]
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var mid := PackedColorArray()
	var lamps := PackedColorArray()
	var idx := PackedInt32Array()
	for place in layout():
		var p: Part = all[place[0]]
		var t: Transform3D = place[1]
		var n := v.size()
		v.append_array(t * p.v)
		c.append_array(p.c)
		for i in p.i:
			idx.append(n + i)
		var k := p.v.size()
		var fill2 := PackedVector2Array()
		fill2.resize(k)
		fill2.fill(Vector2(place[2], place[3]))
		uv.append_array(fill2)
		var fill := PackedColorArray()
		fill.resize(k)
		fill.fill(Color(t.origin.x, t.origin.y, t.origin.z, 0.0))
		mid.append_array(fill)
		var l := t * p.lamp
		fill.fill(Color(l.x, l.y, l.z, 0.0 if p.lamp == Vector3.ZERO else t.basis.get_scale().x))
		lamps.append_array(fill)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_CUSTOM0] = mid.to_byte_array().to_float32_array()
	arrays[Mesh.ARRAY_CUSTOM1] = lamps.to_byte_array().to_float32_array()
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	mesh.custom_aabb = AABB(Vector3.ONE * -1400.0, Vector3.ONE * 2800.0)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	for k in STAIR:
		mat.set_shader_parameter(k, STAIR[k])
	var axis := Pack4.TO_GODOT * (at + Vector3(AXIS.x, AXIS.y, 0))
	mat.set_shader_parameter("column", Vector4(axis.x, axis.y, axis.z, REACH))
	mesh.surface_set_material(0, mat)
	var out := Vista4.new()
	out.name = "vista"
	out.mesh = mesh
	out.position = at
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(out)
	var cyl := CylinderMesh.new()
	cyl.top_radius = PILLAR
	cyl.bottom_radius = PILLAR
	cyl.height = 3000.0
	cyl.radial_segments = 32
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	var glow := ShaderMaterial.new()
	glow.shader = LIGHT
	glow.set_shader_parameter("light", (STAIR.key as Vector3) * 0.45)
	cyl.material = glow
	var pillar := MeshInstance3D.new()
	pillar.mesh = cyl
	pillar.basis = Basis(Vector3.RIGHT, PI / 2.0)
	pillar.position = Vector3(AXIS.x, AXIS.y, 0)
	pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.add_child(pillar)
