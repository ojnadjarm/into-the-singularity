extends GutTest
## M11 (T2176): a turned body's tets cut on the GPU (tet_cut.gdshader, the wheel's turn) equal its CPU cut drawn as a
## still mesh at 3 angles (FLIP mean < 0.01); the lit tets (tet_lit.gdshader) draw under a light. GPU only:
## tools/gpu-test.sh res://test/test_wheel_gpu.gd.

const OVERTURN := preload("res://rooms/overturn.gd")
const UNFOLD := preload("res://rooms/unfold.gd")
const SIZE := Vector2i(960, 540)
const GATE := 0.01
const TINT := Color(0.58, 0.6, 0.64)
const STILL_FRAG := "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nuniform vec3 tint;\n" + \
	"void fragment() { vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); ALBEDO = tint * (0.3 + 0.7 * abs(n.z)); }"

var view: SubViewport
var cam: Camera3D
var env: WorldEnvironment
var out := ""

func before_all() -> void:
	if DisplayServer.get_name() == "headless":
		return
	out = ProjectSettings.globalize_path("user://wheel_gpu")
	DirAccess.make_dir_recursive_absolute(out)
	view = SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	view.add_child(env)
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 60.0
	view.add_child(cam)
	add_child(view)

func after_all() -> void:
	Tet4.slice_at(CutRef.Slice.make())
	if view:
		view.free()

## The body's tets as one Tet4 in the test's tint (pack coordinates on screen).
func tets(t: Wheel4.Turned) -> Tet4:
	var P := PackedVector4Array()
	var T := PackedInt32Array()
	for b in t.bodies():
		var base := P.size()
		P.append_array(b.P)
		for i in b.T:
			T.append(i + base)
	var n := Tet4.new()
	n.place = Transform3D(Pack4.TO_GODOT, Vector3.ZERO)
	n.build(P, T, TINT)
	view.add_child(n)
	t.views.append(n)
	return n

func test_the_gpu_turn_equals_the_cpu_cut_at_three_angles() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh res://test/test_wheel_gpu.gd")
		return
	var cases := [[OVERTURN.flight(Vector3.ZERO), Vector3(4.6, -4.2, 3.4), Vector3(1.4, 0, 1.0)],
		[UNFOLD.stub(Vector4.ZERO), Vector3(2.2, -3.4, 2.6), Vector3.ZERO]]
	var means := []
	for c in cases:
		var t: Wheel4.Turned = c[0]
		cam.look_at_from_position(Pack4.TO_GODOT * c[1], Pack4.TO_GODOT * c[2], Vector3.UP)
		var gpu := tets(t)
		Tet4.slice_at(CutRef.Slice.make(t.mid.w + 0.05))
		for a in [PI / 6.0, PI / 3.0, 2.0 * PI / 3.0]:
			var name := "axis%d-%d" % [t.axis, roundi(rad_to_deg(a))]
			t.angle = a
			gpu.visible = true
			var g := await _shot("gpu-" + name)
			gpu.visible = false
			var cpu := _still(t.cut(Tet4.slice))
			var r := await _shot("cpu-" + name)
			cpu.free()
			assert_gt(_lit_share(r), 0.01, "the reference shows the cut at %s" % name)
			var m := _flip(r, g)
			means.append(m)
			assert_lt(m, GATE, "FLIP mean at %s" % name)
		gpu.free()
	var apart := _flip("%s/cpu-axis2-30.png" % out, "%s/gpu-axis2-60.png" % out)
	gut.p("FLIP means %s; 30 against 60 deg: %.4f" % [means, apart])
	assert_gt(apart, GATE, "the gate sees the turn")

func test_the_lit_tets_draw_under_a_light() -> void:
	if view == null:
		pending("needs a GPU")
		return
	var t := OVERTURN.flight(Vector3.ZERO)
	cam.look_at_from_position(Pack4.TO_GODOT * Vector3(4.6, -4.2, 3.4), Pack4.TO_GODOT * Vector3(1.4, 0, 1.0), Vector3.UP)
	var n := tets(t)
	n.dress("step")
	var light := OmniLight3D.new()
	light.position = Pack4.TO_GODOT * Vector3(2.0, -2.5, 3.5)
	light.omni_range = 12.0
	light.light_energy = 3.0
	view.add_child(light)
	Tet4.slice_at(CutRef.Slice.make(0.0))
	t.angle = PI / 4.0
	var shot := await _shot("lit-45")
	gut.p("lit tets %s, share %.3f" % [shot, _lit_share(shot)])
	assert_gt(_lit_share(shot), 0.01, "lit tets show")
	light.free()
	n.free()

## The CPU cut (one dictionary a piece) as a still mesh with the same fragment, under the film-to-Godot basis.
func _still(cuts: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	for c in cuts:
		if c.F.is_empty():
			continue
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
		root.add_child(mi)
	view.add_child(root)
	return root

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
