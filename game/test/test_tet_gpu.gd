extends GutTest
## tet_cut.gdshader's cut of a tesseract equals CutRef's drawn as a still mesh (FLIP mean < 0.01 at 3 planes, one
## tilted, one diagonal), the five-plane still, and 100 k tets' GPU ms (GPU only: tools/gpu-test.sh res://test/test_tet_gpu.gd).

const SIZE := Vector2i(960, 540)
## Film coordinates (z up), three-quarter view of the tesseract.
const EYE := Vector3(4.0, -5.5, 3.5)
const AT := Vector3(0.0, 0.0, 0.0)
const GATE := 0.01
const TINT := Color(0.58, 0.6, 0.64)
const PANEL := 512
## 100 k tets: a 12^3 grid of tesseracts (60 tets each), every one cut; aim 2 ms, red above 4.
const GRID := 12
const RED_MS := 4.0
const STILL_FRAG := "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nuniform vec3 tint;\n" + \
	"void fragment() { vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); ALBEDO = tint * (0.3 + 0.7 * abs(n.z)); }"

var view: SubViewport
var cam: Camera3D
var out := ""

func before_all() -> void:
	if DisplayServer.get_name() == "headless":
		return
	out = ProjectSettings.globalize_path("user://tet_gpu")
	DirAccess.make_dir_recursive_absolute(out)
	view = SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	view.add_child(env)
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 60.0
	view.add_child(cam)
	cam.look_at_from_position(Pack4.TO_GODOT * EYE, Pack4.TO_GODOT * AT, Vector3.UP)
	add_child(view)

func after_all() -> void:
	Tet4.slice_at(CutRef.Slice.make())
	if view:
		view.free()

func tesseract() -> CutRef.Body:
	var b := CutRef.box(Vector3(-1, -1, -1), Vector3(1, 1, 1))
	return CutRef.loft([b.V, b.V], PackedFloat32Array([-1, 1]), b.F, true)

func test_the_gpu_cut_equals_the_cpu_cut_at_three_planes() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh res://test/test_tet_gpu.gd")
		return
	var b := tesseract()
	var gpu := _tet(b)
	var planes := {"w0.37": CutRef.Slice.make(0.37), "xw0.3": CutRef.Slice.make(0.0, 0.3), "diag": CutRef.Slice.across(Vector4(1, 1, 1, 1) / 2.0)}
	var means := []
	for name in planes:
		gpu.visible = true
		Tet4.slice_at(planes[name])
		var a := await _shot("gpu-%s" % name)
		gpu.visible = false
		var cpu := _still(CutRef.cut(b, planes[name]))
		var r := await _shot("cpu-%s" % name)
		cpu.free()
		assert_gt(_lit_share(r), 0.05, "the reference shows the cut at %s" % name)
		var m := _flip(r, a)
		means.append(m)
		assert_lt(m, GATE, "FLIP mean at %s" % name)
	var apart := _flip("%s/cpu-diag.png" % out, "%s/gpu-w0.37.png" % out)
	gut.p("FLIP means %s; w0.37 against diag: %.4f" % [means, apart])
	assert_gt(apart, GATE, "the gate sees a change of plane")
	gpu.free()

func test_the_still_of_five_planes() -> void:
	if view == null:
		pending("needs a GPU")
		return
	var gpu := _tet(tesseract())
	var planes := [CutRef.Slice.make(0.0), CutRef.Slice.make(0.0, 0.3), CutRef.Slice.make(0.0, 0.8),
		CutRef.Slice.across(Vector4(1, 1, 1, 1) / 2.0), CutRef.Slice.across(Vector4(1, 1, 1, 1) / 2.0, 0.6)]
	view.size = Vector2i(PANEL, PANEL)
	cam.look_at_from_position(Pack4.TO_GODOT * EYE * 0.62, Pack4.TO_GODOT * AT, Vector3.UP)
	var strip := Image.create(PANEL * planes.size(), PANEL, false, Image.FORMAT_RGB8)
	for i in planes.size():
		Tet4.slice_at(planes[i])
		var img := Image.load_from_file(await _shot("still-%d" % i))
		img.convert(Image.FORMAT_RGB8)
		assert_gt(_lit_share("%s/still-%d.png" % [out, i]), 0.02, "plane %d shows" % i)
		strip.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(PANEL * i, 0))
	strip.save_jpg("%s/tesseract.jpg" % out, 0.92)
	gut.p("still %s/tesseract.jpg" % out)
	view.size = SIZE
	cam.look_at_from_position(Pack4.TO_GODOT * EYE, Pack4.TO_GODOT * AT, Vector3.UP)
	gpu.free()

func test_a_hundred_thousand_tets_gpu_ms() -> void:
	if view == null:
		pending("needs a GPU")
		return
	var one := tesseract()
	var P := PackedVector4Array()
	var T := PackedInt32Array()
	for x in GRID:
		for y in GRID:
			for z in GRID:
				var off := Vector4(x, y, z, 0.0) * 3.0 - Vector4(1, 1, 1, 0) * 1.5 * (GRID - 1)
				var base := P.size()
				for p in one.P:
					P.append(p + off)
				for t in one.T:
					T.append(t + base)
	view.size = Vector2i(1920, 1080)
	cam.look_at_from_position(Pack4.TO_GODOT * Vector3(34, -48, 30), Vector3.ZERO, Vector3.UP)
	var rid := view.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var empty := await _gpu_ms(rid)
	var gpu := _tet_from(P, T)
	Tet4.slice_at(CutRef.Slice.make(0.0))
	var full := await _gpu_ms(rid)
	await _shot("bench")
	gut.p("BENCH %d tets 1920x1080: gpu p50 %.3f ms, empty viewport %.3f ms, tets %.3f ms" % [T.size() / 4, full, empty, full - empty])
	assert_lt(full - empty, RED_MS)
	RenderingServer.viewport_set_measure_render_time(rid, false)
	view.size = SIZE
	cam.look_at_from_position(Pack4.TO_GODOT * EYE, Pack4.TO_GODOT * AT, Vector3.UP)
	gpu.free()

func _tet(b: CutRef.Body) -> Tet4:
	return _tet_from(b.P, b.T)

func _tet_from(P: PackedVector4Array, T: PackedInt32Array) -> Tet4:
	var body := Tet4.new()
	body.place = Transform3D(Pack4.TO_GODOT, Vector3.ZERO)
	body.build(P, T, TINT)
	view.add_child(body)
	return body

## The CPU cut as a still mesh with the same fragment, under the film-to-Godot basis.
func _still(c: Dictionary) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = c.V
	arrays[Mesh.ARRAY_INDEX] = c.F
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = STILL_FRAG
	mat.set_shader_parameter("tint", TINT)
	am.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.basis = Pack4.TO_GODOT
	view.add_child(mi)
	return mi

## Median GPU ms of the viewport over 120 frames after 30 to warm.
func _gpu_ms(rid: RID) -> float:
	var ms := PackedFloat32Array()
	for i in 150:
		await RenderingServer.frame_post_draw
		if i >= 30:
			ms.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	ms.sort()
	return ms[ms.size() / 2]

func _shot(name: String) -> String:
	for i in 3:
		await RenderingServer.frame_post_draw
	var path := "%s/%s.png" % [out, name]
	view.get_texture().get_image().save_png(path)
	return path

func _lit_share(path: String) -> float:
	var img := Image.load_from_file(path)
	var lit := 0
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			lit += int(img.get_pixel(x, y).v > 0.02)
	return lit / float((img.get_height() / 4) * (img.get_width() / 4))

func _flip(ref: String, test: String) -> float:
	var res: Array = []
	var py := OS.get_environment("HOME") + "/.local/opt/inkwash/bin/python"
	OS.execute(py, [ProjectSettings.globalize_path("res://tools/flip.py"), ref, test], res, true)
	var m := RegEx.create_from_string("mean=([0-9.]+)").search(res[0] if res.size() else "")
	assert_not_null(m, "flip.py: %s" % [res])
	return float(m.get_string(1)) if m else 1.0
