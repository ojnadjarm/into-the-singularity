extends GutTest
## Port of film/test_slicer.py's Tesseract, StairCell and Deterministic tests on CutRef (float32 Vector4: 1e-5 for 1e-9).

const E := 1e-5

func tesseract() -> CutRef.Body:
	var b := CutRef.box(Vector3(-1, -1, -1), Vector3(1, 1, 1))
	return CutRef.loft([b.V, b.V], PackedFloat32Array([-1, 1]), b.F, true)

## A stair tread pointed in w: full width a at w 0, a line at w = +-h.
func tread(a := 2.0, b := 1.0, c := 0.5, h := 3.0) -> CutRef.Body:
	var bx := CutRef.box(Vector3.ZERO, Vector3(a, b, c))
	var thin := PackedVector3Array()
	for p in bx.V:
		thin.append(Vector3(a / 2.0, p.y, p.z))
	return CutRef.loft([thin, bx.V, thin], PackedFloat32Array([-h, 0, h]), bx.F)

func test_straight_cut_is_the_cube() -> void:
	for w in [-0.9, 0.0, 0.37]:
		var c := CutRef.cut(tesseract(), CutRef.Slice.make(w))
		assert_almost_eq(CutRef.volume(c.V, c.F), 8.0, E, "w %s" % w)
		assert_true(CutRef.closed(c.V, c.F), "w %s closed" % w)
		var top := 0.0
		var corners := 0
		for p in c.V:
			var q: Vector3 = p.abs()
			top = maxf(top, q[q.max_axis_index()])
			corners += int((q - Vector3.ONE).abs()[(q - Vector3.ONE).abs().max_axis_index()] < E)
		assert_almost_eq(top, 1.0, E)
		assert_eq(corners, 8, "w %s corners" % w)

func test_outside_is_empty() -> void:
	assert_eq(CutRef.cut(tesseract(), CutRef.Slice.make(1.5)).F.size(), 0)

func test_turned_cut_is_the_known_prism() -> void:
	# turned by a in x-w about the centre: x runs to 1/cos(a) while it stays inside |w| <= 1
	var a := 0.3
	var c := CutRef.cut(tesseract(), CutRef.Slice.make(0.0, a))
	assert_true(CutRef.closed(c.V, c.F))
	assert_almost_eq(CutRef.volume(c.V, c.F), 8.0 / cos(a), E)
	var xmax := -INF
	for p in c.V:
		xmax = maxf(xmax, p.x)
	assert_almost_eq(xmax, 1.0 / cos(a), E)

func test_diagonal_cut_is_the_octahedron() -> void:
	var c := CutRef.cut(tesseract(), CutRef.Slice.across(Vector4(1, 1, 1, 1) / 2.0))
	assert_true(CutRef.closed(c.V, c.F))
	assert_almost_eq(absf(CutRef.volume(c.V, c.F)), 32.0 / 3.0, E)
	var seen := {}
	var far := 0.0
	for p in c.V:
		seen[Vector3i((p * 1e5).round())] = p.length()
		far = maxf(far, p.length())
	assert_eq(seen.values().filter(func(r): return absf(r - 2.0) < E).size(), 6)
	assert_lt(far, 2.0 + E)

func test_tread_narrows_to_a_line() -> void:
	for wv in [[0.0, 2.0], [1.5, 1.0], [-2.25, 0.5], [2.999, 2.0 / 3000]]:
		var c := CutRef.cut(tread(), CutRef.Slice.make(wv[0]))
		var at := "w %s" % wv[0]
		assert_true(CutRef.closed(c.V, c.F), at)
		assert_almost_eq(CutRef.volume(c.V, c.F), wv[1] * 1.0 * 0.5, E, at)
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for p in c.V:
			lo = lo.min(p)
			hi = hi.max(p)
		assert_almost_eq(hi.x - lo.x, float(wv[1]), E, at)
		assert_almost_eq(hi.y - lo.y, 1.0, E, at)
		assert_almost_eq(hi.z - lo.z, 0.5, E, at)

func test_gone_past_its_point() -> void:
	assert_eq(CutRef.cut(tread(), CutRef.Slice.make(3.2)).F.size(), 0)

func test_same_cut_twice_is_byte_equal() -> void:
	var a := CutRef.cut(tread(), CutRef.Slice.make(0.7, 0.2))
	var b := CutRef.cut(tread(), CutRef.Slice.make(0.7, 0.2))
	assert_eq(var_to_bytes(a.V), var_to_bytes(b.V))
	assert_eq(var_to_bytes(a.F), var_to_bytes(b.F))
