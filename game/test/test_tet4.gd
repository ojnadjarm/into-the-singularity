extends GutTest
## Tet4's instance data holds each tet's corners (the GPU reads them: test_tet_gpu.gd), its box the CPU cut at any slice.

func test_each_instance_carries_its_four_corners_and_the_box_holds_every_cut() -> void:
	var bx := CutRef.box(Vector3(-1, -1, -1), Vector3(1, 1, 1))
	var b := CutRef.loft([bx.V, bx.V], PackedFloat32Array([-1, 1]), bx.F, true)
	var body := Tet4.new()
	body.build(b.P, b.T)
	var mm := body.multimesh
	assert_eq(mm.instance_count, b.T.size() / 4)
	var buf := Tet4.instances(b.P, b.T)
	for j in [0, 17, mm.instance_count - 1]:
		for i in 4:
			var at: int = 16 * j + 4 * i
			assert_eq(Vector4(buf[at], buf[at + 1], buf[at + 2], buf[at + 3]), b.P[b.T[4 * j + i]])
	for sl in [CutRef.Slice.make(0.5), CutRef.Slice.make(0.2, 0.6, 1, Vector3(3, 0, 0)), CutRef.Slice.across(Vector4(1, 1, 1, 1) / 2.0, 0.5)]:
		Tet4.slice_at(sl)
		body._cut()
		for p in CutRef.cut(b, sl).V:
			assert_true(mm.custom_aabb.grow(1e-4).has_point(p), "%s" % p)
	Tet4.slice_at(CutRef.Slice.make())
	body.free()
