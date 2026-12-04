class_name Moth4
extends Mechanic4
## Moths (M10): a swarm of moths, each a point in 4D with a small 4D body, flies through air only to the nearest
## burning light, w counted as distance (a spell before his lamp before a flame); where its light dies it stays 6 s,
## then leaves for the next. A swarm is a weak light: a seal with a moth within 0.5 wakes and opens its door.

const COUNT := 60
## A moth's half span (m) and how far along w its body reaches: its cut is sqrt(DEPTH² - dw²) / DEPTH of it.
const SIZE := 0.04
const DEPTH := 0.3
## Keys of its body along w (its cut is linear between them).
const KEYS := 17
## m/s at most, how fast it turns to where it goes (1/s), its flutter (m/s²), how near it slows by a light (1/s).
const SPEED := 2.8
const STEER := 5.0
const FLUTTER := 9.0
const ARRIVE := 2.5
## Its circle about a light: radius range (m), turns a second range.
const ORBIT := Vector2(0.15, 0.6)
const SPIN := Vector2(0.4, 1.4)
## Seconds it stays where a light died; seconds at most a moth waits before it answers a new light.
const LINGER := 6.0
const LATE := 0.9
## m (4D) within which a moth wakes a seal; seconds a door takes to open or shut, seconds it stays open after.
const WAKE := 0.5
const GO := 0.8
const HOLD := 1.0
## The swarm's own light: reach along w, range (m) in which it sends growth aside, watts.
const REACH := 0.3
const RANGE := 1.0
const WATTS := 6.0
## m about his eye no moth makes for.
const SHY := 0.6
## Light ranks: a lower rank draws them first.
const SPELL := 0
const LAMP := 1
const FLAME := 2
## His lamp from his eye along his up and forward (main.gd's hand).
const HAND := Vector2(-0.35, 0.3)
const SHADER := preload("res://addons/fourd/moth.gdshader")
const MOTE := preload("res://addons/fourd/mote.gdshader")

## A seal in a flue's mouth: a moth within WAKE of it (4D) wakes it, and its door steps aside along w while it is
## awake and HOLD s after, never onto him.
class Seal:
	var at: Vector4
	var door: Body4
	var open := 1.2
	var lit := false
	## The height of its plate (where its ring is drawn).
	var plate := 0.0
	var _left := 0.0

	func _init(at_: Vector4, door_: Body4 = null, plate_ := 0.0) -> void:
		at = at_
		door = door_
		plate = plate_

	func wakes(s: Swarm) -> bool:
		var r2 := WAKE * WAKE
		for p in s.p:
			if p.distance_squared_to(at) <= r2:
				return true
		return false

	## Lit or not this tick; its door moved a tick toward open or shut. True when the door moved.
	func step(s: Swarm, w: Walker4) -> bool:
		lit = wakes(s)
		_left = HOLD if lit else maxf(0.0, _left - Walker4.DT)
		if door == null:
			return false
		var target: float = open if lit or _left > 0.0 else 0.0
		var most: float = absf(open) / GO * Walker4.DT
		var dw := clampf(target - door.shift, -most, most)
		if dw == 0.0:
			return false
		var was: float = door.shift
		door.shift += dw
		if not w.space.is_free(w.feet, w.up):
			door.shift = was
			return false
		return true

## A swarm: its moths, the boxes of air it flies through (ways, [lo, hi]: overlapping boxes are joined), its lights
## ([at, rank]: the room's flames), its seals; seeded, so the same play gives the same hash.
class Swarm:
	var p := PackedVector4Array()
	var v := PackedVector4Array()
	## Where each was a tick ago (the view draws between).
	var was := PackedVector4Array()
	var mid := Vector4.ZERO
	## His eye: they circle a light but keep off it.
	var eye := Vector4(INF, INF, INF, INF)
	var ways: Array = []
	var lights: Array = []
	var seals: Array[Seal] = []
	var seed := 0
	var t := 0.0
	var _rng := RandomNumberGenerator.new()
	var _in := PackedInt32Array()
	var _a := PackedVector3Array()
	var _b := PackedVector3Array()
	var _orbit := PackedFloat32Array()
	var _spin := PackedFloat32Array()
	var _phase := PackedFloat32Array()
	var _late := PackedFloat32Array()
	## next[from * n + to]: the way to go next from one box toward another (-1: none).
	var _next := PackedInt32Array()
	## The shapes that meet each box, and the id of the space they were asked of (a ref would cycle through its swarms).
	var _shapes: Array = []
	var _space := 0
	var _count := -1
	## The light it goes to: its key, place, rank; where it died stays its place until LINGER is over.
	var _key: Variant = null
	var _aim := Vector4.ZERO
	var _rank := FLAME
	var _until := -INF
	## The place it went to before the light changed, and when: each moth turns from it once its own LATE s are over.
	var _was_aim := Vector4.ZERO
	var _since := -INF

	func _init(ways_: Array, seed_: int) -> void:
		ways = ways_
		seed = seed_
		var n := ways.size()
		_next.resize(n * n)
		_next.fill(-1)
		for to in n:
			# breadth first from `to`: each box's next is the neighbour it was reached from
			var seen := {to: true}
			var front := [to]
			while not front.is_empty():
				var b: int = front.pop_front()
				for a in n:
					if not seen.has(a) and _meet(ways[a], ways[b]):
						seen[a] = true
						_next[a * n + to] = b
						front.append(a)

	## COUNT moths about `at` within r (x y z) and r / 4 along w, at rest.
	func spawn(at: Vector4, r: float) -> void:
		_rng.seed = seed
		t = 0.0
		_key = null
		_aim = at
		_rank = FLAME
		_until = -INF
		_was_aim = at
		_since = -INF
		p.resize(COUNT)
		v.resize(COUNT)
		was.resize(COUNT)
		_a.resize(COUNT)
		_b.resize(COUNT)
		_orbit.resize(COUNT)
		_spin.resize(COUNT)
		_phase.resize(COUNT)
		_late.resize(COUNT)
		_in.resize(COUNT)
		for i in COUNT:
			var d := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).limit_length(1.0)
			p[i] = at + Vector4(d.x * r, d.y * r, d.z * r, _rng.randf_range(-0.25, 0.25) * r)
			v[i] = Vector4.ZERO
			was[i] = p[i]
			var a := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-0.5, 0.5)).normalized()
			var b := a.cross(Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1))).normalized()
			_a[i] = a
			_b[i] = b
			_orbit[i] = _rng.randf_range(ORBIT.x, ORBIT.y)
			_spin[i] = _rng.randf_range(SPIN.x, SPIN.y) * TAU * (1.0 if _rng.randf() < 0.5 else -1.0)
			_phase[i] = _rng.randf() * TAU
			_late[i] = _rng.randf() * _rng.randf() * LATE
			_in[i] = _box(p[i], -1)
		_middle()

	## The burning light it would go to now: the lowest rank, then the nearest to its middle (4D).
	func aim(lamp: Vector4, lamp_on: bool) -> Variant:
		var best: Variant = null
		var key := [INF, INF]
		for l in _burning(lamp, lamp_on).values():
			var k := [l[1], mid.distance_to(l[0])]
			if k < key:
				key = k
				best = l[0]
		return best

	func _burning(lamp: Vector4, lamp_on: bool) -> Dictionary:
		var out := {}
		for i in lights.size():
			out[str(i)] = lights[i]
		if lamp_on:
			out["lamp"] = [lamp, LAMP]
		return out

	## One tick: the light it goes to (or where one died, LINGER s), then each moth a step through air toward it.
	func tick(lamp: Vector4, lamp_on: bool, space: Space4) -> void:
		t += Walker4.DT
		var burning := _burning(lamp, lamp_on)
		if _key != null and not burning.has(_key):
			_key = null
			_until = t + LINGER
		var best: Variant = null
		var key := [INF, INF]
		for k in burning:
			var l: Array = burning[k]
			var c := [l[1], mid.distance_to(l[0])]
			if c < key:
				key = c
				best = k
		if best != null and (t >= _until or burning[best][1] < _rank):
			if best != _key:
				_was_aim = _aim
				_since = t
			_key = best
			_aim = burning[best][0]
			_rank = burning[best][1]
			_until = -INF
		if space.get_instance_id() != _space or space.shapes.size() != _count:
			_index(space)
		var goals := [_goal(_aim), _goal(_was_aim)]
		var n := ways.size()
		var air := space.air.is_empty()
		for i in COUNT:
			var q := p[i]
			was[i] = q
			var gi: Array = goals[int(t - _since < _late[i])]
			var goal: Vector4 = gi[0]
			var goal_in: int = gi[1]
			var r := _in[i]
			if r < 0 or not _inside(q, ways[r]):
				r = _box(q, r)
			if r < 0:
				r = _nearest(q)
			# through each way it is already in toward the goal's
			while r != goal_in and _next[r * n + goal_in] >= 0 and _inside(q, ways[_next[r * n + goal_in]]):
				r = _next[r * n + goal_in]
			_in[i] = r
			var g: Vector4
			var last := r == goal_in or _next[r * n + goal_in] < 0
			if last:
				var th := _phase[i] + _spin[i] * t
				var o := (_a[i] * cos(th) + _b[i] * sin(th)) * _orbit[i] * (0.75 + 0.25 * sin(th * 2.3 + _phase[i]))
				g = goal + Vector4(o.x, o.y, o.z, 0.03 * sin(th * 1.7))
				var e := g - eye
				if e.length_squared() < SHY * SHY:
					g = eye + e.normalized() * SHY
			else:
				g = _clamp(q, _overlap(ways[r], ways[_next[r * n + goal_in]]), 0.3)
			var d := g - q
			var dl := d.length()
			var want := Vector4.ZERO
			if dl > 1e-6:
				want = d * (minf(SPEED, dl * ARRIVE) if last else SPEED) / dl
			var vi := v[i] + (want - v[i]) * minf(1.0, STEER * Walker4.DT)
			var f := FLUTTER * Walker4.DT * (1.0 if last else 0.3)
			vi += Vector4(_rng.randf_range(-f, f), _rng.randf_range(-f, f), _rng.randf_range(-f, f), _rng.randf_range(-f, f) * 0.1)
			if vi.length_squared() > SPEED * SPEED:
				vi = vi.normalized() * SPEED
			var np := q + vi * Walker4.DT
			if _solid(np, r, air, space):
				# slide: drop the part of the step along each axis in turn
				var ok := false
				for ax in 4:
					var s := np
					s[ax] = q[ax]
					if not _solid(s, r, air, space):
						np = s
						vi[ax] *= -0.3
						ok = true
						break
				if not ok:
					np = q
					vi *= -0.5
			p[i] = np
			v[i] = vi
		_middle()

	## Where to go for a light at `at` and the way it is in: the nearest way's nearest place when it is in none.
	func _goal(at: Vector4) -> Array:
		var i := _box(at, -1)
		if i >= 0:
			return [at, i]
		i = _nearest(at)
		return [_clamp(at, ways[i], 0.1), i]

	func state_hash() -> int:
		return hash([p, v, t, _aim, _until])

	func _middle() -> void:
		var s := Vector4.ZERO
		for q in p:
			s += q
		mid = s / maxf(1.0, p.size())

	## Solid at q: within way r, only the shapes that meet it are asked.
	func _solid(q: Vector4, r: int, air: bool, space: Space4) -> bool:
		if not air or not _inside(q, ways[r]):
			return space.solid(q)
		for sh in _shapes[r]:
			if sh.solid(q):
				return true
		return false

	func _index(space: Space4) -> void:
		_space = space.get_instance_id()
		_count = space.shapes.size()
		_shapes.clear()
		for w in ways:
			var box := AABB(Vector3(w[0].x, w[0].y, w[0].z), Vector3(w[1].x - w[0].x, w[1].y - w[0].y, w[1].z - w[0].z))
			var out := []
			for sh in space.shapes:
				if sh is Space4.Box:
					if _meet([sh.lo, sh.hi], w):
						out.append(sh)
				elif sh.aabb().intersects(box):
					out.append(sh)
			_shapes.append(out)

	## The way q is in, from `first` if it is one, else the first; -1 for none.
	func _box(q: Vector4, first: int) -> int:
		if first >= 0 and _inside(q, ways[first]):
			return first
		for i in ways.size():
			if _inside(q, ways[i]):
				return i
		return -1

	func _nearest(q: Vector4) -> int:
		var best := 0
		var d := INF
		for i in ways.size():
			var e := q.distance_to(q.clamp(ways[i][0], ways[i][1]))
			if e < d:
				d = e
				best = i
		return best

	static func _inside(q: Vector4, b: Array) -> bool:
		return q.x >= b[0].x and q.y >= b[0].y and q.z >= b[0].z and q.w >= b[0].w \
			and q.x <= b[1].x and q.y <= b[1].y and q.z <= b[1].z and q.w <= b[1].w

	static func _meet(a: Array, b: Array) -> bool:
		for k in 4:
			if a[0][k] >= b[1][k] or b[0][k] >= a[1][k]:
				return false
		return true

	static func _overlap(a: Array, b: Array) -> Array:
		return [a[0].max(b[0]), a[1].min(b[1])]

	## q held in box b drawn in by `inset` of each side's size (at most 0.1 m).
	static func _clamp(q: Vector4, b: Array, inset: float) -> Vector4:
		var lo: Vector4 = b[0]
		var hi: Vector4 = b[1]
		var m := ((hi - lo) * inset).min(Vector4.ONE * 0.1)
		return q.clamp(lo + m, hi - m)

## His lamp, lit or hooded (the hood's own toggle); lit when there is none.
var hood: Growth4
var _view: View

func _init() -> void:
	id = "moths"
	name = "Moths"
	does = "Moths fly to the nearest light, through the rooms beside yours too. Light your lamp (H or X) and they come; hood it and, after a while, they go home."
	verbs = PackedStringArray(["lamp"])
	room = "res://rooms/moths.gd"

## Where his lamp is: in his hand, below and before his eye.
static func lamp_at(w: Walker4) -> Vector4:
	var b := w.basis()
	return w.eye() + b[1] * HAND.x + b[2] * HAND.y

func step(w: Walker4, _i: Intent) -> void:
	var lit: bool = hood.lit if hood else true
	var moved := false
	for s in w.space.swarms:
		s.eye = w.eye()
		s.tick(lamp_at(w), lit, w.space)
		for m in s.seals:
			moved = m.step(s, w) or moved
	if moved:
		Light4.stir += 1
	if _view:
		_view.swarm = w.space.swarms[0] if not w.space.swarms.is_empty() else null

func view() -> Node3D:
	_view = View.new()
	return _view

## The share of a moth's span cut at dw from its middle: its body's keys, linear between them as the loft's cut.
static func shown(dw: float) -> float:
	var x := absf(dw)
	if x >= DEPTH:
		return 0.0
	var ws := _ws()
	for k in range(KEYS / 2, KEYS - 1):
		if x <= ws[k + 1]:
			var s := (x - ws[k]) / (ws[k + 1] - ws[k])
			return lerpf(_scale(ws[k]), _scale(ws[k + 1]), s)
	return 0.0

## Its keys' ws from -DEPTH to DEPTH, evenly by angle (denser by the ends, where the cut changes fastest).
static func _ws() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in KEYS:
		out.append(-DEPTH * cos(PI * k / (KEYS - 1)))
	return out

static func _scale(dw: float) -> float:
	return sqrt(maxf(0.0, DEPTH * DEPTH - dw * dw)) / DEPTH

## A moth's 4D body at `at` (CutRef): a closed hull of half span SIZE lofted along w, each key scaled as a ball's cut.
static func body(at: Vector4) -> CutRef.Body:
	# a flat diamond: wings across x, body along y, thin in z
	var hull := [Vector3(SIZE, 0, 0), Vector3(-SIZE, 0, 0), Vector3(0, SIZE * 0.7, 0), Vector3(0, -SIZE * 0.9, 0),
		Vector3(0, 0, SIZE * 0.15), Vector3(0, 0, -SIZE * 0.15)]
	var F := PackedInt32Array([0, 2, 4, 2, 1, 4, 1, 3, 4, 3, 0, 4, 2, 0, 5, 1, 2, 5, 3, 1, 5, 0, 3, 5])
	var ws := _ws()
	var keys := []
	var at_w := PackedFloat32Array()
	for w in ws:
		var k := PackedVector3Array()
		for h in hull:
			k.append(Vector3(at.x, at.y, at.z) + h * _scale(w))
		keys.append(k)
		at_w.append(at.w + w)
	return CutRef.loft(keys, at_w, F)

## A moth to draw, half span 1: body along +z, wings across x in the x z plane, up y. UV.x: 0 body, 1 forewing,
## 2 hindwing, 3 feeler; UV.y: how far out on its wing; UV2: the place on its wing (x out, y forward).
static func mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fore := [Vector2(0.08, 0.2), Vector2(0.35, 0.29), Vector2(0.6, 0.32), Vector2(0.82, 0.29), Vector2(0.95, 0.22),
		Vector2(1.0, 0.12), Vector2(0.97, 0.0), Vector2(0.88, -0.11), Vector2(0.7, -0.18), Vector2(0.45, -0.17),
		Vector2(0.2, -0.11), Vector2(0.08, -0.04)]
	var hind := [Vector2(0.07, -0.02), Vector2(0.3, -0.11), Vector2(0.5, -0.18), Vector2(0.6, -0.3), Vector2(0.57, -0.43),
		Vector2(0.45, -0.51), Vector2(0.28, -0.5), Vector2(0.14, -0.4), Vector2(0.07, -0.24)]
	for side in [1.0, -1.0]:
		for wing in [[fore, 1.0], [hind, 2.0]]:
			var pts: Array = wing[0]
			var c := Vector2.ZERO
			for q in pts:
				c += q
			c /= pts.size()
			for k in pts.size():
				for q in [c, pts[k], pts[(k + 1) % pts.size()]]:
					st.set_normal(Vector3.UP)
					st.set_uv(Vector2(wing[1], q.x))
					st.set_uv2(q)
					st.add_vertex(Vector3(q.x * side, 0.0, q.y))
		# a short feathered feeler from the head
		for q in [Vector3(0.02, 0.03, 0.26), Vector3(0.2, 0.08, 0.46), Vector3(0.07, 0.03, 0.25), Vector3(0.2, 0.08, 0.46),
				Vector3(0.24, 0.08, 0.44), Vector3(0.07, 0.03, 0.25)]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(3.0, 0.0))
			st.set_uv2(Vector2.ZERO)
			st.add_vertex(Vector3(q.x * side, q.y, q.z))
	# the body: a furry thorax and a tapering abdomen, six sides
	var rings := [[0.28, 0.0], [0.25, 0.08], [0.15, 0.14], [0.0, 0.13], [-0.15, 0.11], [-0.33, 0.08], [-0.46, 0.0]]
	for k in rings.size() - 1:
		for j in 6:
			var a0 := TAU * j / 6.0
			var a1 := TAU * (j + 1) / 6.0
			var p := func(r: Array, a: float) -> Vector3: return Vector3(cos(a) * r[1], sin(a) * r[1] * 0.85 + 0.02, r[0])
			for q in [p.call(rings[k], a0), p.call(rings[k + 1], a0), p.call(rings[k + 1], a1), p.call(rings[k], a0),
					p.call(rings[k + 1], a1), p.call(rings[k], a1)]:
				var n := Vector3(q.x, q.y - 0.02, 0.0)
				st.set_normal(n.normalized() if n.length() > 1e-4 else Vector3(0, 0, signf(q.z)))
				st.set_uv(Vector2(0.0, 0.0))
				st.set_uv2(Vector2.ZERO)
				st.add_vertex(q)
	return st.commit()

## The swarm drawn at the slice: each moth its mesh at its cut's share (a steady point under POINT of it), the motes it
## sheds, its weak light at its middle, each seal's glow.
class View extends Node3D:
	## Under this share of its span a moth is drawn as one point; its least pixels across, radius (m) and light (linear).
	const POINT := 0.3
	const POINT_PX := 2.0
	const POINT_R := 0.0015
	const POINT_LIGHT := Color(0.5, 0.44, 0.33)
	## Motes a moth sheds, one each DROP s (each hangs 0.3 s: mote.gdshader), their least pixels, radius (m) and light.
	const MOTES := 4
	const DROP := 0.075
	const MOTE_PX := 2.0
	const MOTE_R := 0.004
	const MOTE_LIGHT := Color(0.75, 0.6, 0.38)
	## A beat's shell (Shock4.beat) throws each moth it passes out of its way, drawn only: the shell's m/s, the throw (m)
	## by a great beat and a small one, s to its most, wing poses a second more.
	const SHELL := 14.0
	const THROW := Vector2(0.35, 0.18)
	const THROWN := 0.12
	const FLURRY := 16.0
	const GREAT := ["blink", "refused", "fell"]

	var swarm: Swarm:
		set(s):
			if s != swarm:
				swarm = s
				_build()
	var _mm: MultiMeshInstance3D
	var _mat: ShaderMaterial
	## The motes and points: moth i's motes at i * MOTES + k, its point at count * MOTES + i.
	var _dust: MultiMeshInstance3D
	var _dust_mat: ShaderMaterial
	var _clock := 0.0
	var _drop := PackedFloat32Array()
	var _shed := PackedInt32Array()
	var _light: OmniLight3D
	var _light4: Light4
	var _glows: Array = []
	## The beat they answer: where (pack), s since, its throw (m, inward kata).
	var _beat: Array = []

	func _init() -> void:
		transform = Transform3D(Pack4.TO_GODOT, Vector3.ZERO)

	func _ready() -> void:
		var p := get_parent() as Player4
		if p:
			p.shock.beat.connect(beat)

	func beat(kind: String, at: Vector3, end: float) -> void:
		_beat = [to_local(at), 0.0, (THROW.x if kind in GREAT else THROW.y) * (-1.0 if end < 0.0 else 1.0)]

	func _build() -> void:
		for c in get_children():
			c.free()
		_glows.clear()
		if swarm == null:
			return
		var n := swarm.p.size()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = Moth4.mesh()
		mm.instance_count = n
		_mm = MultiMeshInstance3D.new()
		_mm.multimesh = mm
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
		_mm.material_override = _mat
		_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_mm)
		var dm := MultiMesh.new()
		dm.transform_format = MultiMesh.TRANSFORM_3D
		dm.use_colors = true
		dm.use_custom_data = true
		var quad := QuadMesh.new()
		quad.size = Vector2(2, 2)
		dm.mesh = quad
		dm.instance_count = n * (MOTES + 1)
		var none := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
		for k in dm.instance_count:
			dm.set_instance_transform(k, none)
			dm.set_instance_color(k, Color.BLACK)
			dm.set_instance_custom_data(k, Color(MOTE_PX, -1e3, 0.0, 0.0) if k < n * MOTES else Color(POINT_PX, 0.0, 0.0, 1.0))
		_dust = MultiMeshInstance3D.new()
		_dust.multimesh = dm
		_dust_mat = ShaderMaterial.new()
		_dust_mat.shader = MOTE
		_dust.material_override = _dust_mat
		_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dust.custom_aabb = AABB(Vector3(-1e4, -1e4, -1e4), Vector3(2e4, 2e4, 2e4))
		add_child(_dust)
		_drop.resize(n)
		_shed.resize(n)
		for i in n:
			_drop[i] = fposmod(swarm._phase[i], DROP)
		_light = OmniLight3D.new()
		_light.light_color = Color(0.92, 0.86, 0.72)
		_light.omni_range = 2.5
		_light.omni_attenuation = 2.0
		_light.light_volumetric_fog_energy = 0.0
		_light4 = Light4.new(0.0, Light4.energy_of(WATTS), REACH)
		_light.add_child(_light4)
		add_child(_light)
		for s in swarm.seals:
			var g := OmniLight3D.new()
			g.light_color = Color(0.75, 0.85, 1.0)
			g.omni_range = 1.6
			g.omni_attenuation = 1.5
			g.light_energy = 0.0
			g.position = Vector3(s.at.x, s.at.y, s.at.z)
			add_child(g)
			_glows.append([s, g, 0.0])

	func _process(delta: float) -> void:
		visible = swarm != null
		if swarm == null:
			return
		_clock += delta
		var f := Engine.get_physics_interpolation_fraction()
		var sw := Loft4.w
		var mm := _mm.multimesh
		var dm := _dust.multimesh
		var n := swarm.p.size()
		var mote := Basis.from_scale(Vector3.ONE * MOTE_R)
		var point := Basis.from_scale(Vector3.ONE * POINT_R)
		var none := Basis.from_scale(Vector3.ZERO)
		if _beat:
			_beat[1] += delta
			if _beat[1] > 2.5:
				_beat = []
		for i in n:
			var q := swarm.was[i].lerp(swarm.p[i], f)
			var at := Vector3(q.x, q.y, q.z)
			var flurry := 0.0
			if _beat:
				var d: Vector3 = at - _beat[0]
				var u: float = (_beat[1] - d.length() / SHELL) / THROWN
				if u > 0.0:
					flurry = u * exp(1.0 - u)
					at += d.normalized() * (_beat[2] * flurry / (1.0 + d.length() / 6.0))
			if _clock >= _drop[i]:
				_drop[i] = _clock + DROP
				_shed[i] += 1
				var k := i * MOTES + _shed[i] % MOTES
				dm.set_instance_transform(k, Transform3D(mote, at))
				dm.set_instance_color(k, MOTE_LIGHT)
				dm.set_instance_custom_data(k, Color(MOTE_PX, _clock, q.w, 0.0))
			var s := Moth4.shown(q.w - sw)
			var pi := n * MOTES + i
			if s < POINT:
				mm.set_instance_transform(i, Transform3D(none, at))
				dm.set_instance_transform(pi, Transform3D(point if s > 0.0 else none, at))
				dm.set_instance_color(pi, POINT_LIGHT)
				continue
			dm.set_instance_transform(pi, Transform3D(none, at))
			var v := swarm.v[i]
			var fwd := Vector3(v.x, v.y, v.z)
			fwd = fwd / fwd.length() if fwd.length() > 0.05 else Vector3(1, 0, 0)
			var right := Vector3(0, 0, 1).cross(fwd)
			right = right.normalized() if right.length() > 0.1 else Vector3(0, 1, 0)
			var up := fwd.cross(right)
			mm.set_instance_transform(i, Transform3D(Basis(right, up, fwd) * (s * SIZE), at))
			mm.set_instance_custom_data(i, Color(swarm._phase[i], 10.0 + 4.0 * fposmod(swarm._phase[i] * 1.7, 1.0) + FLURRY * flurry, s, 0.0))
		var a := swarm._aim
		_mat.set_shader_parameter("aim", to_global(Vector3(a.x, a.y, a.z)))
		_dust_mat.set_shader_parameter("now", _clock)
		var m := swarm.mid
		_light.position = Vector3(m.x, m.y, m.z)
		_light4.w = m.w
		_light4.show_at(sw)
		for g in _glows:
			g[2] = move_toward(g[2], 1.0 if g[0].lit else 0.0, delta * 2.5)
			g[1].light_energy = 0.35 * g[2]
