extends GutTest
## Loft4's CPU cut equals film/hall/pack.py's cut (test/fixtures/loft_cut.json, tools/loft_fixture.sh) within 1 mm.

const TOL := 1e-3

func test_the_cpu_cut_equals_the_python_fixture() -> void:
	var fix: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://test/fixtures/loft_cut.json"))
	var packs := {}
	var worst := 0.0
	for c in fix.cases:
		if not packs.has(c.pack):
			packs[c.pack] = Pack4.read(c.pack)
		var lo: Pack4.Loft = packs[c.pack].loft(c.loft)
		var v := Loft4.cut(lo, c.w)
		var at := "%s at w %s" % [c.loft, c.w]
		assert_eq(v.size(), int(c.count), at)
		if v.size() != int(c.count):
			continue
		for j in c.idx.size():
			var p: Array = c.pos[j]
			worst = maxf(worst, v[int(c.idx[j])].distance_to(Vector3(p[0], p[1], p[2])))
	gut.p("cpu cut: %d cases, worst %.6f m" % [fix.cases.size(), worst])
	assert_lt(worst, TOL)

func test_the_stack_holds_the_span_and_tapers_to_the_centroids() -> void:
	var lo: Pack4.Loft = Pack4.read("res://test/fixtures/loft_small.glb").loft("box")
	var s := Loft4.stack(lo)
	assert_eq(s.ws, PackedFloat32Array([-1.5, -1.0, 0.0, 1.0, 2.0, 3.0, 3.5]))
	assert_eq(s.key, PackedInt32Array([-1, 0, 0, 1, 2, 2, -2]))

func test_the_mesh_carries_each_vertex_and_pair_and_bounds_every_key() -> void:
	var lo: Pack4.Loft = Pack4.read("res://test/fixtures/loft_small.glb").loft("box")
	var body := Loft4.new()
	body.build(lo)
	var arrays := body.mesh.surface_get_arrays(0)
	var n := lo.keys[0].size()
	var m := lo.pairs.size() / 2
	var ab: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
	assert_eq(ab.size(), (n + m) * 2)
	assert_eq(Vector2(ab[2 * (n + 1)], ab[2 * (n + 1) + 1]), Vector2(lo.pairs[2], lo.pairs[3]))
	assert_eq(arrays[Mesh.ARRAY_INDEX], lo.tris)
	var box: AABB = body.mesh.custom_aabb
	for w in [-1.4, 0.5, 1.0, 1.7, 3.2]:
		for p in Loft4.cut(lo, w):
			assert_true(box.grow(1e-4).has_point(p), "w %s %s" % [w, p])
	body.free()
