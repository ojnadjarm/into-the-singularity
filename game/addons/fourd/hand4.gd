class_name Hand4
extends RefCounted
## The hand's mark (T2202): what use would take now, chalked on the thing before he presses: four corners, and in
## the two colours of w what E/Q will then do to it.

## A quarter of w: the step a body's way is felt out by.
const STEP := 0.25
## The hand's own chalk (no side of w) at the slide cue's L 32; a stroke's half width; m off the surface.
const CHALK := Color(0.3, 0.3, 0.29)
const WIDE := 0.006
const LIFT := 0.02
## The corners: half the square they frame, an arm, the gap to what E/Q do.
const FRAME := 0.1
const ARM := 0.04
const GAP := 0.03
## A wheel's arcs: m outside its rim, strokes a quarter turn; half its box along the axle.
const RIM := 0.08
const ARC := 8
const HUB := 0.08
## A bed's ticks: half lengths at one, two and three along w (sprout, waist, boughs), m apart (all three on the soil).
const GROW := [0.03, 0.08, 0.16]
const GROWN := 0.12
## A body's chalk lies on soot, wider and nearer the face (T2204): on the dark oak the chalk alone is the oak's own tone.
const SOOT := Color(0.04, 0.04, 0.05)
const SOOT_WIDE := 0.018
## m his look may leave a body's mark before it is chalked again.
const STRAY := 0.6

## What use would take: "" (nothing), "hold", "plant", "take" or "wheel".
class Offer:
	var kind := ""
	var thing: Object
	## In his hand now: a held body, a wheel turning.
	var held := false
	## How far E/Q take it each way (kata, ana): w for a body, 1 or 0 quarter turns for a wheel.
	var room := Vector2.ZERO

## What a press of use would take at his look (or holds now), asked as hold, sow and the wheel ask.
static func offer(w: Walker4, hold: Hold4) -> Offer:
	var o := Offer.new()
	var body: Body4 = hold.held if hold.held else Hold4.focus(w)
	if body:
		o.kind = "hold"
		o.thing = body
		o.held = hold.held != null
		o.room = reach(body, w)
		return o
	var bed := Sow4.focus(w)
	if bed and (not bed.planted or (w.feet.w - bed.at() >= 0.0 and w.feet.w - bed.at() <= Sow4.SPROUT)):
		o.kind = "take" if bed.planted else "plant"
		o.thing = bed
		return o
	for wh in w.space.wheels:
		if wh.turning != 0:
			o.kind = "wheel"
			o.thing = wh
			o.held = true
			return o
	var at := Wheel4.focus(w)
	if at:
		o.kind = "wheel"
		o.thing = at
		o.room = Vector2(0.0 if Wheel4.refuses(at, w, at.rest - 1) else 1.0, 0.0 if Wheel4.refuses(at, w, at.rest + 1) else 1.0)
	return o

## How far along w a body can be taken each way (kata, ana), to a quarter, up to the slide cue's cap (his own way is
## the line under his feet).
static func reach(b: Body4, w: Walker4) -> Vector2:
	var out := Vector2.ZERO
	var n := int(Slide4.CAP / STEP)
	for side in 2:
		var way := -1.0 if side == 0 else 1.0
		# can_move sweeps the whole span, so a way free to k quarters is free to every k below it
		var lo := 0
		var hi := n
		while lo < hi:
			var mid := (lo + hi + 1) / 2
			if b.can_move(w.space, way * mid * STEP, w):
				lo = mid
			else:
				hi = mid - 1
		out[side] = lo * STEP
	return out

## What use would take now.
var now := Offer.new()
var _mesh: ImmediateMesh
var _mat: ShaderMaterial
var _frame := []
var _drawn := []
static var _keys := {}

## The box about a body's first loft at its first key, kept.
static func first_key(b: Body4) -> AABB:
	var lo: Pack4.Loft = b.lofts[0]
	if not _keys.has(lo):
		var box := AABB(lo.keys[0][0], Vector3.ZERO)
		for v in lo.keys[0]:
			box = box.expand(v)
		_keys[lo] = box
	return _keys[lo]

## Where the ray from o along d enters box and that face's outward normal: [t, normal]; [INF, zero] where it misses.
static func enter(box: AABB, o: Vector3, d: Vector3) -> Array:
	var t0 := 0.0
	var t1 := INF
	var n := Vector3.ZERO
	for i in 3:
		if absf(d[i]) < 1e-9:
			if o[i] < box.position[i] or o[i] > box.end[i]:
				return [INF, Vector3.ZERO]
			continue
		var a := (box.position[i] - o[i]) / d[i]
		var b := (box.end[i] - o[i]) / d[i]
		if minf(a, b) > t0:
			t0 = minf(a, b)
			n = Vector3.ZERO
			n[i] = -signf(d[i])
		t1 = minf(t1, maxf(a, b))
	return [t0, n] if t0 <= t1 else [INF, Vector3.ZERO]

## The place on a box's face of normal n nearest p that keeps the corners' square on it (centred where it is too small).
static func on_face(box: AABB, n: Vector3, p: Vector3) -> Vector3:
	var out := p
	for j in 3:
		if n[j] != 0.0:
			out[j] = box.end[j] if n[j] > 0.0 else box.position[j]
		elif box.size[j] > 2.0 * FRAME:
			out[j] = clampf(p[j], box.position[j] + FRAME, box.end[j] - FRAME)
		else:
			out[j] = box.position[j] + box.size[j] / 2.0
	return out

## Where an offer's mark lies (pack coordinates): [at, right, up, a wheel's arc radius].
static func place(o: Offer, w: Walker4) -> Array:
	var e := w.eye()
	var eye := Vector3(e.x, e.y, e.z)
	var b := w.basis()
	# his basis x is the camera's left: kata (blue) goes to the screen's left, as Q to the left of E
	var right := -Vector3(b[0].x, b[0].y, b[0].z)
	var fwd := Vector3(b[2].x, b[2].y, b[2].z).normalized()
	if o.kind == "wheel":
		var wh: Wheel4.Wheel = o.thing
		var y := wh.axle.normalized()
		var u := w.up - y * w.up.dot(y)
		u = (u if u.length() > 1e-3 else right - y * right.dot(y)).normalized()
		var side := 1.0 if y.dot(eye - wh.at) >= 0.0 else -1.0
		return [wh.at + y * side * (HUB + LIFT), y.cross(u), u, wh.radius + RIM]
	var n := Vector3.ZERO
	n[fwd.abs().max_axis_index()] = -signf(fwd[fwd.abs().max_axis_index()])
	var at := eye + fwd
	if o.kind == "hold":
		var body: Body4 = o.thing
		var near := INF
		for m in body.parts:
			var box: AABB = m.aabb()
			var whole := false
			for s in m.blocks(box.position, box.end):
				whole = whole or (w.feet.w >= s.x and w.feet.w <= s.y)
			var hit := enter(box.grow(Hold4.GRACE), eye, fwd)
			if whole and hit[0] < near:
				near = hit[0]
				if hit[1] != Vector3.ZERO:
					n = hit[1]
				at = on_face(box, n, eye + fwd * hit[0])
	else:
		# about the seed, or the sprout (the tree's first key), on the soil the seed lies on (the bed's box top is its kerb)
		var bed: Sow4.Bed = o.thing
		var seed := first_key(bed.seed)
		var c := first_key(bed.tree if bed.planted else bed.seed).get_center()
		n = w.up
		at = c - n * c.dot(n) + n * (seed.get_center().dot(n) - absf(seed.size.dot(n)) / 2.0)
	var r := right - n * right.dot(n)
	r = (r if r.length() > 1e-3 else fwd.cross(n)).normalized()
	return [at + n * LIFT, r, n.cross(r), 0.0]

## The mark's chalk as [from, to, half width, colour] strokes: four corners about `at` (a closed square while held),
## then what E/Q will do: a body's line each way as long as it can go (the floor cue's scale and ticks), a wheel's
## quarter arc each way it turns (radius rho from its top; r the way its top goes on ana), a bed's ticks rising toward ana.
static func strokes(o: Offer, at: Vector3, r: Vector3, u: Vector3, rho := 0.0) -> Array:
	var out := []
	var arm := FRAME if o.held else ARM
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var c: Vector3 = at + r * sx * FRAME + u * sy * FRAME
			out.append([c, c - r * sx * arm, u * WIDE, CHALK])
			out.append([c, c - u * sy * arm, r * WIDE, CHALK])
	var inks := [Slide4.CHALK_KATA, Slide4.CHALK_ANA]
	for side in 2:
		var way := -1.0 if side == 0 else 1.0
		var a: Vector3 = at + r * way * (FRAME + GAP)
		if o.kind == "hold":
			var l: float = Slide4.bar(o.room)[side]
			if l > 0.0:
				out.append([a, a + r * way * l, u * WIDE, inks[side]])
				for k in range(1, int(l / Slide4.SCALE + 1e-4) + 1):
					var t := a + r * way * (k * Slide4.SCALE)
					out.append([t - u * Slide4.TICK.y, t + u * Slide4.TICK.y, r * Slide4.TICK.x, inks[side]])
		elif o.kind == "wheel" and o.room[side] > 0.0:
			var p: Vector3 = at + u * rho
			for k in range(1, ARC + 1):
				var th := way * (PI / 2.0) * k / ARC
				var q: Vector3 = at + (u * cos(th) + r * sin(th)) * rho
				out.append([p, q, (p - at).normalized() * WIDE, inks[side]])
				p = q
			out.append([p - r * way * Slide4.TICK.y, p + r * way * Slide4.TICK.y, u * Slide4.TICK.x, inks[side]])
		elif o.kind in ["plant", "take"] and side == 1:
			out.append([a, a + r * (GROW.size() * GROWN), u * WIDE, inks[1]])
			for k in GROW.size():
				var t := a + r * ((k + 1) * GROWN)
				out.append([t - u * GROW[k], t + u * GROW[k], r * Slide4.TICK.x, inks[1]])
	return out

## After his tick: the offer now, its mark drawn again when it changed; chalk stays where it was first drawn on a thing.
func step(w: Walker4, hold: Hold4) -> void:
	var was := now
	now = offer(w, hold)
	if _mesh == null:
		return
	var s := []
	if now.kind != "":
		var p := place(now, w)
		if now.thing != was.thing or now.kind != was.kind or _frame.is_empty() or (now.kind == "hold" and not now.held and p[0].distance_to(_frame[0]) > STRAY):
			_frame = p
		s = strokes(now, _frame[0], _frame[1], _frame[2], _frame[3])
	if s != _drawn:
		_drawn = s
		_draw()

## The node the mark is drawn in.
func view() -> Node3D:
	_mesh = ImmediateMesh.new()
	_mat = ShaderMaterial.new()
	_mat.shader = Slide4.CUE
	var n := MeshInstance3D.new()
	n.mesh = _mesh
	n.transform = Transform3D(Pack4.TO_GODOT, Vector3.ZERO)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func _draw() -> void:
	_mesh.clear_surfaces()
	if _drawn.is_empty():
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat)
	if now.kind == "hold":
		var down: Vector3 = (_frame[1] as Vector3).cross(_frame[2]) * (LIFT / 2.0)
		for k in _drawn.size():
			var d: Vector3 = (_drawn[k][1] - _drawn[k][0]).normalized() * (SOOT_WIDE - WIDE)
			_quad(_drawn[k][0] - down - d, _drawn[k][1] - down + d, (_drawn[k][2] as Vector3).normalized() * SOOT_WIDE, SOOT, k * 1.7 + 0.5)
	for k in _drawn.size():
		_quad(_drawn[k][0], _drawn[k][1], _drawn[k][2], _drawn[k][3], k * 1.7)
	_mesh.surface_end()

## One stroke from a to b, h its half width across.
func _quad(a: Vector3, b: Vector3, h: Vector3, c: Color, seed: float) -> void:
	var l := a.distance_to(b)
	_mesh.surface_set_color(c.srgb_to_linear())
	for v in [[a - h, 0.0, -1.0], [b - h, l, -1.0], [b + h, l, 1.0], [a - h, 0.0, -1.0], [b + h, l, 1.0], [a + h, 0.0, 1.0]]:
		_mesh.surface_set_uv(Vector2(v[1], v[2]))
		_mesh.surface_set_uv2(Vector2(seed, 0.0))
		_mesh.surface_add_vertex(v[0])
