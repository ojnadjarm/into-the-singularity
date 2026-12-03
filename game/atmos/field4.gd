class_name Field4
extends RefCounted
## T2290: the shared 4D state every atmosphere piece reads, as shader globals: slice_w (Loft4 sets it), slide_v (the
## slice's w speed by a slide's, signed, 0 at rest), fall_0..2 (the way to each hole, world, and its ring's angle in w)
## and fall_depth (0 at the walk's start, 1 at the singularity).

## How fast slide_v follows the slice (1/s), and under what it is 0.
const EASE := 12.0
const REST := 0.002

static var slide_v := 0.0
static var _w := NAN

## A frame: slide_v from how far the slice moved.
static func tick(w: float, dt: float) -> void:
	var raw := 0.0 if is_nan(_w) or dt <= 0.0 else clampf((w - _w) / dt / Walker4.SLIDE, -1.0, 1.0)
	_w = w
	var v := lerpf(slide_v, raw, 1.0 - exp(-EASE * dt))
	v = 0.0 if absf(v) < REST and raw == 0.0 else v
	if v != slide_v:
		slide_v = v
		RenderingServer.global_shader_parameter_set("slide_v", v)

## The fall: the way to each hole (world) and its ring's angle (w of the Vector4), and how deep the walk is.
static func fall(holes: Array[Vector4], depth: float) -> void:
	for i in 3:
		RenderingServer.global_shader_parameter_set("fall_%d" % i, holes[i] if i < holes.size() else Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("fall_depth", depth)

## A new place: slide_v starts at rest.
static func reset() -> void:
	_w = NAN
	slide_v = 0.0
	RenderingServer.global_shader_parameter_set("slide_v", 0.0)
