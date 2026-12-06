class_name Mood4Adapter
extends RefCounted
## T2290: today's rooms through the atmosphere: a room's Mood4 row as a Mood over one zone (the room's stone, HAZE_PAST
## and a feather past it, every w), sky_open from its key; the lit haze as its rig left it on env. None in the painted look.

const PAST := 1.5
const FEATHER := 1.5
const ALL_W := 1e6
## A shut room's fill by an open one's: the sky's violet gone from its damp stone, its light given back neutral.
const SHUT_FILL := 1.45

static func zones(room: Room4, env: Environment) -> Array[Zone4]:
	var out: Array[Zone4] = []
	if not Look4.mood:
		return out
	var box := AABB(Vector3(room.start.x, room.start.y, room.start.z), Vector3.ZERO)
	for lo in Dressed4.lofts(room):
		for p in lo.keys[0]:
			box = box.expand(p)
	box = box.grow(PAST)
	out.append(Zone4.new(Vector4(box.position.x, box.position.y, box.position.z, -ALL_W),
		Vector4(box.end.x, box.end.y, box.end.z, ALL_W), mood(room, env), FEATHER))
	return out

## The room's mood: Mood4's fill, fog and mist; the lit haze env holds.
static func mood(room: Room4, env: Environment) -> Mood:
	var m := Look4.mood
	var out := Mood.new()
	out.fill = Look4.shown(m.fill)
	out.fill_light = Look4.SKY_LIGHT * (1.0 if room.lamp_lit else Look4.DIM) * m.fill_k
	out.sky_share = Look4.SKY_SHARE
	out.sky_open = 1.0 if room.key else 0.0
	out.fill_light *= lerpf(SHUT_FILL, 1.0, out.sky_open)
	out.fog = Look4.shown(m.fog)
	out.fog_k = m.fog_k
	out.mist = m.mist
	out.mist_at = (Pack4.TO_GODOT * Vector3(0.0, 0.0, room.start.z + 0.5)).y
	out.haze = env.volumetric_fog_albedo
	out.haze_k = env.volumetric_fog_density
	return out
