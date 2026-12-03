extends Node3D
## T2275 stills: the bearer standing in SMOKE_ROOM (STILL_AT "x y z w yaw": his feet in the pack, the way he faces) from
## the follow and the wide view to STILL_DIR/<room>-<view>.png; a BEARER line: his GPU ms at rest in the follow view
## (the frame with him less the frame without, medians of four turns each). STILL_LIT: his lantern burns. STILL_VIEWS: "name back side high;..." in m.
## STILL_ACT: his state (rest, slide, burst, hero), measured and shot in it; T2288: a Bearer.Kind's name (its event, STILL_SEED its number, STILL_AIM its way "right up near w" by the camera, held at STILL_T s for a still and the GPU ms; STILL_GPU: every state's GPU ms in one run; a clip STILL_FRAMES long, STILL_STEP s a frame), or events (STILL_CUES "s KIND seed [right up near w];..." over 3 s).

const MAIN := preload("res://main.tscn")
const BEARER := preload("res://characters/bearer/bearer.tscn")

var views := OS.get_environment("STILL_VIEWS") if OS.has_environment("STILL_VIEWS") else "follow 3.0 0.8 2.0;wide 6.5 2.2 2.6"

func _ready() -> void:
	var at := OS.get_environment("STILL_AT").split_floats(" ")
	var yaw := at[4]
	var room := OS.get_environment("SMOKE_ROOM")
	var main := MAIN.instantiate()
	add_child(main)
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var p: Player4 = main.player
	p.set_physics_process(false)
	p.walker.place(Vector4(at[0], at[1], at[2], at[3]))
	p.walker.slice.yaw(yaw)
	p.step()
	main.readout.visible = false
	main._card.visible = false
	main.lantern.visible = false
	main.lamp.on = false
	var feet := Pack4.TO_GODOT * Vector3(p.walker.feet.x, p.walker.feet.y, p.walker.feet.z)
	var fwd := Pack4.TO_GODOT * Vector3(cos(yaw), sin(yaw), 0)
	var right := fwd.cross(Vector3.UP)
	var him: Bearer = BEARER.instantiate()
	add_child(him)
	him.global_transform = Transform3D(Basis.looking_at(-fwd, Vector3.UP), feet)
	him.lit = OS.has_environment("STILL_LIT")
	if OS.has_environment("STILL_PHASING"):
		him.phasing = Bearer.Phasing[OS.get_environment("STILL_PHASING")]
	# STILL_OFF: parts of him left out (echo, light, cloth, stone), for the cost of each
	for part in OS.get_environment("STILL_OFF").split(",", false):
		if part == "light":
			him.light.visible = false
		else:
			(him.find_child(part, true, false) as Node3D).visible = false
	var first := true
	for v in views.split(";"):
		var s := v.split(" ")
		var eye := feet - fwd * float(s[1]) + right * float(s[2]) + Vector3.UP * float(s[3])
		p.camera.look_at_from_position(eye, feet + Vector3.UP * 1.05, Vector3.UP)
		if first and OS.has_environment("STILL_GPU"):
			await _costs(him, vp, room)
			get_tree().quit()
			return
		if first:
			first = false
			_act(him, OS.get_environment("STILL_ACT"), 0.6)
			await get_tree().create_timer(2.0).timeout
			var with := PackedFloat32Array()
			var without := PackedFloat32Array()
			for turn in 8:
				him.visible = turn % 2 == 0
				(with if him.visible else without).append_array(await _gpu(vp))
			him.visible = true
			with.sort()
			without.sort()
			var a := with[with.size() / 2]
			var b := without[without.size() / 2]
			print("BEARER room=%s lit=%s with_ms=%.2f without_ms=%.2f his_ms=%.2f" % [room, him.lit, a, b, a - b])
		# STILL_CLOCK: his phasing held at that second; STILL_CLIP (with a view named clip): 30 frames of it from there, a second
		if OS.has_environment("STILL_CLOCK"):
			him.set_process(false)
			him.clock = float(OS.get_environment("STILL_CLOCK"))
			him._process(0.0)
		if s[0] == "clip":
			var act := OS.get_environment("STILL_ACT")
			for f in (90 if act in ["hero", "events"] else (int(OS.get_environment("STILL_FRAMES")) if OS.has_environment("STILL_FRAMES") else 30)):
				_act(him, act, f / 30.0)
				him._process((float(OS.get_environment("STILL_STEP")) if OS.has_environment("STILL_STEP") else 1.0 / 30.0) if f else 0.0)
				for i in 3:
					await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s-clip%02d.png" % [OS.get_environment("STILL_DIR"), room, f])
			continue
		_act(him, OS.get_environment("STILL_ACT"), 0.6)
		if OS.get_environment("STILL_ACT") == "burst":
			him.slide = 0.3
			him.burst = 0.75
		him._process(0.0)
		for i in 6:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s-%s.png" % [OS.get_environment("STILL_DIR"), room, s[0]])
	get_tree().quit()

## STILL_ACT at t s: rest; slide (into it over 0.3 s); burst (in a slide, the snap at 0.2 s); hero (rest, slide from 0.6 s, snap at 1.8 s).
func _act(him: Bearer, act: String, t: float) -> void:
	if act in Bearer.Kind:
		him.set_process(false)
		if is_zero_approx(t) or (OS.has_environment("STILL_T") and not him.kind):
			him.phase(Bearer.Kind[act], 1.0, float(OS.get_environment("STILL_SEED")), _dir(OS.get_environment("STILL_AIM").split_floats(" ")))
		if OS.has_environment("STILL_T"):
			him.since = float(OS.get_environment("STILL_T"))
			him._process(0.0)
		return
	if act == "events":
		him.set_process(false)
		for c in OS.get_environment("STILL_CUES").split(";"):
			var cue := c.split(" ")
			if is_equal_approx(t, float(cue[0])):
				him.phase(Bearer.Kind[cue[1]], 1.0, float(cue[2]), _dir(Array(cue.slice(3)).map(func(x: String) -> float: return float(x))))
		return
	match act:
		"slide":
			him.slide = smoothstep(0.0, 0.3, t)
		"burst":
			him.slide = 1.0 - smoothstep(0.2, 0.26, t)
			if is_equal_approx(t, 0.2):
				him.snap()
		"hero":
			him.slide = smoothstep(0.6, 1.0, t) * (1.0 - smoothstep(1.8, 1.86, t))
			if is_equal_approx(t, 1.8):
				him.snap()

## An event's way from "right up near w" (the camera's own: right, up, toward it; the side of w); none: the event's own.
func _dir(a: Array) -> Vector4:
	if a.size() < 4:
		return Vector4.ZERO
	var way := get_viewport().get_camera_3d().global_basis * Vector3(a[0], a[1], a[2])
	return Vector4(way.x, way.y, way.z, a[3])

## STILL_GPU "rest;KIND s seed [right up near w];...": his GPU ms in each state (an event held at s), the median of six with-less-without pairs, all in one run.
func _costs(him: Bearer, vp: RID, room: String) -> void:
	him.set_process(false)
	for state in OS.get_environment("STILL_GPU").split(";"):
		var st := state.split(" ")
		him.kind = Bearer.Kind.NONE
		him._settle()
		if st.size() > 1:
			him.phase(Bearer.Kind[st[0]], 1.0, float(st[2]), _dir(Array(st.slice(3)).map(func(x: String) -> float: return float(x))))
			him.since = float(st[1])
			him._process(0.0)
		var pairs := PackedFloat32Array()
		for turn in 6:
			var ms := PackedFloat32Array()
			for shown in [true, false]:
				him.visible = shown
				var got := await _gpu(vp)
				got.sort()
				ms.append(got[got.size() / 2])
			pairs.append(ms[0] - ms[1])
		him.visible = true
		pairs.sort()
		print("BEARER room=%s lit=%s state=%s his_ms=%.2f (%.2f..%.2f)" % [room, him.lit, st[0], (pairs[2] + pairs[3]) / 2.0, pairs[1], pairs[4]])

## The viewport's GPU ms over 30 frames, after 6 to settle.
func _gpu(vp: RID) -> PackedFloat32Array:
	var ms := PackedFloat32Array()
	for i in 36:
		await RenderingServer.frame_post_draw
		if i >= 6:
			ms.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	return ms
