class_name BrightnessCard
extends CanvasLayer
## The first launch's one screen: "too dark?", the reference mark and the brightness slider; Enter plays on, Esc skips
## at the default.

signal changed
signal done

var settings: Settings
var _from: float

func _init(s: Settings) -> void:
	settings = s
	_from = s.brightness
	layer = 20
	var shade := ColorRect.new()
	shade.color = Color.BLACK
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 22)
	center.add_child(v)
	var t := Hub._label("TOO DARK?", 30, Hub.OCHRE)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var mark := SettingsPanel.Mark.new()
	mark.custom_minimum_size = Vector2(160, 160)
	mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(mark)
	var say := Hub._label("Set the brightness so the mark is barely visible.", 20, Hub.STONE)
	say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(say)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	var slider := SettingsPanel.slider("brightness", Settings.BRIGHTNESS * 100.0)
	slider.value = s.brightness * 100.0
	slider.value_changed.connect(func(x: float) -> void:
		settings.brightness = x / 100.0
		changed.emit()
		mark.queue_redraw())
	row.add_child(Hub._label("brightness", 20, Hub.STONE))
	row.add_child(slider)
	row.add_child(SettingsPanel.reading(slider))
	v.add_child(row)
	var keys := HBoxContainer.new()
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	keys.add_theme_constant_override("separation", 6)
	for k in [["← →", "brightness   "], ["Esc", "skip   "], ["Enter", ""]]:
		for c in k[0].split(" "):
			keys.add_child(Hub._cap(c))
		if k[1]:
			keys.add_child(Hub._label(k[1], 16, Hub.DIM))
	var play := Hub._button("play", 18)
	play.pressed.connect(_end)
	keys.add_child(play)
	v.add_child(keys)
	slider.ready.connect(slider.grab_focus)

func _input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		settings.brightness = _from
		changed.emit()
		_end()
	elif e.is_action_pressed("ui_accept"):
		_end()
	else:
		return
	get_viewport().set_input_as_handled()

func _end() -> void:
	done.emit()
	queue_free()
