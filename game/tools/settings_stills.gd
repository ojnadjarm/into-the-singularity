extends Node
## T2223 stills to STILL_DIR: the settings panel over the hub, the first launch's brightness card, then the chamber at
## brightness min, default and max (tools/play.sh res://tools/settings_stills.tscn).

const MAIN := preload("res://main.tscn")

var dir := OS.get_environment("STILL_DIR")

func _ready() -> void:
	var main := MAIN.instantiate()
	add_child(main)
	main.player.set_physics_process(false)
	for b in [Settings.BRIGHTNESS.x, 1.0, Settings.BRIGHTNESS.y]:
		main.settings.brightness = b
		main._settle()
		await _still("3-brightness-%d" % roundi(b * 100.0))
	main.settings.brightness = 1.0
	main._settle()
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	main._unhandled_input(esc)
	main.hub.settings_button.pressed.emit()
	await _still("1-panel")
	main.hub.close()
	main._ask_brightness()
	await _still("2-card")
	get_tree().quit()

func _still(name: String) -> void:
	for i in 8:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
	print("STILL %s" % name)
