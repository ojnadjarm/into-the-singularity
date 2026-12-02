extends GutTest
## T2248: the look he picks (painted or rendered) draws the room; F2 changes it where he stands; the setting is kept.
## T2254: every room is rendered, and rendered is the default.

const MAIN := preload("res://main.tscn")
const FILE := "user://test_look.cfg"

var main: Node

func before_each() -> void:
	Look4.look = "oil"
	main = MAIN.instantiate()
	add_child_autofree(main)
	main.settings.rendered = false

func after_each() -> void:
	Look4.look = "oil"
	Look4.enter("")
	DirAccess.remove_absolute(FILE)

## Lofts of the room now played drawn by shader.
func _drawn(shader: Shader) -> int:
	var n := 0
	for c in main.get_child(0).find_children("*", "", true, false):
		if c is Loft4 and c.mesh.surface_get_material(0).shader == shader:
			n += 1
	return n

static func _f2() -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = KEY_F2
	e.pressed = true
	return e

func test_the_raft_is_painted_until_he_picks_rendered() -> void:
	main.play(Hub.find("raft"))
	assert_false(Look4.rendered)
	assert_eq(_drawn(Look4.RENDER), 0)
	assert_gt(_drawn(Look4.LIT), 0)

func test_f2_draws_the_raft_rendered_where_he_stands_and_back() -> void:
	main.play(Hub.find("raft"))
	var painted := _drawn(Look4.LIT)
	main.player.walker.place(Vector4(29.0, 0.3, 0.0, 0.0))
	var feet: Vector4 = main.player.walker.feet
	main._input(_f2())
	assert_true(Look4.rendered)
	assert_gt(_drawn(Look4.RENDER), 0, "stone rendered")
	assert_true(main._env.environment.glow_enabled, "flames bloom")
	assert_eq(main._env.environment.ambient_light_source, Environment.AMBIENT_SOURCE_SKY, "the cosmos lights the stone")
	assert_eq(main.player.walker.feet, feet, "he stays where he is")
	assert_eq(main.find_children("*", "WorldEnvironment", false, false).size(), 1)
	main._input(_f2())
	assert_false(Look4.rendered)
	assert_eq(_drawn(Look4.RENDER), 0)
	assert_eq(_drawn(Look4.LIT), painted, "painted as before")
	assert_false(main._env.environment.glow_enabled)

func test_every_room_is_rendered_under_rendered() -> void:
	Look4.look = "render"
	main.play(Hub.find("bar"))
	assert_true(Look4.rendered)
	assert_gt(_drawn(Look4.RENDER), 0)
	main.play(Hub.find("slide"))
	assert_true(Look4.rendered)
	assert_gt(_drawn(Look4.RENDER), 0)
	main.play(Hub.find("raft"))
	assert_true(Look4.rendered)
	assert_gt(_drawn(Look4.RENDER), 0)

func test_the_look_is_kept_in_the_settings() -> void:
	var s := Settings.new()
	assert_true(s.rendered, "rendered by default")
	s.rendered = false
	s.save(FILE)
	assert_false(Settings.load_from(FILE).rendered)

func test_every_room_s_card_names_f2() -> void:
	for id in ["raft", "bar", "slide"]:
		assert_has(Hub.keys(Hub.find(id)).map(func(k: Array) -> String: return k[0]), "F2", id)
