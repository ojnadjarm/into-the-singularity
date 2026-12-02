extends GutTest
## A7: the picture after the post chain the game draws with (the root viewport's scale, upscaler, AA, debanding and
## Look4.dark()'s tonemap and grade): a dark ramp graded without bands, the hall as sharp as the approved still
## (GPU only: tools/gpu-test.sh).

const RAMP := Vector2i(1000, 100)
## Lightness at the ramp's right end, before the grade (0 at its left).
const L_END := 12.0
const APPROVED := "~/drop/T2063/hall-wide.jpg"
const HALL_CAM := "res://tools/art_cams/hall.json"

func test_a_dark_ramp_has_no_step_over_one_code() -> void:
	if DisplayServer.get_name() == "headless":
		pending("needs a GPU: tools/gpu-test.sh")
		return
	var view := _view(RAMP)
	view.add_child(Look4.dark())
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.0
	cam.position = Vector3(0, 0, 2)
	view.add_child(cam)
	var quad := MeshInstance3D.new()
	quad.mesh = QuadMesh.new()
	quad.mesh.size = Vector2(10.0, 1.0)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	# L* from 0 to L_END across, grey, as linear light
	mat.shader.code = """shader_type spatial;
render_mode unshaded, fog_disabled;
void fragment() {
	float l = %.1f * UV.x;
	ALBEDO = vec3(l > 8.0 ? pow((l + 16.0) / 116.0, 3.0) : l / 903.2963);
}""" % L_END
	quad.material_override = mat
	view.add_child(quad)
	var img := await _shot(view, 8)
	# each column's code averaged down the ramp: a band is the picture's, a dither's grain is not
	var mean := PackedFloat32Array()
	for x in RAMP.x:
		var s := 0.0
		for y in range(10, RAMP.y - 10):
			s += img.get_pixel(x, y).g8
		mean.append(s / (RAMP.y - 20))
	var worst := 0.0
	var band := 0
	var run := 1
	for x in range(1, RAMP.x):
		worst = maxf(worst, absf(mean[x] - mean[x - 1]))
		# graded black left of L ~5.6 is one code by design
		run = run + 1 if absf(mean[x] - mean[x - run]) < 0.25 and mean[x] > 0.5 else 1
		band = maxi(band, run)
	gut.p("ramp L 0..%d graded: worst neighbour step %.2f codes, widest band %d px, right end %.1f" % [L_END, worst, band, mean[RAMP.x - 2]])
	assert_gt(mean[RAMP.x - 2], 10.0, "the ramp is drawn")
	assert_lte(worst, 1.0, "no step over one code value between neighbouring pixels")
	view.free()

func test_the_hall_is_as_sharp_as_the_approved_still() -> void:
	var approved := APPROVED.replace("~", OS.get_environment("HOME"))
	if DisplayServer.get_name() == "headless" or not FileAccess.file_exists(approved):
		pending("needs a GPU (tools/gpu-test.sh) and the approved still")
		return
	var cam: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(HALL_CAM))
	var view := _view(Vector2i(1920, 1080))
	var at: Array = cam.place
	var w: float = at[3]
	var stage := Node3D.new()
	stage.basis = Pack4.TO_GODOT
	for lo in Pack4.read("res://pack/hall.glb").lofts:
		if lo.material == "ghost" or lo.drawn:
			var body := Loft4.new()
			body.build(lo)
			if lo.drawn:
				Look4.dress(body, lo.material)
			else:
				Look4.beside(body)
			stage.add_child(body)
	view.add_child(stage)
	var env := Look4.dark()
	view.add_child(env)
	var rig := Rig4.new()
	stage.add_child(rig)
	rig.air(env.environment)
	var his := Look4.lamp(w)
	his.position = Pack4.TO_GODOT * Vector3(cam.lamp_at[0], cam.lamp_at[1], cam.lamp_at[2])
	var lamp: Light4 = his.get_child(0)
	lamp.w = w
	Rig4.share(lamp)
	view.add_child(his)
	var c := Camera3D.new()
	c.keep_aspect = Camera3D.KEEP_WIDTH
	c.fov = cam.fov
	c.far = 1000.0
	view.add_child(c)
	var eye := Vector3(at[0], at[1], at[2])
	var d := Vector3(cos(cam.pitch) * cos(cam.yaw), cos(cam.pitch) * sin(cam.yaw), sin(cam.pitch))
	c.look_at_from_position(Pack4.TO_GODOT * eye, Pack4.TO_GODOT * (eye + d), Vector3.UP)
	Loft4.slice_at(w)
	# the air's history and the rig's shadow turns settle
	var img := await _shot(view, 90)
	var png := OS.get_user_data_dir().path_join("test_post_hall.png")
	img.save_png(png)
	view.free()
	Loft4.slice_at(0.0)
	var out := []
	OS.execute("python3", [ProjectSettings.globalize_path("res://tools/sharp.py"), png, approved], out, true)
	var ratio := float(str(out[0]).get_slice("ratio=", 1))
	gut.p("hall: %s" % str(out[0]).strip_edges())
	assert_gte(ratio, 0.8, "at least 80 % of the approved still's sharpness")

## A viewport drawing as the game's root viewport does.
func _view(size: Vector2i) -> SubViewport:
	var root := get_tree().root
	var view := SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.scaling_3d_mode = root.scaling_3d_mode
	view.scaling_3d_scale = root.scaling_3d_scale
	view.fsr_sharpness = root.fsr_sharpness
	view.screen_space_aa = root.screen_space_aa
	view.use_debanding = root.use_debanding
	view.msaa_3d = root.msaa_3d
	add_child(view)
	return view

func _shot(view: SubViewport, frames: int) -> Image:
	for i in frames:
		await RenderingServer.frame_post_draw
	return view.get_texture().get_image()
