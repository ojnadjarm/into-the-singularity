class_name Wheel4
extends Mechanic4
## Overturn (M11): a wheel turns the body chained to it through w, a quarter turn a press, in the plane of one space
## axis (x or z) and w, about the body's middle, 0.8 s eased. Held use (F / RB) at the wheel, the slide (E / Q) turns it
## each way. The body is drawn as tets through the turn (Tet4) and collides only at its four rests: the axis and w
## swapped at a quarter, both mirrored at a half (a flight then has the opposite up: walked with the flip). Refused when
## he stands on it or the rest it turns to meets rock, a body or him.

## How far before his eye a wheel is taken, and how much its box is grown for the look to find it.
const REACH := 2.0
const GRACE := 0.15
## Seconds a quarter turn takes.
const TIME := 0.8

## A body a wheel turns: 4D boxes in its own frame, a flight's steps among them, turned about mid in the plane (axis, w).
class Turned:
	## [lo, hi, material, solid]: a solid one collides at the rests, the rest are drawn only.
	var pieces: Array = []
	## The flight its solid pieces are, if any: it collides as a flight where it lies level (rests 0 and 2).
	var flight: Space4.Flight
	var mid: Vector4
	var axis := 0
	## Radians it is turned, from rest 0.
	var angle := 0.0:
		set(v):
			angle = v
			for t in views:
				if is_instance_valid(t):
					t.turn_to(mid, Wheel4.rotation(axis, v))
	var views: Array[Tet4] = []

	func _init(mid_: Vector4, axis_: int) -> void:
		mid = mid_
		axis = axis_

	func add(lo: Vector4, hi: Vector4, material: String, solid := true) -> void:
		pieces.append([lo, hi, material, solid])

	## The flight's steps as its solid pieces, added before any other (at most one flight a body).
	func add_flight(fl: Space4.Flight, material: String) -> void:
		flight = fl
		for i in fl.n:
			var b := Space4._frame_aabb(fl, Vector3(i * fl.run, i * fl.rise - fl.th, -fl.width / 2.0),
				Vector3((i + 1) * fl.run + fl.lap, (i + 1) * fl.rise, fl.width / 2.0))
			add(Vector4(b.position.x, b.position.y, b.position.z, fl.spans[i].x), Vector4(b.end.x, b.end.y, b.end.z, fl.spans[i].y), material)

	## Each piece as a closed 4D body of tets in its own frame.
	func bodies() -> Array[CutRef.Body]:
		var out: Array[CutRef.Body] = []
		for p in pieces:
			var bx := CutRef.box(Vector3(p[0].x, p[0].y, p[0].z), Vector3(p[1].x, p[1].y, p[1].z))
			out.append(CutRef.loft([bx.V, bx.V], PackedFloat32Array([p[0].w, p[1].w]), bx.F, true))
		return out

	## The slice sl as the unturned body sees it at angle a: cutting the body by it is cutting the turned body by sl.
	func slice_of(sl: CutRef.Slice, a: float) -> CutRef.Slice:
		var back := Wheel4.rotation(axis, -a)
		var s := CutRef.Slice.new()
		s.o = mid + back * (sl.o - mid)
		s.n = back * sl.n
		s.E = [back * sl.E[0], back * sl.E[1], back * sl.E[2]]
		s.pivot = sl.pivot
		return s

	## Each piece's cut (CutRef.cut) by sl, turned as it is now.
	func cut(sl: CutRef.Slice) -> Array[Dictionary]:
		var s := slice_of(sl, angle)
		var out: Array[Dictionary] = []
		for b in bodies():
			out.append(CutRef.cut(b, s))
		return out

	## Its solid pieces as boxes at rest k (a quarter turn each), turned exactly.
	func rest_boxes(k: int) -> Array[Space4.Box]:
		var out: Array[Space4.Box] = []
		for p in pieces:
			if p[3]:
				out.append(_box(p[0], p[1], k))
		return out

	## Its colliders at rest k: a flight where it lies level (mirrored at the half turn), else boxes.
	func rest_shapes(k: int) -> Array:
		var out: Array = []
		k = wrapi(k, 0, 4)
		if flight and k % 2 == 0:
			out.append(flight if k == 0 else _mirror(flight))
			# the flight's steps are its first pieces
			for p in pieces.slice(flight.n):
				if p[3]:
					out.append(_box(p[0], p[1], k))
			return out
		out.append_array(rest_boxes(k))
		return out

	## The box lo..hi turned k quarter turns about mid in (axis, w).
	func _box(lo: Vector4, hi: Vector4, k: int) -> Space4.Box:
		var p := _quarter(lo, k)
		var q := _quarter(hi, k)
		return Space4.Box.new(p.min(q), p.max(q))

	## p turned k quarter turns about mid, exactly.
	func _quarter(p: Vector4, k: int) -> Vector4:
		var da := p[axis] - mid[axis]
		var dw := p.w - mid.w
		for i in wrapi(k, 0, 4):
			var t := da
			da = -dw
			dw = t
		var q := p
		q[axis] = mid[axis] + da
		q.w = mid.w + dw
		return q

	## The flight mirrored in axis and w about mid: the half turn.
	func _mirror(fl: Space4.Flight) -> Space4.Flight:
		var foot := fl.foot
		foot[axis] = 2.0 * mid[axis] - foot[axis]
		var along := fl.along
		along[axis] = -along[axis]
		var up := fl.up
		up[axis] = -up[axis]
		var spans := PackedVector2Array()
		for s in fl.spans:
			spans.append(Vector2(2.0 * mid.w - s.y, 2.0 * mid.w - s.x))
		return Space4.Flight.new(foot, along, up, fl.n, fl.run, fl.rise, fl.width, fl.th, spans, fl.lap)

## A wheel on every w: its hub (pack), its axle, the body chained to it, the rest it is at and the shapes it has there.
class Wheel:
	var at: Vector3
	var axle: Vector3
	var radius := 0.45
	var body: Turned
	var rest := 0
	var shapes: Array = []
	## Turning: the way (+1 ana, -1 kata, 0 at rest), from which rest, how far 0..1.
	var turning := 0
	var from := 0
	var t := 0.0
	## Its drawn wheel, spun with the body.
	var node: Node3D

	func _init(at_: Vector3, axle_: Vector3, body_: Turned) -> void:
		at = at_
		axle = axle_
		body = body_

	## The box his look finds it by.
	func box() -> AABB:
		var h := (Vector3.ONE - axle.abs()) * radius + axle.abs() * 0.08
		return AABB(at - h, h * 2.0)

	## At rest k: its shapes there in the space (and a flight with another up than his rest among his turns).
	func put(space: Space4, k: int, walker: Walker4 = null) -> void:
		lift(space, walker)
		rest = wrapi(k, 0, 4)
		turning = 0
		shapes = body.rest_shapes(rest)
		for sh in shapes:
			space.add(sh)
			if walker and sh is Space4.Flight and sh.up != walker.rest:
				walker.turns.append(sh)
		spin(rest * PI / 2.0)

	## Its shapes out of the space and his turns.
	func lift(space: Space4, walker: Walker4 = null) -> void:
		for sh in shapes:
			space.remove(sh)
			if walker:
				walker.turns.erase(sh)
		shapes = []

	## The body and the drawn wheel turned to angle a.
	func spin(a: float) -> void:
		body.angle = a
		if is_instance_valid(node):
			node.basis = _frame() * Basis(Vector3.UP, a)

	## Its node's frame: local y along the axle.
	func _frame() -> Basis:
		var y := axle.normalized()
		var x := (Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).cross(y).normalized()
		return Basis(x, y, x.cross(y))

var _slid := 0.0
var _at: Wheel

func _init() -> void:
	id = "overturn"
	name = "Overturn"
	does = "Hold F (or RB) at a wheel and press E or Q: it turns what is chained to it a quarter turn through w; a short stub swings out into a bridge, a flight turns over."
	verbs = PackedStringArray(["use", "slide"])
	room = "res://rooms/unfold.gd"

## The rotation by a in the plane of space axis `axis` and w (axis toward w).
static func rotation(axis: int, a: float) -> Projection:
	var cols: Array[Vector4] = [Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1)]
	var e := cols[axis]
	cols[axis] = e * cos(a) + Vector4(0, 0, 0, 1) * sin(a)
	cols[3] = -e * sin(a) + Vector4(0, 0, 0, 1) * cos(a)
	return Projection(cols[0], cols[1], cols[2], cols[3])

## The wheel his look meets first within REACH; null for none.
static func focus(w: Walker4) -> Wheel:
	var e := w.eye()
	var f: Vector4 = w.basis()[2]
	var best: Wheel
	var near := INF
	for wh in w.space.wheels:
		var t := Body4._ray(wh.box().grow(GRACE), Vector3(e.x, e.y, e.z), Vector3(f.x, f.y, f.z).normalized())
		if t <= REACH and t < near:
			near = t
			best = wh
	return best

## The turn of wh to rest k is refused: he stands on its body, or a solid piece there meets rock, a body or him.
static func refuses(wh: Wheel, w: Walker4, k: int) -> bool:
	var s := w.space
	var p := Vector3(w.feet.x, w.feet.y, w.feet.z)
	var g := s.ground(w.feet, w.up)
	for sh in wh.shapes:
		for t in sh.tops(p, w.up):
			if absf(t.x - g) < 1e-5 and w.feet.w >= t.y and w.feet.w <= t.z:
				return true
	var him := s._body(w.feet, w.up)
	for b in wh.body.rest_boxes(k):
		var lo := Vector3(b.lo.x, b.lo.y, b.lo.z)
		var hi := Vector3(b.hi.x, b.hi.y, b.hi.z)
		for sh in s._near(lo, hi):
			if wh.shapes.has(sh):
				continue
			for o in sh.blocks(lo, hi):
				if o.x < b.hi.w and o.y > b.lo.w:
					return true
		if lo.x < him[1].x and hi.x > him[0].x and lo.y < him[1].y and hi.y > him[0].y and lo.z < him[1].z and hi.z > him[0].z \
				and w.feet.w - Space4.BODY < b.hi.w and w.feet.w + Space4.BODY > b.lo.w:
			return true
	return false

## While a wheel he turned turns, he holds it: no walk, no slide. Held use at a wheel is its own, and a press of the
## slide turns it a quarter turn that way.
func before(w: Walker4, i: Intent) -> void:
	var s := signf(i.slide) if i.use else 0.0
	var press := s != 0.0 and s != _slid
	_slid = s
	if _at and _at.turning != 0:
		i.fwd = 0.0
		i.strafe = 0.0
		i.slide = 0.0
		i.use = false
		return
	if not i.use:
		return
	var wh := focus(w)
	if wh == null:
		return
	i.use = false
	i.slide = 0.0
	if not press:
		return
	var k := wh.rest + int(s)
	if refuses(wh, w, k):
		w.events.append("refused")
		return
	wh.lift(w.space, w)
	wh.from = wh.rest
	wh.turning = int(s)
	wh.t = 0.0
	_at = wh
	w.events.append("wheel")

## Each turning wheel on a tick, eased; at its rest its colliders join the space.
func step(w: Walker4, _i: Intent) -> void:
	for wh in w.space.wheels:
		if wh.turning == 0:
			continue
		wh.t = minf(1.0, wh.t + Walker4.DT / TIME)
		var e: float = wh.t * wh.t * (3.0 - 2.0 * wh.t)
		Light4.stir += 1
		if wh.t >= 1.0:
			wh.put(w.space, wh.from + wh.turning, w)
		else:
			wh.spin((wh.from + wh.turning * e) * PI / 2.0)

## Forgets the slide pressed and the wheel he held.
func reset() -> void:
	_slid = 0.0
	_at = null

## The wheel and its body drawn (pack coordinates under a stage turned by Pack4.TO_GODOT): its tets, a tet node a
## material, lit as the look; the wheel itself, a spoked rim with handles on an axle.
static func draw(wh: Wheel) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var by := {}
	wh.body.views.clear()
	var bodies := wh.body.bodies()
	for j in bodies.size():
		var m: String = wh.body.pieces[j][2]
		if not by.has(m):
			by[m] = [PackedVector4Array(), PackedInt32Array()]
		var base: int = by[m][0].size()
		by[m][0].append_array(bodies[j].P)
		for t in bodies[j].T:
			by[m][1].append(t + base)
	for m in by:
		var tet := Tet4.new()
		tet.top_level = true
		tet.place = Transform3D(Pack4.TO_GODOT, Vector3.ZERO)
		tet.build(by[m][0], by[m][1])
		tet.dress(m)
		wh.body.views.append(tet)
		out.append(tet)
	wh.node = _wheel()
	wh.node.position = wh.at
	out.append(wh.node)
	wh.spin(wh.body.angle)
	return out

## A ship's wheel about its local y: an iron rim and hub, eight wooden spokes ending in handles past the rim.
static func _wheel() -> Node3D:
	var n := Node3D.new()
	var iron := _mat("iron")
	var wood := _mat("wood")
	var rim := TorusMesh.new()
	rim.inner_radius = 0.38
	rim.outer_radius = 0.45
	rim.rings = 48
	n.add_child(_part(rim, iron, Transform3D.IDENTITY))
	var hub := CylinderMesh.new()
	hub.top_radius = 0.08
	hub.bottom_radius = 0.08
	hub.height = 0.14
	n.add_child(_part(hub, iron, Transform3D.IDENTITY))
	var axle := CylinderMesh.new()
	axle.top_radius = 0.035
	axle.bottom_radius = 0.035
	axle.height = 0.5
	n.add_child(_part(axle, iron, Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0))))
	for k in 8:
		var b := Basis(Vector3.UP, k * PI / 4.0)
		var spoke := BoxMesh.new()
		spoke.size = Vector3(0.035, 0.035, 0.36)
		n.add_child(_part(spoke, wood, Transform3D(b, b * Vector3(0, 0, 0.24))))
		var grip := CylinderMesh.new()
		grip.top_radius = 0.022
		grip.bottom_radius = 0.03
		grip.height = 0.16
		n.add_child(_part(grip, wood, Transform3D(b * Basis(Vector3.RIGHT, PI / 2.0), b * Vector3(0, 0, 0.53))))
	return n

static func _part(m: Mesh, mat: Material, t: Transform3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.transform = t
	return mi

## A plain material of the look's (Look4.MATERIALS).
static func _mat(name_: String) -> StandardMaterial3D:
	var m: Dictionary = Look4.MATERIALS[name_]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Look4.shown(m.color)
	mat.roughness = m.get("rough", 0.8)
	mat.metallic = m.get("metal", 0.0)
	return mat
