extends GutTest
## A12 (T2184): living light on the GPU. A cage lantern's bars fall as shadows on a wall 2 m off; nothing but a flame
## is brighter than the grade's flame line, nor a sconce's wall; the seal awake is brighter than asleep; fittings, flames, projectors and
## the seal cost a room little (GPU only: tools/gpu-test.sh res://test/test_light_art_gpu.gd).

const SEAL := preload("res://rooms/seal.gd")
const SIZE := Vector2i(960, 540)
## Bars to count on the wall, and how dark one is beside the wall about it.
const BARS := 6
const DARK := 0.7
## The grade's flame line (Look4.GRADE.flame_lo).
const FLAME_L := 92.0
## The seal awake over asleep.
const AWAKE := 3.0
## GPU ms all of it may cost a room at 1920x1080.
const COST := 0.4
## The lantern's watts and its wall (pack x).
const WATTS := 400.0
const WALL := 2.0

var view: SubViewport
var cam: Camera3D
var stage: Node3D
var out := ""

func before_all() -> void:
	if DisplayServer.get_name() == "headless":
		return
	out = ProjectSettings.globalize_path("user://light_art_gpu")
	DirAccess.make_dir_recursive_absolute(out)
	view = SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(Look4.dark())
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	view.add_child(cam)
	add_child(view)

func before_each() -> void:
	if view == null:
		return
	stage = Node3D.new()
	stage.basis = Pack4.TO_GODOT
	view.add_child(stage)

func after_each() -> void:
	Loft4.slice_at(0.0)
	Look4.paint = 1.0
	if stage:
		stage.free()
		stage = null

func after_all() -> void:
	if view:
		view.free()

func test_six_bars_of_the_cage_fall_on_a_wall_2_m_off() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh res://test/test_light_art_gpu.gd")
		return
	_lantern()
	cam.fov = 110.0
	cam.look_at_from_position(Pack4.TO_GODOT * Vector3(-1.0, 0, 1.4), Pack4.TO_GODOT * Vector3(WALL, 0, 0.25), Vector3.UP)
	var img := await _shot("bars")
	# along the wall under the hoop's shadow, a cm a step
	var row := PackedFloat32Array()
	for i in range(-380, 381):
		var px := cam.unproject_position(Pack4.TO_GODOT * Vector3(WALL, i * 0.01, 0.25))
		row.append(img.get_pixel(clampi(int(px.x), 0, SIZE.x - 1), clampi(int(px.y), 0, SIZE.y - 1)).get_luminance())
	var bars := 0
	var inside := false
	for i in row.size():
		var about := 0.0
		for k in range(maxi(0, i - 30), mini(row.size(), i + 31)):
			about = maxf(about, row[k])
		var dark := about > 0.02 and row[i] < DARK * about
		if dark and not inside:
			bars += 1
		inside = dark
	gut.p("bars on the wall %.0f m off: %d" % [WALL, bars])
	assert_gte(bars, BARS)

func test_only_a_flame_is_brighter_than_the_flame_line() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh res://test/test_light_art_gpu.gd")
		return
	var fitting := _lantern()
	cam.fov = 50.0
	cam.look_at_from_position(Pack4.TO_GODOT * Vector3(-0.75, 0.35, 0.12), Pack4.TO_GODOT * Vector3(0, 0, 0.03), Vector3.UP)
	var img := await _shot("flame")
	var foot := fitting.global_transform * Vector3(0, Lantern4.FOOT, 0)
	var tip := fitting.global_transform * Vector3(0, Lantern4.FOOT + Lantern4.CARD, 0)
	var a := cam.unproject_position(foot)
	var b := cam.unproject_position(tip)
	var card := Rect2(a, Vector2.ZERO).expand(b).grow_individual(0.3 * a.distance_to(b) + 3.0, 3.0, 0.3 * a.distance_to(b) + 3.0, 3.0)
	var bright := 0
	var stray := 0
	var most := 0.0
	for y in SIZE.y:
		for x in SIZE.x:
			var l := _lightness(img.get_pixel(x, y))
			if card.has_point(Vector2(x, y)):
				bright += int(l > FLAME_L)
			else:
				stray += int(l > FLAME_L)
				most = maxf(most, l)
	gut.p("over L %.0f: %d flame pixels, %d others (their brightest L %.1f)" % [FLAME_L, bright, stray, most])
	assert_gt(bright, 20, "the flame's core is over the line")
	assert_eq(stray, 0, "nothing else is")

## T2199: a sconce's light is held by its wall's distance (RoomRig4.WALL).
func test_a_sconce_leaves_its_wall_under_the_flame_line() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh res://test/test_light_art_gpu.gd")
		return
	_room(SEAL.new())
	var s: Vector3 = SEAL.FLAME[0]
	cam.fov = 40.0
	cam.look_at_from_position(Pack4.TO_GODOT * (s + Vector3(-0.85, 0.45, -0.1)), Pack4.TO_GODOT * (s + Vector3(0, 0, -0.02)), Vector3.UP)
	var img := await _shot("sconce")
	var a := cam.unproject_position(Pack4.TO_GODOT * (s + Vector3(0, 0, Lantern4.RIM.y)))
	var b := cam.unproject_position(Pack4.TO_GODOT * (s + Vector3(0, 0, Lantern4.RIM.y + 1.2 * Lantern4.CARD)))
	var card := Rect2(a, Vector2.ZERO).expand(b).grow_individual(0.6 * a.distance_to(b), 3.0, 0.6 * a.distance_to(b), 3.0)
	var bright := 0
	var stray := 0
	for y in SIZE.y:
		for x in SIZE.x:
			if _lightness(img.get_pixel(x, y)) > FLAME_L:
				if card.has_point(Vector2(x, y)):
					bright += 1
				else:
					stray += 1
	gut.p("sconce, over L %.0f: %d flame pixels, %d on the wall" % [FLAME_L, bright, stray])
	assert_gt(bright, 20, "the flame's heart is over the line")
	assert_eq(stray, 0, "its wall is not")

func test_the_seal_awake_is_three_times_the_seal_asleep() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh res://test/test_light_art_gpu.gd")
		return
	var room: Room4 = SEAL.new()
	_room(room)
	var c: Vector3 = SEAL.SEAL[0]
	cam.fov = 70.0
	cam.look_at_from_position(Pack4.TO_GODOT * Vector3(c.x - 1.6, c.y + 1.2, 1.5), Pack4.TO_GODOT * c, Vector3.UP)
	var box := Rect2(cam.unproject_position(Pack4.TO_GODOT * c), Vector2.ZERO)
	for k in 8:
		box = box.expand(cam.unproject_position(Pack4.TO_GODOT * (c + Vector3(cos(k * PI / 4.0), sin(k * PI / 4.0), 0) * SEAL.SEAL[1])))
	room.seal.lit = true
	# its light comes and goes in half a second
	await get_tree().create_timer(1.0).timeout
	var awake := _mean(await _shot("seal-awake"), box)
	# the slab over it, as test_shadow_gpu at 0.6 along w
	room.slab.shift = 0.6 - SEAL.SLAB[0].w
	room.seal.lit = false
	Light4.stir += 1
	await get_tree().create_timer(1.0).timeout
	var asleep := _mean(await _shot("seal-asleep"), box)
	room.slab.shift = 0.0
	gut.p("seal mean L awake %.4f asleep %.4f: %.1f times" % [awake, asleep, awake / asleep])
	assert_gt(asleep, 0.0, "the seal is in view")
	assert_gte(awake, AWAKE * asleep)

func test_all_of_it_costs_a_room_under_0_4_ms() -> void:
	if view == null:
		pending("needs a GPU: tools/gpu-test.sh res://test/test_light_art_gpu.gd")
		return
	var room: Room4 = SEAL.new()
	_room(room)
	# his lantern in his hand, as main.gd carries it
	var his := Look4.lamp(0.0, 10.0)
	his.position = Vector3(0.29, -0.28, -0.5)
	his.light_projector = Lantern4.bars()
	var carried := Lantern4.cage(0.0, true)
	carried.scale = Vector3.ONE * 0.7
	his.add_child(carried)
	cam.add_child(his)
	var c: Vector3 = SEAL.SEAL[0]
	var f: Vector3 = SEAL.FLAME[0]
	cam.fov = 75.0
	cam.look_at_from_position(Pack4.TO_GODOT * Vector3(c.x - 2.5, c.y - 0.6, 1.6), Pack4.TO_GODOT * Vector3(f.x, f.y, 0.6), Vector3.UP)
	view.size = Vector2i(1920, 1080)
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	view.scaling_3d_scale = 0.75
	var rid := view.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	await _shot("room")
	var parts: Array[Node] = [carried]
	var lights: Array[Light3D] = [his]
	for n in stage.find_children("*", "", true, false):
		if n is Lantern4 or n is Seal4.Inlay:
			parts.append(n)
		elif n is Light3D and n.light_projector:
			lights.append(n)
	var shown := lights.map(func(l: Light3D) -> Texture2D: return l.light_projector)
	# in short turns, so a busy machine drifts under all three alike
	var ms := [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	for turn in 40:
		for state in 3:
			for i in lights.size():
				lights[i].light_projector = shown[i] if state == 0 else null
			for n in parts:
				n.visible = state < 2
			for i in 16:
				await RenderingServer.frame_post_draw
				if i >= 6:
					ms[state].append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	for m in ms:
		m.sort()
	var with: float = ms[0][ms[0].size() / 2]
	var plain: float = ms[1][ms[1].size() / 2]
	var without: float = ms[2][ms[2].size() / 2]
	gut.p("BENCH seal room 1920x1080: gpu %.2f ms with %d fittings and seals and %d projectors, %.2f ms without: %.2f ms (the projectors %.2f)" % [with,
		parts.size(), lights.size(), without, with - without, with - plain])
	assert_lt(with - without, COST)
	RenderingServer.viewport_set_measure_render_time(rid, false)
	view.scaling_3d_scale = 1.0
	view.size = SIZE
	his.free()

## A cage lantern at the origin as a room hangs its flame, its bars thrown; a bare wall at WALL, a floor.
func _lantern() -> Lantern4:
	Look4.paint = 0.0
	for b in [[Vector4(WALL, -6, -3, -1), Vector4(WALL + 0.3, 6, 4, 1)], [Vector4(-3, -6, -2.3, -1), Vector4(WALL, 6, -2, 1)]]:
		var n := Loft4.new()
		n.build(Room4.box_loft("wall", "stone", b[0], b[1]))
		Look4.dress(n, "stone")
		stage.add_child(n)
	var light := RoomRig4.hang(Room4.Lit.new("flame", Vector3.ZERO, 0.0, WATTS, 1.0), 0)
	var fitting: Lantern4 = light.get_child(1)
	light.light_projector = fitting.shadows()
	stage.add_child(light)
	return fitting

## The room as main.gd stages it: its dressed lofts, its bodies, its rig, its seals.
func _room(room: Room4) -> void:
	for lo in Dressed4.lofts(room):
		if lo.drawn:
			var n := Loft4.new()
			n.build(lo)
			Look4.dress(n, lo.material)
			stage.add_child(n)
	for b in room.space().bodies:
		for lo in b.lofts:
			var n := Loft4.new()
			n.build(lo)
			Look4.dress(n, lo.material)
			stage.add_child(n)
			b.show(n)
	stage.add_child(RoomRig4.new(room))
	for n in room.inlays():
		stage.add_child(n)

func _shot(name: String) -> Image:
	for i in 8:
		await RenderingServer.frame_post_draw
	var img := view.get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name])
	return img

static func _mean(img: Image, box: Rect2) -> float:
	var r := Rect2i(box)
	var s := 0.0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			s += img.get_pixel(x, y).get_luminance()
	return s / maxi(1, r.get_area())

## CIE L* of a display colour.
static func _lightness(c: Color) -> float:
	var l := c.srgb_to_linear()
	var y := 0.2126729 * l.r + 0.7151522 * l.g + 0.072175 * l.b
	return 116.0 * (pow(y, 1.0 / 3.0) if y > 0.008856 else 7.787 * y + 16.0 / 116.0) - 16.0
