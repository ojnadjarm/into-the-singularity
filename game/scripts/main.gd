extends Node3D
## Composition root: a room (the chamber by default, SMOKE_ROOM picks one) cut at the player's w with the look
## (materials, the dark; in the chamber the rig and its air; the room's own lights and air, RoomRig4; his lamp, lit or
## hooded as the room says, and the dust it finds beside the cut), the player at the room's start, a w readout, its key
## card; Esc opens the hub; the player's display settings (F11 or Alt+Enter fullscreen, F2 the look: painted or rendered), read and kept only when the game
## itself is launched; SMOKE lines and quit when SMOKE_SECONDS is set (SMOKE_STILL: the last frame saved there as a png).

const RING := 8192
## His lantern's flame from his eye: in his right hand, low at the right of his view, so shadows show.
const HAND := Vector3(0.29, -0.28, -0.5)
## His lantern's size beside a hung one's.
const CARRIED := 0.7
## m his lantern swings each way as he walks, m walked a swing there and back, m from his hand to its flame.
const SWING := 0.01
const STRIDE := 1.5
const BAIL := 0.25
## His lamp's watts in the hand: the film's 250 burn out all that is near an eye beside it; over 10 a passage is lit
## wall to wall and the room's own light reads no more (T2181).
const HAND_WATTS := 10.0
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
var lantern: Lantern4
var _his: OmniLight3D
var _feet: Vector4
var _stride := 0.0
var _sway := 0.0
var room: Room4
var hub := Hub.new()
var _stage: Node3D
var _env: WorldEnvironment
## The chamber's rig (null in a room) and the room's own lights.
var _rig: Rig4
var _lit: RoomRig4
var _card := CanvasLayer.new()
## A pad was the last thing he touched; the card's hand row.
var _pad := false
var _use: Control
var settings := Settings.new()
## The atmosphere (T2290): the room's mood as a zone, the fall's field.
var atmos := Atmos4.new()
## The bearer in play (T2315): his view kept from room to room; the game opens on him, a smoke run on the eye (FOURD_VIEW: eye or follow).
var bearer: BearerView
## Launched as the game (not under the tests, a tool or a smoke run): its settings file, its window, the brightness card.
var _game := false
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
	add_child(atmos)
	_game = get_tree().current_scene == self and smoke_seconds == 0.0
	if _game:
		settings = Settings.load_from()
		print("SETTINGS fullscreen=%s size=%s scale=%.2f brightness=%.2f" % [settings.fullscreen, settings.size, settings.scale,
			settings.brightness])
	if smoke_seconds > 0.0 and not OS.has_environment("FOURD_LOOK"):
		# a smoke run plays the look the game opens in
		Look4.look = "render" if settings.rendered else "oil"
	_settle()
	hub.settings = settings
	hub.panel.applied.connect(_applied)
	hub.picked.connect(play)
	add_child(hub)
	var first := Hub.find(OS.get_environment("SMOKE_ROOM"))
	if first == null:
		push_error("no room %s: SMOKE_ROOM is chamber or one of %s (the hall: tools/hall_bench.sh, the project only)" % [
			OS.get_environment("SMOKE_ROOM"), ",".join(Hub.rooms().map(func(r: Room4) -> String: return r.id))])
		process_mode = Node.PROCESS_MODE_DISABLED
		get_tree().quit(1)
		return
	play(first)
	print("SMOKE room=%s rooms=%s" % [Hub.title(room), ",".join(hub.list.map(func(r: Room4) -> String: return r.id))])
	if _game and not settings.seen:
		_ask_brightness()

## The settings on the game (its window only when launched as the game), kept.
func _settle() -> void:
	settings.apply(get_viewport(), _game)
	settings.save()
	if room and Look4.rendered != (Look4.look == "render"):
		_relook()

## The panel's values applied: the look too, as F2 does.
func _applied() -> void:
	if not _game:
		Look4.look = "render" if settings.rendered else "oil"
	_settle()

## The first launch's brightness card; he waits until it ends.
func _ask_brightness() -> void:
	var card := BrightnessCard.new(settings)
	card.changed.connect(_settle)
	card.done.connect(func() -> void:
		settings.seen = true
		_settle()
		_resume())
	add_child(card)
	_hold(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

## The room built and played from its start: the stage as child 0, the dark, him, his lamp, its key card.
func play(r: Room4) -> void:
	var view := OS.get_environment("FOURD_VIEW") if OS.has_environment("FOURD_VIEW") else ("follow" if _game else "eye")
	if bearer:
		view = "follow" if bearer.follows else "eye"
	for n in [_stage, _env, player, bearer]:
		if n:
			n.free()
	_env = null
	_lit = null
	room = r
	Look4.enter(r.id)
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
	lofts.append_array(Dressed4.lofts(r))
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
	_rig = null
	if r is CHAMBER:
		_rig = Rig4.new()
		_rig.unlit = r.unlit
		_stage.add_child(_rig)
		Rig4.share(lamp)
	_light()
	if r.has_method("inlays"):
		for n in r.call("inlays"):
			_stage.add_child(n)
	add_child(_stage)
	move_child(_stage, 0)
	add_child(_env)
	Twist4.flat(r.start.w).show()
	Field4.reset()
	Fall4.depth = Fall4.depth_of(r)
	player = Player4.new(space, r.start, r.up)
	player.walker = r.walker()
	for m in player.mechanics:
		if m is Growth4:
			m.lit = r.lamp_lit
	lamp.on = r.lamp_lit
	add_child(player)
	his.position = HAND
	# beside his light, not under it: hooded, the light is hidden and the iron is not
	lantern = Lantern4.cage(0.0, true)
	lantern.position = HAND
	lantern.scale = Vector3.ONE * CARRIED
	lantern.hood(not lamp.on)
	player.camera.add_child(lantern)
	_his = his
	_feet = player.walker.feet
	# no glow in the air about his own eye
	his.light_volumetric_fog_energy = 0.0
	player.camera.add_child(his)
	bearer = BearerView.new(player, his, lantern, view)
	add_child(bearer)
	_deal()
	_turns()
	_resume()

## The dark and the room's own lights and air in the look now, the ones before gone.
func _light() -> void:
	for n in [_env, _lit]:
		if n:
			n.free()
	_env = Look4.dark()
	if _rig:
		_rig.air(_env.environment)
	_lit = RoomRig4.new(room)
	_stage.add_child(_lit)
	_lit.air(_env.environment, room)
	atmos.drop(&"room")
	atmos.sinks = [EnvSink.new(_env.environment)]
	atmos.add(Mood4Adapter.zones(room, _env.environment), &"room")
	if Look4.rendered:
		var lens := LensPass.new()
		lens.setup(room.key)
		_env.compositor = Compositor.new()
		_env.compositor.compositor_effects = [AirPass.new(), lens, RayPass.new()]
	if is_ancestor_of(_stage):
		add_child(_env)

## The rig's, the room's and his lamp's shadows share a slide's frames.
func _turns() -> void:
	var shadowed: Array[Light4] = []
	for n in _stage.find_children("*", "", true, false) + [lamp]:
		if n is Light4 and n.get_parent() is Light3D and n.get_parent().shadow_enabled:
			shadowed.append(n)
	Light4.take_turns(shadowed)

## The room drawn again in the look he picked (F2, the settings): its stone, its light, the lanterns; he stays where he is.
func _relook() -> void:
	Look4.enter(room.id)
	for n in _stage.find_children("*", "", true, false):
		if n is Loft4 and n.has_meta("look"):
			Look4.dress(n, n.get_meta("look"))
	_light()
	Look4.relamp(_his)
	lantern.relook()
	_turns()

## The room's card dealt for the device he last touched.
func _deal() -> void:
	for c in _card.get_children():
		c.free()
	var card := Hub.card(room, _pad)
	card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.add_child(card)
	_use = card.find_child("use", true, false)

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_F11 or (e.keycode in [KEY_ENTER, KEY_KP_ENTER] and e.alt_pressed)):
		settings.fullscreen = not settings.fullscreen
		_settle()
		if hub.panel.visible:
			hub.panel.adopt("fullscreen")
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F2:
		settings.rendered = not settings.rendered
		if not _game:
			Look4.look = "render" if settings.rendered else "oil"
		_settle()
		if hub.panel.visible:
			hub.panel.adopt("rendered")
		get_viewport().set_input_as_handled()
		return
	var pad := e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5)
	if pad != _pad and (pad or e is InputEventKey or e is InputEventMouseButton):
		_pad = pad
		_deal()

func _process(delta: float) -> void:
	readout.text = "w %.2f" % player.walker.feet.w
	lamp.w = Loft4.w
	# the hand's row lights when its mark shows
	if _use:
		_use.modulate.a = 1.0 if player.hand.now.kind != "" else 0.45
	_carry(delta)
	atmos.tick(player.walker.feet, delta)
	if Loft4.w != Tet4.slice.o.w:
		Tet4.slice_at(CutRef.Slice.make(Loft4.w))
	if smoke_seconds > 0.0:
		_smoke(delta)

## His lantern hangs plumb from his hand and swings with his step; its shutter follows the hood.
func _carry(delta: float) -> void:
	var feet := player.walker.feet
	var walked := Vector3(feet.x - _feet.x, feet.y - _feet.y, feet.z - _feet.z).length()
	_feet = feet
	_stride += walked * TAU / STRIDE
	_sway = move_toward(_sway, clampf(walked / maxf(delta, 1e-4), 0.0, 1.0), delta * 3.0)
	var s := _sway * sin(_stride)
	var cam := player.camera.global_basis
	var up := (Pack4.TO_GODOT * player.walker.up).normalized()
	var right := (cam.x - up * cam.x.dot(up)).normalized()
	var hung := cam.inverse() * (Basis(right.cross(up), s * SWING / BAIL) * Basis(right, up, right.cross(up)))
	# at rest nothing moves: his lamp's shadow is not drawn again
	if not hung.is_equal_approx(_his.basis):
		_his.basis = hung
		_his.position = HAND + Vector3(s * SWING, 0, 0)
		lantern.transform = Transform3D(hung.scaled_local(Vector3.ONE * CARRIED), _his.position)
	if lantern.hooded != (not lamp.on):
		lantern.hood(not lamp.on)

## Esc opens the hub (he waits, the mouse is free) or closes it; a click takes the mouse back.
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		if hub.visible:
			_resume()
		else:
			hub.open(room)
			_hold(true)
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif e is InputEventMouseButton and e.pressed and not hub.visible and smoke_seconds == 0.0 \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		player.hush()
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
