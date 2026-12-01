extends Node3D
## A1: the chamber with the look (materials, the dark, the grade, his lamp), one picture a w of STILL_WS into STILL_DIR, then quit.

## Pack coordinates (z up): behind the bearer's place in the approved frame, toward the great trunk; his lamp where the film has it.
const EYE := Vector3(-0.6, -6.8, 1.7)
const AT := Vector3(-1.9, -2.6, 1.0)
const LAMP := Vector3(-1.848, -4.127, 0.744)

func _ready() -> void:
	var stage := Node3D.new()
	stage.basis = Pack4.TO_GODOT
	for lo in Pack4.read("res://pack/chamber.glb").lofts:
		if lo.drawn:
			var body := Loft4.new()
			body.build(lo)
			Look4.dress(body, lo.material)
			stage.add_child(body)
	add_child(stage)
	add_child(Look4.dark())
	var lamp := Look4.lamp()
	lamp.position = Pack4.TO_GODOT * LAMP
	add_child(lamp)
	var cam := Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 90.0
	add_child(cam)
	cam.look_at_from_position(Pack4.TO_GODOT * EYE, Pack4.TO_GODOT * AT, Vector3.UP)
	for w in OS.get_environment("STILL_WS").split_floats(","):
		Loft4.slice_at(w)
		lamp.get_child(0).w = w
		for i in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/look-%s.png" % [OS.get_environment("STILL_DIR"), w])
		print("STILL w %s" % w)
	get_tree().quit()
