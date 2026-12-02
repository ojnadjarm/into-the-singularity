extends Node
## T2199's clip for --write-movie: a hall lantern close up, then the seal room's sconce, CLIP_FRAMES frames each; then quit.

const MAIN := preload("res://main.tscn")
const SEAL := preload("res://rooms/seal.gd")

var main: Node
var free := Camera3D.new()
var frames := int(OS.get_environment("CLIP_FRAMES"))

func _ready() -> void:
	main = MAIN.instantiate()
	add_child(main)
	add_child(free)
	free.fov = 40.0
	_room("")
	var rig: Rig4 = main._stage.get_children().filter(func(n: Node) -> bool: return n is Rig4)[0]
	var feet: Vector4 = main.player.walker.feet
	var start := Vector3(feet.x, feet.y, feet.z)
	var at := Vector3.INF
	for f in rig.data.flames:
		if rig._v(f).distance_to(start) < at.distance_to(start):
			at = rig._v(f)
	_look(at + Vector3(0.9, 0.5, -0.12), at + Vector3(0, 0, 0.03))
	await _hold()
	_room("seal")
	var s: Vector3 = SEAL.FLAME[0]
	_look(s + Vector3(-0.85, 0.45, -0.1), s + Vector3(0, 0, -0.02))
	await _hold()
	get_tree().quit()

func _room(id: String) -> void:
	main.play(Hub.find(id))
	main.player.set_physics_process(false)
	main.readout.visible = false
	main._card.visible = false

## The free camera at from looking at to (pack).
func _look(from: Vector3, to: Vector3) -> void:
	free.look_at_from_position(Pack4.TO_GODOT * from, Pack4.TO_GODOT * to, Vector3.UP)
	free.make_current()

func _hold() -> void:
	main.player._place()
	for i in frames:
		await RenderingServer.frame_post_draw
