class_name Player4
extends Node3D
## The player in the scene: keys, mouse and pad through the input map drive his Walker4 at 60 Hz; the camera at his eye, the slice at his w.

## Radians a pixel of mouse motion.
const MOUSE := 0.003
## Radians a second at full stick.
const PAD := 2.5

var walker: Walker4
var camera := Camera3D.new()
## The registry's mechanics, stepped after his tick.
var mechanics := Mechanic4.all()
## The hand's mark, drawn after the mechanics' step.
var hand := Hand4.new()
## What his moves do to his view (T2314).
var shock := Shock4.new()
var _hood: Growth4
var _look := Vector2.ZERO
var _wheel := 0
var _first := ""
var _hush := false

func _init(space: Space4, feet: Vector4, up := Vector3(0, 0, 1)) -> void:
	walker = Walker4.new(space, feet, up)
	_hood = _of(Growth4)
	_hood.hold = _of(Hold4)
	_of(Moth4).hood = _hood
	# first: held, it takes the slide before the walker and the others
	var spell := _of(Spell4)
	mechanics.erase(spell)
	mechanics.insert(0, spell)

func _ready() -> void:
	add_child(camera)
	shock.camera = camera
	add_child(shock)
	for m in mechanics:
		var v := m.view()
		if v:
			add_child(v)
	add_child(hand.view())
	_place()

func _input(e: InputEvent) -> void:
	# mouse right and down turn right and look down; his R is the camera's left
	if e is InputEventMouseMotion:
		_look -= e.relative * MOUSE
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_wheel += 1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1

func _physics_process(_delta: float) -> void:
	if not shock.hold():
		step()

## The next press of use is not his: the click that took the mouse back.
func hush() -> void:
	_hush = true

## The intent the input map asks this tick: one hold at a time, the second waits until the first is let go.
func read() -> Intent:
	var i := Intent.new()
	i.fwd = Input.get_axis("move_down", "move_up")
	i.strafe = Input.get_axis("move_right", "move_left")
	i.slide = Input.get_axis("slide_kata", "slide_ana")
	var pad := Input.get_vector("look_right", "look_left", "look_down", "look_up") * PAD * Walker4.DT
	i.yaw = _look.x + pad.x
	i.pitch = _look.y + pad.y
	_look = Vector2.ZERO
	var use := Input.is_action_pressed("use")
	var blink := Input.is_action_pressed("blink")
	var cast := Input.is_action_pressed("cast")
	if _hush:
		_hush = use or cast
		use = false
		cast = false
	if (_first == "use" and not use) or (_first == "blink" and not blink):
		_first = ""
	if _first == "":
		_first = "use" if use else ("blink" if blink else "")
	i.use = _first == "use"
	i.blink = _first == "blink"
	i.cast = cast and _first == ""
	i.turn = Input.is_action_pressed("bend")
	i.alt = Input.is_action_pressed("stake")
	i.lamp = Input.is_action_pressed("lamp")
	# a wheel notch turns a held blink's dial by one notch this tick
	if i.blink:
		i.slide += _wheel * Blink4.NOTCH / (Blink4.DIAL * Walker4.DT)
	_wheel = 0
	return i

## One tick: the intent from the input map, the mechanics around the walker, then the slice and the camera.
func step() -> void:
	var i := read()
	if _hood.lamp == null:
		_hood.lamp = _lamp()
	for m in mechanics:
		m.before(walker, i)
	walker.tick(i)
	for m in mechanics:
		m.step(walker, i)
	hand.step(walker, _of(Hold4))
	shock.tick(walker, i, mechanics)
	_place()

func _place() -> void:
	var at := walker.feet.w
	for m in mechanics:
		at = m.slice_w(walker, at)
	Loft4.slice_at(at)
	var b := walker.basis()
	var eye := walker.eye()
	var fwd := Pack4.TO_GODOT * Vector3(b[2].x, b[2].y, b[2].z)
	var up := Pack4.TO_GODOT * Vector3(b[1].x, b[1].y, b[1].z)
	camera.global_transform = Transform3D(Basis.looking_at(fwd, up), Pack4.TO_GODOT * Vector3(eye.x, eye.y, eye.z))
	shock.aim()

## The registry's mechanic of a class.
func _of(kind: Object) -> Mechanic4:
	for m in mechanics:
		if is_instance_of(m, kind):
			return m
	return null

## His lamp in his hand (a Lamp4 under a light the camera carries), or null.
func _lamp() -> Lamp4:
	for l in camera.get_children():
		for n in l.get_children():
			if n is Lamp4:
				return n
	return null
