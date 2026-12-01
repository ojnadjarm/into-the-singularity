extends Node
## Stills of the up-switch on the chamber through the player and the input map, to STILL_DIR: row "flip", the 180-degree
## flip from the top landing at w 1.4 onto the hung upper half; row "roll", M1's 90-degree roll onto the side flight at
## w 0. A camera fixed behind him, world up, and a figure for him: the floor he leaves stays in view and he turns.

const MAIN := preload("res://main.tscn")
const KEYS := preload("res://test/test_player.gd")
var p: Player4
## The row's camera and the point it looks at (pack coordinates).
var cam: Vector3
var look: Vector3
var dir := OS.get_environment("STILL_DIR")
var figure := MeshInstance3D.new()
## His head, pale, at his eye: which way is up on him.
var head := MeshInstance3D.new()

func _ready() -> void:
	var main := MAIN.instantiate()
	add_child(main)
	p = main.player
	p.set_physics_process(false)
	var body := CapsuleMesh.new()
	body.radius = 0.22
	body.height = 1.7
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.8, 0.1, 0.06)
	body.material = red
	figure.mesh = body
	add_child(figure)
	var ball := SphereMesh.new()
	ball.radius = 0.2
	ball.height = 0.4
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color(0.95, 0.9, 0.75)
	ball.material = pale
	head.mesh = ball
	add_child(head)
	cam = Vector3(-3.6, -8.5, 1.3)
	look = Vector3(0.6, -8.5, 1.0)
	await _row("flip", Vector4(-1.0, -8.5, -0.02, 1.4), 0.0)
	cam = Vector3(9.4, -8.5, -3.2)
	look = Vector3(5.6, -8.5, -3.9)
	await _row("roll", Vector4(7.6, -8.5, -4.6, 0.0), PI)
	get_tree().quit()

## Walk at the edge from `at` facing `heading`; stills from the turn through its ease, five in all.
func _row(row: String, at: Vector4, heading: float) -> void:
	var w := p.walker
	w.set_up(Vector3(0, 0, 1))
	w.place(at)
	w.slice.yaw(heading)
	w.slice.look(-0.25)
	var n := w.events.size()
	while w.events.slice(n).count("turn") == 0:
		KEYS.feed(p, [{"fwd": 1}, 1])
	var ease := roundi(Walker4.TURN_UP * Walker4.HZ * (2 if row == "flip" else 1))
	for k in 5:
		await _still("%s-%d" % [row, k])
		KEYS.feed(p, [{"fwd": 1}, ease / 4 + (6 if k == 3 else 0)])
	KEYS.feed(p, [{}, 0])

func _still(name: String) -> void:
	p._place()
	var w := p.walker
	var g := Pack4.TO_GODOT
	var eye := g * Vector3(w.eye().x, w.eye().y, w.eye().z)
	var b := w.basis()
	p.camera.global_transform = Transform3D(Basis.looking_at(g * (look - cam), g * Vector3(0, 0, 1)), g * cam)
	var s := g * w.seen
	figure.global_transform = Transform3D(s.orthonormalized(), eye - s.y.normalized() * 0.75)
	head.global_position = eye
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
	print("STILL %s tick %d feet %s up %s view-up %s" % [name, w.ticks, w.feet, w.up, b[1]])
