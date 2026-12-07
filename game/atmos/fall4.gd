class_name Fall4
extends RefCounted
## T2290: the pull toward the holes (Void4.holes()): the way to each (world), its ring in w (the angle about it inside
## which light from behind it is turned: wider ana and deeper in the walk), the walk's depth; kept in Field4 each frame.
## T2367: a beat (Shock4.beat) swells the rings (an ana beat or one with no end; a kata beat narrows them) and they
## ring back to rest: the lens bends the stone about a hole by it. T2373, T2466: space is bent about the great hole by
## the swell (ShockPass: the hole swells, the stone round it drawn in), a hole in sight or not.

## A ring by its hole's canvas half; how much wider a w ana (none under FLOOR of it), and at the walk's end by its start.
const RING := 0.3
const RING_W := 0.5
const FLOOR := 0.4
const DEEP := 0.6
## A beat's swell: a ring's share by a great beat and a small one, s it dies over, swings a second, the least a ring keeps.
const GULP := Vector2(0.8, 0.3)
const GREAT := ["blink", "refused", "fell", "impact"]
const GULP_FALL := 0.5
const GULP_HZ := 1.7
const GULP_FLOOR := 0.35
## The rad space is bent to the great hole a unit of swell (shock.glsl's WARP shapes it); the swell under which none.
const SWAY := 0.05
const SWAY_END := 0.01

## How deep the walk is: 0 at its start, 1 at the singularity.
static var depth := 0.0
## The holes at the slice now: the way (world) and the ring (w).
static var now: Array[Vector4] = []
## The beat's swell now (a ring's share, under 0 narrower); its first and s since.
static var gulp := 0.0
static var _amp := 0.0
static var _t := 0.0

## The way to hole i (world).
static func dir(i: int) -> Vector3:
	var h: Vector4 = Void4.holes()[i]
	return Vector3(h.x, h.y, h.z)

## Hole i's ring at w (radians).
static func ring(i: int, w: float) -> float:
	return Void4.HOLES[i][3] * RING * (1.0 + DEEP * depth) * maxf(1.0 + RING_W * w, FLOOR) * maxf(1.0 + gulp, GULP_FLOOR)

## A beat (Shock4.beat): the rings swell from where they are, narrow at a kata end.
static func beat(kind: String, _at: Vector3, end: float) -> void:
	_amp = clampf(gulp + (GULP.x if kind in GREAT else GULP.y) * (-1.0 if end < 0.0 else 1.0), -1.0, 1.0)
	_t = 0.0
	gulp = _amp

## The bend now: the way to the great hole (world) by its rad (under 0: away).
static func pull() -> Vector3:
	return dir(0) * (gulp * SWAY) if absf(gulp) > SWAY_END else Vector3.ZERO

## No swell.
static func still() -> void:
	_amp = 0.0
	gulp = 0.0

## A stage's depth: its place along the walk (the chamber first, the hub's rooms in order).
static func depth_of(room: Room4) -> float:
	var ids: Array = ["chamber"] + Hub.rooms().map(func(r: Room4) -> String: return r.id)
	var at := ids.find(room.id)
	return clampf(float(maxi(at, 0)) / float(ids.size() - 1), 0.0, 1.0)

## The swell rung on dt s (Shock4's tick: its shells' clock).
static func step(dt: float) -> void:
	if _amp == 0.0:
		return
	_t += dt
	gulp = _amp * exp(-_t / GULP_FALL) * cos(TAU * GULP_HZ * _t)
	if absf(_amp) * exp(-_t / GULP_FALL) < 2e-3:
		still()

## A frame at w: the rings there, Field4's fall.
static func tick(w: float) -> void:
	var hs := Void4.holes()
	if now.size() == hs.size() and not now.is_empty() and is_equal_approx(now[0].w, ring(0, w)):
		return
	now.clear()
	for i in hs.size():
		now.append(Vector4(hs[i].x, hs[i].y, hs[i].z, ring(i, w)))
	Field4.fall(now, depth)
