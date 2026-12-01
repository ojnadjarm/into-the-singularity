extends Node3D
## Composition root: the chamber cut at the player's w, the player at the route's start facing the flight, a w readout;
## SMOKE lines and quit when SMOKE_SECONDS is set.

const RING := 8192
## The L0 route's start (test_route.gd) and the heading that faces the climbed flight.
const START := Vector4(7.6, -8.5, -4.6, 0.0)
const HEADING := PI

var smoke_seconds := float(OS.get_environment("SMOKE_SECONDS")) if OS.has_environment("SMOKE_SECONDS") else 0.0
var elapsed := 0.0
var tick := 0.0
var frames := 0
var deltas := PackedFloat32Array()
var player: Player4
var readout := Label.new()

func _ready() -> void:
	deltas.resize(RING)
	print("SMOKE renderer=%s adapter=%s" % [RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name()])
	var stage := Node3D.new()
	stage.basis = Pack4.TO_GODOT
	for lo in Pack4.read("res://pack/chamber.glb").lofts:
		if lo.drawn:
			var body := Loft4.new()
			body.build(lo)
			stage.add_child(body)
	add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	add_child(env)
	player = Player4.new(Space4.read("res://pack/chamber.json"), START)
	player.walker.turns = preload("res://rooms/chamber.gd").chamber_turns()
	player.walker.slice.yaw(HEADING)
	add_child(player)
	readout.position = Vector2(16, 12)
	add_child(readout)
	if smoke_seconds == 0.0:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	add_child(sun)

func _process(delta: float) -> void:
	readout.text = "w %.2f" % player.walker.feet.w
	if smoke_seconds > 0.0:
		_smoke(delta)

## Esc frees the mouse, a click takes it back.
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif e is InputEventMouseButton and e.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _smoke(delta: float) -> void:
	deltas[frames % RING] = delta
	elapsed += delta
	tick += delta
	frames += 1
	if tick >= 1.0:
		print("SMOKE fps=%d t=%.1f" % [Engine.get_frames_per_second(), elapsed])
		tick = 0.0
	if elapsed >= smoke_seconds:
		print("SMOKE done frames=%d avg_fps=%.1f %s" % [frames, frames / elapsed, _frame_stats()])
		get_tree().quit()

## Frame-time p50/p95/p99 (ms, nearest rank) and 1 % low fps over the last RING frames.
func _frame_stats() -> String:
	var d := deltas.slice(0, mini(frames, RING))
	d.sort()
	var n := d.size()
	var worst := d.slice(n - maxi(1, n / 100))
	var sum := 0.0
	for x in worst:
		sum += x
	var pct := func(q: float) -> float: return d[clampi(ceili(q * n) - 1, 0, n - 1)] * 1000.0
	return "p50_ms=%.2f p95_ms=%.2f p99_ms=%.2f low1_fps=%.1f" % [pct.call(0.5), pct.call(0.95), pct.call(0.99), worst.size() / sum]
