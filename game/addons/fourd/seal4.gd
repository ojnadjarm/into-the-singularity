class_name Seal4
extends Mechanic4
## Far shadow (M8): a seal in the floor under a thick light knows lit from shaded; while lit it holds its door shut.
## Shaded by anything within the light's reach along w, from any room beside his, its door steps aside along w.

## Seconds a door takes to open or shut.
const GO := 0.8

## A seal: where it lies (pack), its w, its light (place and w) and that light's reach, the door it holds.
class Mark:
	var at: Vector3
	var w := 0.0
	var light: Vector4
	var reach := 1.5
	var door: Body4
	## The door's shift when open: off his w, into the room beside.
	var open := 1.2
	var lit := true

	func _init(at_: Vector3, w_: float, light_: Vector4, reach_: float, door_: Body4 = null) -> void:
		at = at_
		w = w_
		light = light_
		reach = reach_
		door = door_

	## Its light reaches its w and nothing within the reach stands between.
	func sees(space: Space4) -> bool:
		return Light4.gain(light.w - w, reach) > 0.0 and not space.shaded(Vector3(light.x, light.y, light.z), at, w, reach)

## A seal as drawn: three rings and twelve bars of pale metal inlaid in the stone, PROUD of it; awake (its mark lit) it
## glows faintly cold and breathes once in BREATH s, asleep it is dead metal.
class Inlay extends Node3D:
	const PROUD := 0.005
	## Its chamfer and its height, shares of its radius (the height never over PROUD).
	const BEVEL := 0.01
	const HIGH := 0.012
	const BREATH := 4.0
	const PALE := Color(0.5, 0.52, 0.56)
	const COLD := Color(0.34, 0.5, 1.0)
	## Rings (inner and outer edge) and bars (from, to, half width at each end) as shares of its radius; bars by turns.
	const RINGS := [Vector2(0.26, 0.33), Vector2(0.6, 0.645), Vector2(0.9, 1.0)]
	const SPOKES := [[0.33, 0.6, 0.016, 0.026], [0.645, 0.9, 0.022, 0.036]]
	const BARS := 12
	## The glow of its metal and of the light in its seams, awake.
	const GLOW := 0.16
	const SEAM := 0.6
	## m the seam's light spreads over the stone, and stands over it.
	const SEAM_WIDE := 0.012
	const LIFT := 0.0012

	## Anything with a lit: a Seal4.Mark, a Moth4.Seal.
	var mark: Object
	var _metal := StandardMaterial3D.new()
	var _seam := StandardMaterial3D.new()
	var _level := 0.0
	var _t := 0.0

	## At at (pack, the top of its stone, facing pack z), radius across.
	func _init(at: Vector3, radius: float, mark_: Object) -> void:
		mark = mark_
		position = at
		_metal.albedo_color = Look4.shown(PALE)
		_metal.metallic = 0.4
		_metal.roughness = 0.4
		_metal.emission_enabled = true
		_metal.emission = Look4.shown(COLD)
		_seam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_seam.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_seam.vertex_color_use_as_albedo = true
		_seam.disable_fog = true
		var top := SurfaceTool.new()
		top.begin(Mesh.PRIMITIVE_TRIANGLES)
		var seam := SurfaceTool.new()
		seam.begin(Mesh.PRIMITIVE_TRIANGLES)
		for g in RINGS:
			var n := maxi(24, int(96 * g.y))
			for i in n:
				var a := TAU * i / n
				var b := TAU * (i + 1) / n
				_strip(top, seam, radius, Vector2(g.x, a), Vector2(g.y, a), Vector2(g.y, b), Vector2(g.x, b), true)
		for k in BARS:
			var s: Array = SPOKES[k % 2]
			var a := TAU * k / BARS
			_strip(top, seam, radius, Vector2(s[0], a - s[2] / s[0]), Vector2(s[0], a + s[2] / s[0]), Vector2(s[1], a + s[3] / s[1]),
				Vector2(s[1], a - s[3] / s[1]))
		for part in [[top, _metal], [seam, _seam]]:
			var n := MeshInstance3D.new()
			n.mesh = part[0].commit()
			n.material_override = part[1]
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
		_show()

	func _process(delta: float) -> void:
		var to := 1.0 if mark.lit else 0.0
		if _level == to and to == 0.0:
			return
		_level = move_toward(_level, to, delta * 2.0)
		_t += delta
		_show()

	func _show() -> void:
		var g := _level * (0.75 + 0.25 * sin(TAU * _t / BREATH))
		_metal.emission_energy_multiplier = GLOW * g
		_seam.albedo_color = Look4.shown(COLD * SEAM * g)

	## A flat piece of metal between four corners (radius share, angle), chamfered along its sides a-d and b-c (round: a
	## ring's, shaded as one curve), and the light in the seam along them.
	static func _strip(top: SurfaceTool, seam: SurfaceTool, r: float, a: Vector2, b: Vector2, c: Vector2, d: Vector2, round := false) -> void:
		var q := [a, b, c, d].map(func(p: Vector2) -> Vector3: return Vector3(cos(p.y), sin(p.y), 0) * p.x * r)
		var mid: Vector3 = (q[0] + q[1] + q[2] + q[3]) / 4.0
		var high := minf(PROUD, HIGH * r)
		var up := Vector3(0, 0, high)
		var low := Vector3(0, 0, LIFT)
		var inner := []
		for e in [[q[0], q[3]], [q[1], q[2]]]:
			var along: Vector3 = (e[1] - e[0]).normalized()
			var out: Vector3 = (e[0] + e[1]) / 2.0 - mid
			out = (out - along * out.dot(along)).normalized()
			var outs := [out, out]
			if round:
				outs = [e[0].normalized() * signf(out.dot(e[0])), e[1].normalized() * signf(out.dot(e[1]))]
			var e0: Vector3 = e[0] - outs[0] * BEVEL * r + up
			var e1: Vector3 = e[1] - outs[1] * BEVEL * r + up
			inner.append([e0, e1])
			var slope := [(outs[0] * high + Vector3(0, 0, BEVEL * r)).normalized(), (outs[1] * high + Vector3(0, 0, BEVEL * r)).normalized()]
			_quad(top, [e0, e1, e[1], e[0]], [slope[0], slope[1], slope[1], slope[0]], Color.WHITE)
			_quad(seam, [e[0] + low, e[1] + low, e[1] + low + outs[1] * SEAM_WIDE, e[0] + low + outs[0] * SEAM_WIDE], [], Color.WHITE, Color.BLACK)
		_quad(top, [inner[0][0], inner[0][1], inner[1][1], inner[1][0]], [], Color.WHITE)

	## A quad seen from pack +z (normals: its corners', else +z), its last two corners in colour far.
	static func _quad(st: SurfaceTool, p: Array, normals: Array, near: Color, far := Color.WHITE) -> void:
		var flip: bool = (p[1] - p[0]).cross(p[3] - p[0]).z > 0.0
		var cols := [near, near, far, far]
		for i in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]):
			st.set_color(cols[i])
			st.set_normal(Vector3(0, 0, 1) if normals.is_empty() else normals[i])
			st.add_vertex(p[i])

func _init() -> void:
	id = "seal"
	name = "Far shadow"
	does = "A great light shines through the rooms beside yours: what stands in it there throws its shadow here. Shade the seal and its door opens."
	verbs = PackedStringArray(["slide"])
	room = "res://rooms/seal.gd"

## Each seal lit or shaded; its door moves toward shut or open, never onto him.
func step(w: Walker4, _i: Intent) -> void:
	var moved := false
	for m in w.space.seals:
		m.lit = m.sees(w.space)
		if m.door == null:
			continue
		var target: float = 0.0 if m.lit else m.open
		var most: float = absf(m.open) / GO * Walker4.DT
		var dw := clampf(target - m.door.shift, -most, most)
		if dw == 0.0:
			continue
		var was: float = m.door.shift
		m.door.shift += dw
		if w.space.is_free(w.feet, w.up):
			moved = true
		else:
			m.door.shift = was
	if moved:
		Light4.stir += 1
