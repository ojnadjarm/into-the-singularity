extends GutTest
## M2 (T2158): his lamp finds the dust of what lies beside the cut, within its reach along w (Lamp4).

## The chamber's lower half of the climbed flight: whole on w 0.85..2.0 (pack/chamber.glb).
const LOWER := Vector2(0.85, 2.0)

var pack: Pack4

func before_all() -> void:
	pack = Pack4.read("res://pack/chamber.glb")

func after_each() -> void:
	Loft4.slice_at(0.0)

func _loft(name: String) -> Pack4.Loft:
	for lo in pack.lofts:
		if lo.name == name:
			return lo
	return null

## A lamp under a light at w with energy, and the lower flight's dust body.
func _lamp(w: float, energy: float) -> Array:
	var light := OmniLight3D.new()
	var lamp := Lamp4.new(w, energy)
	light.add_child(lamp)
	var body := Loft4.new()
	body.build(_loft("lower"))
	var dust := lamp.dust_of(_loft("lower"), body)
	add_child_autofree(light)
	add_child_autofree(body)
	add_child_autofree(dust)
	return [light, lamp, dust]

# ported: film/hall/path/rules.py dust()
func test_dust_is_whole_in_the_span_and_none_past_the_reach() -> void:
	for w in [0.85, 1.4, 2.0]:
		assert_almost_eq(Lamp4.dust(LOWER, w, 0.3), 1.0, 1e-6, "in the span at %s" % w)
	assert_almost_eq(Lamp4.dust(LOWER, 0.7, 0.3), 0.5, 1e-6)
	assert_almost_eq(Lamp4.dust(LOWER, 2.15, 0.3), 0.5, 1e-6)
	for w in [0.55, 0.0, -3.0, 2.3, 5.0]:
		assert_almost_eq(Lamp4.dust(LOWER, w, 0.3), 0.0, 1e-6, "past the reach at %s" % w)
	assert_gt(Lamp4.dust(LOWER, 0.8, 0.3), Lamp4.dust(LOWER, 0.6, 0.3))

# ported: ghost.test.ts, the ghost beside him is his slice after the slide there
func test_the_dust_beside_the_cut_is_what_a_slide_to_it_shows() -> void:
	var lo := _loft("lower")
	assert_eq(Loft4.cut(lo, 0.7).size(), 0, "not in his cut at 0.7")
	var seen := Loft4.cut(lo, Lamp4.cut_w(lo.span, 0.7))
	assert_gt(seen.size(), 0)
	assert_eq(seen, Loft4.cut(lo, lo.span.x), "kata of it: its first whole w")
	assert_eq(Loft4.cut(lo, Lamp4.cut_w(lo.span, 2.2)), Loft4.cut(lo, lo.span.y), "ana of it: its last")
	assert_eq(Lamp4.cut_w(lo.span, 1.3), 1.3)

# ported: ghost.test.ts, the far ones off: only what lies within the reach shows, either side
func test_only_what_lies_beside_within_the_reach_shows() -> void:
	var l: Array = _lamp(0.0, 2.0)
	var dust: MeshInstance3D = l[2]
	for at in [[0.0, false], [0.7, true], [1.4, false], [2.15, true], [2.5, false]]:
		Loft4.slice_at(at[0])
		l[1].w = at[0]
		l[1]._process(0.0)
		assert_eq(dust.visible, at[1], "dust at w %s" % at[0])

func test_a_loft_whole_at_every_w_has_no_dust() -> void:
	var lamp: Lamp4 = autofree(Lamp4.new())
	var body: Loft4 = autofree(Loft4.new())
	body.build(_loft("landing"))
	assert_null(lamp.dust_of(_loft("landing"), body))

func test_the_dust_is_cut_as_its_loft_and_lit_by_the_lamp() -> void:
	var l: Array = _lamp(0.7, 2.0)
	var dust: MeshInstance3D = l[2]
	var mat: ShaderMaterial = dust.material_override
	assert_eq(mat.shader, Lamp4.DUST)
	assert_eq(mat.get_shader_parameter("span"), LOWER)
	assert_eq(mat.get_shader_parameter("n_stack"), 2)
	assert_eq(dust.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	Loft4.slice_at(0.7)
	l[1]._process(0.0)
	var c: Color = l[0].light_color.srgb_to_linear()
	assert_almost_eq(mat.get_shader_parameter("light"), Vector3(c.r, c.g, c.b) * 2.0, Vector3.ONE * 1e-5)
	assert_almost_eq(mat.get_shader_parameter("amount"), 0.5, 1e-5)
	assert_eq(mat.get_shader_parameter("lamp_at"), l[0].global_position)

func test_a_lamp_beside_him_in_w_is_dim_in_his_cut_and_its_dust_too() -> void:
	var l: Array = _lamp(0.7, 2.0)
	var mat: ShaderMaterial = l[2].material_override
	Loft4.slice_at(0.55)
	l[1]._process(0.0)
	assert_almost_eq(l[0].light_energy, 2.0 * 0.75, 1e-5)
	var c: Color = l[0].light_color.srgb_to_linear()
	assert_almost_eq(mat.get_shader_parameter("light"), Vector3(c.r, c.g, c.b) * 1.5, Vector3.ONE * 1e-5)
	assert_almost_eq(mat.get_shader_parameter("amount"), 0.5, 1e-5)

func test_the_lamp_off_shows_no_light_and_no_dust() -> void:
	var l: Array = _lamp(0.7, 2.0)
	Loft4.slice_at(0.7)
	l[1]._process(0.0)
	assert_true(l[2].visible)
	l[1].on = false
	l[1]._process(0.0)
	assert_false(l[0].visible)
	assert_false(l[2].visible)
	l[1].on = true
	l[1]._process(0.0)
	assert_true(l[0].visible)
	assert_true(l[2].visible)

func test_his_lamp_is_a_lamp4() -> void:
	var lamp: OmniLight3D = autofree(Look4.lamp(0.4))
	assert_true(lamp.get_child(0) is Lamp4)

# M2b (T2162): the dust draws the flight's shape: its edges, its treads, its nosings brightest.

## The cut where lo is first whole.
func _whole(lo: Pack4.Loft) -> PackedVector3Array:
	return Loft4.cut(lo, lo.span.x if lo.span.x > -Lamp4.ALL else lo.span.y)

## Triangle t's corner k.
func _at(c: PackedVector3Array, lo: Pack4.Loft, t: int, k: int) -> Vector3:
	return c[lo.tris[3 * t + k]]

func test_a_flights_up_and_climb_come_from_its_steps() -> void:
	for at in [["lower", Vector3(0, 0, 1), Vector3(-1, 0, 0)], ["side", Vector3(0, 1, 0), Vector3(-1, 0, 0)],
			["hung", Vector3(0, 0, -1), Vector3(1, 0, 0)]]:
		var lo := _loft(at[0])
		var f := Lamp4.flight(_whole(lo), lo.tris)
		assert_eq(f.size(), 2, at[0])
		if f.size() == 2:
			assert_almost_eq(f[0], at[1], Vector3.ONE * 1e-6, "%s up" % at[0])
			assert_almost_eq(f[1], at[2], Vector3.ONE * 1e-6, "%s climb" % at[0])
	var door := _loft("door")
	assert_eq(Lamp4.flight(_whole(door), door.tris), [], "one box is no flight")

func test_the_dust_marks_a_boxs_edges_never_a_faces_diagonal() -> void:
	for name in ["lower", "door"]:
		var lo := _loft(name)
		var c := _whole(lo)
		var marks := Lamp4.marks(c, lo.tris)
		assert_eq(marks.size(), lo.tris.size() / 3)
		for t in marks.size():
			var longest := 0
			for k in 3:
				var e := _at(c, lo, t, (k + 1) % 3).distance_to(_at(c, lo, t, (k + 2) % 3))
				if e > _at(c, lo, t, (longest + 1) % 3).distance_to(_at(c, lo, t, (longest + 2) % 3)):
					longest = k
			for k in 3:
				var level := (marks[t] >> (2 * k)) & 3
				if k == longest:
					assert_eq(level, 0, "%s t%d: the diagonal is no edge" % [name, t])
				else:
					assert_gt(level, 0, "%s t%d edge %d" % [name, t, k])

func test_the_nosings_are_each_steps_top_front_edge() -> void:
	for name in ["lower", "side", "hung"]:
		var lo := _loft(name)
		var c := _whole(lo)
		var f := Lamp4.flight(c, lo.tris)
		var marks := Lamp4.marks(c, lo.tris)
		var n := 0
		for t in marks.size():
			for k in 3:
				if (marks[t] >> (2 * k)) & 3 != Lamp4.NOSING:
					continue
				n += 1
				# the step's box: the 12 triangles t is one of
				var top := -INF
				var front := -INF
				for v in range(36 * (t / 12), 36 * (t / 12 + 1)):
					top = maxf(top, c[lo.tris[v]].dot(f[0]))
					front = maxf(front, -c[lo.tris[v]].dot(f[1]))
				for e in [(k + 1) % 3, (k + 2) % 3]:
					assert_almost_eq(_at(c, lo, t, e).dot(f[0]), top, 1e-4, "%s t%d on top" % [name, t])
					assert_almost_eq(-_at(c, lo, t, e).dot(f[1]), front, 1e-4, "%s t%d in front" % [name, t])
		# one a step, on its tread and on its riser
		assert_eq(n, 2 * lo.tris.size() / 36, name)

func test_the_treads_are_the_faces_that_look_up() -> void:
	var lo := _loft("hung")
	var c := _whole(lo)
	var up: Vector3 = Lamp4.flight(c, lo.tris)[0]
	var marks := Lamp4.marks(c, lo.tris)
	var n := 0
	for t in marks.size():
		var nrm := (_at(c, lo, t, 1) - _at(c, lo, t, 0)).cross(_at(c, lo, t, 2) - _at(c, lo, t, 0)).normalized()
		assert_eq(marks[t] & Lamp4.TREAD != 0, nrm.dot(up) > 0.9, "t%d" % t)
		if marks[t] & Lamp4.TREAD:
			n += 1
	assert_eq(n, 2 * lo.tris.size() / 36)

func test_the_dust_mesh_carries_each_corner_and_its_triangles_marks() -> void:
	var l: Array = _lamp(0.7, 2.0)
	var dust: MeshInstance3D = l[2]
	var a := dust.mesh.surface_get_arrays(0)
	var lo := _loft("lower")
	var marks := Lamp4.marks(_whole(lo), lo.tris)
	var corner: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
	assert_eq(corner.size(), 4 * lo.tris.size())
	for v in [0, 1, 2, 3 * 37 + 1]:
		assert_eq(corner[4 * v + v % 3], 1.0, "corner %d" % v)
		assert_eq(int(corner[4 * v + 3]), marks[v / 3], "marks %d" % v)
