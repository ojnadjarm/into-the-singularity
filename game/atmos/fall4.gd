class_name Fall4
extends RefCounted
## T2290: the pull toward the holes (Void4.holes()): the way to each (world), its ring in w (the angle about it inside
## which light from behind it is turned: wider ana and deeper in the walk), the walk's depth; kept in Field4 each frame.

## A ring by its hole's canvas half; how much wider a w ana (none under FLOOR of it), and at the walk's end by its start.
const RING := 0.3
const RING_W := 0.5
const FLOOR := 0.4
const DEEP := 0.6

## How deep the walk is: 0 at its start, 1 at the singularity.
static var depth := 0.0
## The holes at the slice now: the way (world) and the ring (w).
static var now: Array[Vector4] = []

## The way to hole i (world).
static func dir(i: int) -> Vector3:
	var h: Vector4 = Void4.holes()[i]
	return Vector3(h.x, h.y, h.z)

## Hole i's ring at w (radians).
static func ring(i: int, w: float) -> float:
	return Void4.HOLES[i][3] * RING * (1.0 + DEEP * depth) * maxf(1.0 + RING_W * w, FLOOR)

## A stage's depth: its place along the walk (the chamber first, the hub's rooms in order).
static func depth_of(room: Room4) -> float:
	var ids: Array = ["chamber"] + Hub.rooms().map(func(r: Room4) -> String: return r.id)
	var at := ids.find(room.id)
	return clampf(float(maxi(at, 0)) / float(ids.size() - 1), 0.0, 1.0)

## A frame at w: the rings there, Field4's fall.
static func tick(w: float) -> void:
	var hs := Void4.holes()
	if now.size() == hs.size() and not now.is_empty() and is_equal_approx(now[0].w, ring(0, w)):
		return
	now.clear()
	for i in hs.size():
		now.append(Vector4(hs[i].x, hs[i].y, hs[i].z, ring(i, w)))
	Field4.fall(now, depth)
