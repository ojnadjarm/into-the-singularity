class_name Stir4
extends Node3D
## World motion (T2308), a room's stage's child (pack coordinates): fragments adrift, chains that sway, grit shed from edges, all moved by their shaders alone;
## flames whose light breathes. A room opts in by data: its own stirs() or Stirs.ROOMS; scatter() finds the places in its Space4.

const FLOAT := preload("res://anim/float.gdshader")
const HANG := preload("res://anim/hang.gdshader")
const GRIT := preload("res://anim/grit.gdshader")
## The longest chain; a link's length, width and iron.
const CHAIN := 4.0
const LINK := Vector3(0.09, 0.046, 0.011)
## Grains an edge sheds a metre.
const GRAINS := 40
## How far a flame's light breathes each way.
const BREATH := 0.07

var _flames: Array[Light4] = []
var _found := false

## A room's motion: its own stirs(), or Stirs.ROOMS' for its id, scattered.
static func of(room: Room4) -> Array:
	if room.has_method("stirs"):
		return room.call("stirs")
	var id := "chamber" if room.id == "" else room.id
	return scatter(room, Stirs.ROOMS[id]) if Stirs.ROOMS.has(id) else []

## items: {kind: "float", at, size: Vector3, w, reach} | {kind: "chain", at (its top), length, w, reach} | {kind: "grit", from, to, fall, w, reach}.
func _init(items: Array = []) -> void:
	name = "Stir4"
	if not Look4.rendered:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 2308
	var floats := items.filter(func(i: Dictionary) -> bool: return i.kind == "float")
	var chains := items.filter(func(i: Dictionary) -> bool: return i.kind == "chain")
	var grits := items.filter(func(i: Dictionary) -> bool: return i.kind == "grit")
	if floats.size():
		var mm := _many(rock(), FLOAT, floats.size())
		mm.multimesh.mesh.surface_get_material(0).set_shader_parameter("tint", Look4.shown(Look4.RENDER_MATERIALS.stone.color))
		for k in floats.size():
			var f: Dictionary = floats[k]
			var turn := Basis(Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5).normalized(), rng.randf() * TAU)
			mm.multimesh.set_instance_transform(k, Transform3D(turn.scaled_local(f.size), f.at))
			mm.multimesh.set_instance_custom_data(k, Color(f.w, f.reach, rng.randf(), rng.randf_range(0.03, 0.12) * (1.0 if rng.randf() > 0.5 else -1.0)))
		add_child(mm)
	if chains.size():
		var mm := _many(chain(), HANG, chains.size())
		for k in chains.size():
			var c: Dictionary = chains[k]
			# the mesh hangs down its -y: pack down is -z
			mm.multimesh.set_instance_transform(k, Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, rng.randf() * TAU), c.at))
			mm.multimesh.set_instance_custom_data(k, Color(c.w, c.reach, rng.randf(), minf(c.length, CHAIN)))
		add_child(mm)
	if grits.size():
		var at: Array[Transform3D] = []
		var data: Array[Color] = []
		for g in grits:
			for k in maxi(4, roundi(GRAINS * (g.to as Vector3).distance_to(g.from))):
				var p: Vector3 = (g.from as Vector3).lerp(g.to, rng.randf()) + Vector3(rng.randf() - 0.5, rng.randf() - 0.5, 0.0) * 0.08
				at.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.01), p))
				data.append(Color(g.w, g.reach, rng.randf(), g.fall))
		var quad := QuadMesh.new()
		var mm := _many(quad, GRIT, at.size())
		for k in at.size():
			mm.multimesh.set_instance_transform(k, at[k])
			mm.multimesh.set_instance_custom_data(k, data[k])
		add_child(mm)

func _process(_delta: float) -> void:
	if not _found:
		_found = true
		for n in get_parent().find_children("*", "Lantern4", true, false):
			for l in n.get_parent().get_children():
				if l is Light4:
					_flames.append(l)
	# a flame's light breathes with it: slow, never the same twice
	var t := Time.get_ticks_msec() / 1000.0
	for k in _flames.size():
		var l := _flames[k]
		var own := k * 2.39
		var breath := 0.5 * sin(t * 1.7 + own) + 0.3 * sin(t * 4.3 + own * 1.7) + 0.2 * sin(t * 9.1 + own * 0.6)
		(l.get_parent() as Light3D).light_energy = l.energy * Light4.gain(l.w - Loft4.w, l.reach) * (1.0 + BREATH * breath)

## n of a mesh under a shader, moved by it: no shadow of theirs is drawn again.
func _many(mesh: Mesh, shader: Shader, n: int) -> MultiMeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for k in Look4.STONE_MAPS:
		mat.set_shader_parameter(k, Look4.STONE_MAPS[k])
	mesh.surface_set_material(0, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = n
	var out := MultiMeshInstance3D.new()
	out.multimesh = mm
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.extra_cull_margin = CHAIN
	return out

## A broken stone a metre across: a ball of twenty faces cut finer twice, its points pushed in and out by their place, flat faced.
static func rock() -> ArrayMesh:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var v := [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)].map(func(p: Vector3) -> Vector3: return p.normalized())
	var tris: Array = []
	for f in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6],
			[3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]:
		tris.append([v[f[0]], v[f[1]], v[f[2]]])
	for pass_ in 2:
		var finer: Array = []
		for f in tris:
			var ab: Vector3 = (f[0] + f[1]).normalized()
			var bc: Vector3 = (f[1] + f[2]).normalized()
			var ca: Vector3 = (f[2] + f[0]).normalized()
			finer.append_array([[f[0], ab, ca], [f[1], bc, ab], [f[2], ca, bc], [ab, bc, ca]])
		tris = finer
	var at := PackedVector3Array()
	var normals := PackedVector3Array()
	# broken faces: the ball cut by a few planes, then roughened
	var cuts := [Vector4(0.6, 0.7, 0.4, 0.62), Vector4(-0.8, 0.2, 0.55, 0.55), Vector4(0.1, -0.9, 0.4, 0.7), Vector4(0.3, 0.2, -0.93, 0.5), Vector4(-0.5, -0.5, -0.7, 0.75)]
	var shape := func(p: Vector3) -> Vector3:
		var r := 1.0
		for c in cuts:
			var along := p.dot(Vector3(c.x, c.y, c.z).normalized())
			if along > 0.0:
				r = minf(r, c.w / along)
		var rough := 0.06 * sin(p.x * 9.0 + p.y * 5.0) * sin(p.z * 8.0 - p.y * 6.0) + 0.04 * sin(p.x * 21.0) * sin(p.y * 17.0 + p.z * 13.0)
		return p * (r + rough) * 0.5
	for f in tris:
		var a: Vector3 = shape.call(f[0])
		var b: Vector3 = shape.call(f[1])
		var c: Vector3 = shape.call(f[2])
		var n := (b - a).cross(c - a).normalized()
		for p in [a, c, b]:
			at.append(p)
			normals.append(n)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_NORMAL] = normals
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m

## CHAIN m of oval links down -y from the origin, each turned a quarter from the last, and the piece at its foot (UV.x 1): a ring and an open hook.
static func chain() -> ArrayMesh:
	var s := Lantern4.Iron.new()
	var pitch := LINK.x - 2.0 * LINK.z
	for k in ceili(CHAIN / pitch):
		var side := (Vector3.RIGHT if k % 2 == 0 else Vector3.BACK) * (LINK.y - LINK.z) / 2.0
		var top := Vector3(0, -pitch * k, 0)
		var low := top + Vector3(0, -LINK.x, 0)
		s.rod(top - side, low - side, LINK.z)
		s.rod(top + side, low + side, LINK.z)
		s.rod(top - side, top + side, LINK.z)
		s.rod(low - side, low + side, LINK.z)
	var links := s.v.size()
	s.hoop(-0.045, 0.045, 0.012, 10)
	var hook := [Vector3(0, -0.045, 0.045), Vector3(0, -0.16, 0.05), Vector3(0, -0.24, 0.02), Vector3(0, -0.27, -0.05), Vector3(0, -0.22, -0.11), Vector3(0, -0.15, -0.1)]
	for k in hook.size() - 1:
		s.rod(hook[k], hook[k + 1], 0.016 - 0.002 * k)
	var uv := PackedVector2Array()
	uv.resize(s.v.size())
	for k in s.v.size():
		uv[k] = Vector2(1.0 if k >= links else 0.0, 0.0)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = s.v
	arrays[Mesh.ARRAY_NORMAL] = s.n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m

## Places for a room's motion, found in its Space4 about his start at his w (want: seed, span m about him, chains, grit, floats: how many of each at most):
## all in sight of where he comes in: a chain under a ceiling with room to hang, grit at a floor's or a ceiling's broken edge, fragments adrift where there is neither floor nor ceiling.
static func scatter(room: Room4, want: Dictionary) -> Array:
	var s := room.space()
	var rng := RandomNumberGenerator.new()
	rng.seed = want.get("seed", 1)
	var span: float = want.get("span", 8.0)
	var w := room.start.w
	var out: Array = []
	var got := {"chain": 0, "grit": 0, "float": 0}
	var most := {"chain": want.get("chains", 0), "grit": want.get("grit", 0), "float": want.get("floats", 0)}
	var taken: Array[Vector3] = []
	var eye := Vector3(room.start.x, room.start.y, room.start.z + 1.6)
	for attempt in 1500:
		if got.chain >= most.chain and got.grit >= most.grit and got.float >= most.float:
			break
		var p := Vector3(room.start.x + rng.randf_range(-span, span), room.start.y + rng.randf_range(-span, span), room.start.z + 1.3)
		if s.solid(Vector4(p.x, p.y, p.z, w)) or not _sees(s, eye, p, w):
			continue
		var low := _meets(s, p, w, -1.0, 30.0)
		var high := _meets(s, p, w, 1.0, 14.0)
		if is_inf(low) and is_inf(high):
			var at := p + Vector3(0, 0, rng.randf_range(-5.0, 6.0))
			if got.float < most.float and _clear(s, at, w, 1.0) and _sees(s, eye, at, w):
				var size := rng.randf_range(0.12, 0.7) * (2.2 if rng.randf() > 0.85 else 1.0)
				out.append({"kind": "float", "at": at, "size": Vector3(size, size * rng.randf_range(0.35, 0.9), size * rng.randf_range(0.5, 1.0)),
					"w": w + rng.randf_range(-0.8, 0.8), "reach": rng.randf_range(1.0, 2.2)})
				got.float += 1
			continue
		if not is_inf(high) and not is_inf(low) and high - low > 3.0 and got.chain < most.chain and taken.all(func(q: Vector3) -> bool: return q.distance_to(p) > 1.5):
			out.append({"kind": "chain", "at": Vector3(p.x, p.y, high), "length": minf(rng.randf_range(0.8, 2.4), high - low - 2.3), "w": w, "reach": 1.5})
			taken.append(p)
			got.chain += 1
			continue
		if got.grit >= most.grit:
			continue
		for d in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN]:
			var q: Vector3 = p + d * 0.4
			var side: Vector3 = d.cross(Vector3.BACK) * rng.randf_range(0.3, 0.8)
			if s.solid(Vector4(q.x, q.y, q.z, w)):
				continue
			# the ceiling ends here: its edge sheds down to the floor; or the floor does: down into the drop
			var edge := INF
			var fall := 0.0
			if not is_inf(high) and not is_inf(low) and is_inf(_meets(s, q, w, 1.0, 14.0)):
				edge = high
				fall = high - low
			elif not is_inf(low) and (is_inf(_meets(s, q, w, -1.0, 30.0)) or _meets(s, q, w, -1.0, 30.0) < low - 2.0):
				edge = low
				fall = minf(8.0, low - _meets(s, q, w, -1.0, 8.0)) if not is_inf(_meets(s, q, w, -1.0, 8.0)) else 8.0
			if not is_inf(edge):
				var mid: Vector3 = Vector3(p.x, p.y, edge) + d * 0.25
				out.append({"kind": "grit", "from": mid - side, "to": mid + side, "fall": fall, "w": w, "reach": 1.2})
				got.grit += 1
				break
	return out

## The height at which the way up (1) or down (-1) from p first meets stone within far m, or INF.
static func _meets(s: Space4, p: Vector3, w: float, way: float, far: float) -> float:
	var z := p.z
	while absf(z - p.z) < far:
		z += way * 0.1
		if s.solid(Vector4(p.x, p.y, z, w)):
			return z - way * 0.1 if way > 0.0 else z + 0.1
	return INF

## No stone between a and b: what he sees from where he comes in.
static func _sees(s: Space4, a: Vector3, b: Vector3, w: float) -> bool:
	for k in ceili(a.distance_to(b) / 0.25):
		var q := a.lerp(b, k * 0.25 / a.distance_to(b))
		if s.solid(Vector4(q.x, q.y, q.z, w)):
			return false
	return true

## No stone within r of p.
static func _clear(s: Space4, p: Vector3, w: float, r: float) -> bool:
	for d in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD, Vector3.ZERO]:
		var q: Vector3 = p + d * r
		if s.solid(Vector4(q.x, q.y, q.z, w)):
			return false
	return true
