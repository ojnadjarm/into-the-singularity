extends Node3D
## T2308 stills: SMOKE_ROOM's world motion from STIR_VIEW "ex ey ez tx ty tz" (pack: the eye, what it looks at; none: his own view) as STILL_DIR/<room>NNN.png,
## STIR_FRAMES of them STIR_STEP s apart; a STIR line: what the room was given.

const MAIN := preload("res://main.tscn")

func _ready() -> void:
	var main := MAIN.instantiate()
	add_child(main)
	var p: Player4 = main.player
	p.set_physics_process(false)
	main.readout.visible = false
	main._card.visible = false
	main.lantern.visible = false
	for m in p.mechanics:
		if m.view():
			m.view().visible = false
	await get_tree().process_frame
	var v := OS.get_environment("STIR_VIEW").split_floats(" ")
	if v.size() == 6:
		p.camera.look_at_from_position(Pack4.TO_GODOT * Vector3(v[0], v[1], v[2]), Pack4.TO_GODOT * Vector3(v[3], v[4], v[5]), Pack4.TO_GODOT * Vector3(0, 0, 1))
	var items := Stir4.of(main.room)
	print("STIR room=%s items=%d %s" % [OS.get_environment("SMOKE_ROOM"), items.size(), " ".join(items.map(func(i: Dictionary) -> String:
		var at: Vector3 = i.get("at", i.get("from", Vector3.ZERO))
		return "%s(%.1f,%.1f,%.1f)" % [i.kind, at.x, at.y, at.z]))])
	var step := float(OS.get_environment("STIR_STEP")) if OS.has_environment("STIR_STEP") else 0.5
	for f in (int(OS.get_environment("STIR_FRAMES")) if OS.has_environment("STIR_FRAMES") else 4):
		if f:
			await get_tree().create_timer(step).timeout
		for n in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s%03d.png" % [OS.get_environment("STILL_DIR"), OS.get_environment("SMOKE_ROOM"), f])
	get_tree().quit()
