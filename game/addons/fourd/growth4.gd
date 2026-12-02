class_name Growth4
extends Mechanic4
## Hood (M7): roots cannot stay where his lamp shines. Lit at home within 4 m, a root steps aside along w into the room
## beside over 1.2 s; hooded, it comes home. It waits while he or a body stands in its way; a held one stays. A place
## in a shadow (M8: anything but roots between the light and it, within the light's reach along w) is dark. A swarm of
## moths near it (M10) shines on it as his lamp would.

## m from his lamp within which a root at home is lit.
const RANGE := 4.0
## How far along w his lamp's light carries (Lamp4's, Light4's default).
const REACH := 0.3
## Seconds a root takes to go aside or come home.
const GO := 1.2
## w past its solid over which a root thins back into what it grows from.
const THIN := 0.35
## How much of a root is left at its drawn span's ends.
const TIP := 0.12
## Rings a metre along a root, and a root's thinning toward its tip.
const RINGS := 4.0
const NARROW := 0.7
## m within which a root's hair rootlets are drawn; wet bark's roughness (one hard glint on the lit side).
const HAIR := 8.0
const WET := 0.38

## A growth body: one solid box, its drawn roots, the side of w it steps aside to.
class Root extends Body4:
	## Its shift when aside: its drawn width and the lamp's reach, to its side.
	var aside := 0.0
	## Its drawn span and its boxes at home.
	var span: Vector2
	var home: AABB
	## A flame holds it aside while its light reaches it.
	var kept := false
	## The flames near it: [place, reach along w].
	var flames: Array = []
	## The end it grows from and its twigs, as root() was given them (film/hall/growth.py grows it from these).
	var from := 0
	var twigs: Array = []

	func _init(lofts_: Array[Pack4.Loft], box: Space4.Box, side: float) -> void:
		super(lofts_, [box])
		banded = false
		home = box.aabb()
		span = lofts_[0].span
		for lo in lofts_:
			home = home.merge(Growth4._bounds(lo))
		aside = signf(side) * (span.y - span.x + REACH)

	## Its bark drawn wet, its hair only near him.
	func show(node: GeometryInstance3D) -> void:
		super(node)
		var n := String(node.name)
		if n.ends_with("_hair"):
			node.visibility_range_end = HAIR
		if not n.ends_with("_pry") and node is MeshInstance3D and node.mesh:
			node.mesh.surface_get_material(0).set_shader_parameter("rough", WET)

## The lamp: lit or hooded.
var lit := true
## His lamp, made to follow the hood; the hold, whose held root stays.
var lamp: Lamp4
var hold: Hold4
var _was := false
## Shadows as last asked: his eye and every other body's shift, each root's home dark to his lamp.
var _key := []
var _dark := {}

func _init() -> void:
	id = "hood"
	name = "Hood"
	does = "Press H (or X) to hood your lamp and again to light it: roots flee its light into the room beside and come back in the dark."
	verbs = PackedStringArray(["lamp"])
	room = "res://rooms/thicket.gd"

## A root at home lit by his lamp at eye: within RANGE of it, and its drawn span within the lamp's reach along w.
static func lights(r: Root, eye: Vector4) -> bool:
	return _dist(r.home, Vector3(eye.x, eye.y, eye.z)) <= RANGE and Lamp4.dust(r.span, eye.w, REACH) > 0.0

## A root's home in a shadow from a light at `at` (reach along w): something but roots (skip) stands between.
static func dark(r: Root, at: Vector4, reach: float, space: Space4, skip: Dictionary) -> bool:
	var p := Vector3(at.x, at.y, at.z)
	return space.shaded(p, p.clamp(r.home.position, r.home.end), at.w, reach, skip)

## Roots near a flame at `at` (reach along w) are held aside while its light reaches their home, as his lamp would.
static func keep(space: Space4, at: Vector4, reach: float) -> void:
	var skip := _roots(space)
	for r in space.bodies:
		if r is Root and _dist(r.home, Vector3(at.x, at.y, at.z)) <= RANGE and Lamp4.dust(r.span, at.w, reach) > 0.0:
			r.flames.append([at, reach])
			r.kept = not dark(r, at, reach, space, skip)

## A root at home lit by a swarm of moths (M10): its middle within Moth4.RANGE and its w within the swarm's reach.
static func swarmed(r: Root, space: Space4) -> bool:
	for s in space.swarms:
		if _dist(r.home, Vector3(s.mid.x, s.mid.y, s.mid.z)) <= Moth4.RANGE and Lamp4.dust(r.span, s.mid.w, Moth4.REACH) > 0.0:
			return true
	return false

## Every root's shapes: roots throw no shadow on roots.
static func _roots(space: Space4) -> Dictionary:
	var out := {}
	for r in space.bodies:
		if r is Root:
			for m in r.parts:
				out[m] = true
	return out

func before(_w: Walker4, i: Intent) -> void:
	if i.lamp and not _was:
		lit = not lit
	_was = i.lamp

func step(w: Walker4, _i: Intent) -> void:
	if lamp:
		lamp.on = lit
	var eye := w.eye()
	var moved := false
	var skip := _roots(w.space)
	# shadows change only when his eye or a caster moves (roots cast none)
	var key := [eye, w.space.bodies.filter(func(b: Body4) -> bool: return not b is Root).map(func(b: Body4) -> float: return b.shift)]
	var fresh := key != _key
	if fresh:
		_key = key
		_dark.clear()
	for r in w.space.bodies:
		if not r is Root or (hold and hold.held == r):
			continue
		if fresh and not r.flames.is_empty():
			r.kept = r.flames.any(func(f: Array) -> bool: return not dark(r, f[0], f[1], w.space, skip))
		var shone: bool = lit and lights(r, eye)
		if shone and not _dark.has(r):
			_dark[r] = dark(r, eye, REACH, w.space, skip)
		var target: float = r.aside if r.kept or (shone and not _dark[r]) or swarmed(r, w.space) else 0.0
		var most: float = absf(r.aside) / GO * Walker4.DT
		var dw := clampf(target - r.shift, -most, most)
		if dw != 0.0 and r.can_move(w.space, dw, w):
			r.shift += dw
			moved = true
	if moved:
		Light4.stir += 1

## Grown roots by pack path (res://pack/growth/<room>.glb, film/hall/growth.py).
static var _packs := {}

## The grown lofts of the root named so (its limb, then _hair and _pry), from the pack of the room its name starts with; none: no pack.
static func grown(name_: String) -> Array[Pack4.Loft]:
	var out: Array[Pack4.Loft] = []
	var path := "res://pack/growth/%s.glb" % name_.get_slice("_", 0)
	if not _packs.has(path):
		_packs[path] = Pack4.read(path).lofts if FileAccess.file_exists(path) else []
	for lo in _packs[path]:
		if lo.name == name_ or lo.name.begins_with(name_ + "_"):
			out.append(lo)
	return out

## A root from its solid box lo..hi (pack coordinates, w its solid span) along its longest side, grown from that side's
## low (from -1) or high (+1) end, stepping aside to side (+1 ana, -1 kata); twigs: [[from, to, radius]] beside it.
## Drawn as its grown lofts when a pack has them, else as six-sided tubes; its home and span are the tubes' either way.
static func root(name_: String, lo: Vector4, hi: Vector4, from: int, side: float, twigs: Array = [], wobble := 0.0) -> Root:
	var box := AABB(Vector3(lo.x, lo.y, lo.z), Vector3(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z))
	var ax := box.size.max_axis_index()
	var a := box.get_center()
	var b := a
	a[ax] = box.position[ax] if from < 0 else box.end[ax]
	b[ax] = box.end[ax] if from < 0 else box.position[ax]
	var u := Vector3.ZERO
	u[(ax + 1) % 3] = 1.0
	var v := Vector3.ZERO
	v[(ax + 2) % 3] = 1.0
	if (b - a).dot(u.cross(v)) < 0.0:
		v = -v
	var half := Vector2(box.size[(ax + 1) % 3], box.size[(ax + 2) % 3]) / 2.0
	var lofts: Array[Pack4.Loft] = [_tube(name_, a, b, u, v, half, half * NARROW, a, Vector2(lo.w, hi.w), wobble)]
	for t in twigs:
		var d: Vector3 = (t[1] - t[0]).normalized()
		var tu := d.cross(Vector3.UP if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
		lofts.append(_tube("%s_twig_%d" % [name_, lofts.size()], t[0], t[1], tu, d.cross(tu), Vector2(t[2], t[2]), Vector2(t[2], t[2]) * 0.3,
			a, Vector2(lo.w, hi.w), wobble))
	var r := Root.new(lofts, Space4.Box.new(lo, hi), side)
	r.from = from
	r.twigs = twigs
	var pack := grown(name_)
	if not pack.is_empty():
		r.lofts = pack
	return r

## A six-sided tube from a to b (rings in u, v of half sizes ra to rb), whole on w solid and thinning into anchor past it.
static func _tube(name_: String, a: Vector3, b: Vector3, u: Vector3, v: Vector3, ra: Vector2, rb: Vector2, anchor: Vector3,
		solid: Vector2, wobble: float) -> Pack4.Loft:
	var n := maxi(2, ceili(a.distance_to(b) * RINGS) + 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name_)
	var full := PackedVector3Array()
	for i in n:
		var t := float(i) / (n - 1)
		var c := a.lerp(b, t)
		# the hexagon's corners at the box's sides; inner rings wander a little
		var r := ra.lerp(rb, t) * (1.0 - wobble if 0 < i and i < n - 1 else 1.0)
		if 0 < i and i < n - 1:
			c += u * rng.randf_range(-wobble, wobble) * ra.x + v * rng.randf_range(-wobble, wobble) * ra.y
		for k in 6:
			var th := k * PI / 3.0
			full.append(c + u * cos(th) * r.x + v * sin(th) / sin(PI / 3.0) * r.y)
	var tris := PackedInt32Array()
	for i in n - 1:
		for k in 6:
			var p := i * 6 + k
			var q := i * 6 + (k + 1) % 6
			tris.append_array([p, q, q + 6, p, q + 6, p + 6])
	for k in range(1, 5):
		tris.append_array([0, k + 1, k, (n - 1) * 6, (n - 1) * 6 + k, (n - 1) * 6 + k + 1])
	var thin := PackedVector3Array()
	for p in full:
		thin.append(anchor + (p - anchor) * TIP)
	var lo := Pack4.Loft.new()
	lo.name = name_
	lo.material = "root"
	lo.drawn = true
	lo.ws = PackedFloat32Array([solid.x - THIN, solid.x, solid.y, solid.y + THIN])
	lo.span = Vector2(lo.ws[0], lo.ws[3])
	var grow := PackedVector3Array()
	var none := PackedVector3Array()
	for i in full.size():
		grow.append(full[i] - thin[i])
		none.append(Vector3.ZERO)
	lo.keys.append(thin)
	lo.keys.append(grow)
	lo.keys.append(grow)
	lo.keys.append(none)
	lo.uv.resize(full.size())
	lo.uv2.resize(full.size())
	lo.uv2.fill(Vector2(0, 1))
	lo.part.resize(full.size())
	lo.tris = tris
	return lo

## The 3D box around a loft's whole key.
static func _bounds(lo: Pack4.Loft) -> AABB:
	var ps := Loft4.key(lo, 1)
	var box := AABB(ps[0], Vector3.ZERO)
	for p in ps:
		box = box.expand(p)
	return box

## Distance from p to the box (0 inside).
static func _dist(box: AABB, p: Vector3) -> float:
	return (p.clamp(box.position, box.end) - p).length()
