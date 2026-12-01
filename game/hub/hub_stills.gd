extends Node
## T2164 stills to STILL_DIR: the hub over the chamber, its card on a room; then two rooms played from it with their cards.

const MAIN := preload("res://main.tscn")

var dir := OS.get_environment("STILL_DIR")

func _ready() -> void:
	var main := MAIN.instantiate()
	add_child(main)
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	main._unhandled_input(esc)
	main.hub._buttons["bowl"].grab_focus()
	await _still("1-hub")
	for id in ["slide", "twist"]:
		main.hub.pick(main.hub.list.find_custom(func(r: Room4) -> bool: return r.id == id))
		main.player.set_physics_process(false)
		await _still("2-" + id)
	get_tree().quit()

func _still(name: String) -> void:
	for i in 8:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
	print("STILL %s" % name)
