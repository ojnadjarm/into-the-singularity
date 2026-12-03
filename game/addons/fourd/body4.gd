class_name Body4
extends RefCounted
## A loose body (M6): lofts and their Space4 shapes with one shift along w; its cut and its colliders move by it.

## A shape of a body as the space sees it: its base moved by the body's shift along w.
class Moved:
	var base: Object
	var shift := 0.0

	func _init(base_: Object) -> void:
		base = base_

	func aabb() -> AABB:
		return base.aabb()

	func solid(p: Vector4) -> bool:
		return base.solid(p - Vector4(0, 0, 0, shift))

	func blocks(a: Vector3, b: Vector3) -> PackedVector2Array:
		var out: PackedVector2Array = base.blocks(a, b)
		for i in out.size():
			out[i] += Vector2(shift, shift)
		return out

	func tops(p: Vector3, up: Vector3) -> PackedVector3Array:
		var out: PackedVector3Array = base.tops(p, up)
		for i in out.size():
			out[i] += Vector3(0, shift, shift)
		return out

var lofts: Array[Pack4.Loft] = []
var parts: Array = []
## Iron-banded: he can hold it.
var banded := true
## How far along w it lies from where it was made; its shapes and drawn lofts follow.
var shift := 0.0:
	set(v):
		shift = v
		for m in parts:
			m.shift = v
		for n in _views:
			if is_instance_valid(n):
				n.set_instance_shader_parameter("shift", v)
				if n is Loft4:
					n.fit()
## Drawn or not (a seed planted, a tree taken back): its views follow.
var shown := true:
	set(v):
		shown = v
		for n in _views:
			if is_instance_valid(n):
				n.visible = v
var _views: Array[GeometryInstance3D] = []

func _init(lofts_: Array[Pack4.Loft], shapes: Array) -> void:
	lofts = lofts_
	for s in shapes:
		parts.append(Moved.new(s))

## Its shapes join the space's colliders and it joins the space's bodies.
func add_to(space: Space4) -> void:
	for m in parts:
		space.add(m)
	space.bodies.append(self)

## Its shapes leave the space's colliders and it leaves the space's bodies.
func take_from(space: Space4) -> void:
	for m in parts:
		space.remove(m)
	space.bodies.erase(self)

## A drawn loft of it (Loft4, any loft shader) is cut at its shift from now on.
func show(node: GeometryInstance3D) -> void:
	_views.append(node)
	node.set_instance_shader_parameter("shift", shift)
	if node is Loft4:
		node.fit()
	node.visible = shown

## The CPU cut of one of its lofts at w (Loft4.cut).
func cut(lo: Pack4.Loft, w: float) -> PackedVector3Array:
	return Loft4.cut(lo, w - shift)

## It may move dw along w: on the way no shape of it meets rock, another body or his body (walker, if given).
func can_move(space: Space4, dw: float, walker: Walker4 = null) -> bool:
	var him: Array = space._body(walker.feet, walker.up) if walker else []
	for m in parts:
		var box: AABB = m.aabb()
		var a := box.position
		var b := box.end
		for s in m.blocks(a, b):
			var on := Vector2(s.x + minf(dw, 0.0), s.y + maxf(dw, 0.0))
			for sh in space._near(a, b):
				if parts.has(sh):
					continue
				for t in sh.blocks(a, b):
					if t.x < on.y and t.y > on.x:
						return false
			if walker and a.x < him[1].x and b.x > him[0].x and a.y < him[1].y and b.y > him[0].y and a.z < him[1].z and b.z > him[0].z \
					and walker.feet.w - Space4.BODY < on.y and walker.feet.w + Space4.BODY > on.x:
				return false
	return true

## How far along the ray from eye (dir a unit) it is first met within reach, its boxes grown by grace, among its shapes
## whole at w; INF where it is not.
func hit(eye: Vector3, dir: Vector3, w: float, reach: float, grace: float) -> float:
	var best := INF
	for m in parts:
		var box: AABB = m.aabb().grow(grace)
		var whole := false
		for s in m.blocks(box.position, box.end):
			whole = whole or (w >= s.x and w <= s.y)
		if not whole:
			continue
		var t := _ray(box, eye, dir)
		if t <= reach and t < best:
			best = t
	return best

## The ray's first meeting with box (0 from inside), or INF.
static func _ray(box: AABB, o: Vector3, d: Vector3) -> float:
	var t0 := 0.0
	var t1 := INF
	for i in 3:
		if absf(d[i]) < 1e-9:
			if o[i] < box.position[i] or o[i] > box.end[i]:
				return INF
			continue
		var a := (box.position[i] - o[i]) / d[i]
		var b := (box.end[i] - o[i]) / d[i]
		t0 = maxf(t0, minf(a, b))
		t1 = minf(t1, maxf(a, b))
	return t0 if t0 <= t1 else INF
