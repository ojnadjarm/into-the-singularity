class_name Twist4
extends Mechanic4
## The twist (port of the pilot's bend.ts, stake and bowl, T1830-T1836): his reality bent, w a height over the floor plan.
## G drives a stake where he stands: E/Q then slide the rest of his reality, bent in between, and he walks the bend; G
## pulls it, level on his w. R held tips a bowl about him with E/Q (he stands level and still); G leaves it in place to
## walk it, G again takes it back; let go of R, it eases level.

const Z := Vector3(0, 0, 1)
## The stake's reach and the steepest bend a slide makes.
const R := 6.0
const KMAX := 1.0
## The bowl's slope far out at most, how fast it tips and eases level a second, its round middle.
const BOWL_MAX := 0.4
const TIP := 0.4
const EASE := 0.6
const ROUND := 0.5
## A slide moves the bend in steps this small, as far as he still stands.
const H := 0.02
## The slice now shown is bent (Bent.show).
static var bent := false

## A bent slice, radial about c (pack xyz, its w) over the floor plan of up: level on c.w, a tent (p: the rest's w from
## the reach on, the reach) or a bowl (p: its slope far out, its round middle).
class Bent:
	const LEVEL := 0
	const TENT := 1
	const BOWL := 2
	var kind := LEVEL
	var c: Vector4
	var p: Vector2
	var up := Vector3(0, 0, 1)

	func _init(kind_: int, c_: Vector4, p_ := Vector2.ZERO, up_ := Vector3(0, 0, 1)) -> void:
		kind = kind_
		c = c_
		p = p_
		up = up_

	## The slice's w over q.
	func at(q: Vector3) -> float:
		if kind == LEVEL:
			return c.w
		var d := q - Vector3(c.x, c.y, c.z)
		var r := (d - up * d.dot(up)).length()
		if kind == TENT:
			return c.w + (p.x - c.w) * minf(1.0, r / p.y)
		return c.w + p.x * (sqrt(r * r + p.y * p.y) - p.y)

	## Every loft and tet is cut on it from now on (twist4.gdshaderinc).
	func show() -> void:
		var was := Twist4.bent
		Twist4.bent = kind != LEVEL
		RenderingServer.global_shader_parameter_set("twist_kind", kind)
		RenderingServer.global_shader_parameter_set("twist_c", c)
		RenderingServer.global_shader_parameter_set("twist_p", p)
		RenderingServer.global_shader_parameter_set("twist_up", up)
		if Twist4.bent != was:
			Loft4.refit()

static func flat(w: float) -> Bent:
	return Bent.new(Bent.LEVEL, Vector4(0, 0, 0, w))

## A sheet nailed at c, level on wb from r on.
static func tent(wb: float, c: Vector4, r := R, up := Z) -> Bent:
	return Bent.new(Bent.TENT, c, Vector2(wb, r), up)

## A bowl about c, its slope k far out, round within a.
static func bowl(c: Vector4, k: float, a := ROUND, up := Z) -> Bent:
	return Bent.new(Bent.BOWL, c, Vector2(k, a), up)

## How steep a field (w over a point) is at q (e well over the 32-bit vectors' step).
static func slope(field: Callable, q: Vector3, up := Z, e := 1e-2) -> float:
	var ax := up.abs().max_axis_index()
	var u := Vector3.ZERO
	var v := Vector3.ZERO
	u[(ax + 1) % 3] = e
	v[(ax + 2) % 3] = e
	return Vector2(field.call(q + u) - field.call(q - u), field.call(q + v) - field.call(q - v)).length() / (2.0 * e)

## His body stands at feet, each place of it at the field's w there.
static func stands(space: Space4, field: Callable, feet: Vector4, up := Z) -> bool:
	var was := space.field
	space.field = field
	var ok := space.is_free(feet, up)
	space.field = was
	return ok

## The straight way a -> b (feet) over the floor plan, a metre up, on the field, is air.
static func joined(space: Space4, field: Callable, a: Vector3, b: Vector3, n := 400, up := Z) -> bool:
	for i in n + 1:
		var q := a.lerp(b, float(i) / n) + up
		if space.solid(Vector4(q.x, q.y, q.z, field.call(q))):
			return false
	return true

## A ray from ro along dir, its w on the field all the way: the t where it first meets rock, or far.
static func march(space: Space4, field: Callable, ro: Vector4, dir: Vector3, far := 30.0, dt := 0.02) -> float:
	var o := Vector3(ro.x, ro.y, ro.z)
	var on := func(t: float) -> Vector4:
		var q := o + dir * t
		return Vector4(q.x, q.y, q.z, field.call(q))
	var t := 0.0
	while t < far:
		if space.solid(on.call(t + dt)):
			var a := t
			var b := t + dt
			for i in 12:
				var m := (a + b) / 2.0
				if space.solid(on.call(m)):
					b = m
				else:
					a = m
			return b
		t += dt
	return far

## The stake, where it is driven; the rest's w past its reach.
var staked := false
var stake: Vector4
var wb := 0.0
## The bowl's slope far out (ana above 0); left in place (stay), its middle c.
var k := 0.0
var stay := false
var c: Vector4
var _alt := false
## The bent slice his colliders ask (a Callable does not keep its object alive).
var _ridden: Bent

func _init() -> void:
	id = "twist"
	name = "Twist"
	does = "G drives a stake: E/Q slide the rest of your reality, bent between, and you walk the bend. Hold R and tip a bowl with E/Q; G leaves it to walk."
	verbs = PackedStringArray(["alt", "turn", "slide"])
	room = "res://rooms/twist.gd"

## His reality now: the tent about the stake, the bowl about its middle (him, unless left), or level on his w.
func slice(w: Walker4) -> Bent:
	if staked:
		return tent(wb, stake, R, w.up)
	if stay or k != 0.0:
		return bowl(c if stay else w.feet, k, ROUND, w.up)
	return flat(w.feet.w)

func before(w: Walker4, i: Intent) -> void:
	var p := w.feet
	var at := Vector3(p.x, p.y, p.z)
	if i.alt and not _alt:
		if staked:
			staked = false
			w.events.append("pull")
		elif stay or k != 0.0:
			stay = not stay
			c = p
			w.events.append("leave" if stay else "take")
		else:
			staked = true
			stake = p
			wb = p.w
			w.events.append("stake")
	_alt = i.alt
	var dir := signf(i.slide)
	var left := absf(i.slide) * Walker4.SLIDE * Walker4.DT
	if staked:
		# E/Q slide the rest of his reality, up to a bend of slope KMAX, while he still stands
		while dir != 0.0 and left > 1e-9:
			var nb := clampf(wb + dir * minf(H, left), stake.w - R * KMAX, stake.w + R * KMAX)
			if nb == wb or not stands(w.space, tent(nb, stake, R, w.up).at, p, w.up):
				break
			wb = nb
			left -= H
	elif stay:
		# E/Q move the left bowl, and him on it, along w
		while dir != 0.0 and left > 1e-9:
			var cw := c + Vector4(0, 0, 0, dir * minf(H, left))
			if not stands(w.space, bowl(cw, k, ROUND, w.up).at, p, w.up):
				break
			c = cw
			left -= H
	elif i.turn:
		k = clampf(k + i.slide * TIP * Walker4.DT, -BOWL_MAX, BOWL_MAX)
		i.slide = 0.0
	else:
		k -= signf(k) * minf(absf(k), EASE * Walker4.DT)
	i.turn = false
	if not (staked or stay):
		w.space.field = Callable()
		return
	_ridden = slice(w)
	w.feet.w = _ridden.at(at)
	w.space.field = _ridden.at
	i.slide = 0.0
	var f := 1.0 / Vector2(1.0, slope(_ridden.at, at, w.up)).length()
	i.fwd *= f
	i.strafe *= f

func step(w: Walker4, _i: Intent) -> void:
	if staked or stay:
		w.feet.w = slice(w).at(Vector3(w.feet.x, w.feet.y, w.feet.z))

func slice_w(w: Walker4, at: float) -> float:
	slice(w).show()
	return at
