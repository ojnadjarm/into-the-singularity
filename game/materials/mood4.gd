class_name Mood4
extends RefCounted
## T2281: a room's own mood in the rendered look, as data over BASE (colours linear, places pack): its stone's story
## (loft_render.gdshader's stain, grime, streak, moss, soot, frost), where its light pools, its fill and soft key, its
## key's colour, its depth haze and floor mist, and what drifts in its air (drift.gdshader).

const DRIFT := preload("res://materials/drift.gdshader")
## stone: the stone's colour by the look's; stain: its patches' colour by the stone's, stain_k of it; grime in its
## hollows; streak: damp run down its walls; moss (its colour, moss_k), soot (under the ceiling), frost: 0 none.
## tall: m from his start's floor to the ceiling; pool_r: m about its light the fill holds whole, pool_under: the share
## of it far off. fill, fill_k: the sky's light; soft, soft_from, soft_k: the soft key. key: its key's colour (null:
## the great hole's), beam: its shafts' light in the air by the look's. fog, fog_k: the depth haze's colour and
## density; mist: the floor mist's density. haze, haze_k: the lit haze's colour (null: the hall's) and density.
## motes: n, tint, gain, vel (m/s), sway (m), flicker (Hz), swirl (rad/s about x), px (least pixels across).
const BASE := {
	"stone": Color(1.0, 1.0, 1.0), "stain": Color(0.8, 0.72, 0.62), "stain_k": 0.35, "grime": 0.5, "streak": 0.35,
	"moss": Color(0.06, 0.075, 0.04), "moss_k": 0.0, "soot": 0.3, "frost": 0.0,
	"tall": 4.0, "pool_r": 6.0, "pool_under": 0.55,
	"fill": Color(0.42, 0.52, 0.66), "fill_k": 1.0, "soft": Color(1.0, 0.82, 0.62), "soft_from": Vector3(0.55, 0.6, 0.58), "soft_k": 1.0,
	"key": null, "beam": 1.0,
	"fog": Color(0.035, 0.036, 0.042), "fog_k": 0.02, "mist": 0.0,
	"haze": null, "haze_k": 1.0,
	"motes": {"n": 300, "tint": Color(1.0, 0.82, 0.6), "gain": 0.3, "vel": Vector3(0.02, 0.01, -0.015), "sway": 0.3, "flicker": 0.0, "swirl": 0.0, "px": 1.5},
}
const ROOMS := {
	# the landing: the Well's own ochre air, gold dust sinking, soot over its lanterns
	"chamber": {"stain": Color(0.8, 0.68, 0.5), "stain_k": 0.5, "soot": 0.45, "tall": 6.0, "pool_r": 10.0, "fog": Color(0.045, 0.038, 0.03), "fog_k": 0.012,
		"motes": {"n": 360, "tint": Color(1.0, 0.8, 0.5), "gain": 0.45, "vel": Vector3(0.01, 0.01, -0.03), "px": 2.0}},
	# the draught: a cold wind along the gallery from the door he cannot walk to, the stone scoured blue-grey
	"slide": {"stone": Color(0.94, 0.97, 1.05), "stain": Color(0.66, 0.7, 0.74), "streak": 0.5, "soot": 0.15, "tall": 6.0, "pool_r": 10.0,
		"fog": Color(0.03, 0.036, 0.046), "fog_k": 0.016,
		"motes": {"n": 420, "tint": Color(0.8, 0.88, 1.0), "gain": 0.45, "vel": Vector3(0.1, 0.7, 0.0), "sway": 0.12, "px": 1.8}},
	# the inverted stair: bone-pale, its dust falling up to the flight hung overhead
	"hung": {"stone": Color(1.06, 1.03, 0.97), "stain": Color(0.84, 0.78, 0.66), "soot": 0.0, "grime": 0.6, "tall": 6.0, "pool_r": 10.0,
		"fog": Color(0.044, 0.042, 0.038), "fog_k": 0.014,
		"motes": {"n": 420, "tint": Color(1.0, 0.94, 0.8), "gain": 0.5, "vel": Vector3(0.0, 0.01, 0.14), "sway": 0.15, "px": 2.0}},
	# the leaning: rust-run walls, its dust falling sideways to the flight that lies on its side
	"side": {"stain": Color(0.74, 0.56, 0.42), "stain_k": 0.5, "streak": 0.7, "tall": 6.0, "pool_r": 10.0, "fog": Color(0.042, 0.036, 0.032), "fog_k": 0.014,
		"motes": {"n": 420, "tint": Color(1.0, 0.8, 0.58), "gain": 0.5, "vel": Vector3(0.0, 0.16, 0.0), "sway": 0.15, "px": 2.0}},
	# the gaol: rust under its iron, lamp-black on the vault, a brown still air
	"bar": {"stain": Color(0.72, 0.5, 0.36), "stain_k": 0.6, "grime": 0.55, "streak": 0.6, "soot": 0.55, "tall": 4.5, "pool_r": 5.0, "pool_under": 0.5,
		"fog": Color(0.04, 0.03, 0.022), "fog_k": 0.03, "motes": {"n": 200, "tint": Color(1.0, 0.72, 0.42), "gain": 0.4, "vel": Vector3(0.0, 0.0, -0.01), "sway": 0.4, "px": 2.0}},
	# the nave adrift: scoured pale by the fall, ash streaming to the great hole
	"raft": {"stone": Color(1.06, 1.0, 0.94), "stain": Color(0.7, 0.62, 0.52), "stain_k": 0.45, "grime": 0.55, "streak": 0.2, "soot": 0.15,
		"tall": 6.0, "pool_r": 12.0, "pool_under": 0.6, "fog": Color(0.05, 0.04, 0.034), "fog_k": 0.012,
		"motes": {"n": 520, "tint": Color(1.0, 0.78, 0.55), "gain": 0.5, "vel": Vector3(0.5, 0.3, 0.12), "sway": 0.2, "px": 2.0}},
	# the garden: loam and moss about the bed, a green-gold light, spores rising
	"bed": {"stone": Color(0.96, 1.0, 0.92), "stain": Color(0.62, 0.66, 0.46), "stain_k": 0.5, "streak": 0.6, "soot": 0.1, "moss": Color(0.045, 0.055, 0.026),
		"moss_k": 0.6, "tall": 7.0, "pool_r": 8.0, "key": Color(0.96, 0.94, 0.78), "fog": Color(0.032, 0.038, 0.028), "fog_k": 0.02, "mist": 0.2,
		"haze": Color(0.9, 0.92, 0.74), "motes": {"n": 420, "tint": Color(0.9, 1.0, 0.66), "gain": 0.5, "vel": Vector3(0.01, 0.0, 0.05), "sway": 0.5, "px": 2.2}},
	# the oubliette: rime on every ledge, a silver light, ice hung in the air that blinks
	"blink": {"stone": Color(0.92, 0.97, 1.08), "stain": Color(0.7, 0.76, 0.84), "soot": 0.0, "streak": 0.2, "frost": 0.8, "tall": 6.0, "pool_r": 5.0,
		"fill": Color(0.4, 0.52, 0.72), "soft": Color(0.8, 0.88, 1.0), "key": Color(0.8, 0.88, 1.0), "fog": Color(0.03, 0.038, 0.05), "fog_k": 0.03,
		"motes": {"n": 380, "tint": Color(0.8, 0.9, 1.0), "gain": 0.6, "vel": Vector3(0.0, 0.0, -0.004), "sway": 0.04, "flicker": 1.3, "px": 2.0}},
	# the cistern: water run down every wall, a tide mark, mist on the floor, drips
	"bowl": {"stone": Color(0.94, 1.0, 1.0), "stain": Color(0.55, 0.66, 0.66), "stain_k": 0.5, "grime": 0.6, "streak": 1.0, "soot": 0.1, "moss": Color(0.034, 0.046, 0.036),
		"moss_k": 0.3, "tall": 3.0, "pool_r": 7.0, "key": Color(0.82, 0.92, 0.96), "fill": Color(0.38, 0.52, 0.6), "fog": Color(0.024, 0.034, 0.038), "fog_k": 0.035,
		"mist": 0.5, "haze": Color(0.8, 0.9, 0.94), "motes": {"n": 140, "tint": Color(0.8, 0.94, 1.0), "gain": 0.5, "vel": Vector3(0.0, 0.0, -0.8), "sway": 0.02, "px": 1.8}},
	# the bore: dry chalk, cracked and pale, its dust wound about the way through
	"twist": {"stone": Color(1.08, 1.02, 0.92), "stain": Color(0.9, 0.8, 0.62), "stain_k": 0.5, "grime": 0.3, "streak": 0.0, "soot": 0.1, "tall": 3.0, "pool_r": 7.0,
		"key": Color(1.0, 0.9, 0.72), "fog": Color(0.05, 0.043, 0.032), "fog_k": 0.03, "haze": Color(1.0, 0.9, 0.72),
		"motes": {"n": 460, "tint": Color(1.0, 0.9, 0.7), "gain": 0.45, "vel": Vector3(0.06, 0.0, 0.0), "sway": 0.1, "swirl": 0.22, "px": 2.0}},
	# the sanctum: incense-grey, soot under the vault, ash falling slow through a silver shaft
	"seal": {"stone": Color(0.94, 0.97, 1.0), "stain": Color(0.62, 0.62, 0.6), "stain_k": 0.5, "grime": 0.7, "streak": 0.5, "soot": 0.6,
		"tall": 4.5, "pool_r": 6.0, "pool_under": 0.6, "fill": Color(0.42, 0.52, 0.62), "soft": Color(0.8, 0.86, 1.0), "soft_from": Vector3(0.5, 0.2, 0.84),
		"key": Color(0.86, 0.9, 1.0), "beam": 1.6, "fog": Color(0.03, 0.033, 0.042), "fog_k": 0.035, "haze": Color(0.8, 0.84, 0.95), "haze_k": 1.4,
		"motes": {"n": 420, "tint": Color(0.8, 0.84, 0.95), "gain": 0.5, "vel": Vector3(0.01, 0.0, -0.09), "sway": 0.22, "px": 2.0}},
	# the crypt cell: umber and lamp-black, lint hanging in a shut air
	"moths": {"stone": Color(1.02, 0.97, 0.9), "stain": Color(0.62, 0.5, 0.4), "stain_k": 0.55, "grime": 0.6, "streak": 0.3, "soot": 0.4, "tall": 3.5,
		"pool_r": 5.0, "pool_under": 0.8, "fill": Color(0.52, 0.5, 0.5), "fill_k": 1.4, "fog": Color(0.03, 0.026, 0.021), "fog_k": 0.03,
		"motes": {"n": 260, "tint": Color(1.0, 0.74, 0.46), "gain": 0.4, "vel": Vector3(0.0, 0.0, -0.006), "sway": 0.5, "px": 2.2}},
	# the mill pit: chaff-ochre, its dust falling up as the flight will
	"overturn": {"stone": Color(1.04, 1.0, 0.93), "stain": Color(0.82, 0.68, 0.46), "stain_k": 0.5, "streak": 0.25, "soot": 0.1, "tall": 4.0, "pool_r": 6.0,
		"key": Color(1.0, 0.9, 0.7), "fog": Color(0.046, 0.04, 0.03), "fog_k": 0.028, "haze": Color(1.0, 0.9, 0.7),
		"motes": {"n": 460, "tint": Color(1.0, 0.84, 0.55), "gain": 0.5, "vel": Vector3(0.0, 0.0, 0.2), "sway": 0.18, "px": 2.0}},
	# the overgrown: moss up from the pit, wet walls, green-grey air, pale spores rising
	"thicket": {"stone": Color(0.95, 1.0, 0.93), "stain": Color(0.62, 0.68, 0.5), "stain_k": 0.5, "grime": 0.6, "streak": 0.8, "soot": 0.1,
		"moss": Color(0.04, 0.05, 0.028), "moss_k": 0.5, "tall": 3.2, "pool_r": 5.0, "pool_under": 0.55,
		"fill": Color(0.42, 0.52, 0.52), "soft": Color(0.78, 0.9, 0.7), "soft_from": Vector3(0.6, 0.0, -0.8), "soft_k": 0.7,
		"key": Color(0.88, 0.94, 0.82), "beam": 1.3, "fog": Color(0.026, 0.036, 0.03), "fog_k": 0.04, "mist": 0.25, "haze": Color(0.78, 0.9, 0.76),
		"motes": {"n": 380, "tint": Color(0.82, 1.0, 0.7), "gain": 0.5, "vel": Vector3(0.01, 0.0, 0.04), "sway": 0.45, "px": 2.2}},
	# the forge gap: soot-black over a pit that glows up, embers rising out of it
	"unfold": {"stain": Color(0.62, 0.52, 0.46), "stain_k": 0.5, "grime": 0.7, "soot": 0.7, "streak": 0.2, "tall": 4.0, "pool_r": 6.0,
		"soft": Color(1.0, 0.62, 0.38), "soft_from": Vector3(0.2, 0.0, -1.0), "soft_k": 0.6, "fog": Color(0.04, 0.03, 0.024), "fog_k": 0.03,
		"motes": {"n": 260, "tint": Color(1.0, 0.52, 0.22), "gain": 0.8, "vel": Vector3(0.0, 0.0, 0.35), "sway": 0.25, "flicker": 3.0, "px": 2.0}},
}

## The mood of room id: BASE with the room's own over it (motes too, key by key).
static func of(id: String) -> Dictionary:
	var out := BASE.duplicate(true)
	var own: Dictionary = ROOMS.get(id, {})
	for k in own:
		if k == "motes":
			out.motes.merge(own.motes, true)
		else:
			out[k] = own[k]
	return out

## Where the room's light pools (pack): under its shaft, at its moon's aim, by its first flame, else over his start.
static func pool_at(room: Room4) -> Vector3:
	var at := Vector3(room.start.x, room.start.y, room.start.z + 1.5)
	var rank := 0
	for l in room.lights():
		var r: int = {"shaft": 3, "moon": 2, "flame": 1, "lamp": 1}.get(l.kind, 0)
		if r > rank:
			rank = r
			at = Vector3(l.at.x, l.at.y, room.start.z + 1.0) if l.kind == "shaft" else (l.aim if l.kind == "moon" else l.at)
	return at

## The stone's story as loft_render.gdshader's uniforms (world).
static func stone(room: Room4) -> Dictionary:
	var m := of(room.id)
	var at := Pack4.TO_GODOT * pool_at(room)
	return {"stain": Look4.shown(m.stain), "stain_k": m.stain_k, "grime": m.grime, "streak": m.streak, "moss": Look4.shown(m.moss),
		"moss_k": m.moss_k, "soot": m.soot, "frost": m.frost, "storey": Vector2(room.start.z, room.start.z + m.tall),
		"pool": Vector4(at.x, at.y, at.z, m.pool_r), "pool_under": m.pool_under}

## What drifts in the room's air, about the eye wherever he stands: one mesh of m.motes.n quads.
static func motes(m: Dictionary) -> MeshInstance3D:
	var d: Dictionary = m.motes
	var rng := RandomNumberGenerator.new()
	rng.seed = 2281
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	var tris := PackedInt32Array()
	for i in int(d.n):
		var p := Vector3(rng.randf(), rng.randf(), rng.randf())
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			at.append(p)
			uv.append(c)
		tris.append_array([4 * i, 4 * i + 1, 4 * i + 2, 4 * i, 4 * i + 2, 4 * i + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = tris
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = DRIFT
	mat.set_shader_parameter("tint", Look4.shown(d.tint))
	mat.set_shader_parameter("gain", d.gain)
	mat.set_shader_parameter("vel", Pack4.TO_GODOT * d.vel)
	mat.set_shader_parameter("sway", d.sway)
	mat.set_shader_parameter("flicker", d.flicker)
	mat.set_shader_parameter("swirl", d.swirl)
	mat.set_shader_parameter("swirl_axis", Pack4.TO_GODOT * Vector3(1, 0, 0))
	mat.set_shader_parameter("px", d.px)
	mesh.surface_set_material(0, mat)
	var out := MeshInstance3D.new()
	out.name = "drift"
	out.mesh = mesh
	out.custom_aabb = AABB(Vector3.ONE * -1e4, Vector3.ONE * 2e4)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out
