extends Node
## A hub room (SMOKE_ROOM) at rest, each part of its look named in ROOM_AB (proj, geo, turns, projcam, projroom, flameshadow, spotshadow, lights, lamp,
## fog, fogvol, fogsize, lens, soft, projfilter, atlas, atlasq, void, paint, marks, seam, roots, rootsmid, rootsthin, rootfade, rootshadow, allshadow, cast1, cast3 (bodies under 1, 3 m cast none), rootpaint, cube (shadowed omnis' cube against paraboloid), omnis, spots, mm, crookcast (his crook's shadow), lampshadow (his lamp's), name=<light>; SMOKE_ROOM hall: the hall bench's) on and off by turns, AB_SECONDS each: its GPU cost (AB lines); ROOM_AB_LIST: what the room holds; AB_SLIDE: sliding.

const MAIN := preload("res://main.tscn")
const HALL := preload("res://tools/hall_bench.tscn")
const WARM := 2.0
const TURN := 24
var seconds := float(OS.get_environment("AB_SECONDS")) if OS.has_environment("AB_SECONDS") else 6.0
var whats := OS.get_environment("ROOM_AB").split(",", false)
var main: Node
var t := 0.0
var k := 0
var ab := 0
var on := PackedFloat32Array()
var off := PackedFloat32Array()

func _ready() -> void:
	# the hall: hall_bench at rest (BENCH_LOOK, a long BENCH_SECONDS)
	main = HALL.instantiate() if OS.get_environment("SMOKE_ROOM") == "hall" else MAIN.instantiate()
	add_child(main)

func _process(delta: float) -> void:
	t += delta
	# AB_SLIDE: the hall slides as hall_bench slides (a room: SMOKE_SLIDE)
	if OS.has_environment("AB_SLIDE") and main.has_method("_slide"):
		main._slide(3.25 + 3.25 * sin(t * 1.3))
	if t < WARM:
		return
	if t < WARM + 0.1 and OS.has_environment("ROOM_AB_LIST"):
		_list()
	if k >= whats.size():
		get_tree().quit()
		return
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	var shown := (ab / TURN) % 2 == 0
	if ab % TURN >= 4:
		(on if shown else off).append(gpu)
	ab += 1
	if ab % TURN == 0:
		_toggle(whats[k], not shown)
	if ab >= int(seconds * 60.0) and ab % TURN == 0 and (ab / TURN) % 2 == 0:
		print("AB room=%s %s_ms=%.2f with_p50_ms=%.2f without_p50_ms=%.2f" % [OS.get_environment("SMOKE_ROOM"), whats[k],
			_p50(on) - _p50(off), _p50(on), _p50(off)])
		_toggle(whats[k], true)
		k += 1
		ab = 0
		on.clear()
		off.clear()

## The part what of the room's look shown or not.
func _toggle(what: String, show: bool) -> void:
	for n in _all(main):
		# name=x: the lights named x*
		if what.begins_with("name=") and n is Light3D and String(n.name).begins_with(what.substr(5)):
			n.visible = show
		match what:
			"proj":
				if n is Light3D:
					if not n.has_meta("proj"):
						n.set_meta("proj", n.light_projector)
					n.light_projector = n.get_meta("proj") if show else null
			"projcam", "projroom":
				if n is Light3D and (n.get_parent() is Camera3D) == (what == "projcam"):
					if not n.has_meta("proj"):
						n.set_meta("proj", n.light_projector)
					n.light_projector = n.get_meta("proj") if show else null
			"turns":
				# shadows by turns (as built) or each redrawn every frame of a slide
				if n is Light4:
					if not n.has_meta("every"):
						n.set_meta("every", Vector2i(n.every, n.turn))
					n.every = n.get_meta("every").x if show else 1
					n.turn = n.get_meta("every").y if show else 0
			"geo":
				# the iron's own shadow instead of the projectors (show: as built)
				if n is Light3D:
					if not n.has_meta("proj"):
						n.set_meta("proj", n.light_projector)
					n.light_projector = n.get_meta("proj") if show else null
				if n is Lantern4:
					n._iron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if show else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			"flameshadow":
				if n is OmniLight3D and n.is_in_group(Room4.LIGHTS) and (n.has_meta("sh") or n.shadow_enabled):
					n.set_meta("sh", true)
					n.shadow_enabled = show
			"spotshadow":
				if n is SpotLight3D and (n.has_meta("sh") or n.shadow_enabled):
					n.set_meta("sh", true)
					n.shadow_enabled = show
			"lights":
				if n is Light3D and n.is_in_group(Room4.LIGHTS):
					n.visible = show
			"lamp":
				if n is Light3D and n.get_parent() is Camera3D:
					n.visible = show
			"fog":
				if n is WorldEnvironment:
					n.environment.volumetric_fog_enabled = show
			"fogvol":
				if n is FogVolume:
					n.visible = show
			"lens":
				if n is WorldEnvironment and n.compositor:
					for e in n.compositor.compositor_effects:
						e.enabled = show
			"void":
				if n is WorldEnvironment and n.environment.sky:
					n.environment.background_mode = Environment.BG_SKY if show else Environment.BG_COLOR
			"paint", "marks", "seam":
				if n is MeshInstance3D and n.mesh and n.mesh.get_surface_count() > 0:
					var m := n.mesh.surface_get_material(0) as ShaderMaterial
					if m and m.get_shader_parameter(what) != null:
						if not m.has_meta(what):
							m.set_meta(what, m.get_shader_parameter(what))
						m.set_shader_parameter(what, m.get_meta(what) if show else 0.0)
			"roots":
				if n is Loft4 and n.visibility_range_end > 0.0:
					n.visible = show
			"rootsmid":
				if n is Loft4 and n.visibility_range_end > 12.5:
					n.visible = show
			"rootsthin":
				if n is Loft4 and n.visibility_range_end > 0.0 and n.visibility_range_end <= 12.5:
					n.visible = show
			"rootshadow", "allshadow", "cast1", "cast3":
				var small: bool = what.begins_with("cast") and n is Loft4 and n.get_aabb().size[n.get_aabb().get_longest_axis_index()] < float(what.substr(4))
				if n is Loft4 and (n.visibility_range_end > 0.0 or what == "allshadow" or small):
					if not n.has_meta("cast"):
						n.set_meta("cast", n.cast_shadow)
					n.cast_shadow = n.get_meta("cast") if show else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"cube":
				if n is OmniLight3D and n.shadow_enabled:
					n.omni_shadow_mode = OmniLight3D.SHADOW_CUBE if show else OmniLight3D.SHADOW_DUAL_PARABOLOID
			"rootpaint":
				if n is Loft4 and n.visibility_range_end > 0.0:
					var m := n.mesh.surface_get_material(0) as ShaderMaterial
					if not m.has_meta("paint"):
						m.set_meta("paint", m.get_shader_parameter("paint"))
					m.set_shader_parameter("paint", m.get_meta("paint") if show else 0.0)
			"rootfade":
				if n is Loft4 and n.visibility_range_end > 0.0:
					n.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF if show else GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			"omnis":
				if n is OmniLight3D and not n.is_in_group(Room4.LIGHTS) and not (n.get_parent() is Camera3D):
					n.visible = show
			"spots":
				if n is SpotLight3D:
					n.visible = show
			"mm":
				if n is MultiMeshInstance3D:
					n.visible = show
			"crookcast":
				if n is MeshInstance3D and n.name == &"cast" and _his(n):
					n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if show else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"lampshadow":
				if n is Light3D and n.get_parent() is Camera3D:
					n.shadow_enabled = show

	match what:
		"soft":
			RenderingServer.positional_soft_shadow_filter_set_quality(
				ProjectSettings.get_setting("rendering/lights_and_shadows/positional_shadow/soft_shadow_filter_quality") if show else RenderingServer.SHADOW_QUALITY_HARD)
		"projfilter":
			RenderingServer.light_projectors_set_filter(RenderingServer.LIGHT_PROJECTOR_FILTER_LINEAR_MIPMAPS if show else RenderingServer.LIGHT_PROJECTOR_FILTER_LINEAR)
		"atlas":
			get_viewport().positional_shadow_atlas_size = 4096 if show else 2048
		"atlasq":
			for q in 4:
				get_viewport().set_positional_shadow_atlas_quadrant_subdiv(q, [1, 2, 3, 4][q] if show else [2, 3, 4, 5][q])
		"fogsize":
			RenderingServer.environment_set_volumetric_fog_volume_size(64 if show else 48, 64 if show else 48)

func _list() -> void:
	var c := {}
	for n in _all(main):
		var key := n.get_class()
		if n is Light3D:
			key += "%s%s%s" % [" shadow" if n.shadow_enabled else "", " proj" if n.light_projector else "", " cam" if n.get_parent() is Camera3D else ""]
		if n is VisualInstance3D or n is WorldEnvironment:
			c[key] = c.get(key, 0) + 1
	print("AB list room=%s %s" % [OS.get_environment("SMOKE_ROOM"), c])
	var sizes := [0, 0, 0, 0]
	for n in _all(main):
		if n is Loft4 and n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			var e: float = n.get_aabb().size[n.get_aabb().get_longest_axis_index()]
			sizes[0 if e < 1.0 else 1 if e < 3.0 else 2 if e < 10.0 else 3] += 1
	print("AB casters <1 m, <3 m, <10 m, more: %s" % [sizes])

## n is part of the bearer.
func _his(n: Node) -> bool:
	while n and not n is Bearer:
		n = n.get_parent()
	return n != null

func _all(n: Node) -> Array[Node]:
	var out: Array[Node] = [n]
	for ch in n.get_children():
		out.append_array(_all(ch))
	return out

func _p50(a: PackedFloat32Array) -> float:
	var s := a.duplicate()
	s.sort()
	return s[s.size() / 2] if s.size() else 0.0
