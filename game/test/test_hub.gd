extends GutTest
## T2164: the play hub lists every room in rooms/ with a path; picking one plays it dressed, him at its start; Esc back.

const MAIN := preload("res://main.tscn")

var main: Node

func before_each() -> void:
	main = MAIN.instantiate()
	add_child_autofree(main)

## The ids of the rooms in rooms/ whose path is not empty, read here apart from the hub.
static func with_path() -> PackedStringArray:
	var ids := PackedStringArray()
	for f in ResourceLoader.list_directory("res://rooms"):
		if f.ends_with(".gd"):
			var r = load("res://rooms/" + f).new()
			if r is Room4 and not r.path.is_empty():
				ids.append(r.id)
	ids.sort()
	return ids

func test_the_hub_lists_every_room_with_a_path() -> void:
	var ids := PackedStringArray()
	for r in Hub.rooms():
		ids.append(r.id)
	ids.sort()
	assert_eq(ids, with_path())
	for id in ["slide", "side", "hung", "blink", "twist", "bowl", "bar", "raft"]:
		assert_has(ids, id)

func test_the_game_starts_in_the_chamber_playing() -> void:
	assert_eq(main.room.id, "")
	assert_false(main.hub.visible)
	assert_eq(main.player.walker.feet, main.room.start)

func test_picking_a_room_plays_it_dressed_with_him_at_its_start() -> void:
	var rooms := Hub.rooms()
	for i in rooms.size():
		main._unhandled_input(_esc())
		assert_true(main.hub.visible, "Esc opens the hub")
		main.hub.pick(i)
		var r: Room4 = main.room
		assert_eq(r.id, rooms[i].id)
		assert_false(main.hub.visible)
		assert_eq(main.player.walker.feet, r.start, r.id)
		assert_true(main.player.is_physics_processing(), r.id)
		var lit := 0
		for n in main.get_child(0).get_children():
			if n is Loft4 and n.mesh.surface_get_material(0).shader == Look4.LIT:
				lit += 1
		assert_gt(lit, 0, "%s drawn dressed" % r.id)
		assert_true(main.find_children("*", "WorldEnvironment", false, false).size() == 1, r.id)
		var card: PackedStringArray = Hub.keys(r).map(func(k: Array) -> String: return k[1])
		assert_has(card, "back to rooms", r.id)

func test_esc_in_a_room_returns_to_the_hub_and_holds_him() -> void:
	main.hub.pick(0)
	main._unhandled_input(_esc())
	assert_true(main.hub.visible)
	assert_false(main.player.is_physics_processing())
	main._unhandled_input(_esc())
	assert_false(main.hub.visible)
	assert_true(main.player.is_physics_processing())

func test_a_card_shows_only_the_keys_its_room_uses() -> void:
	var by := {}
	for r in Hub.rooms():
		by[r.id] = Hub.keys(r).map(func(k: Array) -> String: return k[0])
	assert_has(by.slide, "E / Q")
	assert_does_not_have(by.slide, "G")
	assert_has(by.twist, "G")
	assert_has(by.bowl, "R")
	assert_has(by.bar, "F")
	assert_does_not_have(by.side, "E / Q")

## T2167: the room's declared lights placed on load (kind, w, watts, reach), gone when he leaves for another room.
func test_a_room_gets_the_lights_it_declares_on_load_and_loses_them_on_leave() -> void:
	var thicket := Hub.find("thicket")
	main.play(thicket)
	var placed := get_tree().get_nodes_in_group(Room4.LIGHTS)
	var kinds := placed.map(func(n: Node) -> String: return String(n.name).rstrip("0123456789"))
	kinds.sort()
	assert_eq(kinds, ["bounce", "flame", "flame", "shaft"])
	for i in placed.size():
		var l: Room4.Lit = thicket.lights()[i]
		var l4: Light4 = placed[i].get_child(0)
		assert_eq([l4.w, l4.energy, l4.reach], [l.w, Light4.energy_of(l.watts), l.reach], placed[i].name)
	assert_true(placed[2] is SpotLight3D, "the shaft shines down")
	main.play(Hub.find("bowl"))
	for n in placed:
		assert_false(is_instance_valid(n), "the thicket's lights gone")
	var bowl := get_tree().get_nodes_in_group(Room4.LIGHTS)
	assert_eq(bowl.map(func(n: Node) -> String: return n.name), ["flame0", "moon1", "bounce2"])

## T2167: a room that declares the lamp hooded starts hooded (and stays so as he plays); the others start lit.
func test_a_room_that_declares_the_lamp_hooded_starts_hooded() -> void:
	main.play(Hub.find("thicket"))
	assert_false(main.lamp.on, "hooded on load")
	for t in 3:
		main.player.step()
	assert_false(main.lamp.on, "hooded as he plays")
	main.play(Hub.find("bowl"))
	for t in 3:
		main.player.step()
	assert_true(main.lamp.on, "the bowl starts lit")

func test_the_blink_s_card_is_space_and_space_in_a_room_picks_no_room() -> void:
	var keys: Array = Hub.keys(Hub.find("blink")).map(func(k: Array) -> String: return k[0])
	assert_has(keys, "Space")
	assert_does_not_have(keys, "F")
	main.hub.pick(0)
	var was: Room4 = main.room
	var e := InputEventKey.new()
	e.keycode = KEY_SPACE
	e.physical_keycode = KEY_SPACE
	e.pressed = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await get_tree().process_frame
	assert_eq(main.room, was, "Space in play picked a room")
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func test_the_card_on_a_pad_names_the_pad() -> void:
	var by := {}
	for r in Hub.rooms():
		by[r.id] = Hub.keys(r, true).map(func(k: Array) -> String: return k[0])
	assert_has(by.slide, "RT / LT")
	assert_has(by.slide, "LS")
	assert_does_not_have(by.slide, "E / Q")
	assert_has(by.bar, "RB")
	assert_has(by.blink, "A")
	assert_has(by.twist, "Y")
	assert_has(by.bowl, "LB")
	assert_has(by.thicket, "X")
	assert_has(by.bar, "B")

func test_the_hand_s_row_is_dim_until_a_mark_shows() -> void:
	var bar := Hub.find("bar")
	main.play(bar)
	var row: Control = main._card.find_child("use", true, false)
	assert_not_null(row, "the bar's card has the hand's row")
	main.player.step()
	main._process(0.016)
	assert_almost_eq(row.modulate.a, 0.45, 1e-6, "nothing before him")
	main.player.walker = bar.play(bar.path.slice(0, 2))
	main.player.step()
	main._process(0.016)
	assert_eq(main.player.hand.now.kind, "hold")
	assert_almost_eq(row.modulate.a, 1.0, 1e-6, "the bar before him")

static func _esc() -> InputEventAction:
	var e := InputEventAction.new()
	e.action = "ui_cancel"
	e.pressed = true
	return e

func test_a_smoke_run_in_a_room_the_hub_lacks_ends_with_an_error() -> void:
	# T2297: SMOKE_ROOM=hall (then tools/hall_bench's only) hung the project and crashed the build; T2633: the hall plays
	OS.set_environment("SMOKE_ROOM", "nowhere")
	OS.set_environment("SMOKE_SECONDS", "1")
	var out := []
	var rc := OS.execute("timeout", ["20", OS.get_executable_path(), "--headless", "--audio-driver", "Dummy", "--path",
		ProjectSettings.globalize_path("res://")], out, true)
	OS.unset_environment("SMOKE_ROOM")
	OS.unset_environment("SMOKE_SECONDS")
	assert_eq(rc, 1, "the run ends at once, failed")
	assert_string_contains(out[0], "no room nowhere")

func test_every_room_s_lights_fit_the_cluster_cap() -> void:
	# T2297: the cap (project.godot) drops lights past it; the most a room holds is 69 (blink, bar)
	var cap: int = ProjectSettings.get_setting("rendering/limits/cluster_builder/max_clustered_elements")
	for r in [Hub.find("")] + Hub.rooms():
		main.play(r)
		var lights := main.find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return not l is DirectionalLight3D)
		assert_lt(lights.size(), cap, "%s's omnis and spots" % r.id)
