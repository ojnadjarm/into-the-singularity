class_name Hub
extends CanvasLayer
## The play hub: every room in rooms/ with a path, the chamber first; pick one to play it; each with its key card;
## the settings under them.

signal picked(room: Room4)

const CHAMBER := preload("res://rooms/chamber.gd")
const HALL := preload("res://rooms/hall.gd")
const STONE := Color(0.66, 0.7, 0.76)
const DIM := Color(0.42, 0.46, 0.52)
const OCHRE := Color(0.9, 0.64, 0.3)
const INK := Color(0.05, 0.06, 0.08)
## Path verbs as [input actions, word]; "use" takes its word from the room's mechanic.
const VERBS := {"slide": [["slide_ana", "slide_kata"], "slide"], "use": [["use"], ""], "alt": [["stake"], "stake"],
	"turn": [["bend"], "hold to tip"], "blink": [["blink"], "hold to blink"], "cast": [["cast"], "hold: E / Q lean it, let go"]}
## Pad labels by button and by axis.
const PAD := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB"}
const AXIS := {JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT"}
const USE := {"hold": "hold it", "seal": "hold it", "sow": "plant / take back",
	"overturn": "hold at the wheel: E / Q turn it"}

var list: Array[Room4] = []
## The player's settings, shown and changed in the panel.
var settings := Settings.new()
var settings_button := Hub._button("settings")
var panel := SettingsPanel.new()
var _card: Control
var _list: Control
var _buttons := {}

## The rooms with a path, by the mechanics' order, then by id.
static func rooms() -> Array[Room4]:
	var out: Array[Room4] = []
	for f in ResourceLoader.list_directory("res://rooms"):
		if f.ends_with(".gd"):
			var r = load("res://rooms/" + f).new()
			if r is Room4 and not r.path.is_empty():
				out.append(r)
	var order := Mechanic4.LIST.map(func(p: String) -> String: return p.get_file().trim_suffix("4.gd"))
	var rank := func(r: Room4) -> int: return order.find(r.mechanic) if r.mechanic in order else order.size()
	out.sort_custom(func(a: Room4, b: Room4) -> bool: return [rank.call(a), a.id] < [rank.call(b), b.id])
	return out

## The room of an id ("" or "chamber": the chamber; "hall": the whole hall), or null.
static func find(id: String) -> Room4:
	if id in ["", "chamber"]:
		return CHAMBER.new()
	if id == "hall":
		return HALL.new()
	for r in rooms():
		if r.id == id:
			return r
	return null

## The keys the room uses as [key, word]: walk and look, then its path's verbs, then Esc (on a pad its buttons).
static func keys(room: Room4, pad := false) -> Array:
	var out := [["LS", "walk"], ["RS", "look"]] if pad else [["W A S D", "walk"], ["Mouse", "look"]]
	var used := {}
	for part in room.path:
		for v in part[0]:
			used[v] = true
	if room.path.is_empty():
		used = {"slide": true}
	for v in used:
		var actions: Array = VERBS[v][0] if VERBS.has(v) else ([v] if InputMap.has_action(v) else [])
		if actions.is_empty():
			continue
		var word: String = VERBS[v][1] if VERBS.has(v) else v
		if v == "use":
			word = USE.get(room.mechanic, room.mechanic)
		out.append([" / ".join(actions.map(func(a: String) -> String: return _key(a, pad))), word])
	if not pad:
		out.append(["F2", "painted / rendered"])
	out.append(["B" if pad else "Esc", "back to rooms"])
	return out

## An action's first key, or on a pad its first button or trigger, as its label.
static func _key(action: String, pad := false) -> String:
	for e in InputMap.action_get_events(action):
		if not pad and e is InputEventKey:
			return OS.get_keycode_string(e.physical_keycode)
		if pad and e is InputEventJoypadButton and PAD.has(e.button_index):
			return PAD[e.button_index]
		if pad and e is InputEventJoypadMotion and AXIS.has(e.axis):
			return AXIS[e.axis]
	return action

## A room's title: the chamber's, the hall's or its id.
static func title(room: Room4) -> String:
	return "chamber" if room.id == "" else ("the hall" if room.id == "hall" else room.id)

## The key card: a keycap or mouse icon and a word a row, under the room's title; the slide's caps in the colours of
## w; the hand's row named "use".
static func card(room: Room4, pad := false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _box(Color(INK, 0.82), DIM, 1, 10, 18))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(_label(title(room).to_upper(), 22, OCHRE))
	for k in keys(room, pad):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		if k[0] == "Mouse":
			row.add_child(MouseIcon.new())
		else:
			var caps := 0
			for t in k[0].split(" "):
				if t == "/":
					row.add_child(_label(t, 18, DIM))
				else:
					row.add_child(_cap(t, [Slide4.ANA, Slide4.KATA][caps] if k[1] == "slide" else STONE))
					caps += 1
		if k[0] == _key("use", pad):
			row.name = "use"
		var gap := Control.new()
		gap.custom_minimum_size.x = 10
		row.add_child(gap)
		var w := _label(k[1], 18, STONE)
		w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(w)
		v.add_child(row)
	return p

static func _cap(t: String, ink := STONE) -> PanelContainer:
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", _box(Color(0.12, 0.13, 0.16), ink, 2, 6, 8))
	c.custom_minimum_size = Vector2(maxf(40, 14 * t.length() + 18), 40)
	if Arrow.TURN.has(t):
		c.add_child(Arrow.new(t, ink))
		return c
	var l := _label(t, 18, ink)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c.add_child(l)
	return c

static func _label(t: String, px: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l

## A button in the hub's style: stone, ochre when hovered or chosen.
static func _button(t: String, px := 22) -> Button:
	var b := Button.new()
	b.text = t
	_style(b, px)
	return b

static func _style(b: Button, px: int) -> void:
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", px)
	b.add_theme_color_override("font_color", STONE)
	b.add_theme_color_override("font_hover_color", OCHRE)
	b.add_theme_color_override("font_focus_color", OCHRE)
	b.add_theme_stylebox_override("normal", _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 4, 8))
	b.add_theme_stylebox_override("hover", _box(Color(0.1, 0.11, 0.14), Color(0, 0, 0, 0), 0, 4, 8))
	b.add_theme_stylebox_override("focus", _box(Color(0.1, 0.11, 0.14), OCHRE, 1, 4, 8))
	b.add_theme_stylebox_override("pressed", _box(Color(0.14, 0.15, 0.18), OCHRE, 1, 4, 8))
	b.mouse_entered.connect(b.grab_focus)

static func _box(bg: Color, edge: Color, border: int, radius: int, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(border)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s

## A mouse drawn as an icon.
class MouseIcon extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(30, 40)

	func _draw() -> void:
		var r := Rect2(3, 1, 24, 38)
		draw_style_box(Hub._box(Color(0.12, 0.13, 0.16), Hub.STONE, 2, 12, 0), r)
		draw_line(Vector2(15, 2), Vector2(15, 15), Hub.STONE, 2)
		draw_line(Vector2(4, 15), Vector2(26, 15), Hub.STONE, 2)

## An arrow key's arrow drawn as a shape: the UI font has no arrow glyphs.
class Arrow extends Control:
	const TURN := {"→": 0.0, "↓": PI / 2, "←": PI, "↑": -PI / 2}
	var turn: float
	var ink: Color

	func _init(t: String, c: Color) -> void:
		turn = TURN[t]
		ink = c
		custom_minimum_size = Vector2(20, 20)

	func _draw() -> void:
		var o := size / 2
		var at := func(p: Vector2) -> Vector2: return o + p.rotated(turn)
		draw_line(at.call(Vector2(-7, 0)), at.call(Vector2(6, 0)), ink, 2, true)
		draw_polyline([at.call(Vector2(1, -5)), at.call(Vector2(7, 0)), at.call(Vector2(1, 5))], ink, 2, true)

func _init() -> void:
	layer = 10
	visible = false
	list = rooms()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.025, 0.035, 0.86)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 64)
	root.add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 72)
	m.add_child(h)
	_list = h
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.custom_minimum_size.x = 300
	# a list taller than a small window scrolls to the row in focus
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.follow_focus = true
	scroll.add_child(col)
	h.add_child(scroll)
	col.add_child(_label("ROOMS", 30, OCHRE))
	var rule := ColorRect.new()
	rule.color = DIM
	rule.custom_minimum_size = Vector2(300, 1)
	col.add_child(rule)
	var all: Array[Room4] = [CHAMBER.new(), HALL.new()]
	all.append_array(list)
	for r in all:
		var b := _button(title(r) + ("" if r.mechanic in ["", r.id] else "   ·  " + Mechanic4.find(r.mechanic).name.to_lower()))
		b.pressed.connect(func() -> void: picked.emit(r))
		b.focus_entered.connect(_show.bind(r))
		col.add_child(b)
		_buttons[title(r)] = b
	var low := ColorRect.new()
	low.color = DIM
	low.custom_minimum_size = Vector2(300, 1)
	col.add_child(low)
	settings_button.pressed.connect(_settings)
	col.add_child(settings_button)
	_card = Control.new()
	h.add_child(_card)
	panel.closed.connect(_settings_closed)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(panel)
	root.add_child(center)

## Shown, the focus and the card on the room he is in.
func open(room: Room4) -> void:
	visible = true
	panel.visible = false
	_list.visible = true
	_buttons[title(room)].grab_focus()
	_show(room)

func close() -> void:
	visible = false
	panel.visible = false

## The settings panel over the list.
func _settings() -> void:
	_list.visible = false
	panel.open(settings)

func _settings_closed() -> void:
	_list.visible = true
	settings_button.grab_focus()

## Plays the i-th room of the list.
func pick(i: int) -> void:
	picked.emit(list[i])

func _show(r: Room4) -> void:
	for c in _card.get_children():
		c.queue_free()
	_card.add_child(card(r))
