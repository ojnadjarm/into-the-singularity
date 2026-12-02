extends GutTest
## T2223: the display settings kept in a file and read back; a broken or missing file gives the defaults; brightness at
## its default leaves the grade's table as made, more lifts the darks and keeps white; F11 and the hub's settings panel.

const MAIN := preload("res://main.tscn")
const FILE := "user://test_settings.cfg"

func after_each() -> void:
	DirAccess.remove_absolute(FILE)
	Look4.brighten(1.0)
	get_viewport().scaling_3d_scale = ProjectSettings.get_setting("rendering/scaling_3d/scale")

func test_settings_save_and_load_back() -> void:
	var s := Settings.new()
	s.fullscreen = false
	s.size = Vector2i(1920, 1080)
	s.scale = 0.6
	s.brightness = 1.4
	s.seen = true
	s.save(FILE)
	var t := Settings.load_from(FILE)
	assert_eq([t.fullscreen, t.size, t.scale, t.brightness, t.seen], [false, Vector2i(1920, 1080), 0.6, 1.4, true])
	assert_eq(t.path, FILE, "saves where it was read")

func test_a_missing_file_gives_the_defaults() -> void:
	_assert_defaults(Settings.load_from("user://no_such_settings.cfg"))

func test_a_broken_file_gives_the_defaults() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string("[display\nfullscreen=??? (\n")
	f.close()
	_assert_defaults(Settings.load_from(FILE))
	assert_engine_error("ConfigFile parse error", "Godot reports the broken file")

func test_values_of_the_wrong_kind_or_out_of_range_give_the_defaults() -> void:
	var c := ConfigFile.new()
	c.set_value("display", "fullscreen", "yes")
	c.set_value("display", "size", Vector2i(123, 45))
	c.set_value("display", "scale", 7.0)
	c.set_value("display", "brightness", "bright")
	c.set_value("display", "seen", 3)
	c.save(FILE)
	_assert_defaults(Settings.load_from(FILE))

func test_the_defaults_are_fullscreen_and_the_look_as_made() -> void:
	var s := Settings.new()
	assert_true(s.fullscreen)
	assert_eq(s.scale, ProjectSettings.get_setting("rendering/scaling_3d/scale"), "the render scale as now")
	assert_eq(s.brightness, 1.0)

func test_brightness_at_its_default_leaves_the_frame_unchanged() -> void:
	var made := _graded()
	assert_true(_table() == made, "the grade's table as made")
	Look4.brighten(Settings.BRIGHTNESS.y)
	assert_false(_table() == made, "brighter: another table")
	Look4.brighten(1.0)
	assert_true(_table() == made, "back at the default: the table as made")

func test_brightness_lifts_the_darks_and_keeps_white_and_black() -> void:
	var dark := Look4.grade(Color(0.1, 0.1, 0.1))
	assert_gt(Look4.lifted(dark, 1.5).r, dark.r + 0.05, "the darks lift")
	assert_lt(Look4.lifted(dark, Settings.BRIGHTNESS.x).r, dark.r, "under 1 they fall")
	assert_eq(Look4.lifted(Color.WHITE, 1.5), Color.WHITE)
	assert_eq(Look4.lifted(Color.BLACK, 1.5), Color.BLACK)

func test_the_game_applies_its_settings() -> void:
	var main := MAIN.instantiate()
	add_child_autofree(main)
	assert_eq(main.settings.path, "", "under the tests no file is read or written")
	main.settings.scale = 0.5
	main.settings.brightness = 1.5
	main._settle()
	assert_eq(get_viewport().scaling_3d_scale, 0.5)
	assert_eq(Look4.brightness, 1.5)

func test_f11_and_alt_enter_toggle_fullscreen() -> void:
	var main := MAIN.instantiate()
	add_child_autofree(main)
	var was: bool = main.settings.fullscreen
	main._input(_key(KEY_F11))
	assert_ne(main.settings.fullscreen, was, "F11")
	main._input(_key(KEY_ENTER, true))
	assert_eq(main.settings.fullscreen, was, "Alt+Enter")
	main._input(_key(KEY_ENTER))
	assert_eq(main.settings.fullscreen, was, "Enter alone is not")

func test_the_hub_opens_the_settings_and_esc_closes_them_not_the_hub() -> void:
	var main := MAIN.instantiate()
	add_child_autofree(main)
	main._unhandled_input(_esc())
	main.hub.settings_button.pressed.emit()
	assert_true(main.hub.panel.visible, "the panel open")
	var bright: HSlider = main.hub.panel.find_child("brightness", true, false)
	bright.value = 150
	assert_eq(main.settings.brightness, 1.5, "the slider sets the brightness")
	assert_eq(Look4.brightness, 1.5, "and the game shows it")
	var e := _esc()
	main.hub.panel._input(e)
	assert_false(main.hub.panel.visible, "Esc closes the panel")
	assert_true(main.hub.visible, "and leaves the hub open")

func test_the_first_launch_card_sets_the_brightness_and_esc_skips_it() -> void:
	var s := Settings.new()
	var card := BrightnessCard.new(s)
	add_child_autofree(card)
	var done := [0]
	card.done.connect(func() -> void: done[0] += 1)
	var slider: HSlider = card.find_child("brightness", true, false)
	slider.value = 160
	assert_eq(s.brightness, 1.6)
	card._input(_esc())
	assert_eq(done[0], 1, "Esc ends it")
	assert_eq(s.brightness, 1.0, "skipped: the default")

func _assert_defaults(s: Settings) -> void:
	var d := Settings.new()
	for k in ["fullscreen", "size", "scale", "brightness", "seen"]:
		assert_eq(s.get(k), d.get(k), k)

## The table's bytes now (what Look4.table() is made and updated from: headless, a texture gives no data back).
static func _table() -> PackedByteArray:
	var out := PackedByteArray()
	for img in Look4._slices():
		out.append_array(img.get_data())
	return out

## The grade's table drawn here apart from Look4.table().
static func _graded() -> PackedByteArray:
	var out := PackedByteArray()
	for b in Look4.LUT:
		var img := Image.create(Look4.LUT, Look4.LUT, false, Image.FORMAT_RGB8)
		for g in Look4.LUT:
			for r in Look4.LUT:
				img.set_pixel(r, g, Look4.grade(Color(r + 0.5, g + 0.5, b + 0.5) / Look4.LUT))
		out.append_array(img.get_data())
	return out

static func _key(k: Key, alt := false) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.alt_pressed = alt
	e.pressed = true
	return e

static func _esc() -> InputEventAction:
	var e := InputEventAction.new()
	e.action = "ui_cancel"
	e.pressed = true
	return e
