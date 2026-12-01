extends Node
## M6 stills, first person in the dressed chamber through the player and the input map, to STILL_DIR: the barred door;
## slid 0.7 alone (bar and doorway gone); holding the bar and slid 0.7 (the bar still there); the raft carrying him over
## w with no floor. GPU ms at rest and while he holds the bar and slides, CPU us of a player tick holding; then quit.

const MAIN := preload("res://main.tscn")
const BAR := preload("res://rooms/bar.gd")
const RAFT := preload("res://rooms/raft.gd")
const SLID := 0.7

var main: Node
var p: Player4
var stage: Node3D
var dir := OS.get_environment("STILL_DIR")

func _ready() -> void:
	main = MAIN.instantiate()
	add_child(main)
	p = main.player
	p.set_physics_process(false)
	stage = main.get_child(0)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var bar: Room4 = BAR.new()
	bar.space()
	_room(bar, BAR.lofts(), bar.bar)
	# from the cell's back, looking down at the bar enough to take it, then up at the doorway
	_feed({"pitch": -0.5}, 1)
	_feed({"pitch": 0.3}, 1)
	await _still("1-barred")
	var rest := await _gpu()
	var alone := await _slide_gpu(roundi(SLID / (Walker4.SLIDE * Walker4.DT)))
	await _still("2-slid-alone")
	_feed({"slide": -1.0}, roundi(SLID / (Walker4.SLIDE * Walker4.DT)))
	_feed({"pitch": -0.3}, 1)
	_feed({"use": true}, 1)
	_feed({"use": true, "pitch": 0.3}, 1)
	var us := 0
	var gpu := 0.0
	var n := roundi(SLID / (Walker4.SLIDE * Walker4.DT))
	_key(KEY_E, true)
	Input.flush_buffered_events()
	for t in n:
		var t0 := Time.get_ticks_usec()
		p.step()
		us += Time.get_ticks_usec() - t0
		await RenderingServer.frame_post_draw
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	var tick := us / float(n)
	_key(KEY_E, false)
	print("STILL held: bar shift %.3f feet %s events %s" % [bar.bar.shift, p.walker.feet, p.walker.events])
	await _still("3-held-slid")
	_feed({}, 1)
	var raft: Room4 = RAFT.new()
	raft.space()
	_room(raft, RAFT.lofts(), raft.slab)
	# a flame at each ledge, each on its own w
	for f in [[Vector3(RAFT.X0 - 2.6, 0, 2.2), 0.0], [Vector3(RAFT.X0 + 4.4, 0, 1.8), 2.4]]:
		var o := OmniLight3D.new()
		o.position = f[0]
		o.light_color = Look4.shown(Look4.WARM)
		o.omni_range = 12.0
		o.omni_attenuation = 2.0
		o.add_child(Light4.new(f[1], Light4.energy_of(40.0), 1.5))
		stage.add_child(o)
	_feed({"fwd": 1.0}, 60)
	_feed({"pitch": -1.2}, 1)
	_feed({"use": true}, 1)
	_feed({"use": true, "pitch": 0.65}, 1)
	_feed({"use": true, "slide": 1.0}, 60)
	print("STILL raft: slab shift %.3f feet %s" % [raft.slab.shift, p.walker.feet])
	await _still("4-raft")
	print("STILL cost gpu_ms rest %.2f sliding_alone %.2f held_sliding %.2f; player tick holding us %.0f" % [rest, alone, gpu / n, tick])
	get_tree().quit()

## His walker in room, its lofts and its body's drawn dressed in the chamber.
func _room(room: Room4, lofts: Array[Pack4.Loft], body: Body4) -> void:
	p.walker = room.walker()
	for lo in lofts + body.lofts:
		var n := Loft4.new()
		n.build(lo)
		Look4.dress(n, lo.material)
		stage.add_child(n)
		if lo in body.lofts:
			body.show(n)

## Intent d as keys and mouse for n ticks through the player.
func _feed(d: Dictionary, n: int) -> void:
	var slide: float = d.get("slide", 0.0)
	_key(KEY_W, d.get("fwd", 0.0) > 0.0)
	_key(KEY_E, slide > 0.0)
	_key(KEY_Q, slide < 0.0)
	_key(KEY_F, d.get("use", false))
	if d.has("pitch"):
		var m := InputEventMouseMotion.new()
		m.relative = Vector2(0.0, -d.pitch / Player4.MOUSE)
		Input.parse_input_event(m)
	Input.flush_buffered_events()
	for t in n:
		p.step()

static func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)

## Mean GPU ms of n frames, he slides ana a tick each.
func _slide_gpu(n: int) -> float:
	_key(KEY_E, true)
	Input.flush_buffered_events()
	var s := 0.0
	for t in n:
		p.step()
		await RenderingServer.frame_post_draw
		s += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	_key(KEY_E, false)
	Input.flush_buffered_events()
	return s / n

## Mean GPU ms of 60 frames as they are.
func _gpu() -> float:
	var s := 0.0
	for i in 60:
		await RenderingServer.frame_post_draw
		s += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	return s / 60.0

func _still(name: String) -> void:
	p._place()
	for i in 6:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
	print("STILL %s feet %s slice_w %.2f" % [name, p.walker.feet, Loft4.w])
