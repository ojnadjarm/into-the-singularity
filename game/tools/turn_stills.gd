extends Node
## First-person stills through the up-switch on the chamber at w 0, through the player and the input map, to STILL_DIR:
## before, mid-ease, on the side, back on the landing; then quit.

const MAIN := preload("res://main.tscn")
const KEYS := preload("res://test/test_player.gd")

var p: Player4
var dir := OS.get_environment("STILL_DIR")

func _ready() -> void:
	var main := MAIN.instantiate()
	add_child(main)
	p = main.player
	p.set_physics_process(false)
	# a look down at the treads he walks on
	p.walker.slice.look(-0.45)
	var t := 0
	while not p.walker.events.has("turn"):
		KEYS.feed(p, [{"fwd": 1}, 1])
		t += 1
		if t == 16:
			await _still("1-before")
	var turned := p.walker.ticks
	while p.walker.ticks < turned + 11:
		KEYS.feed(p, [{"fwd": 1}, 1])
	await _still("2-mid")
	while p.walker.ticks < turned + 40:
		KEYS.feed(p, [{"fwd": 1}, 1])
	await _still("3-side")
	KEYS.feed(p, [{"yaw": PI}, 1])
	var n := p.walker.events.size()
	while p.walker.events.slice(n).count("turn") == 0:
		KEYS.feed(p, [{"fwd": 1}, 1])
	KEYS.feed(p, [{"fwd": 1}, 12])
	KEYS.feed(p, [{"yaw": PI}, 1])
	KEYS.feed(p, [{}, 30])
	await _still("4-back")
	get_tree().quit()

func _still(name: String) -> void:
	p._place()
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
	print("STILL %s tick %d feet %s up %s view-up %s" % [name, p.walker.ticks, p.walker.feet, p.walker.up, p.walker.basis()[1]])
