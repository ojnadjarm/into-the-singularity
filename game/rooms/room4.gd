class_name Room4
extends RefCounted
## A mechanic's test room: a level, his start, and the bot's path that ends out (the pilot's demos pattern).

var id := ""
var mechanic := ""
var start: Vector4
var up := Vector3(0, 0, 1)
var heading := 0.0
## [{Intent field: value}, ticks] parts, at 60 Hz.
var path: Array = []
## His lamp as he comes in: lit, or hooded.
var lamp_lit := true
## It opens onto the sky: rendered, the great hole's light (Look4.key) falls on it.
var key := false
## Rendered: the key falls through its openings as shafts in its haze (RoomRig4.SHAFT_AIR).
var shafts := false
var _mech: Mechanic4

## Its stone colliders whole, as before the breach (tests).
static var whole := false

## The group of the lights the hub hangs for a room.
const LIGHTS := "room_lights"

## A light the room hangs (pack coordinates, RoomRig4.hang): a flame (a small fire you see), a lamp (a hanging lantern,
## no shadow), a shaft (a spot shining down), a moon (a cold shadowed spot at its aim, its cone the whole angle in
## degrees), a bounce (RoomRig4.bounce_of) or a fill (no fire; no room uses it); its w, watts, reach along w, colour.
class Lit:
	var kind: String
	var at: Vector3
	var w: float
	var watts: float
	var reach: float
	var color: Color
	var aim: Vector3
	var cone: float

	func _init(kind_: String, at_: Vector3, w_: float, watts_: float, reach_ := 100.0, color_ := Look4.WARM,
			aim_ := Vector3.INF, cone_ := 40.0) -> void:
		kind = kind_
		at = at_
		w = w_
		watts = watts_
		reach = reach_
		color = color_
		aim = at_ - Vector3(0, 0, 1) if aim_ == Vector3.INF else aim_
		cone = cone_

func space() -> Space4:
	return null

## The flights whose up he turns to.
func turns() -> Array:
	return []

## Its lights, hung on load and gone on leave: by default a flame behind his start.
func lights() -> Array[Lit]:
	return [flame_behind()]

## A flame 2 m behind his start (short of a wall or his floor's edge), at a sconce's height, never thick.
func flame_behind(watts := 40.0) -> Lit:
	var back := -Vector3(cos(heading), sin(heading), 0.0)
	var at := Vector3(start.x, start.y, start.z + RoomRig4.FLAME_Z)
	var s := space()
	for k in 40:
		var p := at + back * 0.05
		var q := Vector4(p.x, p.y, p.z, start.w) + Vector4(back.x, back.y, back.z, 0.0) * 0.15
		if s and (s.solid(q) or s.solid(Vector4(q.x, q.y, start.z + 0.05, q.w)) or not s.solid(Vector4(q.x, q.y, start.z - 0.05, q.w))):
			break
		at = p
	return Lit.new("flame", at, start.w, watts, RoomRig4.FLAME_REACH)

func out(_w: Walker4) -> bool:
	return false

func ticks() -> int:
	var n := 0
	for p in path:
		n += p[1]
	return n

## Him at the start, facing the heading.
func walker() -> Walker4:
	var w := Walker4.new(space(), start, up)
	w.slice.yaw(heading)
	w.turns = turns()
	return w

## A path played on w (a new walker by default) with its mechanic; each(w) after every tick.
func play(p: Array, each := Callable(), w: Walker4 = null) -> Walker4:
	if w == null:
		w = walker()
	var m := mech()
	for part in p:
		for t in part[1]:
			var i := Intent.new()
			for k in part[0]:
				i.set(k, part[0][k])
			if m:
				m.before(w, i)
			w.tick(i)
			if m:
				m.step(w, i)
			if each.is_valid():
				each.call(w)
	return w

## Its mechanic, kept across plays (null for none).
func mech() -> Mechanic4:
	if _mech == null and mechanic != "":
		_mech = Mechanic4.find(mechanic)
	return _mech

## Its stone colliders in s as drawn: each one-key stone box of its shell (pack/rooms/<id>.json, film/hall/breach.py)
## stands as the pieces of it the breach left, none where it is gone; whole without a pack.
func breach(s: Space4) -> void:
	var path := "res://pack/rooms/%s.json" % id
	if whole or not FileAccess.file_exists(path):
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for b in d.get("shell", []):
		if b.material != "stone" or b.keys.size() != 1:
			continue
		var lo := Vector4(b.keys[0][0][0], b.keys[0][0][1], b.keys[0][0][2], b.span[0])
		var hi := Vector4(b.keys[0][1][0], b.keys[0][1][1], b.keys[0][1][2], b.span[1])
		var i := s.shapes.find_custom(func(sh: Object) -> bool:
			return sh is Space4.Box and sh.lo.is_equal_approx(lo) and sh.hi.is_equal_approx(hi))
		if i < 0:
			continue
		s.remove(s.shapes[i])
		for c in d.boxes:
			if c.name == b.name or c.name.begins_with(b.name + "_") and c.name.trim_prefix(b.name + "_").is_valid_int():
				s.add(Space4.Box.new(Vector4(c.keys[0][0][0], c.keys[0][0][1], c.keys[0][0][2], c.span[0]),
					Vector4(c.keys[0][1][0], c.keys[0][1][1], c.keys[0][1][2], c.span[1])))

## A 4D box (pack coordinates) as a loft to draw: one key, square ends at its span.
static func box_loft(name: String, material: String, lo: Vector4, hi: Vector4) -> Pack4.Loft:
	var l := Pack4.Loft.new()
	l.name = name
	l.material = material
	l.drawn = true
	l.span = Vector2(lo.w, hi.w)
	l.ws = PackedFloat32Array([(lo.w + hi.w) / 2.0])
	var v := PackedVector3Array()
	for k in 8:
		v.append(Vector3(hi.x if k & 4 else lo.x, hi.y if k & 2 else lo.y, hi.z if k & 1 else lo.z))
	l.keys.append(v)
	l.uv.resize(8)
	l.uv2.resize(8)
	l.uv2.fill(Vector2(0, 1))
	l.part.resize(8)
	for q in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
		l.tris.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	return l

## An iron band about a body, as box_loft's lo and hi: a strap across axis (0 x, 1 y, 2 z) standing proud m off it, a rib
## raised along its middle, rivet heads on every face of it.
static func band_loft(name: String, lo: Vector4, hi: Vector4, axis: int, proud: float) -> Pack4.Loft:
	var l := Pack4.Loft.new()
	l.name = name
	l.material = "iron"
	l.drawn = true
	l.span = Vector2(lo.w, hi.w)
	l.ws = PackedFloat32Array([(lo.w + hi.w) / 2.0])
	var v := PackedVector3Array()
	# a box from a to b, its end at axis top drawn in by taper (a rivet's head)
	var box := func(a: Vector3, b: Vector3, top := -1, taper := 0.0, low := false) -> void:
		var n := v.size()
		var mid := (a + b) / 2.0
		for k in 8:
			var p := Vector3(b.x if k & 4 else a.x, b.y if k & 2 else a.y, b.z if k & 1 else a.z)
			if top >= 0 and absf(p[top] - (a[top] if low else b[top])) < 1e-9:
				var keep := p[top]
				p = mid + (p - mid) * (1.0 - taper)
				p[top] = keep
			v.append(p)
		for q in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
			l.tris.append_array([n + q[0], n + q[1], n + q[2], n + q[0], n + q[2], n + q[3]])
	var a := Vector3(lo.x, lo.y, lo.z)
	var b := Vector3(hi.x, hi.y, hi.z)
	var half := (b[axis] - a[axis]) / 2.0
	var mid := (a[axis] + b[axis]) / 2.0
	var u := (axis + 1) % 3
	var w := (axis + 2) % 3
	# the strap, half as proud, and its rib
	var sunk := Vector3.ONE * proud * 0.5
	sunk[axis] = 0.0
	box.call(a + sunk, b - sunk)
	var rib_a := a
	var rib_b := b
	rib_a[axis] = mid - half * 0.55
	rib_b[axis] = mid + half * 0.55
	box.call(rib_a, rib_b)
	var r := half * 0.36
	for f in [[u, w], [w, u]]:
		var long: float = b[f[1]] - a[f[1]]
		for side in 2:
			for at in ([0.5] if long < 8.0 * r else [0.25, 0.75]):
				var c := Vector3.ZERO
				c[axis] = mid
				c[f[1]] = a[f[1]] + long * at
				var from := c - Vector3.ONE * r
				var to := c + Vector3.ONE * r
				# out of the face on this side: its foot in the rib, its head r over it
				from[f[0]] = b[f[0]] - r if side else a[f[0]] - r
				to[f[0]] = b[f[0]] + r if side else a[f[0]] + r
				box.call(from, to, f[0], 0.5, side == 0)
	l.keys.append(v)
	l.uv.resize(v.size())
	l.uv2.resize(v.size())
	l.uv2.fill(Vector2(0, 1))
	l.part.resize(v.size())
	return l
