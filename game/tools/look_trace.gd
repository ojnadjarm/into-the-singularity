extends Node
## T2254: a room (TRACE_ROOM) at rest in the look FOURD_LOOK picks, TRACE_SECONDS after 3 s; a TRACE line (frame p50,
## p95, p99 ms, the viewport's measured gpu and cpu ms p50), every frame over 1.3 x p50 with its number, and the frames'
## ms to TRACE_OUT; TRACE_OFF parts left out (off()), TRACE_THEN more left out after the first window (T2262).

const MAIN := preload("res://main.tscn")

var t := 0.0
var ms := PackedFloat32Array()
var gpu := PackedFloat32Array()
var cpu := PackedFloat32Array()
var _base: Array = []
var seconds := float(OS.get_environment("TRACE_SECONDS")) if OS.has_environment("TRACE_SECONDS") else 8.0

func _ready() -> void:
	var main := MAIN.instantiate()
	add_child(main)
	main.play(Hub.find(OS.get_environment("TRACE_ROOM")))
	main.player.set_physics_process(false)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	off(main, OS.get_environment("TRACE_OFF"))

## Parts of the rendered look's light left out of main (a comma list), to cost or see each.
static func off(main: Node, list: String) -> void:
	var env: Environment = main._env.environment
	var key := main.find_child("key", true, false) as DirectionalLight3D
	for o in list.split(",", false):
		# k=v: a knob set to v, to see or cost it
		var v := float(o.get_slice("=", 1))
		match o.get_slice("=", 0):
			"keyair":
				key.light_volumetric_fog_energy = v
			"keylight":
				key.light_energy = v
			"hazed":
				for n in main.find_children("haze", "FogVolume", true, false):
					(n.material as FogMaterial).density = v
			"anisotropy":
				env.volumetric_fog_anisotropy = v
			"falloff":
				for n in main.find_children("haze", "FogVolume", true, false):
					(n.material as FogMaterial).height_falloff = v
			"atlas":
				main.get_viewport().positional_shadow_atlas_size = int(v)
			"keydist":
				key.directional_shadow_max_distance = v
			"keyatlas":
				RenderingServer.directional_shadow_atlas_set_size(int(v), true)
			"param":
				# param=<name>:<value> on every rendered loft
				var kv := o.get_slice("=", 1)
				for n in main._stage.find_children("*", "", true, false):
					if n is Loft4:
						n.mesh.surface_get_material(0).set_shader_parameter(kv.get_slice(":", 0), float(kv.get_slice(":", 1)))
			"scale":
				main.get_viewport().scaling_3d_scale = v
			"hide":
				# hide=name: the rig's light of that name left out
				for n in main._rig.get_children() if main._rig else []:
					if n.name == o.get_slice("=", 1):
						n.visible = false
			"afl":
				main.get_viewport().anisotropic_filtering_level = int(v)
			"foglen":
				env.volumetric_fog_length = v
			"spread":
				env.volumetric_fog_detail_spread = v
		match o:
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
			"skybg":
				env.background_mode = Environment.BG_COLOR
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
			"spotshadow":
				for n in main._stage.find_children("*", "SpotLight3D", true, false):
					n.shadow_enabled = false
			"spots":
				for n in main._stage.find_children("*", "SpotLight3D", true, false):
					n.visible = false
			"omnis":
				for n in main._stage.find_children("*", "OmniLight3D", true, false):
					n.visible = false
			"dark", "notdark":
				for n in main._stage.find_children("*", "", true, false):
					if n is Loft4 and (n.get_meta("look", "") == "dark") == (o == "dark"):
						n.visible = false
			"unbake":
				for n in main._stage.find_children("*", "", true, false):
					if n is Loft4:
						n.mesh.surface_get_material(0).set_shader_parameter("baked", false)
			"tone1", "tone5":
				for n in main._stage.find_children("*", "", true, false):
					if n is Loft4 and n.get_meta("look", "") in ["stone", "step"]:
						n.mesh.surface_get_material(0).set_shader_parameter("tone", 1.0 if o == "tone1" else 0.5)
			"rigshadow", "rigspots", "rigomnis":
				for n in main._rig.get_children() if main._rig else []:
					if o == "rigshadow" and n is SpotLight3D:
						n.shadow_enabled = false
					elif (o == "rigspots" and n is SpotLight3D) or (o == "rigomnis" and n is OmniLight3D):
						n.visible = false
			"keynowell":
				key.shadow_caster_mask = ~Loft4.BAKED
			"dirhard":
				RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
			"poshard":
				RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
			"alllights":
				for n in main.find_children("*", "Light3D", true, false):
					n.visible = false
			"well":
				# the Well's own (baked) stone hidden: what drawing it costs from inside a room of the hall
				for n in main._stage.find_children("*", "", true, false):
					if n is Loft4 and n.baked:
						n.visible = false
			"roomlayer":
				# the room's own (unbaked) stone on a layer of its own that the hall's rig does not light
				for n in main._stage.find_children("*", "", true, false):
					if n is Loft4 and not n.baked:
						n.layers = 1 << 17
				for n in main._rig.get_children() if main._rig else []:
					if n is Light3D:
						n.light_cull_mask &= ~(1 << 17)
			"lofts", "props", "particles", "fogvols":
				for n in main.find_children("*", "VisualInstance3D", true, false):
					if (o == "lofts" and n is Loft4) or (o == "props" and n is GeometryInstance3D and not n is Loft4) \
							or (o == "particles" and (n is GPUParticles3D or n is CPUParticles3D)) or (o == "fogvols" and n is FogVolume):
						n.visible = false
			"haze":
				for n in main.find_children("haze", "FogVolume", true, false):
					n.visible = false

func _process(delta: float) -> void:
	t += delta
	if t < 3.0:
		return
	ms.append(delta * 1000.0)
	var vp := get_viewport().get_viewport_rid()
	gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
	if t < 3.0 + seconds:
		return
	var then := OS.get_environment("TRACE_THEN")
	if then != "" and _base.is_empty():
		# TRACE_THEN: the same room again with those parts left out, after 1 s to settle: a THEN line beside the first
		_base = [_p50(ms), _p50(gpu)]
		off(get_child(0), then)
		ms.clear()
		gpu.clear()
		cpu.clear()
		t = 2.0
		return
	set_process(false)
	if not _base.is_empty():
		print("THEN room=%s off=%s base_p50_ms=%.2f base_gpu_ms=%.2f p50_ms=%.2f gpu_ms=%.2f gpu_saved_ms=%.2f" % [OS.get_environment("TRACE_ROOM"), then, _base[0], _base[1], _p50(ms), _p50(gpu), _base[1] - _p50(gpu)])
	var d := ms.duplicate()
	d.sort()
	var n := d.size()
	var p50 := d[n / 2]
	var late := PackedStringArray()
	for i in n:
		if ms[i] > 1.3 * p50:
			late.append("%d:%.1f" % [i, ms[i]])
	gpu.sort()
	cpu.sort()
	print("TRACE room=%s frames=%d p50_ms=%.2f p95_ms=%.2f p99_ms=%.2f gpu_ms=%.2f cpu_ms=%.2f late=%s" % [OS.get_environment("TRACE_ROOM"), n, p50, d[int(0.95 * n)], d[int(0.99 * n)], gpu[n / 2], cpu[n / 2], " ".join(late)])
	if OS.has_environment("TRACE_OUT"):
		FileAccess.open(OS.get_environment("TRACE_OUT"), FileAccess.WRITE).store_string(",".join(Array(ms).map(func(x: float) -> String: return "%.2f" % x)))
	get_tree().quit()

static func _p50(a: PackedFloat32Array) -> float:
	var d := a.duplicate()
	d.sort()
	return d[d.size() / 2]
