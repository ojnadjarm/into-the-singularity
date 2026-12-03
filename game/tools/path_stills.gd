extends Node3D
## T2262: a room (PATH_ROOM) played along its bot path in the look FOURD_LOOK picks, a still every PATH_EVERY ticks to
## PATH_OUT/<tick>.png, PATH_OFF's parts of the light left out (look_trace.gd's); a PATH line at the end.

const MAIN := preload("res://main.tscn")
const ART := preload("res://tools/art_sheet.gd")
const Kit := preload("res://tools/still_kit.gd")

var every := int(OS.get_environment("PATH_EVERY")) if OS.has_environment("PATH_EVERY") else 30
var out := OS.get_environment("PATH_OUT")
var main: Node
var steps: Array = []
var tick := 0
var wait := 0

func _ready() -> void:
	main = MAIN.instantiate()
	add_child(main)
	main.player.set_physics_process(false)
	main.readout.visible = false
	main._card.visible = false
	preload("res://tools/look_trace.gd").off(main, OS.get_environment("PATH_OFF"))
	for part in main.room.path:
		for i in int(part[1]):
			steps.append(part[0])
	DirAccess.make_dir_recursive_absolute(out)

func _process(_delta: float) -> void:
	# a few frames to settle, then a still, then the next ticks
	wait += 1
	if wait < (90 if tick == 0 else 4):
		return
	wait = 0
	get_viewport().get_texture().get_image().save_png("%s/%04d.png" % [out, tick])
	if tick >= steps.size():
		print("PATH room=%s ticks=%d" % [main.room.id, tick])
		get_tree().quit()
		return
	for i in mini(every, steps.size() - tick):
		_feed(steps[tick])
		tick += 1

func _feed(d: Dictionary) -> void:
	for k in ART.KEYS:
		var v := float(d.get(k, 0.0))
		Kit.key(ART.KEYS[k][0], v > 0.0)
		if ART.KEYS[k].size() > 1:
			Kit.key(ART.KEYS[k][1], v < 0.0)
	if d.has("pitch") or d.has("yaw"):
		var m := InputEventMouseMotion.new()
		m.relative = Vector2(-d.get("yaw", 0.0) / Player4.MOUSE, -d.get("pitch", 0.0) / Player4.MOUSE)
		Input.parse_input_event(m)
	Input.flush_buffered_events()
	main.player.step()
	for k in ART.KEYS:
		for code in ART.KEYS[k]:
			Kit.key(code, false)
	Input.flush_buffered_events()
