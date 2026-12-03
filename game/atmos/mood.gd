class_name Mood
extends Resource
## T2290: a mood as values only, colours as Godot takes them: the fill (its colour, energy, the sky's share of it), how
## open to the sky a place is (0 shut: no sky in its fill or its damp stone), the depth haze and floor mist (mist_at: the
## mist's height, world y), the lit haze (haze: its colour, haze_k: its density).

@export var fill := Color(0.42, 0.52, 0.66)
@export var fill_light := 1.0
@export var sky_share := 0.2
@export_range(0.0, 1.0) var sky_open := 1.0
@export var fog := Color(0.035, 0.036, 0.042)
@export var fog_k := 0.02
@export var mist := 0.0
@export var mist_at := 0.0
@export var haze := Color.WHITE
@export var haze_k := 0.0

const FIELDS := ["fill", "fill_light", "sky_share", "sky_open", "fog", "fog_k", "mist", "mist_at", "haze", "haze_k"]

## The moods blended by weights (normalised here).
static func mix(moods: Array[Mood], weights: PackedFloat32Array) -> Mood:
	var sum := 0.0
	for x in weights:
		sum += x
	var out := Mood.new()
	for f in FIELDS:
		var v: Variant = moods[0].get(f) * 0.0
		for i in moods.size():
			v += moods[i].get(f) * (weights[i] / sum)
		out.set(f, v)
	return out

## The same values as m.
func same(m: Mood) -> bool:
	return m != null and FIELDS.all(func(f: String) -> bool: return get(f) == m.get(f))
