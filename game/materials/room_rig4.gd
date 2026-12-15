class_name RoomRig4
extends Node3D
## A room's light (art plan rule 1: black, one cold key, one warm flame, one bounce) in pack coordinates: the lights it
## declares hung on load, and air(): the hall's haze, a mist and motes in each shaft that follow its light along w (the
## rendered look: an AnaLight).

const DUST := preload("res://materials/dust.gdshader")
const COLD := Color(0.34, 0.5, 1.0)
## A bounce's watts as a share of its key's, and how far it sits off the first solid on the key's axis.
const BOUNCE := 0.05
const OFF := 0.3
## m over the floor a flame hangs, and the reach along w of a flame no rule placed (never thick).
const FLAME_Z := 1.9
const FLAME_REACH := 1.2
const MOTES := 300
## A shaft's half angle (degrees): a pool on the floor, not a room lit wall to wall.
const SHAFT_ANGLE := 30.0
## The hall's haze factor of its shaft (rig.json), for a cold key's beam.
const BEAM_HAZE := 8.0
## A mist's density in a shaft at the light's own w, over the room's haze.
const MIST := 0.06
## m across a mist at the far end, a share of the cone's own width there.
const MIST_SHARE := 0.6
## A sconce's light: its falloff's power, and the most shown on its wall (energy over the m to it to that power).
const NEAR := 1.5
const WALL := 3.6
## m across a flame's glow.
const HALO := 0.5
## The rendered look (T2248): a flame's bounce as a share of its watts, a key's beam and a flame's glow in the air by
## the oil look's, a shadow's soft edge.
const FLAME_BOUNCE := 0.08
const RENDER_BEAM := 1.5
const RENDER_GLOW := 3.0
const SOFT := 1.5
## T2371: a wheel's flame: m over its rim, m in toward its wall, its watts.
const WHEEL_OVER := 0.3
const WHEEL_IN := 0.2
const WHEEL_WATTS := 30.0
## T2254: the key's light in the room's haze, and m of haze past the room's stone each way (none in the void beyond:
## its lit haze would veil the sky; T2630: the same light in it whatever the key's strength).
const KEY_AIR := 0.88 / Look4.KEY_LIGHT
const HAZE_PAST := 1.5
## T2262: a room with shafts lights its haze with SHAFT_AIR over FOG_LENGTH m (the froxels' depth slices inside the room:
## the pillars' shadows cut the beams sharp), scattered with KEY_ANISOTROPY (low: no glow about the hole looking up).
const SHAFT_AIR := 0.5
const FOG_LENGTH := 20.0
const KEY_ANISOTROPY := 0.3

## [mist FogVolume or motes, its Light4, density or gain at its own w].
var _air: Array = []
var _seen := NAN
## The void's sky and the spots lighting the haze under the stage (found on the first frame).
var _sky: ShaderMaterial
var _spots: Variant = null
## The rendered look's key (null: none).
var _key: DirectionalLight3D

func _init(room: Room4 = null) -> void:
	if room == null:
		return
	var ls := room.lights()
	var space := room.space()
	var marks := 1 << 30
	if Look4.rendered:
		# rendered: a flame's light comes back off the stone under it
		for l in room.lights():
			var b := bounce_of(l, space)
			if l.kind == "flame" and space.solid(Vector4(b.at.x, b.at.y, b.at.z - 2.0 * OFF, l.w)):
				b.watts = l.watts * FLAME_BOUNCE
				ls.append(b)
		if room.key:
			_key = Look4.key()
			# the hall's haze is the whole Well's: the key lit in it would veil the sky
			_key.light_volumetric_fog_energy = (SHAFT_AIR if room.shafts else KEY_AIR) if room.has_method("lofts") else 0.0
			add_child(_key)
		# a wheel is found by its own flame, on the wall over it
		marks = ls.size()
		for wh in space.wheels:
			var at: Vector3 = wh.at + Vector3(0, 0, wh.radius * Wheel4.SIZE + WHEEL_OVER) + wh.axle.normalized() * WHEEL_IN
			var wall: Vector3 = at + wh.axle.normalized() * 0.4
			if absf(wh.axle.normalized().z) < 0.9 and space.solid(Vector4(wall.x, wall.y, wall.z, 0.0)):
				ls.append(Room4.Lit.new("flame", at, 0.0, WHEEL_WATTS, 100.0))
	for i in ls.size():
		var hung := hang(ls[i], i, space)
		# a wheel's flame marks it: no shadow drawn again each frame he moves by it
		hung.shadow_enabled = hung.shadow_enabled and i < marks
		add_child(hung)

func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if _sky and cam:
		if _spots == null:
			_spots = get_parent().find_children("*", "SpotLight3D", true, false).filter(func(s): return s.light_volumetric_fog_energy > 0.0)
		Void4.follow(_sky, cam.global_position, _spots)
	if Loft4.w == _seen:
		return
	_seen = Loft4.w
	for a in _air:
		var g := Light4.gain(a[1].w - Loft4.w, a[1].reach)
		if a[0] is FogVolume:
			(a[0].material as FogMaterial).density = a[2] * g
		else:
			(a[0].multimesh.mesh.material as ShaderMaterial).set_shader_parameter("gain", a[2] * g)

## A room's light as hung: a flame (in its sconce or cage, Lantern4.hung in space), a lamp (a cage lantern, no shadow), a
## bounce (no shadow, no air), a fill omni; a shaft a spot down, a moon a cold spot at its aim; the hall's reach by the
## root of its watts.
static func hang(l: Room4.Lit, i: int, space: Space4 = null) -> Light3D:
	var out: Light3D
	if l.kind in ["shaft", "moon"]:
		var s := SpotLight3D.new()
		s.shadow_enabled = true
		if l.kind == "moon":
			var way := (l.aim - l.at).normalized()
			s.basis = Basis.looking_at(way, Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.UP)
			s.spot_angle = l.cone / 2.0
			s.spot_range = maxf(2.0 * Rig4.REACH * sqrt(l.watts), l.at.distance_to(l.aim) * 1.5)
			s.spot_attenuation = 2.0
		else:
			s.spot_range = 12.0
			s.spot_angle = SHAFT_ANGLE
		# a moon lights no air (T2246): looked into, its lit haze was a disc over the sky
		s.light_volumetric_fog_energy = 0.0 if l.kind == "moon" else BEAM_HAZE * Rig4.HAZE
		out = s
	else:
		var o := OmniLight3D.new()
		o.omni_range = 16.0 if l.kind == "fill" else Rig4.REACH * sqrt(l.watts)
		o.omni_attenuation = 2.0
		o.shadow_enabled = l.kind == "flame"
		o.light_volumetric_fog_energy = 0.0 if l.kind == "bounce" else 0.25 * Rig4.HAZE
		if l.kind == "bounce":
			# light off stone: no glint, no hot spot under it
			o.light_specular = 0.0
			o.omni_attenuation = 0.5
		out = o
	out.add_child(Light4.new(l.w, Light4.energy_of(l.watts), l.reach))
	var held := 1.0
	if l.kind in ["flame", "lamp"]:
		var fitting := Lantern4.hung(l.at, l.w, space) if l.kind == "flame" else Lantern4.cage()
		if not fitting.caged():
			# its wall is near: a slower falloff, and shown no brighter than leaves the stone under the flame line
			out.omni_attenuation = NEAR
			held = minf(1.0, WALL * pow(fitting.wall.length(), NEAR) / Light4.energy_of(l.watts))
		fitting.glow(HALO)
		out.add_child(fitting)
		# the fitting stands along y, and its light with it: pack up is z
		out.basis = Basis(Vector3.RIGHT, PI / 2.0)
	if Look4.rendered:
		# no wide source (light_size): its soft edge costs a room with a great key 2 ms (T2254)
		out.shadow_blur = SOFT
		out.light_volumetric_fog_energy *= RENDER_BEAM if out is SpotLight3D else RENDER_GLOW
	out.name = "%s%d" % [l.kind, i]
	out.position = l.at
	var c := Look4.warm(l.color)
	if Look4.rendered and l.kind in ["moon", "shaft", "bounce"] and c.b > c.r:
		# every light through an opening is the great hole's, or the room's own
		c = Look4.mood.key if Look4.mood.get("key") else Look4.KEY
		out.light_volumetric_fog_energy *= Look4.mood.get("beam", 1.0)
	out.light_color = (Look4.shown(c).srgb_to_linear() * held).linear_to_srgb()
	out.add_to_group(Room4.LIGHTS)
	return out

## A key's bounce: a shadowless omni of BOUNCE of its watts, its colour times the stone's, OFF back up its axis from the
## first solid the axis meets (at the key's w) past skip m of it (a shaft above its oculus skips the ceiling).
static func bounce_of(key: Room4.Lit, space: Space4, skip := 0.0) -> Room4.Lit:
	var axis := (key.aim - key.at).normalized()
	var p := key.at + axis * skip
	for k in 600:
		if space.solid(Vector4(p.x, p.y, p.z, key.w)):
			break
		p += axis * 0.05
	var stone: Color = Look4.MATERIALS.stone.color
	var hue := stone / maxf(stone.r, maxf(stone.g, stone.b))
	return Room4.Lit.new("bounce", p - axis * OFF, key.w, key.watts * BOUNCE, key.reach,
		Color(key.color.r * hue.r, key.color.g * hue.g, key.color.b * hue.b))

## The hall's haze in env; in each cold key's beam a mist down to its bounce (or the first solid) and MOTES motes, both as
## thick as its light at the slice's w; the void where the room opens onto nothing.
func air(env: Environment, room: Room4) -> void:
	var a: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://pack/rig.json")).air
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = a.haze
	env.volumetric_fog_albedo = Look4.shown(Color(a.haze_color[0], a.haze_color[1], a.haze_color[2]))
	env.volumetric_fog_anisotropy = a.anisotropy
	env.volumetric_fog_length = 64.0
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_gi_inject = 0.0
	var space := room.space()
	for c in get_children():
		if not (c is SpotLight3D) or c.light_volumetric_fog_energy == 0.0:
			continue
		var l4: Light4 = c.get_child(0)
		var top: Vector3 = c.position
		var way: Vector3 = c.basis * Vector3.FORWARD
		var end := top
		for b in get_children():
			var d: Vector3 = b.position - top
			if String(b.name).begins_with("bounce") and d.dot(way) > 0.0 and (d - way * d.dot(way)).length() < 0.01:
				end = b.position + way * OFF
		for k in 600 if end == top else 0:
			end += way * 0.05
			if space and space.solid(Vector4(end.x, end.y, end.z, l4.w)):
				break
		var length := top.distance_to(end)
		c.set_meta("lit", Vector2(0.0, length))
		if Look4.rendered:
			# T2309: the rendered look's shaft is a 4D cone the slice cuts (its bell in the air pass), not a mist
			AnaLight.at(c, length)
			continue
		var r := maxf(0.15, length * tan(deg_to_rad(c.spot_angle)) * MIST_SHARE)
		var up := Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.UP
		var turn := Basis.looking_at(way, up) * Basis(Vector3.RIGHT, PI / 2.0)
		var mist := FogVolume.new()
		mist.shape = RenderingServer.FOG_VOLUME_SHAPE_CONE
		mist.size = Vector3(2.0 * r, length, 2.0 * r)
		# the cone's tip up its local y: at the light
		mist.transform = Transform3D(turn, (top + end) / 2.0)
		var fog := FogMaterial.new()
		fog.albedo = c.light_color
		fog.density = MIST
		mist.material = fog
		add_child(mist)
		_air.append([mist, l4, MIST])
		var motes := _motes(top, end, r, c.light_color)
		add_child(motes)
		_air.append([motes, l4, 0.2])
	if Look4.rendered and not room.lamp_lit:
		env.ambient_light_energy *= Look4.DIM
	if Look4.rendered and Look4.mood:
		_mood(env, room, Look4.mood)
	if _key and _key.light_volumetric_fog_energy > 0.0:
		env.volumetric_fog_density = 0.0
		if room.shafts:
			env.volumetric_fog_length = FOG_LENGTH
			env.volumetric_fog_anisotropy = KEY_ANISOTROPY
		add_child(_haze(room, a.haze, env.volumetric_fog_albedo))
	Void4.hang(env)
	_sky = env.sky.sky_material if env.sky else null
	Vista4.hang(self, env, Vector3(room.start.x, room.start.y, room.start.z))
	_seen = NAN

## The room's mood m on env (T2281): its fill, its depth haze and floor mist, its lit haze, what drifts in its air.
func _mood(env: Environment, room: Room4, m: Dictionary) -> void:
	env.ambient_light_color = Look4.shown(m.fill)
	env.ambient_light_energy *= m.fill_k
	if not room.key:
		# shut from the sky: none of its violet on the ceiling
		env.ambient_light_sky_contribution = 0.0
	env.fog_enabled = true
	env.fog_light_color = Look4.shown(m.fog)
	env.fog_density = m.fog_k
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.0
	env.fog_height = (Pack4.TO_GODOT * Vector3(0.0, 0.0, room.start.z + 0.5)).y
	env.fog_height_density = m.mist
	if m.haze:
		env.volumetric_fog_albedo = Look4.shown(m.haze)
	env.volumetric_fog_density *= m.haze_k
	if m.motes.n > 0:
		add_child(Mood4.motes(m))

## The room's haze as a box about its stone (HAZE_PAST beyond it).
static func _haze(room: Room4, density: float, albedo: Color) -> FogVolume:
	var box := AABB(Vector3(room.start.x, room.start.y, room.start.z), Vector3.ZERO)
	for lo in Dressed4.lofts(room):
		for p in lo.keys[0]:
			box = box.expand(p)
	box = box.grow(HAZE_PAST)
	var haze := FogVolume.new()
	haze.name = "haze"
	haze.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	haze.size = box.size
	haze.position = box.get_center()
	var fog := FogMaterial.new()
	fog.density = density
	fog.albedo = albedo
	haze.material = fog
	return haze

## MOTES motes in the cone from top to end (r across there).
static func _motes(top: Vector3, end: Vector3, r: float, tint: Color) -> MultiMeshInstance3D:
	var axis := end - top
	var side := axis.cross(Vector3.RIGHT if absf(axis.normalized().x) < 0.9 else Vector3.UP).normalized()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2181
	var quad := QuadMesh.new()
	quad.size = Vector2(0.012, 0.012)
	var mat := ShaderMaterial.new()
	mat.shader = DUST
	mat.set_shader_parameter("tint", tint)
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = MOTES
	for i in MOTES:
		var t := rng.randf_range(0.05, 1.0)
		var p := top + axis * t + (side * r * t * sqrt(rng.randf())).rotated(axis.normalized(), rng.randf() * TAU)
		mm.set_instance_transform(i, Transform3D(Basis(), p))
	var out := MultiMeshInstance3D.new()
	out.name = "motes"
	out.multimesh = mm
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out
