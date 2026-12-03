class_name Zone4
extends RefCounted
## T2290: a mood's place: a box in 4D (pack), whole inside, fading to nothing over feather m past each face (feather_w
## along w); a higher priority lies over a lower one (a pocket in a larger zone). Knows no room.

var lo: Vector4
var hi: Vector4
var feather := 1.5
var feather_w := 0.3
var mood: Mood
var priority := 0

func _init(lo_ := Vector4.ZERO, hi_ := Vector4.ZERO, mood_: Mood = null, feather_ := 1.5, feather_w_ := 0.3, priority_ := 0) -> void:
	lo = lo_
	hi = hi_
	mood = mood_
	feather = feather_
	feather_w = feather_w_
	priority = priority_

## How much of it is at p: 1 inside the box, 0 past its feather.
func weight(p: Vector4) -> float:
	var out := 1.0
	for a in 4:
		var f := feather_w if a == 3 else feather
		out *= _ramp(p[a], lo[a] - f, lo[a]) * (1.0 - _ramp(p[a], hi[a], hi[a] + f))
	return out

static func _ramp(x: float, a: float, b: float) -> float:
	return smoothstep(a, b, x) if b > a else (1.0 if x >= b else 0.0)
