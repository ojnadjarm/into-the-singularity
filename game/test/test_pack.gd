extends GutTest
## Packs written by film/hall/export.py (film/hall/export.sh) load whole and fast.

func test_the_chamber_pack_holds_its_bodies() -> void:
	var p := Pack4.read("res://pack/chamber.glb")
	assert_not_null(p)
	var root: Pack4.Loft = p.loft("root")
	assert_eq(root.ws, PackedFloat32Array([0.0, 1.6, 3.2, 4.8, 6.5]))
	assert_eq(root.span, Vector2(-60, 60))
	assert_eq(root.keys.size(), 5)
	for lo in p.lofts:
		var n := lo.keys[0].size()
		for k in lo.keys:
			assert_eq(k.size(), n, lo.name)
		assert_eq(lo.uv.size(), n, lo.name)
		assert_eq(lo.tris.size() % 3, 0, lo.name)
		var top := 0
		for i in lo.tris:
			top = maxi(top, i)
		assert_lt(top, n + lo.pairs.size() / 2, lo.name)
	var t: Pack4.Tet = p.tets[0]
	assert_eq(t.name, "tesseract")
	assert_eq(t.tets.size(), t.hints.size() * 4)
	assert_eq(t.points.size(), t.w.size())
	var box := AABB(t.points[0], Vector3.ZERO)
	for q in t.points:
		box = box.expand(q)
	assert_almost_eq(box.position, Vector3(1.0, -6.5, 0.5), Vector3.ONE * 1e-5)
	assert_almost_eq(box.end, Vector3(2.0, -5.5, 1.5), Vector3.ONE * 1e-5)
	assert_almost_eq(Array(t.w).min(), -0.1, 1e-5)
	assert_almost_eq(Array(t.w).max(), 0.9, 1e-5)

func test_the_hall_pack_loads_in_under_5_s() -> void:
	var t0 := Time.get_ticks_msec()
	var p := Pack4.read("res://pack/hall.glb")
	var ms := Time.get_ticks_msec() - t0
	gut.p("hall pack: %d ms" % ms)
	assert_not_null(p)
	assert_lt(ms, 5000)
	var drawn := 0
	for lo in p.lofts:
		if lo.drawn and lo.far == 0.0:
			drawn += lo.tris.size() / 3
	assert_between(drawn, 1, 1000000, "drawn at any distance")

func test_the_hall_stone_comes_in_chunks_within_an_8_m_cell() -> void:
	var p := Pack4.read("res://pack/hall.glb")
	var n := 0
	for lo in p.lofts:
		if lo.name != "stone":
			continue
		n += 1
		var V := lo.keys[0]
		var box := AABB((V[lo.tris[0]] + V[lo.tris[1]] + V[lo.tris[2]]) / 3.0, Vector3.ZERO)
		for f in range(0, lo.tris.size(), 3):
			box = box.expand((V[lo.tris[f]] + V[lo.tris[f + 1]] + V[lo.tris[f + 2]]) / 3.0)
		assert_lt(box.size[box.get_longest_axis_index()], 8.001, "a stone chunk's face centres")
	assert_gt(n, 100)
