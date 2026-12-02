class_name SettingsPanel
extends PanelContainer
## The display settings as a key card: fullscreen, window size, render scale, brightness, the look (T2248: painted or rendered); the mouse, or the arrows (up
## and down a row, left and right its value); a change waits, marked, until Apply (Enter) takes them all, Esc back drops it (T2253).

signal applied
signal closed

## A grey the grade leaves barely over black: the reference mark's.
const MARK := Color(0.085, 0.085, 0.085)

var settings: Settings
## The values shown, Apply puts them on settings.
var draft := Settings.new()
var _fullscreen := Choice.new(["off", "on"])
var _size := Choice.new(Settings.SIZES.map(func(s: Vector2i) -> String: return "%d × %d" % [s.x, s.y]))
var _scale := SettingsPanel.slider("scale", Settings.SCALE * 100.0)
var _bright := SettingsPanel.slider("brightness", Settings.BRIGHTNESS * 100.0)
var _look := Choice.new(["painted", "rendered"])
var _mark := Mark.new()
## Each row's control and its "not applied" mark, by key.
var _rows := {}
var _marks := {}
var _windowed := Hub._label("applies in windowed mode", 16, Hub.DIM)
var _seeding := false
var _back := Hub._button("back", 18)

func _init() -> void:
	visible = false
	add_theme_stylebox_override("panel", Hub._box(Color(Hub.INK, 0.92), Hub.DIM, 1, 10, 28))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	v.add_child(Hub._label("SETTINGS", 26, Hub.OCHRE))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	_windowed.name = "windowed only"
	var notes := {"size": _windowed, "rendered": Hub._label("shows in the raft", 16, Hub.DIM)}
	for row in [["fullscreen", "fullscreen", _fullscreen], ["window size", "size", _size], ["render scale", "scale", _scale],
			["brightness", "brightness", _bright], ["the raft's look", "rendered", _look]]:
		var name := HBoxContainer.new()
		name.add_theme_constant_override("separation", 8)
		name.add_child(Hub._label(row[0], 20, Hub.STONE))
		var mark := Hub._label("•", 20, Hub.OCHRE)
		mark.name = row[1] + " changed"
		mark.tooltip_text = "changed, not applied"
		mark.mouse_filter = Control.MOUSE_FILTER_PASS
		name.add_child(mark)
		grid.add_child(name)
		row[2].name = row[1]
		grid.add_child(row[2])
		# the note in a box of its own: a hidden grid cell would shift the cells after it
		var note := HBoxContainer.new()
		note.add_child(SettingsPanel.reading(row[2]) if row[2] is HSlider else notes.get(row[1], Control.new()))
		grid.add_child(note)
		_rows[row[1]] = row[2]
		_marks[row[1]] = mark
	grid.add_child(Control.new())
	var m := HBoxContainer.new()
	m.add_theme_constant_override("separation", 12)
	m.add_child(_mark)
	m.add_child(Hub._label("the mark: barely visible", 16, Hub.DIM))
	grid.add_child(m)
	_fullscreen.changed.connect(func(i: int) -> void: _put("fullscreen", i == 1))
	_size.changed.connect(func(i: int) -> void: _put("size", Settings.SIZES[i]))
	_look.changed.connect(func(i: int) -> void: _put("rendered", i == 1))
	_scale.value_changed.connect(func(x: float) -> void: _put("scale", x / 100.0))
	_bright.value_changed.connect(func(x: float) -> void:
		_put("brightness", x / 100.0)
		if not _seeding:
			Look4.brighten(draft.brightness)
		_mark.queue_redraw())
	var keys := HBoxContainer.new()
	keys.add_theme_constant_override("separation", 6)
	for k in [["↑ ↓", "choose"], ["← →", "change"], ["F11", "fullscreen"], ["F2", "look"]]:
		for t in k[0].split(" "):
			keys.add_child(Hub._cap(t))
		keys.add_child(Hub._label(k[1] + "   ", 16, Hub.DIM))
	keys.add_child(Hub._cap("Enter"))
	var apply := Hub._button("apply", 18)
	apply.name = "apply"
	apply.pressed.connect(apply_all)
	keys.add_child(apply)
	keys.add_child(Hub._cap("Esc"))
	_back.pressed.connect(close)
	keys.add_child(_back)
	v.add_child(keys)

## Shown with s's values, nothing pending, the focus on its first row.
func open(s: Settings) -> void:
	settings = s
	for k in Settings.KEYS:
		draft.set(k, s.get(k))
	_show()
	visible = true
	_fullscreen.grab_focus()

## The key's applied value taken into the draft as well (F11, F2 while open), the other pending changes kept.
func adopt(key: String) -> void:
	draft.set(key, settings.get(key))
	_show()

## The keys changed and not applied.
func pending() -> Array:
	return _rows.keys().filter(func(k: String) -> bool: return draft.get(k) != settings.get(k))

## Every pending value on settings, then applied.
func apply_all() -> void:
	for k in _rows:
		settings.set(k, draft.get(k))
	applied.emit()
	_marked()

## Closed; a change not applied is dropped and the brightness preview undone.
func close() -> void:
	if visible:
		visible = false
		Look4.brighten(settings.brightness)
		closed.emit()

## The rows at the draft's values, their readings following, nothing written back.
func _show() -> void:
	_seeding = true
	_fullscreen.index = int(draft.fullscreen)
	_size.index = maxi(0, Settings.SIZES.find(draft.size))
	_scale.value = draft.scale * 100.0
	_bright.value = draft.brightness * 100.0
	_look.index = int(draft.rendered)
	_seeding = false
	_mark.queue_redraw()
	_marked()

func _put(key: String, v: Variant) -> void:
	if not _seeding:
		draft.set(key, v)
		_marked()

## The pending rows marked; the size's note while fullscreen.
func _marked() -> void:
	var p := pending()
	for k in _marks:
		_marks[k].visible = k in p
	_windowed.visible = draft.fullscreen

func _input(e: InputEvent) -> void:
	if not visible:
		return
	if e.is_action_pressed("ui_cancel"):
		close()
	elif e.is_action_pressed("ui_accept") and not (e is InputEventKey and e.alt_pressed) and not _back.has_focus():
		apply_all()
	else:
		return
	get_viewport().set_input_as_handled()

## A slider named name from range.x to range.y by 5, in the key card's colours.
static func slider(name: String, range: Vector2) -> HSlider:
	var s := HSlider.new()
	s.name = name
	s.min_value = range.x
	s.max_value = range.y
	s.step = 5.0
	s.custom_minimum_size = Vector2(280, 40)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.add_theme_stylebox_override("slider", _track(Hub.DIM))
	s.add_theme_stylebox_override("grabber_area", _track(Hub.STONE))
	s.add_theme_stylebox_override("grabber_area_highlight", _track(Hub.OCHRE))
	s.add_theme_stylebox_override("focus", Hub._box(Color(0, 0, 0, 0), Hub.OCHRE, 1, 6, 0))
	s.add_theme_icon_override("grabber", _dot(Hub.STONE))
	s.add_theme_icon_override("grabber_highlight", _dot(Hub.OCHRE))
	return s

## The slider's value as "75 %", kept up to date.
static func reading(s: HSlider) -> Label:
	var l := Hub._label("%d %%" % s.value, 20, Hub.OCHRE)
	l.custom_minimum_size.x = 70
	s.value_changed.connect(func(x: float) -> void: l.text = "%d %%" % x)
	return l

static func _track(c: Color) -> StyleBoxFlat:
	var s := Hub._box(c, c, 0, 2, 0)
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	return s

static func _dot(c: Color) -> ImageTexture:
	var img := Image.create(22, 22, false, Image.FORMAT_RGBA8)
	for y in 22:
		for x in 22:
			img.set_pixel(x, y, Color(c, clampf(10.0 - Vector2(x - 10.5, y - 10.5).length(), 0.0, 1.0)))
	return ImageTexture.create_from_image(img)

## A value of a list shown as "‹ value ›": a click steps on, left and right step either way.
class Choice extends Button:
	signal changed(index: int)

	var items: Array
	var index := 0:
		set(i):
			index = i
			text = "‹   %s   ›" % items[i]

	func _init(list: Array) -> void:
		items = list
		index = 0
		custom_minimum_size.x = 280
		Hub._style(self, 20)
		add_theme_stylebox_override("normal", Hub._box(Color(0, 0, 0, 0), Hub.DIM, 1, 4, 8))
		pressed.connect(func() -> void: _step(1))

	func _gui_input(e: InputEvent) -> void:
		for d in [[-1, "ui_left"], [1, "ui_right"]]:
			if e.is_action_pressed(d[1], true):
				_step(d[0])
				accept_event()

	func _step(d: int) -> void:
		index = posmod(index + d, items.size())
		changed.emit(index)

## The reference mark: a tesseract in a grey the grade leaves barely over black, at the brightness now, on black.
class Mark extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(72, 72)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
		var c := Look4.lifted(Look4.grade(SettingsPanel.MARK), Look4.brightness)
		var o := size / 2.0
		var outer := [Vector2(-22, -22), Vector2(22, -22), Vector2(22, 22), Vector2(-22, 22)]
		for i in 4:
			var a: Vector2 = outer[i]
			var b: Vector2 = outer[(i + 1) % 4]
			draw_line(o + a, o + b, c, 3.0)
			draw_line(o + a * 0.45, o + b * 0.45, c, 3.0)
			draw_line(o + a, o + a * 0.45, c, 3.0)
