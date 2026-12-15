extends Node3D
## A5 picture gate: one room from its camera file (ART_CAM) on the GPU, no HUD; frame-time p50 at rest over
## ART_SECONDS after ART_WARM s (ART line), then the still to ART_OUT; ART_LIST: print the hub's rooms and quit.
## A camera file: room (a hub id or "hall"), state ([intent, ticks] parts played through the player first, as a room's
## path), place (x y z w, pack: his feet; the hall: the eye), yaw (0 along +x, toward +y), pitch, lamp ("lit" or
## "hooded"; ART_LAMP overrides it), fov (the hall; a room: a closer view), target.

const MAIN := preload("res://main.tscn")
const Kit := preload("res://tools/still_kit.gd")
## Intent fields as keys (a negative fwd or slide: the second key).
const KEYS := {"fwd": [KEY_W, KEY_S], "slide": [KEY_E, KEY_Q], "use": [KEY_F], "blink": [KEY_SPACE], "lamp": [KEY_H], "turn": [KEY_R], "alt": [KEY_G]}

var warm := float(OS.get_environment("ART_WARM")) if OS.has_environment("ART_WARM") else 2.0
var seconds := float(OS.get_environment("ART_SECONDS")) if OS.has_environment("ART_SECONDS") else 3.0
var cam: Dictionary
var t := 0.0
var deltas := PackedFloat32Array()
var p: Player4

func _ready() -> void:
	if OS.has_environment("ART_LIST"):
		print("ART rooms=chamber,%s" % ",".join(Hub.rooms().map(func(r: Room4) -> String: return r.id)))
		get_tree().quit()
		return
	cam = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("ART_CAM")))
	if OS.has_environment("ART_LAMP"):
		cam.lamp = OS.get_environment("ART_LAMP")
	if cam.room == "hall":
		_hall()
	else:
		_room()

## The room as the game plays it (main.tscn, SMOKE_ROOM picks it), its state played, him at his place, the HUD hidden.
func _room() -> void:
	var main := MAIN.instantiate()
	add_child(main)
	p = main.player
	p.set_physics_process(false)
	for part in cam.get("state", []):
		_feed(part[0], int(part[1]))
	print("ART state room=%s feet=%s up=%s" % [cam.room, p.walker.feet, p.walker.up])
	var at: Array = cam.place
	p.walker.place(Vector4(at[0], at[1], at[2], at[3]))
	p.walker.slice.yaw(cam.yaw)
	p.walker.slice.pitch = cam.pitch
	if main.lamp.on != (cam.lamp == "lit"):
		_feed({"lamp": true}, 1)
	_feed({}, 1)
	main.readout.visible = false
	main._card.visible = false
	for m in p.mechanics:
		if m is Slide4:
			for c in p.get_children():
				if c is MeshInstance3D and c.mesh == m._mesh:
					c.visible = false
	if cam.has("fov"):
		get_viewport().get_camera_3d().fov = cam.fov
	# ART_OFF: parts of the look's light left out (look_trace.gd's TRACE_OFF)
	preload("res://tools/look_trace.gd").off(main, OS.get_environment("ART_OFF"))
	print("ART room=%s feet=%s lamp=%s" % [cam.room, p.walker.feet, main.lamp.on])

## Intent d as keys and mouse for n ticks through the player (yaw and pitch each tick, as Room4.play).
func _feed(d: Dictionary, n: int) -> void:
	for k in KEYS:
		var v := float(d.get(k, 0.0))
		Kit.key(KEYS[k][0], v > 0.0)
		if KEYS[k].size() > 1:
			Kit.key(KEYS[k][1], v < 0.0)
	for i in n:
		if d.has("pitch") or d.has("yaw"):
			var m := InputEventMouseMotion.new()
			m.relative = Vector2(-d.get("yaw", 0.0) / Player4.MOUSE, -d.get("pitch", 0.0) / Player4.MOUSE)
			Input.parse_input_event(m)
		Input.flush_buffered_events()
		p.step()
	for k in KEYS:
		for code in KEYS[k]:
			Kit.key(code, false)
	Input.flush_buffered_events()

## The whole hall with the look as tools/hall_bench.gd draws it (BENCH_LOOK), from the camera file's eye.
func _hall() -> void:
	var at: Array = cam.place
	var w: float = at[3]
	# in the look he picked, no room's mood or key (the hall room's are the game's, T2633)
	Look4.enter("bench")
	var stage := Node3D.new()
	stage.basis = Pack4.TO_GODOT
	for lo in Pack4.read("res://pack/hall.glb").lofts:
		if lo.material == "ghost" or lo.drawn:
			var body := Loft4.new()
			body.build(lo)
			if lo.drawn:
				Look4.dress(body, lo.material)
			else:
				Look4.beside(body)
			stage.add_child(body)
	add_child(stage)
	var env := Look4.dark()
	add_child(env)
	var rig := Rig4.new()
	stage.add_child(rig)
	rig.air(env.environment)
	var his := Look4.lamp(w)
	his.position = Pack4.TO_GODOT * Vector3(cam.lamp_at[0], cam.lamp_at[1], cam.lamp_at[2])
	var lamp: Light4 = his.get_child(0)
	lamp.w = w
	his.visible = cam.lamp == "lit"
	Rig4.share(lamp)
	add_child(his)
	var c := Camera3D.new()
	c.keep_aspect = Camera3D.KEEP_WIDTH
	c.fov = cam.fov
	c.far = 1000.0
	add_child(c)
	var eye := Vector3(at[0], at[1], at[2])
	var d := Vector3(cos(cam.pitch) * cos(cam.yaw), cos(cam.pitch) * sin(cam.yaw), sin(cam.pitch))
	c.look_at_from_position(Pack4.TO_GODOT * eye, Pack4.TO_GODOT * (eye + d), Vector3.UP)
	Loft4.slice_at(w)
	print("ART room=hall eye=%s w=%.2f" % [eye, w])

func _process(delta: float) -> void:
	if cam.is_empty():
		return
	t += delta
	if t < warm:
		return
	deltas.append(delta * 1000.0)
	if t < warm + seconds:
		return
	set_process(false)
	deltas.sort()
	get_viewport().get_texture().get_image().save_png(OS.get_environment("ART_OUT"))
	print("ART done room=%s p50_ms=%.2f frames=%d" % [cam.room, deltas[deltas.size() / 2], deltas.size()])
	get_tree().quit()
