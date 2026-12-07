extends Node
## T2480: a hub room (SMOKE_ROOM) at rest in FOURD_VIEW: each frame's shadow draw calls and primitives (Godot's shadow render info); SHADOW lines.

const MAIN := preload("res://main.tscn")
var main: Node
var n := 0
var rows := PackedInt32Array()
var prims := PackedInt32Array()

func _ready() -> void:
	main = MAIN.instantiate()
	add_child(main)

func _process(_delta: float) -> void:
	n += 1
	if n < 120:
		return
	var vp := get_viewport().get_viewport_rid()
	rows.append(RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
	prims.append(RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
	if rows.size() == 300:
		var s := rows.duplicate()
		s.sort()
		var tot := 0
		for p in prims:
			tot += p
		print("SHADOW room=%s draws min=%d p50=%d max=%d prims_mean=%d first=%s" % [OS.get_environment("SMOKE_ROOM"), s[0], s[150], s[-1], tot / 300, rows.slice(0, 40)])
		get_tree().quit()
