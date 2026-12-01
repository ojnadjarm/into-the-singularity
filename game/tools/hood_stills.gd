extends Node
## M7 stills, first person through the player and the input map as the game plays the thicket (main.gd), to STILL_DIR:
## hooded (roots home), lit 0.35 s (roots fleeing), lit 1.5 s (gone aside), the bridge moment (halfway over the pit on
## the root, hooded). GPU ms at rest and with six roots moving, here and in the dressed chamber; then quit.

const MAIN := preload("res://main.tscn")
const THICKET := preload("res://rooms/thicket.gd")

var main: Node
var p: Player4
var dir := OS.get_environment("STILL_DIR")

func _ready() -> void:
	main = MAIN.instantiate()
	add_child(main)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var chamber := await _chamber_gpu()
	main.play(Hub.find("thicket"))
	p = main.player
	p.set_physics_process(false)
	_lights()
	# the lamp found and hooded; up to the thicket in the dark, all five roots within 4 m
	_feed({}, 1)
	_press()
	_walk_to(THICKET.X0)
	_feed({}, 30)
	_feed({"pitch": -0.08}, 1)
	await _still("1-hooded")
	var rest := await _gpu()
	_press()
	_feed({}, 21)
	await _still("2-fleeing")
	_feed({}, 70)
	await _still("3-lit")
	# on to the pit's edge lit, the bridge gone; hood; it comes home; halfway over in the dark
	_walk_to(THICKET.X0 + 7.6)
	_feed({}, 30)
	_press()
	_feed({}, 80)
	_walk_to(THICKET.X0 + 9.3)
	_feed({}, 30)
	_feed({"pitch": -0.5}, 1)
	print("STILL bridge feet %s fell %d" % [p.walker.feet, p.walker.fell])
	await _still("4-bridge")
	_feed({"pitch": 0.35}, 1)
	# six roots moving: back between the thicket and the pit, all six within 4 m, lit
	p.walker.place(Vector4(THICKET.X0 + 5.5, 0, 0, 0))
	p.walker.slice.yaw(PI)
	_press()
	_feed({}, 100)
	print("STILL six lit %s" % [p.walker.space.bodies.map(func(b: Body4) -> String: return "%.2f" % b.shift)])
	_press()
	var moving := await _moving_gpu()
	print("STILL cost gpu_ms thicket rest %.2f six_moving %.2f; chamber rest %.2f six_moving %.2f" % [rest, moving, chamber[0], chamber[1]])
	get_tree().quit()

## The dressed chamber's GPU ms at rest and while the thicket's six roots (off its view, in its space) move every frame.
func _chamber_gpu() -> Array:
	p = main.player
	p.set_physics_process(false)
	var room: Room4 = THICKET.new()
	for b in room.space().bodies:
		b.add_to(p.walker.space)
		for lo in b.lofts:
			var n := Loft4.new()
			n.build(lo)
			Look4.dress(n, lo.material)
			main.get_child(0).add_child(n)
			b.show(n)
	await _gpu()
	var rest := await _gpu()
	for b in room.space().bodies:
		b.kept = true
	var s := 0.0
	for t in 72:
		p.step()
		await RenderingServer.frame_post_draw
		s += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	print("STILL chamber roots %s" % [room.space().bodies.map(func(b: Body4) -> String: return "%.2f" % b.shift)])
	return [rest, s / 72.0]

## The room's lights: the moon down the shaft; the flames, a light and a small fire each, on their w.
func _lights() -> void:
	var m4: Array = THICKET.MOON
	var moon := SpotLight3D.new()
	moon.position = m4[0]
	moon.light_color = Look4.shown(m4[3])
	moon.spot_range = 12.0
	moon.spot_angle = 40.0
	moon.shadow_enabled = true
	moon.add_child(Light4.new(m4[1], Light4.energy_of(m4[2]), 100.0))
	main.get_child(0).add_child(moon)
	for f in THICKET.FLAMES:
		var o := OmniLight3D.new()
		o.position = f[0]
		o.light_color = Look4.shown(Look4.WARM)
		o.omni_range = 12.0
		o.omni_attenuation = 2.0
		o.shadow_enabled = true
		o.add_child(Light4.new(f[1], Light4.energy_of(f[2]), f[3]))
		var fire := MeshInstance3D.new()
		var m := SphereMesh.new()
		m.radius = 0.035
		m.height = 0.16
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color.BLACK
		mat.emission_enabled = true
		mat.emission = Look4.shown(Look4.WARM)
		mat.emission_energy_multiplier = Rig4.FLAME
		m.material = mat
		fire.mesh = m
		fire.position = f[0] + Vector3(0, 0, 0.1)
		fire.basis = Basis(Vector3.RIGHT, PI / 2.0)
		fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.get_child(0).add_child(o)
		main.get_child(0).add_child(fire)

## Mean GPU ms of the 72 ticks the lit roots take to go aside, a frame a tick.
func _moving_gpu() -> float:
	var s := 0.0
	for t in 72:
		p.step()
		await RenderingServer.frame_post_draw
		s += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	print("STILL thicket roots %s" % [p.walker.space.bodies.map(func(b: Body4) -> String: return "%.2f" % b.shift)])
	return s / 72.0

## Forward until his feet pass x.
func _walk_to(x: float) -> void:
	_key(KEY_W, true)
	Input.flush_buffered_events()
	while p.walker.feet.x < x:
		p.step()
	_key(KEY_W, false)
	Input.flush_buffered_events()

## The lamp key down for one tick.
func _press() -> void:
	_key(KEY_H, true)
	Input.flush_buffered_events()
	p.step()
	_key(KEY_H, false)
	Input.flush_buffered_events()

## Intent d as keys and mouse for n ticks through the player.
func _feed(d: Dictionary, n: int) -> void:
	_key(KEY_W, d.get("fwd", 0.0) > 0.0)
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
	print("STILL %s feet %s lamp %s roots %s" % [name, p.walker.feet, main.lamp.on,
		p.walker.space.bodies.map(func(b: Body4) -> String: return "%.2f" % b.shift)])
