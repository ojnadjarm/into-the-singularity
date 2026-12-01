class_name Walker4
extends RefCounted
## The player's body in 4D on a Space4 at a fixed 60 Hz tick: walk, slide along w, steps, fall, his own up (port of the pilot's game.ts walker).

const HZ := 60
const DT := 1.0 / HZ
const WALK := 2.4
const SLIDE := 1.2
## The held look's swing, in quarter turns a second, eased at both ends.
const TURN := 0.8
## How fast he falls, m a second.
const FALL := 9.0
## How fast his eye follows his feet over a step, a second.
const EASE := 12.0
## His body's middle above his feet: a turn of his up pivots about it.
const MID := 0.8
## Seconds his view takes to turn a quarter turn to a new up (a flip takes twice as long).
const TURN_UP := 0.4

var space: Space4
## His feet (pack coordinates) and his up, an axis.
var feet: Vector4
var up: Vector3
## His look in his own frame (y his up); `orient` takes it to the world.
var slice := Slice4.new()
var orient: Basis
## A walked step whose ground lies more than this under his feet is refused.
var drop := 1.2
## Feet at or under it along his up: put back at start, `fell` counts it.
var sea := -INF
var start: Vector4
var fell := 0
## How far the held look has swung, 0..1, before easing.
var swing := 0.0
## His eye's height along up, easing to feet + EYE.
var eye_h := 0.0
var speed := 0.0
var ticks := 0
var events: Array[String] = []
## Flights whose up he turns to when a step takes him onto them (Space4.Flight); `rest` is his normal up, turned back to off them.
var turns: Array = []
var rest: Vector3
## His view's frame: `orient`, or easing to it after a turn from `_from`, `_angle` about `_axis` (`_ease` 0..1).
var seen: Basis
var _from: Basis
var _axis: Vector3
var _angle := 0.0
var _ease := 1.0
## Where along up from his feet the turn he eases through pivots: his middle, or a flip's halfway to the tread.
var _pivot := MID
var _stuck := false

func _init(space_: Space4, feet_: Vector4, up_ := Vector3.UP) -> void:
	space = space_
	start = feet_
	rest = up_
	set_up(up_)
	place(feet_)

## His up, an axis: forward in his frame is +z unless up is along z, then +x.
func set_up(u: Vector3) -> void:
	up = u
	var f := Vector3.BACK if absf(u.z) < 0.5 else Vector3.RIGHT
	orient = Basis(u.cross(f), u, f)
	seen = orient
	_ease = 1.0

## Put him at feet, level.
func place(p: Vector4) -> void:
	feet = p
	slice = Slice4.new()
	swing = 0.0
	eye_h = height() + Slice4.EYE

## His feet's height along up.
func height() -> float:
	return Vector3(feet.x, feet.y, feet.z).dot(up)

## p with its height along up set to h.
func _at(p: Vector4, h: float) -> Vector4:
	var ax := up.abs().max_axis_index()
	p[ax] = h * signf(up[ax])
	return p

## A vector of his frame in the world.
func to_world(v: Vector4) -> Vector4:
	var x := orient * Vector3(v.x, v.y, v.z)
	return Vector4(x.x, x.y, x.z, v.w)

## Where his eye is: through a turn of his up it swings about his middle.
func eye() -> Vector4:
	var e := Vector3(feet.x, feet.y, feet.z) + up * (_pivot + eye_h - height() - Slice4.EYE) + seen.y * (Slice4.EYE - _pivot)
	return Vector4(e.x, e.y, e.z, feet.w)

## His slice in the world as he sees it: right, up, forward, ana.
func basis() -> Array[Vector4]:
	var out: Array[Vector4] = []
	for v in slice.basis():
		var x := seen * Vector3(v.x, v.y, v.z)
		out.append(Vector4(x.x, x.y, x.z, v.w))
	return out

func tick(i: Intent) -> void:
	ticks += 1
	if _ease < 1.0:
		_ease = minf(1.0, _ease + DT / (TURN_UP * maxf(1.0, _angle / (PI / 2))))
		seen = Basis(_axis, _angle * _ease * _ease * (3.0 - 2.0 * _ease)) * _from if _ease < 1.0 else orient
	# he walks and turns his heading only on a level slice, so R and F never hold w and A is w itself
	var level := slice.lift == 0.0
	if level:
		slice.yaw(i.yaw)
	slice.look(i.pitch)
	swing = clampf(swing + (1.0 if i.turn else -1.0) * TURN * DT, 0.0, 1.0)
	slice.lift = swing * swing * (3.0 - 2.0 * swing)

	var k := maxf(1.0, Vector2(i.strafe, i.fwd).length())
	var wk := WALK * DT / k if level else 0.0
	var d := to_world(slice.R * i.strafe * wk + slice.F * i.fwd * wk + slice.A * i.slide * SLIDE * DT)
	var moved := 0.0
	var ua := up.abs().max_axis_index()
	# each axis is tried alone, so walls are slid along; a walk never steps off an edge deeper than drop
	for ax in 3:
		if ax == ua or d[ax] == 0.0:
			continue
		var q := feet
		q[ax] += d[ax]
		var hf := height()
		var h := space.ground(q, up)
		if h < hf - drop or not space.is_free(_at(q, maxf(h, hf)), up):
			continue
		feet = _at(q, maxf(h, hf))
		moved += d[ax] * d[ax]
	var walk := Vector3(d.x, d.y, d.z)
	if walk.length() > 1e-6 and sqrt(moved) < 0.2 * walk.length() and _turn(walk):
		moved = walk.length_squared()
	# a slide keeps clear of rock and on the ground he stands on
	if d.w != 0.0:
		var room := space.slide_room(feet, up)
		var dw := clampf(d.w, -room.x, room.y)
		feet.w += dw
		moved += dw * dw

	# a step down sets him down; deeper he falls, held where his body would sink into an edge he leans over
	var hf := height()
	var h := space.ground(feet, up)
	var down := h >= hf - Space4.STEP
	var f := h if down else maxf(h, hf - FALL * DT)
	if down or space.is_free(_at(feet, f), up):
		feet = _at(feet, f)
	if height() <= sea:
		fell += 1
		events.append("fell")
		set_up(rest)
		place(start)
		return
	eye_h += (height() + Slice4.EYE - eye_h) * (1.0 - exp(-EASE * DT))

	moved = sqrt(moved)
	speed = moved / DT
	var want := d.length()
	if want > 1e-6 and moved < 0.2 * want:
		if not _stuck:
			events.append("blocked")
		_stuck = true
	else:
		_stuck = false

## A walk refused at his up turns him, about his middle, to the up of a flight it takes him onto, or back to his rest up
## onto ground off it; the turned body must be free and on a tread at most a step under its feet. To an opposite up he
## flips onto a tread at most `drop` past his flipped feet: a roll about the axis he walks along (so he walks on the
## same way), pivoting halfway between his feet and the tread (so his eye's arc stays clear of both), clear of rock.
func _turn(walk: Vector3) -> bool:
	var ups: Array[Vector3] = [rest]
	for fl in turns:
		if not ups.has(fl.up):
			ups.append(fl.up)
	var a := Vector3.ZERO
	var wa := walk.abs().max_axis_index()
	a[wa] = signf(walk[wa])
	for u in ups:
		var flip := u.dot(up) < -0.5
		if u.dot(up) > 0.5:
			continue
		var c := Vector3(feet.x, feet.y, feet.z) + (up - u) * MID + walk
		var q := Vector4(c.x, c.y, c.z, feet.w)
		var g := space.ground(q, u)
		if g < c.dot(u) - (drop if flip else Space4.STEP) or (u != rest and not _turns_at(q, u, g)):
			continue
		var ax := u.abs().max_axis_index()
		q[ax] = g * signf(u[ax])
		var pivot := (-g - height()) / 2.0 if flip else MID
		var m := Vector3(feet.x, feet.y, feet.z) + up * pivot + walk
		if not space.is_free(q, u) or (flip and not _swing_free(m, pivot, a.cross(up))):
			continue
		var rise := 2.0 * Slice4.EYE - (eye_h - height()) if flip else eye_h - height() - (g - c.dot(u))
		_pivot = pivot
		var o := Basis(a, PI) * orient if flip else Basis(Quaternion(up, u)) * orient
		o = Basis(o.x.round(), o.y.round(), o.z.round())
		# the ease runs from what he sees now, the short way, a flip's roll toward a x up
		var r := Quaternion(o * seen.inverse())
		if r.w < 0.0:
			r = -r
		_from = seen
		_angle = r.get_angle()
		_axis = a if flip and _angle > PI - 1e-3 else (r.get_axis() if _angle > 1e-6 else up)
		_ease = 0.0
		orient = o
		up = u
		feet = q
		eye_h = height() + rise
		events.append("turn")
		return true
	return false

## His swing through a flip about m, pivot along up from his feet: his eye's and feet's arcs, every 15 degrees, out of
## rock, and halfway his body lying with up `side` free.
func _swing_free(m: Vector3, pivot: float, side: Vector3) -> bool:
	for k in range(1, 12):
		var d := up * cos(k * PI / 12) + side * sin(k * PI / 12)
		for p in [m + d * (Slice4.EYE - pivot), m - d * pivot]:
			if space.solid(Vector4(p.x, p.y, p.z, feet.w)):
				return false
	var h := m - side * pivot
	return space.is_free(Vector4(h.x, h.y, h.z, feet.w), side)

## A turning flight's tread with up u is the top g under q.
func _turns_at(q: Vector4, u: Vector3, g: float) -> bool:
	for fl in turns:
		if fl.up.dot(u) > 0.999:
			for t in fl.tops(Vector3(q.x, q.y, q.z), u):
				if absf(t.x - g) < 1e-5 and q.w >= t.y and q.w <= t.z:
					return true
	return false

## A hash of all he is: the same intents from the same start give the same one.
func state_hash() -> int:
	return hash([feet, up, orient, seen, _ease, _angle, eye_h, swing, slice.R, slice.F, slice.A, slice.pitch, slice.lift, fell, ticks])
