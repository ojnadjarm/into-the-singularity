class_name Fittings
extends RefCounted
## Fittings built as the props are (T2362, Clay, prop.gdshader): a mechanic's own thing, one of a kind, drawn as one instance.

## Clay's z as a node's y.
const UPRIGHT := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))

## A clay as a node, its z along the node's y, size times its own; lit as the room's props.
static func node(c: Clay, shadow := true, size := 1.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = c.mesh(false)
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(UPRIGHT.scaled(Vector3.ONE * size), Vector3.ZERO))
	# on every w, never past its far
	mm.set_instance_custom_data(0, Color(0.0, 1e9, 900.5, 0.0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = Dress4.stuff()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 2.0
	if shadow:
		# its shadow from a plain twin: the props' shader moves with time, and a light would draw its shadow again every frame
		var twin := MeshInstance3D.new()
		twin.mesh = mm.mesh
		twin.basis = UPRIGHT.scaled(Vector3.ONE * size)
		twin.material_override = StandardMaterial3D.new()
		twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		n.add_child(twin)
	return n

static func _at(z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 0, z))

## A rivet's head.
static func _rivet(c: Clay, at: Vector3, out: Vector3, r := 0.008) -> void:
	var b := Basis(Quaternion(Vector3.BACK, out.normalized()))
	c.lathe(Transform3D(b, at), PackedVector2Array([Vector2(r, 0.0), Vector2(r * 0.8, r * 0.5), Vector2(0.0, r * 0.7)]), 6, c.tone(Props4.IRON, 0.3), Clay.IRON)

## The Overturn wheel's turning part about z (its face to -z, the wall to +z): an oak rim of eight felloes in an iron tyre, strapped at its joints,
## eight turned spokes run through it into worn grips, a banded nave on an iron axle, behind it a ratchet and a drum wound with chain.
static func wheel(seed_ := 7) -> Clay:
	var c := Clay.new(seed_)
	var oak := Props4.WOOD * 1.1
	var worn := Props4.OLD_WOOD * 1.35
	for k in 8:
		var turn := PI / 8.0 + k * PI / 4.0
		# a felloe, its arrises chamfered
		c.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.362, -0.026), Vector2(0.372, -0.038), Vector2(0.436, -0.038), Vector2(0.446, -0.026),
			Vector2(0.446, 0.026), Vector2(0.436, 0.038), Vector2(0.372, 0.038), Vector2(0.362, 0.026), Vector2(0.362, -0.026)]), 48, c.tone(oak, 0.22), Clay.MATTE, PI / 4.0, turn)
		# the strap over its joint, both faces, riveted
		var dir := Vector3(cos(turn), sin(turn), 0)
		var across := Vector3(-dir.y, dir.x, 0)
		for z in [-0.041, 0.041]:
			c.box(Transform3D(Basis(across, dir, Vector3.BACK), dir * 0.404 + Vector3(0, 0, z)), Vector3(0.11, 0.07, 0.006), c.tone(Props4.RUST if k % 3 == 1 else Props4.IRON, 0.25), Clay.IRON, 0.12)
			for s in [-1.0, 1.0]:
				for t in [-1.0, 1.0]:
					_rivet(c, dir * (0.404 + 0.02 * t) + across * 0.038 * s + Vector3(0, 0, z + signf(z) * 0.003), Vector3(0, 0, z), 0.006)
		_rivet(c, dir * 0.4535, dir, 0.007)
	# the tyre
	c.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.446, -0.03), Vector2(0.4535, -0.03), Vector2(0.4535, 0.03), Vector2(0.446, 0.03)]), 48, Props4.IRON, Clay.IRON)
	for k in 8:
		var a := k * PI / 4.0
		var dir := Vector3(cos(a), sin(a), 0)
		var path := PackedVector3Array()
		var rr := PackedFloat32Array()
		# a spoke: stout at the nave, waisted, a bead before the rim
		for p in [[0.085, 0.03], [0.13, 0.027], [0.17, 0.02], [0.3, 0.018], [0.325, 0.025], [0.34, 0.019], [0.366, 0.021]]:
			path.append(dir * p[0])
			rr.append(p[1])
		c.tube(path, rr, 8, c.tone(oak, 0.2), Clay.MATTE, PackedFloat32Array(), false)
		# its grip past the tyre: a collar, a swell polished pale by hands
		path = PackedVector3Array()
		rr = PackedFloat32Array()
		for p in [[0.45, 0.02], [0.462, 0.028], [0.474, 0.028], [0.484, 0.017], [0.52, 0.021], [0.565, 0.026], [0.6, 0.024], [0.618, 0.016], [0.624, 0.004]]:
			path.append(dir * p[0])
			rr.append(p[1])
		c.tube(path, rr, 8, c.tone(worn, 0.18), Clay.MATTE)
	# the nave, its hoops, the axle's end and its linchpin
	c.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0, -0.09), Vector2(0.052, -0.09), Vector2(0.08, -0.07), Vector2(0.102, -0.04), Vector2(0.11, 0.0), Vector2(0.102, 0.04),
		Vector2(0.08, 0.07), Vector2(0.052, 0.09), Vector2(0.0, 0.09)]), 16, c.tone(oak * 0.8, 0.1))
	for z in [-0.062, 0.062]:
		var r := 0.089
		c.lathe(_at(z), PackedVector2Array([Vector2(r - 0.004, -0.014), Vector2(r + 0.006, -0.012), Vector2(r + 0.006, 0.012), Vector2(r - 0.004, 0.014)]), 16, c.tone(Props4.RUST, 0.2), Clay.IRON)
	c.lathe(_at(-0.09), PackedVector2Array([Vector2(0.0, -0.034), Vector2(0.026, -0.034), Vector2(0.034, -0.026), Vector2(0.034, 0.0), Vector2(0.05, 0.0)]), 6, Props4.IRON, Clay.IRON)
	c.bar(Vector3(-0.05, 0.0, -0.106), Vector3(0.05, 0.0, -0.106), 0.012, 0.008, c.tone(Props4.RUST, 0.2), Clay.IRON)
	c.tube(PackedVector3Array([Vector3(0, 0, -0.09), Vector3(0, 0, 0.5)]), PackedFloat32Array([0.03, 0.03]), 10, Props4.IRON, Clay.IRON, PackedFloat32Array(), false)
	# the ratchet: a toothed iron wheel
	c.lathe(_at(0.118), PackedVector2Array([Vector2(0.03, -0.01), Vector2(0.15, -0.01), Vector2(0.15, 0.01), Vector2(0.03, 0.01)]), 24, c.tone(Props4.IRON, 0.1), Clay.IRON)
	for k in 12:
		var a := TAU * k / 12.0
		var dir := Vector3(cos(a), sin(a), 0)
		var across := Vector3(-dir.y, dir.x, 0)
		for z in [0.108, 0.128]:
			c.tri(dir * 0.148 + across * 0.036 + Vector3(0, 0, z), dir * 0.148 - across * 0.036 + Vector3(0, 0, z), dir * 0.186 - across * 0.03 + Vector3(0, 0, z), Vector3(0, 0, z - 0.118), Props4.IRON, Clay.IRON)
		c.quad(dir * 0.148 - across * 0.036 + Vector3(0, 0, 0.108), dir * 0.186 - across * 0.03 + Vector3(0, 0, 0.108), dir * 0.186 - across * 0.03 + Vector3(0, 0, 0.128),
			dir * 0.148 - across * 0.036 + Vector3(0, 0, 0.128), -across, Props4.IRON, Clay.IRON)
		c.quad(dir * 0.148 + across * 0.036 + Vector3(0, 0, 0.108), dir * 0.186 - across * 0.03 + Vector3(0, 0, 0.108), dir * 0.186 - across * 0.03 + Vector3(0, 0, 0.128),
			dir * 0.148 + across * 0.036 + Vector3(0, 0, 0.128), dir + across, Props4.IRON, Clay.IRON)
	# the drum, its cheeks, the chain wound on it
	c.lathe(_at(0.0), PackedVector2Array([Vector2(0.03, 0.14), Vector2(0.1, 0.14), Vector2(0.1, 0.152), Vector2(0.06, 0.152), Vector2(0.06, 0.222), Vector2(0.1, 0.222), Vector2(0.1, 0.234), Vector2(0.03, 0.234)]),
		14, c.tone(oak * 0.7, 0.1))
	for i in 4:
		Props4._ring(c, Vector3(0, 0, 0.162 + 0.016 * i), Vector3.BACK, 0.068, 0.007)
	return c

## Its mount, still: a plate riveted to the post at z = 0.25, a bearing on two stays, a pawl on the ratchet, the chain off the drum taut down long m to a staple
## in the floor; down: the floor's way in the wheel's frame.
static func mount(down: Vector3, long: float, seed_ := 11) -> Clay:
	var c := Clay.new(seed_)
	down = down.normalized()
	var side := Vector3.BACK.cross(down).normalized()
	c.box(Transform3D(Basis(side, down, Vector3.BACK), Vector3(0, 0, 0.244)), Vector3(0.2, 0.34, 0.012), c.tone(Props4.IRON, 0.1), Clay.IRON, 0.08)
	for s in [-1.0, 1.0]:
		for t in [-1.0, 1.0]:
			_rivet(c, side * 0.075 * s + down * 0.14 * t + Vector3(0, 0, 0.238), Vector3.FORWARD, 0.01)
		c.bar(side * 0.07 * s + down * 0.12 + Vector3(0, 0, 0.24), down * 0.036 + Vector3(0, 0, 0.212), 0.018, 0.012, c.tone(Props4.IRON, 0.15), Clay.IRON)
	c.lathe(_at(0.212), PackedVector2Array([Vector2(0.031, -0.02), Vector2(0.048, -0.02), Vector2(0.052, 0.0), Vector2(0.048, 0.03), Vector2(0.031, 0.03)]), 10, c.tone(Props4.RUST, 0.2), Clay.IRON)
	# the pawl, from its pin on the plate to a tooth
	var pin := -down * 0.15 + side * 0.07 + Vector3(0, 0, 0.238)
	c.bar(pin, -down * 0.178 - side * 0.03 + Vector3(0, 0, 0.118), 0.022, 0.012, c.tone(Props4.IRON, 0.2), Clay.IRON)
	_rivet(c, pin + Vector3(0, 0, -0.008), Vector3.FORWARD, 0.012)
	# the chain: off the drum's side, down to its staple
	var top := side * 0.07 + Vector3(0, 0, 0.186)
	var foot := side * 0.07 + down * long + Vector3(0, 0, 0.186)
	Props4._chain(c, PackedVector3Array([top, top.lerp(foot, 0.5) + Vector3(0, 0, 0.004), foot - down * 0.03]))
	Props4._ring(c, foot - down * 0.03, side, 0.03, 0.007, 0.0, PI)
	return c
