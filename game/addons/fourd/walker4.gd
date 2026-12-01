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
var _stuck := false

func _init(space_: Space4, feet_: Vector4, up_ := Vector3.UP) -> void:
	space = space_
	start = feet_
	set_up(up_)
	place(feet_)

## His up, an axis: forward in his frame is +z unless up is along z, then +x.
func set_up(u: Vector3) -> void:
	up = u
	var f := Vector3.BACK if absf(u.z) < 0.5 else Vector3.RIGHT
	orient = Basis(u.cross(f), u, f)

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

## Where his eye is.
func eye() -> Vector4:
	return _at(feet, eye_h)

## His slice in the world: right, up, forward, ana.
func basis() -> Array[Vector4]:
	var out: Array[Vector4] = []
	for v in slice.basis():
		out.append(to_world(v))
	return out

func tick(i: Intent) -> void:
	ticks += 1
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

## A hash of all he is: the same intents from the same start give the same one.
func state_hash() -> int:
	return hash([feet, up, eye_h, swing, slice.R, slice.F, slice.A, slice.pitch, slice.lift, fell, ticks])
