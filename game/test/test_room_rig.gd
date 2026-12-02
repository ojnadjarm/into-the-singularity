extends GutTest
## A9 (T2181): every room's lights keep the hall's rule (black, one cold key, one warm flame, one bounce, no fill) and
## its air; the lights that are rules of play keep their place, w, watts and reach.

const CHAMBER := preload("res://rooms/chamber.gd")
const THICKET := preload("res://rooms/thicket.gd")
const SEAL := preload("res://rooms/seal.gd")
const BED := preload("res://rooms/bed.gd")
const MOTHS := preload("res://rooms/moths.gd")
## Thick lights a room had before A9 (rules of play); a room on the hall's rig adds none of its own.
const THICK := {"thicket": 3, "seal": 2, "bed": 2}

static func _rooms() -> Array[Room4]:
	var out: Array[Room4] = [CHAMBER.new()]
	out.append_array(Hub.rooms())
	return out

static func _shadowed(l: Room4.Lit) -> bool:
	return l.kind in ["flame", "moon", "shaft"]

static func _has(ls: Array, kind: String, at: Vector3, w: float, watts: float, reach: float) -> bool:
	return ls.any(func(l: Room4.Lit) -> bool: return l.kind == kind and l.at == at and l.w == w and l.watts == watts and l.reach == reach)

func test_every_room_has_a_warm_light_or_the_hall_s_rig() -> void:
	for r in _rooms():
		var ls := r.lights()
		if ls.is_empty():
			assert_true(r is CHAMBER, "%s: only the chamber's rooms go without, lit by the hall's rig" % r.id)
		else:
			assert_true(ls.any(func(l: Room4.Lit) -> bool: return l.kind in ["flame", "lamp"]), "%s: a warm light" % r.id)

func test_no_room_has_a_fill_or_more_than_two_shadowed_lights() -> void:
	for r in _rooms():
		var ls := r.lights()
		assert_false(ls.any(func(l: Room4.Lit) -> bool: return l.kind == "fill"), "%s: no fill" % r.id)
		var n := ls.filter(_shadowed).size()
		assert_true(n <= 2 or r.id == "thicket" or r.id == "bed", "%s: %d shadowed lights" % [r.id, n])

func test_each_room_with_a_cold_key_has_one_bounce_of_at_most_15_percent_of_it() -> void:
	for r in _rooms():
		var ls := r.lights()
		var keys := ls.filter(func(l: Room4.Lit) -> bool: return l.kind in ["moon", "shaft"])
		var bounces := ls.filter(func(l: Room4.Lit) -> bool: return l.kind == "bounce")
		if keys.is_empty():
			assert_eq(bounces.size(), 0, r.id)
			continue
		assert_eq(bounces.size(), 1, "%s: one bounce" % r.id)
		assert_lte(bounces[0].watts, 0.15 * keys[0].watts + 1e-4, "%s: at most 15 %% of its key" % r.id)

func test_no_new_thick_light_and_no_new_burning_light_where_light_is_a_rule() -> void:
	for r in _rooms():
		var thick := r.lights().filter(func(l: Room4.Lit) -> bool: return _shadowed(l) and l.reach >= Shade4.THICK).size()
		assert_lte(thick, THICK.get(r.id, 0 if r is CHAMBER else 1), "%s: thick lights" % r.id)
	var burning := func(l: Room4.Lit) -> bool: return l.kind in ["flame", "lamp"]
	assert_eq(MOTHS.new().lights().filter(burning).size(), 1, "the moths' one flame")
	assert_eq(THICKET.new().lights().filter(burning).size(), THICKET.FLAMES.size(), "no flame near a root but the thicket's own")

func test_the_lights_that_are_rules_keep_place_w_watts_and_reach() -> void:
	var t := THICKET.new().lights()
	for f in THICKET.FLAMES:
		assert_true(_has(t, "flame", f[0], f[1], f[2], f[3]), "thicket flame %s" % f[0])
	assert_true(_has(t, "shaft", THICKET.MOON[0], THICKET.MOON[1], THICKET.MOON[2], 100.0), "thicket shaft")
	var s := SEAL.new().lights()
	assert_true(_has(s, "shaft", SEAL.SHAFT[0], SEAL.SHAFT[1], SEAL.SHAFT[2], SEAL.SHAFT[3]), "seal shaft")
	assert_true(_has(s, "flame", SEAL.FLAME[0], SEAL.FLAME[1], SEAL.FLAME[2], SEAL.FLAME[3]), "seal flame")
	var b := BED.new().lights()
	assert_true(_has(b, "shaft", BED.MOON[0], BED.MOON[1], BED.MOON[2], BED.MOON[3]), "bed moon")
	for f in BED.FLAMES:
		assert_true(_has(b, "flame", f[0], f[1], f[2], f[3]), "bed flame %s" % f[0])
	var m := MOTHS.new().lights()
	assert_true(_has(m, "flame", MOTHS.FLAME[0], MOTHS.FLAME[1], MOTHS.FLAME[2], MOTHS.FLAME[3]), "moths flame")

func test_the_default_is_a_flame_behind_his_start_off_the_wall() -> void:
	var r := Room4.new()
	r.start = Vector4(1, 2, 0, 0.5)
	r.heading = PI / 2
	var ls := r.lights()
	assert_eq(ls.size(), 1)
	assert_eq(ls[0].kind, "flame")
	assert_almost_eq(ls[0].at, Vector3(1, 0, RoomRig4.FLAME_Z), Vector3.ONE * 1e-4, "2 m behind, at a sconce's height")
	assert_eq(ls[0].w, 0.5)
	assert_lt(ls[0].reach, Shade4.THICK, "never thick")

func test_a_bounce_lies_0_3_off_the_first_solid_on_its_key_s_axis() -> void:
	var s := Space4.new()
	s.add(Space4.Box.new(Vector4(-5, -5, -1, -60), Vector4(5, 5, 0, 60)))
	var key := Room4.Lit.new("moon", Vector3(0, 0, 4), 0.3, 400.0, 1.2, RoomRig4.COLD, Vector3(3, 0, 0), 40.0)
	var b := RoomRig4.bounce_of(key, s)
	assert_eq(b.kind, "bounce")
	var axis := (key.aim - key.at).normalized()
	assert_almost_eq(b.at.distance_to(Vector3(3, 0, 0) - 0.3 * axis), 0.0, 0.06, "0.3 m back up the axis from the floor")
	assert_almost_eq(b.watts, 400.0 * RoomRig4.BOUNCE, 1e-4)
	assert_eq([b.w, b.reach], [key.w, key.reach])
	var stone: Color = Look4.MATERIALS.stone.color
	assert_almost_eq(b.color.b / b.color.r, RoomRig4.COLD.b / RoomRig4.COLD.r * stone.b / stone.r, 1e-4, "the key's colour times the stone's")

func test_kinds_hang_as_their_lights() -> void:
	var moon := RoomRig4.hang(Room4.Lit.new("moon", Vector3(0, 0, 4), 0.0, 400.0, 1.2, RoomRig4.COLD, Vector3(3, 0, 0), 40.0), 0)
	assert_true(moon is SpotLight3D and moon.shadow_enabled, "a cold shadowed spot")
	assert_almost_eq((moon.basis * Vector3.FORWARD).dot(Vector3(3, 0, -4).normalized()), 1.0, 1e-4, "aimed")
	assert_almost_eq((moon as SpotLight3D).spot_angle, 20.0, 1e-4, "the cone is the whole angle")
	assert_eq(moon.light_volumetric_fog_energy, 0.0, "T2246: no lit haze in its beam")
	var lamp := RoomRig4.hang(Room4.Lit.new("lamp", Vector3.ZERO, 0.0, 40.0), 1)
	assert_true(lamp is OmniLight3D and not lamp.shadow_enabled, "a lantern: no shadow")
	assert_eq(lamp.get_child_count(), 2, "and a fire you see")
	var bounce := RoomRig4.hang(Room4.Lit.new("bounce", Vector3.ZERO, 0.0, 40.0), 2)
	assert_true(bounce is OmniLight3D and not bounce.shadow_enabled, "a bounce: no shadow")
	assert_eq(bounce.light_volumetric_fog_energy, 0.0, "lights no air")
	for n in [moon, lamp, bounce]:
		assert_true(n.is_in_group(Room4.LIGHTS))
		n.free()

func test_air_is_the_hall_s_haze_and_a_mist_and_motes_in_each_shaft_that_follow_w() -> void:
	var seal := SEAL.new()
	var env := Environment.new()
	var rig := RoomRig4.new(seal)
	add_child_autofree(rig)
	rig.air(env, seal)
	var hall := Rig4.new()
	assert_true(env.volumetric_fog_enabled)
	assert_almost_eq(env.volumetric_fog_density, float(hall.data.air.haze), 1e-6)
	hall.free()
	var mists := rig.find_children("*", "FogVolume", true, false)
	var motes := rig.find_children("*", "MultiMeshInstance3D", true, false)
	assert_eq(mists.size(), 1, "one shaft, one mist")
	assert_eq(motes.size(), 1)
	assert_eq(motes[0].multimesh.instance_count, RoomRig4.MOTES)
	var fog: FogMaterial = mists[0].material
	Loft4.slice_at(SEAL.SHAFT[1])
	rig._process(0.0)
	var whole := fog.density
	assert_gt(whole, 0.0)
	Loft4.slice_at(SEAL.SHAFT[1] + SEAL.SHAFT[3] + 0.1)
	rig._process(0.0)
	assert_eq(fog.density, 0.0, "no mist past the light's reach along w")
	Loft4.slice_at(0.0)
