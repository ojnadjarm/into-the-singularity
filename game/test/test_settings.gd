extends GutTest
## T2223: the display settings kept in a file and read back; a broken or missing file gives the defaults; brightness at
## its default leaves the grade's table as made, more lifts the darks and keeps white; F11 and the hub's settings panel.

const MAIN := preload("res://main.tscn")
const FILE := "user://test_settings.cfg"

func after_each() -> void:
	DirAccess.remove_absolute(FILE)
	Look4.brighten(1.0)
	Look4.look = "oil"
	Look4.enter("")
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
	assert_eq(Look4.brightness, 1.5, "the game previews the brightness")
	main.hub.panel._input(_accept())
	assert_eq(main.settings.brightness, 1.5, "Apply sets it")
	var e := _esc()
	main.hub.panel._input(e)
	assert_false(main.hub.panel.visible, "Esc closes the panel")
	assert_true(main.hub.visible, "and leaves the hub open")

## T2253: the panel's changes wait for Apply (Enter or the button), marked as not applied; Back leaves the old values.
func test_changes_wait_for_apply_and_show_as_not_applied() -> void:
	var main := _panel_open()
	var p: SettingsPanel = main.hub.panel
	_change_all(p)
	var s: Settings = main.settings
	assert_eq([s.fullscreen, s.size, s.scale, s.brightness, s.rendered], [true, Settings.SIZES[0], 0.75, 1.0, true], "nothing applied yet")
	assert_eq(get_viewport().scaling_3d_scale, 0.75, "the render scale as before")
	assert_eq(Look4.brightness, 1.5, "brightness previews as it slides")
	assert_eq(p.pending(), ["fullscreen", "size", "scale", "brightness", "rendered"])
	for k in p.pending():
		assert_true(p.find_child(k + " changed", true, false).visible, k + " marked as not applied")

func test_apply_puts_every_pending_value_on_the_game_and_saves_it() -> void:
	Look4.look = "render"
	var main := _panel_open("raft")
	main.settings.path = FILE
	var p: SettingsPanel = main.hub.panel
	_change_all(p)
	p._input(_accept())
	var s: Settings = main.settings
	assert_eq([s.fullscreen, s.size, s.scale, s.brightness, s.rendered], [false, Settings.SIZES[1], 0.5, 1.5, false], "applied")
	assert_eq(get_viewport().scaling_3d_scale, 0.5, "the render scale on the viewport")
	assert_eq(Look4.brightness, 1.5, "the brightness on the grade")
	assert_false(Look4.rendered, "the raft drawn in the look picked")
	var t := Settings.load_from(FILE)
	assert_eq([t.fullscreen, t.size, t.scale, t.brightness, t.rendered], [false, Settings.SIZES[1], 0.5, 1.5, false], "saved")
	assert_eq(p.pending(), [], "nothing left to apply")
	assert_false(p.find_child("scale changed", true, false).visible)
	assert_true(p.visible, "the panel stays open")

func test_back_leaves_the_old_values_and_reopening_shows_the_applied_ones() -> void:
	var main := _panel_open()
	var p: SettingsPanel = main.hub.panel
	_slider(p, "scale").value = 50
	p.find_child("apply", true, false).pressed.emit()
	_change_all(p)
	p._input(_esc())
	assert_false(p.visible, "Esc is back")
	var s: Settings = main.settings
	assert_eq([s.fullscreen, s.size, s.scale, s.brightness, s.rendered], [true, Settings.SIZES[0], 0.5, 1.0, true], "the applied values kept")
	assert_eq(get_viewport().scaling_3d_scale, 0.5)
	assert_eq(Look4.brightness, 1.0, "the preview undone")
	main.hub.settings_button.pressed.emit()
	assert_eq([p.find_child("fullscreen", true, false).index, p.find_child("size", true, false).index, _slider(p, "scale").value,
		_slider(p, "brightness").value, p.find_child("rendered", true, false).index], [1, 0, 50.0, 100.0, 0], "reopened at the applied values")
	assert_eq(p.pending(), [])

func test_window_size_says_it_applies_in_windowed_mode_while_fullscreen() -> void:
	var p: SettingsPanel = _panel_open().hub.panel
	var note: Control = p.find_child("windowed only", true, false)
	assert_true(note.visible, "fullscreen: said")
	var grid: GridContainer = p.find_children("*", "GridContainer", true, false)[0]
	var cells := func() -> int: return grid.get_children().filter(func(c: Control) -> bool: return c.visible).size()
	var shown: int = cells.call()
	p.find_child("fullscreen", true, false)._step(1)
	assert_false(note.visible, "windowed: not")
	assert_eq(cells.call(), shown, "every cell kept: the rows stay in place")

func test_f11_in_the_panel_keeps_the_other_pending_changes() -> void:
	var main := _panel_open()
	var p: SettingsPanel = main.hub.panel
	_change_all(p)
	main._input(_key(KEY_F11))
	assert_false(main.settings.fullscreen, "F11 applies at once")
	assert_eq(p.pending(), ["size", "scale", "brightness", "rendered"])

func test_the_room_list_scrolls_to_the_settings_in_a_small_window() -> void:
	var hub := Hub.new()
	add_child_autofree(hub)
	var scroll := hub.settings_button.get_parent()
	while scroll and not scroll is ScrollContainer:
		scroll = scroll.get_parent()
	assert_not_null(scroll, "the list in a scroll box: 1600 × 900 cut the settings off")
	if scroll:
		assert_true(scroll.follow_focus, "it follows the focus")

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

static func _accept() -> InputEventAction:
	var e := InputEventAction.new()
	e.action = "ui_accept"
	e.pressed = true
	return e

## The game in room id, its settings panel open.
func _panel_open(id := "chamber") -> Node:
	var main := MAIN.instantiate()
	add_child_autofree(main)
	main.play(Hub.find(id))
	main.hub.open(main.room)
	main.hub.settings_button.pressed.emit()
	return main

## Every row changed: fullscreen off, the next size, scale 50 %, brightness 150 %, painted.
static func _change_all(p: SettingsPanel) -> void:
	for k in ["fullscreen", "size", "rendered"]:
		p.find_child(k, true, false)._step(1)
	_slider(p, "scale").value = 50
	_slider(p, "brightness").value = 150

static func _slider(p: SettingsPanel, name: String) -> HSlider:
	return p.find_child(name, true, false)
