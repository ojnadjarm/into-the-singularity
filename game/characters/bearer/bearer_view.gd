class_name BearerView
extends Node3D
## The bearer in play (T2315): he stands where the player's walker stands and moves as it moves, his events from its own (slide, blink, fall);
## two views: the eye (the player's camera, he is not drawn) and follow (a camera over his shoulder looking where the eye looks, pulled in
## before stone); V or the pad's right stick toggles. His lantern carries the hand lamp's light; the first-person lantern hides.

const BEARER := preload("res://characters/bearer/bearer.tscn")
## The follow camera, his frame: m behind his eye, m to the side away from his lantern, m above his eye; m it keeps from stone.
const BACK := 2.5
const SIDE := 0.55
const HIGH := 0.5
## Radians it looks down past the eye's own look, so he stands in the lower third.
const DOWN := 0.2
const CLEAR := 0.3
## Below this m from his eye the camera is inside him: he is not drawn.
const NEAR := 1.0
## How fast his body turns to the view, and the camera's reach comes back after a wall (1/s).
const TURN := 16.0
const REGROW := 2.5
## The light's place on him (his model's metres): his lantern's flame, plumb from the hook, held still.
const FLAME := Vector3(0.215, 1.8, 0.52)

var him: Bearer
var dust: BearerDust
var camera := Camera3D.new()
var follows := false:
	set(v):
		follows = v
		_show()
var _player: Player4
var _light: Light3D
var _lantern: Node3D
var _reach := BACK
var _heading := Vector3.ZERO

## He plays the player's walker; light: the hand lamp's (carried on his lantern when he is seen), lantern: the first-person one.
func _init(player: Player4, light: Light3D, lantern: Node3D, view := "") -> void:
	name = "BearerView"
	_player = player
	_light = light
	_lantern = lantern
	him = BEARER.instantiate()
	dust = BearerDust.new(him)
	follows = view == "follow"

func _ready() -> void:
	add_child(him)
	add_child(dust)
	him.light.visible = false
	him.idle_flicker = true
	for part in ["glass", "flame", "lamp", "smear1", "smear-1"]:
		var n := him.find_child(part, true, false) as GeometryInstance3D
		if n:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.fov = _player.camera.fov
	add_child(camera)
	_player.shock.beat.connect(_beat)
	_show()
	_physics_process(0.0)
	_process(0.0)

func _show() -> void:
	if not him or not is_inside_tree():
		return
	him.visible = follows
	him.set_process(follows)
	dust.visible = follows
	dust.set_process(follows)
	camera.current = follows
	if not follows:
		_player.camera.current = true
	if _lantern:
		_lantern.visible = not follows

func _unhandled_input(e: InputEvent) -> void:
	if (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_V) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_RIGHT_STICK):
		follows = not follows
		get_viewport().set_input_as_handled()

## A beat of the feedback layer (Shock4.beat) his walker's events do not carry: his body phases to it.
func _beat(kind: String, _at: Vector3, end: float) -> void:
	if not follows:
		return
	match kind:
		"refused":
			him.phase(Bearer.Kind.STUTTER, 1.0, -1.0, Vector4(0, 0, 0, end))
			dust.shed(8)
		"walled":
			him.phase(Bearer.Kind.SHIVER)
		"stake", "pull":
			him.phase(Bearer.Kind.TEAR, 0.8)
		"leave", "take":
			him.phase(Bearer.Kind.SWEEP, 0.8)

## His moves at the walker's own rate: he goes where it went this tick; its events are his.
func _physics_process(delta: float) -> void:
	if not follows:
		return
	var w := _player.walker
	for ev in w.events:
		match ev:
			"blink":
				him.react(&"blink")
				dust.shed(12)
			"fell":
				him.react(&"hit", 0.7)
				dust.shed(10)
	var up := (Pack4.TO_GODOT * w.up).normalized()
	var b := w.basis()
	var ahead := Pack4.TO_GODOT * Vector3(b[2].x, b[2].y, b[2].z)
	ahead = (ahead - up * ahead.dot(up)).normalized()
	# his body comes round to the view a little late: weight, not a turret
	if _heading.is_zero_approx() or delta == 0.0:
		_heading = ahead
	else:
		_heading = (_heading - up * _heading.dot(up)).normalized()
		var a := _heading.signed_angle_to(ahead, up)
		_heading = _heading.rotated(up, a * (1.0 - exp(-TURN * delta)))
	var slid := him._w_rate
	him.follow(w, delta, _heading)
	# a slide's end shakes grit off him
	if absf(slid) > 0.1 and absf(him._w_rate) <= 0.1:
		dust.shed(8)

func _process(delta: float) -> void:
	if not follows:
		return
	var w := _player.walker
	var eye := Pack4.TO_GODOT * Vector3(w.eye().x, w.eye().y, w.eye().z)
	var look := _player.camera.global_basis * Basis(Vector3.RIGHT, -DOWN)
	var up := him.global_basis.y
	var side := -him.global_basis.x * signf(FLAME.x)
	var pivot := eye + up * HIGH + side * SIDE
	var want := _clear(eye, pivot, w.feet.w)
	_reach = minf(_clear(pivot, pivot + look.z * BACK, w.feet.w) * BACK, _reach + REGROW * delta) if want > 0.99 else 0.0
	var at := eye.lerp(pivot, want) + look.z * _reach * want
	camera.global_transform = Transform3D(look, at)
	him.visible = at.distance_to(eye) > NEAR
	# the hand lamp's light on his lantern: still while he stands
	_light.global_position = him.global_transform * (FLAME * Bearer.SIZE)
	if him.lit != _lit():
		him.lit = not him.lit

## m along a to b before stone (CLEAR short of it), at w.
func _clear(a: Vector3, b: Vector3, w: float) -> float:
	var span := a.distance_to(b)
	if span < 1e-4:
		return span
	var to_pack := Pack4.TO_GODOT.inverse()
	var steps := ceili(span / 0.1)
	for k in range(1, steps + 1):
		var p := to_pack * a.lerp(b, float(k) / steps)
		if _player.walker.space.solid(Vector4(p.x, p.y, p.z, w)):
			return maxf(0.0, span * float(k - 1) / steps - CLEAR) / span
	return 1.0

## The hand lamp burns (not hooded).
func _lit() -> bool:
	for n in _light.get_children():
		if n is Lamp4:
			return n.on
	return _light.visible
