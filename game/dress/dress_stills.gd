extends Node
## T2319 stills: a room from its camera file as the art sheet shoots it (tools/art_sheet.gd: ART_CAM, ART_OUT), dressed unless FOURD_DRESS=off;
## DRESS_VIEW "ex ey ez tx ty tz" (pack): the eye and what it looks at instead; a DRESS line: what the room was given.

func _ready() -> void:
	if not get_node_or_null("/root/DressHook"):
		add_child(preload("res://dress/dress_hook.gd").new())
	var art: Node = preload("res://tools/art_sheet.tscn").instantiate()
	add_child(art)
	await get_tree().process_frame
	await get_tree().process_frame
	var v := OS.get_environment("DRESS_VIEW").split_floats(" ")
	if v.size() == 6 and art.get("p"):
		art.p.camera.look_at_from_position(Pack4.TO_GODOT * Vector3(v[0], v[1], v[2]), Pack4.TO_GODOT * Vector3(v[3], v[4], v[5]), Pack4.TO_GODOT * Vector3(0, 0, 1))
	var frames := 0
	while OS.get_environment("FOURD_DRESS") != "off" and Dress4.last.is_empty() and frames < 600:
		frames += 1
		await get_tree().process_frame
	print("DRESS room=%s w=%.2f %s" % [OS.get_environment("SMOKE_ROOM"), Loft4.w, Dress4.last])
