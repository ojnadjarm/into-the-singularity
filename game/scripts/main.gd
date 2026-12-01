extends Node3D
## Composition root: a room (the chamber by default, SMOKE_ROOM picks one) cut at the player's w with the look
## (materials, the dark; in the chamber the rig and its air; the room's own lights; his lamp, lit or hooded as the room
## says, and the dust it finds beside the cut), the player at the room's start, a w readout, its key card; Esc opens the
## hub; SMOKE lines and quit when SMOKE_SECONDS is set (SMOKE_STILL: the last frame saved there as a png).

const RING := 8192
## His lamp from his eye: in his right hand, so shadows show.
const HAND := Vector3(0.3, -0.35, -0.3)
## His lamp's watts in the hand: the film's 250 burn out all that is near an eye beside it.
const HAND_WATTS := 60.0
const CHAMBER := preload("res://rooms/chamber.gd")

var smoke_seconds := float(OS.get_environment("SMOKE_SECONDS")) if OS.has_environment("SMOKE_SECONDS") else 0.0
var elapsed := 0.0
var tick := 0.0
var frames := 0
var deltas := PackedFloat32Array()
var gpus := PackedFloat32Array()
var ticks := PackedFloat32Array()
## SMOKE_SLIDE: he slides ana a second, kata a second, over and over; the ws the slice went through.
var smoke_slide := OS.has_environment("SMOKE_SLIDE")
var slid := Vector2(INF, -INF)
var player: Player4
var readout := Label.new()
var lamp: Lamp4
var room: Room4
var hub := Hub.new()
var _stage: Node3D
var _env: WorldEnvironment
var _card := CanvasLayer.new()
static var _chamber: Array[Pack4.Loft]

func _ready() -> void:
	deltas.resize(RING)
	gpus.resize(RING)
	ticks.resize(RING)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), smoke_seconds > 0.0)
	print("SMOKE renderer=%s adapter=%s" % [RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name()])
	readout.position = Vector2(16, 12)
	add_child(readout)
	add_child(_card)
	hub.picked.connect(play)
	add_child(hub)
	var first := Hub.find(OS.get_environment("SMOKE_ROOM"))
	assert(first != null, "no room %s" % OS.get_environment("SMOKE_ROOM"))
	play(first)
	print("SMOKE room=%s rooms=%s" % [Hub.title(room), ",".join(hub.list.map(func(r: Room4) -> String: return r.id))])

## The room built and played from its start: the stage as child 0, the dark, him, his lamp, its key card.
func play(r: Room4) -> void:
	for n in [_stage, _env, player]:
		if n:
			n.free()
	room = r
	_stage = Node3D.new()
	_stage.basis = Pack4.TO_GODOT
	var his := Look4.lamp(r.start.w, HAND_WATTS)
	lamp = his.get_child(0)
	var space := r.space()
	var lofts: Array[Pack4.Loft] = []
	if r is CHAMBER:
		if _chamber.is_empty():
			_chamber = Pack4.read("res://pack/chamber.glb").lofts
		lofts.append_array(_chamber)
	if r.has_method("lofts"):
		lofts.append_array(r.call("lofts"))
	for lo in lofts:
		if lo.drawn or lo.material == "ghost":
			var body := Loft4.new()
			body.build(lo)
			if lo.drawn:
				Look4.dress(body, lo.material)
				var dust := lamp.dust_of(lo, body)
				if dust:
					_stage.add_child(dust)
			else:
				Look4.beside(body)
			_stage.add_child(body)
	var drawn := space.bodies.duplicate()
	for bed in space.beds:
		for b in [bed.tree, bed.seed]:
			if not drawn.has(b):
				drawn.append(b)
	for b in drawn:
		for lo in b.lofts:
			var n := Loft4.new()
			n.build(lo)
			Look4.dress(n, lo.material)
			_stage.add_child(n)
			b.show(n)
	for wh in space.wheels:
		for n in Wheel4.draw(wh):
			_stage.add_child(n)
	_env = Look4.dark()
	if r is CHAMBER:
		var rig := Rig4.new()
		_stage.add_child(rig)
		rig.air(_env.environment)
		Rig4.share(lamp)
	var ls := r.lights()
	for i in ls.size():
		_stage.add_child(_hang(ls[i], i))
	add_child(_stage)
	move_child(_stage, 0)
	add_child(_env)
	Twist4.flat(r.start.w).show()
	player = Player4.new(space, r.start, r.up)
	player.walker = r.walker()
	for m in player.mechanics:
		if m is Growth4:
			m.lit = r.lamp_lit
	lamp.on = r.lamp_lit
	add_child(player)
	his.position = HAND
	# no glow in the air about his own eye
	his.light_volumetric_fog_energy = 0.0
	player.camera.add_child(his)
	for c in _card.get_children():
		c.free()
	var card := Hub.card(r)
	card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.add_child(card)
	_resume()

## A room's light as hung on its stage: a fill or flame an omni (a flame with its small fire), a shaft a spot down.
static func _hang(l: Room4.Lit, i: int) -> Light3D:
	var out: Light3D
	if l.kind == "shaft":
		var s := SpotLight3D.new()
		s.spot_range = 12.0
		s.spot_angle = 40.0
		s.shadow_enabled = true
		out = s
	else:
		var o := OmniLight3D.new()
		o.omni_range = 16.0 if l.kind == "fill" else 12.0
		o.omni_attenuation = 2.0
		o.shadow_enabled = l.kind == "flame"
		out = o
	out.add_child(Light4.new(l.w, Light4.energy_of(l.watts), l.reach))
	if l.kind == "flame":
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
		# the mesh stands along y: pack up is z
		fire.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, 0.1))
		fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(fire)
	out.name = "%s%d" % [l.kind, i]
	out.position = l.at
	out.light_color = Look4.shown(l.color)
	out.add_to_group(Room4.LIGHTS)
	return out

func _process(delta: float) -> void:
	readout.text = "w %.2f" % player.walker.feet.w
	lamp.w = Loft4.w
	if Loft4.w != Tet4.slice.o.w:
		Tet4.slice_at(CutRef.Slice.make(Loft4.w))
	if smoke_seconds > 0.0:
		_smoke(delta)

## Esc opens the hub (he waits, the mouse is free) or closes it; a click takes the mouse back.
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		if hub.visible:
			_resume()
		else:
			hub.open(room)
			_hold(true)
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif e is InputEventMouseButton and e.pressed and not hub.visible and smoke_seconds == 0.0:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _resume() -> void:
	hub.close()
	_hold(false)
	if smoke_seconds == 0.0:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _hold(on: bool) -> void:
	player.set_physics_process(not on)
	player.set_process_input(not on)

func _smoke(delta: float) -> void:
	if smoke_slide:
		var ana := int(elapsed) % 2 == 0
		Input.action_release("slide_kata" if ana else "slide_ana")
		Input.action_press("slide_ana" if ana else "slide_kata")
		slid = Vector2(minf(slid.x, Loft4.w), maxf(slid.y, Loft4.w))
	deltas[frames % RING] = delta
	gpus[frames % RING] = RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	ticks[frames % RING] = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	elapsed += delta
	tick += delta
	frames += 1
	if tick >= 1.0:
		print("SMOKE fps=%d t=%.1f" % [Engine.get_frames_per_second(), elapsed])
		tick = 0.0
	if elapsed >= smoke_seconds:
		print("SMOKE done frames=%d avg_fps=%.1f %s%s" % [frames, frames / elapsed, _frame_stats(),
			" slid_w=%.2f..%.2f" % [slid.x, slid.y] if smoke_slide else ""])
		if OS.has_environment("SMOKE_STILL"):
			get_viewport().get_texture().get_image().save_png(OS.get_environment("SMOKE_STILL"))
		get_tree().quit()

## Frame-time p50/p95/p99 (ms, nearest rank), 1 % low fps, GPU frame and physics tick p50 over the last RING frames.
func _frame_stats() -> String:
	var d := deltas.slice(0, mini(frames, RING))
	d.sort()
	var n := d.size()
	var worst := d.slice(n - maxi(1, n / 100))
	var sum := 0.0
	for x in worst:
		sum += x
	var pct := func(q: float) -> float: return d[clampi(ceili(q * n) - 1, 0, n - 1)] * 1000.0
	var g := gpus.slice(0, mini(frames, RING))
	g.sort()
	var k := ticks.slice(0, mini(frames, RING))
	k.sort()
	return "p50_ms=%.2f p95_ms=%.2f p99_ms=%.2f low1_fps=%.1f gpu_p50_ms=%.2f tick_p50_ms=%.2f" % [pct.call(0.5), pct.call(0.95), pct.call(0.99),
		worst.size() / sum, g[n / 2], k[n / 2]]
