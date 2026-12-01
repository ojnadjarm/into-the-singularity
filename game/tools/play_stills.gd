extends Node
## First-person stills on the L0 route through the player and the input map, one a tick of STILL_TICKS, to STILL_DIR, then quit.

const MAIN := preload("res://main.tscn")
const ROUTE := preload("res://test/test_route.gd")
const KEYS := preload("res://test/test_player.gd")

func _ready() -> void:
	var main := MAIN.instantiate()
	add_child(main)
	var p: Player4 = main.player
	p.set_physics_process(false)
	var at := OS.get_environment("STILL_TICKS").split_floats(",")
	var dir := OS.get_environment("STILL_DIR")
	var t := 0
	# the main scene already faces the flight: the route from its second part
	for part in ROUTE.script().slice(1):
		KEYS.feed(p, [part[0], 0])
		for k in part[1]:
			if float(t) in at:
				for i in 4:
					await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/tick-%d.png" % [dir, t])
				print("STILL tick %d feet %s" % [t, p.walker.feet])
			p.step()
			t += 1
	for i in 4:
		await RenderingServer.frame_post_draw
	print("STILL end tick %d feet %s gallery %s" % [t, p.walker.feet, ROUTE.on_gallery(p.walker)])
	get_viewport().get_texture().get_image().save_png("%s/tick-%d.png" % [dir, t])
	get_tree().quit()
