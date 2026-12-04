extends Node3D
## T2308 clips: the bearer following the room's real walker through ANIM_ACTS ("act seconds;...": idle, walk, back, left, right, turn, veer, ana, kata) from STILL_AT
## "x y z w yaw", shot at 30 frames a second to STILL_DIR/<ANIM_NAME>NNN.png after ANIM_SKIP s. ANIM_VIEW "back side high" in m from him as he started
## (ANIM_TRACK: the camera goes with him; ANIM_HOLD: he walks on the spot). ANIM_EVENTS "s KIND seed [right up near w];...": his events. ANIM_GPU: no frames, his GPU ms in the last pose.

const MAIN := preload("res://main.tscn")
const BEARER := preload("res://characters/bearer/bearer.tscn")
const ACTS := {"idle": {}, "walk": {"fwd": 1.0}, "back": {"fwd": -1.0}, "left": {"strafe": 1.0}, "right": {"strafe": -1.0}, "turn": {"yaw": 1.6 / 60.0},
	"veer": {"fwd": 1.0, "yaw": -0.9 / 60.0}, "ana": {"slide": 1.0}, "kata": {"slide": -1.0}}

func _ready() -> void:
	var at := OS.get_environment("STILL_AT").split_floats(" ")
	var main := MAIN.instantiate()
	add_child(main)
	var p: Player4 = main.player
	p.set_physics_process(false)
	p.walker.place(Vector4(at[0], at[1], at[2], at[3]))
	p.walker.slice.yaw(at[4])
	p.step()
	main.readout.visible = false
	main._card.visible = false
	main.lantern.visible = false
	main.lamp.on = false
	for m in p.mechanics:
		if m.view():
			m.view().visible = false
	var him: Bearer = BEARER.instantiate()
	add_child(him)
	him.set_process(false)
	him.lit = OS.has_environment("STILL_LIT")
	him.follow(p.walker, 0.0)
	var feet := him.global_position
	var fwd := him.global_basis.z
	var up := him.global_basis.y
	var right := fwd.cross(up)
	var v := OS.get_environment("ANIM_VIEW").split_floats(" ")
	var skip := float(OS.get_environment("ANIM_SKIP"))
	var events := OS.get_environment("ANIM_EVENTS").split(";", false)
	var t := 0.0
	var shot := 0
	var worst := 0.0
	for act in OS.get_environment("ANIM_ACTS").split(";", false):
		var a := act.split(" ")
		for f in roundi(float(a[1]) * 30.0):
			for tick in 2:
				var i := Intent.new()
				for k in ACTS[a[0]]:
					i.set(k, ACTS[a[0]][k])
				for m in p.mechanics:
					m.before(p.walker, i)
				p.walker.tick(i)
				for m in p.mechanics:
					m.step(p.walker, i)
			p._place()
			him.follow(p.walker, 1.0 / 30.0)
			if OS.has_environment("ANIM_HOLD"):
				# a treadmill: he walks on the spot, the walker put back before it meets a wall
				him.global_position = feet
				if Vector3(p.walker.feet.x - at[0], p.walker.feet.y - at[1], p.walker.feet.z - at[2]).length() > 0.8:
					p.walker.feet = Vector4(at[0], at[1], at[2], p.walker.feet.w)
					him._feet = p.walker.feet
			for e in events:
				var cue := e.split(" ")
				if is_equal_approx(t, float(cue[0])):
					var d := Array(cue.slice(3)).map(func(x: String) -> float: return float(x))
					var way: Vector3 = p.camera.global_basis * Vector3(d[0], d[1], d[2]) if d.size() > 3 else Vector3.ZERO
					him.phase(Bearer.Kind[cue[1]], 1.0, float(cue[2]), Vector4(way.x, way.y, way.z, d[3]) if d.size() > 3 else Vector4.ZERO)
			him._process(1.0 / 30.0)
			# his feet's ground: the lowest of his hem's points posed
			for k in 24:
				var hem := him.rig.at(Vector3(0.03 + 0.25 * cos(k * TAU / 24.0), 0.0, 0.25 * sin(k * TAU / 24.0)))
				worst = maxf(worst, absf(hem.y))
			worst = maxf(worst, absf(him.rig.tip().y) if him.rig.walk > 0.99 and fposmod(him.rig.gait / TAU + 0.1, 1.0) < BearerRig.PLANT else 0.0)
			var now := him.global_position if OS.has_environment("ANIM_TRACK") else feet
			p.camera.look_at_from_position(now - fwd * v[0] + right * v[1] + up * v[2], now + up * (v[3] if v.size() > 3 else 1.0), up)
			t += 1.0 / 30.0
			if t > skip and not OS.has_environment("ANIM_GPU"):
				for n in 3:
					await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s%03d.png" % [OS.get_environment("STILL_DIR"), OS.get_environment("ANIM_NAME"), shot])
				shot += 1
	print("ANIM frames=%d feet_off_ground_max_m=%.4f" % [shot, worst])
	if OS.has_environment("ANIM_GPU"):
		var vp := get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(vp, true)
		var pairs := PackedFloat32Array()
		for turn in 6:
			var ms := PackedFloat32Array()
			for shown in [true, false]:
				him.visible = shown
				var got := PackedFloat32Array()
				for n in 36:
					await RenderingServer.frame_post_draw
					if n >= 6:
						got.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
				got.sort()
				ms.append(got[got.size() / 2])
			pairs.append(ms[0] - ms[1])
		pairs.sort()
		var cpu := Time.get_ticks_usec()
		for n in 1000:
			him._process(0.0)
		print("ANIM his_gpu_ms=%.2f (%.2f..%.2f) his_cpu_ms=%.4f" % [(pairs[2] + pairs[3]) / 2.0, pairs[1], pairs[4], (Time.get_ticks_usec() - cpu) / 1e6])
	get_tree().quit()
