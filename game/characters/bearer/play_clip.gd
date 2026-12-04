extends Node3D
## T2315 clips of the bearer in play: the game (main.tscn) in the follow view, driven through its own input map by PLAY_ACTS ("act seconds;...": idle, walk,
## back, left, right, turn, veer, ana, kata, blink) from STILL_AT "x y z w yaw" (none: the room's start); run with --fixed-fps 30. Frames from PLAY_SKIP s
## to STILL_DIR/<PLAY_NAME>NNN.png (PLAY_EVERY: every nth); PLAY_VIEW "back side high" (m, his frame): the camera there looking at his middle instead of the follow view's. PLAY_GPU: no frames; his GPU ms (all of him: body, dust) by showing and hiding him in turns.

const MAIN := preload("res://main.tscn")
const ACTS := {"idle": [], "walk": ["move_up"], "back": ["move_down"], "left": ["move_left"], "right": ["move_right"], "turn": [], "veer": ["move_up"],
	"ana": ["slide_ana"], "kata": ["slide_kata"], "blink": ["blink"]}
## Radians a tick he turns in turn and veer.
const YAW := {"turn": 1.6 / 60.0, "veer": -0.9 / 60.0}

var main: Node
var _acts: Array = []
var _act := 0
var _left := 0.0
var _yaw := 0.0

func _ready() -> void:
	OS.set_environment("FOURD_VIEW", "follow")
	process_priority = 100
	main = MAIN.instantiate()
	add_child(main)
	var p: Player4 = main.player
	var at := OS.get_environment("STILL_AT").split_floats(" ")
	if at.size() == 5:
		p.walker.place(Vector4(at[0], at[1], at[2], at[3]))
		p.walker.slice.yaw(at[4])
		p.step()
	main.readout.visible = false
	if OS.has_environment("PLAY_NODUST"):
		main.bearer.dust.queue_free()
	main._card.visible = false
	for a in OS.get_environment("PLAY_ACTS").split(";", false):
		var s := a.split(" ")
		_acts.append([s[0], float(s[1])])
	_start(0)
	if OS.has_environment("PLAY_NEAR"):
		await get_tree().process_frame
		var eye: Vector3 = main.player.camera.global_position
		for n in main.find_children("*", "GeometryInstance3D", true, false):
			if n.is_visible_in_tree() and not main.bearer.is_ancestor_of(n) and (n as Node3D).global_position.distance_to(eye) < 1.5:
				print("PLAY near %s %s %.2f" % [n.get_path(), n.get_class(), (n as Node3D).global_position.distance_to(eye)])
	if OS.has_environment("PLAY_GPU"):
		_gpu.call_deferred()
		return
	_frames.call_deferred()

func _start(k: int) -> void:
	for acts in ACTS.values():
		for name in acts:
			Input.action_release(name)
	_act = k
	if k >= _acts.size():
		_yaw = 0.0
		return
	_left = _acts[k][1]
	for name in ACTS[_acts[k][0]]:
		Input.action_press(name)
	_yaw = YAW.get(_acts[k][0], 0.0)

func _process(_delta: float) -> void:
	var v := OS.get_environment("PLAY_VIEW").split_floats(" ")
	if v.size() == 3:
		var him: Bearer = main.bearer.him
		var b := him.global_basis
		main.bearer.camera.look_at_from_position(him.global_position - b.z * v[0] + b.x * v[1] + b.y * v[2], him.global_position + b.y * 0.9, b.y)
		him.visible = true

func _physics_process(delta: float) -> void:
	# a turn as the mouse gives it: radians this tick
	main.player._look.x += _yaw
	_left -= delta
	if _left <= 0.0 and _act < _acts.size():
		_start(_act + 1)

func _frames() -> void:
	var skip := float(OS.get_environment("PLAY_SKIP"))
	var every := maxi(1, int(OS.get_environment("PLAY_EVERY")))
	var total := 0.0
	for a in _acts:
		total += a[1]
	var t := 0.0
	var f := 0
	var shot := 0
	while t < total:
		await RenderingServer.frame_post_draw
		t += 1.0 / 30.0
		if OS.has_environment("PLAY_DEBUG") and roundi(t * 30.0) % 6 == 0:
			var v: BearerView = main.bearer
			print("PLAY t=%.2f cam=%s him=%s feet=%s reach=%.2f" % [t, v.camera.global_position, v.him.global_position, main.player.walker.feet, v._reach])
		if t >= skip:
			if f % every == 0:
				get_viewport().get_texture().get_image().save_png("%s/%s%03d.png" % [OS.get_environment("STILL_DIR"), OS.get_environment("PLAY_NAME"), shot])
				shot += 1
			f += 1
	print("PLAY frames=%d" % shot)
	get_tree().quit()

## His GPU ms in play: 30-frame medians with him shown and hidden, in turns, after 2 s; the median of the pairs' differences.
func _gpu() -> void:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var view: BearerView = main.bearer
	for i in 60:
		await RenderingServer.frame_post_draw
	var pairs := PackedFloat32Array()
	var shown := PackedFloat32Array()
	for turn in int(OS.get_environment("PLAY_GPU")):
		var ms := PackedFloat32Array()
		for on in [true, false]:
			view.him.visible = on
			view.dust.visible = on
			var got := PackedFloat32Array()
			for i in 36:
				await RenderingServer.frame_post_draw
				if i >= 6:
					got.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
			got.sort()
			ms.append(got[got.size() / 2])
		pairs.append(ms[0] - ms[1])
		shown.append(ms[0])
	pairs.sort()
	shown.sort()
	print("PLAY gpu room=%s acts=%s frame_ms=%.2f his_ms=%.2f (%.2f..%.2f) pairs=%d" % [OS.get_environment("SMOKE_ROOM"), OS.get_environment("PLAY_ACTS"),
		shown[shown.size() / 2], pairs[pairs.size() / 2], pairs[pairs.size() / 4], pairs[pairs.size() * 3 / 4], pairs.size()])
	get_tree().quit()
