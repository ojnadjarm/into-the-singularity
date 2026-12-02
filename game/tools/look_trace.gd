extends Node
## T2254: a room (TRACE_ROOM) at rest in the look FOURD_LOOK picks, TRACE_SECONDS after 3 s; a TRACE line (frame p50,
## p95, p99 ms), every frame over 1.3 x p50 with its number, and the frames' ms to TRACE_OUT.

const MAIN := preload("res://main.tscn")

var t := 0.0
var ms := PackedFloat32Array()
var seconds := float(OS.get_environment("TRACE_SECONDS")) if OS.has_environment("TRACE_SECONDS") else 8.0

func _ready() -> void:
	var main := MAIN.instantiate()
	add_child(main)
	main.play(Hub.find(OS.get_environment("TRACE_ROOM")))
	main.player.set_physics_process(false)
	var env: Environment = main._env.environment
	var key := main.find_child("key", true, false) as DirectionalLight3D
	# TRACE_OFF: parts of the rendered look's light left out, to cost each
	for off in OS.get_environment("TRACE_OFF").split(",", false):
		match off:
			"none":
				pass
			"key":
				key.visible = false
			"keyshadow":
				key.shadow_enabled = false
			"pcss":
				key.light_angular_distance = 0.0
			"keyair":
				key.light_volumetric_fog_energy = 0.0
			"fog":
				env.volumetric_fog_enabled = false
			"glow":
				env.glow_enabled = false
			"sky":
				env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
				env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			"reflect":
				env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			"soft":
				RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
				RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
			"handsoft":
				main._his.shadow_blur = 1.0
			"hand":
				main._his.shadow_enabled = false
			"oilstone":
				Look4.rendered = false
				for n in main._stage.find_children("*", "", true, false):
					if n is Loft4 and n.has_meta("look"):
						Look4.dress(n, n.get_meta("look"))
				Look4.rendered = true
			"nopcss":
				for n in main._stage.find_children("*", "SpotLight3D", true, false):
					n.light_size = 0.0
			"blur":
				for n in main._stage.find_children("*", "Light3D", true, false):
					n.shadow_blur = 1.0
			"bounce":
				for n in main._stage.find_children("bounce*", "Light3D", true, false):
					n.visible = false
			"fogsize":
				RenderingServer.environment_set_volumetric_fog_volume_size(48, 48)
			"fogfilter":
				RenderingServer.environment_set_volumetric_fog_filter_active(false)
			"aniso":
				for n in main._stage.find_children("*", "", true, false):
					if n is Loft4:
						n.mesh.surface_get_material(0).set_shader_parameter("cracks", 0.0)
			"bicubic":
				RenderingServer.environment_glow_set_use_bicubic_upscale(false)
			"split":
				key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL

func _process(delta: float) -> void:
	t += delta
	if t < 3.0:
		return
	ms.append(delta * 1000.0)
	if t < 3.0 + seconds:
		return
	set_process(false)
	var d := ms.duplicate()
	d.sort()
	var n := d.size()
	var p50 := d[n / 2]
	var late := PackedStringArray()
	for i in n:
		if ms[i] > 1.3 * p50:
			late.append("%d:%.1f" % [i, ms[i]])
	print("TRACE room=%s frames=%d p50_ms=%.2f p95_ms=%.2f p99_ms=%.2f late=%s" % [OS.get_environment("TRACE_ROOM"), n, p50, d[int(0.95 * n)], d[int(0.99 * n)], " ".join(late)])
	if OS.has_environment("TRACE_OUT"):
		FileAccess.open(OS.get_environment("TRACE_OUT"), FileAccess.WRITE).store_string(",".join(Array(ms).map(func(x: float) -> String: return "%.2f" % x)))
	get_tree().quit()
