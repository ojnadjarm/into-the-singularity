class_name Slice4
extends RefCounted
## The player's 4D position and the 3D slice he sees (port of the pilot's camera.ts).

const EYE := 1.6
const UP := Vector4(0, 1, 0, 0)

var pos := Vector4(0, EYE, 0, 0)
## Level frame: right, forward, ana (the hidden direction).
var R := Vector4(1, 0, 0, 0)
var F := Vector4(0, 0, 1, 0)
var A := Vector4(0, 0, 0, 1)
var pitch := 0.0
## 0 = his own slice, 1 = right axis fully turned into ana.
var lift := 0.0
var theta: float:
	get: return lift * PI / 2.0

## Right axis of the slice he sees.
func view_r() -> Vector4:
	return R * cos(theta) + A * sin(theta)

## The direction he cannot see.
func view_a() -> Vector4:
	return R * -sin(theta) + A * cos(theta)

## Turn within the visible slice.
func yaw(phi: float) -> void:
	var u := F
	var v := view_r()
	var b := Math4.orthonormalize([Math4.rotate_plane(F, u, v, phi), Math4.rotate_plane(R, u, v, phi), Math4.rotate_plane(A, u, v, phi)])
	F = b[0]
	R = b[1]
	A = b[2]

func look(d_pitch: float) -> void:
	pitch = clampf(pitch + d_pitch, -1.2, 1.2)

## Walk in the visible slice; flat ignores the lift (Flatland).
func move(strafe: float, fwd: float, flat := false) -> void:
	pos += (R if flat else view_r()) * strafe + F * fwd

## Back to a slice that holds no w, keeping his heading where possible.
func level() -> void:
	var f := Vector4(F.x, 0, F.z, 0).normalized() if Vector2(F.x, F.z).length() > 1e-3 else Vector4(0, 0, 1, 0)
	F = f
	R = Vector4(f.z, 0, -f.x, 0)
	A = Vector4(0, 0, 0, 1)
	lift = 0.0

## Slice basis with pitch applied: right, up, forward, ana.
func basis() -> Array[Vector4]:
	var c := cos(pitch)
	var s := sin(pitch)
	return [view_r(), F * -s + UP * c, F * c + UP * s, view_a()]
