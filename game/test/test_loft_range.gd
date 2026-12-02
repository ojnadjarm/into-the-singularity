extends GutTest
## Roots drawn by distance (T2180): a loft with a far is drawn out to it and fades past it; in the hall pack every root
## within 12 m of a bench view is drawn whole.

const NEAR := 12.0
## tools/hall_bench.gd's eyes (pack coordinates).
const EYES := [Vector3(9.0, -12.3, 0.5), Vector3(3.24, -8.5, -0.67), Vector3(0.02, -8.5, 1.53)]

func test_a_loft_with_a_far_fades_out_past_it_and_one_without_is_always_drawn() -> void:
	var lo := Room4.box_loft("near", "root", Vector4(0, 0, 0, -1), Vector4(1, 1, 1, 1))
	lo.far = 14.0
	var body := Loft4.new()
	body.build(lo)
	assert_eq(body.visibility_range_end, 14.0)
	assert_eq(body.visibility_range_end_margin, Loft4.FADE)
	assert_eq(body.visibility_range_fade_mode, GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF)
	var always := Loft4.new()
	always.build(Room4.box_loft("far", "root", Vector4(0, 0, 0, -1), Vector4(1, 1, 1, 1)))
	assert_eq(always.visibility_range_end, 0.0)
	body.free()
	always.free()

func test_every_root_within_12_m_of_a_view_is_drawn_whole() -> void:
	var p := Pack4.read("res://pack/hall.glb")
	var near := 0
	var ranged := 0
	for lo in p.lofts:
		if lo.name != "root":
			continue
		if lo.far > 0.0:
			ranged += 1
		var close := false
		for k in lo.keys.size():
			for v in Loft4.key(lo, k):
				for eye: Vector3 in EYES:
					close = close or v.distance_to(eye) < NEAR
		if not close:
			continue
		near += 1
		var body := Loft4.new()
		body.build(lo)
		var centre := body.mesh.get_aabb().get_center()
		for eye: Vector3 in EYES:
			if body.visibility_range_end > 0.0:
				# fully drawn, whichever side of the end Godot fades on
				assert_lt(eye.distance_to(centre) - _reach(lo, centre) - NEAR, body.visibility_range_end - Loft4.FADE + 1e-4, lo.name)
		body.free()
	gut.p("roots: %d chunks near a view, %d with a far" % [near, ranged])
	assert_gt(near, 0)
	assert_gt(ranged, 0)

## The farthest any of its points comes from c.
func _reach(lo: Pack4.Loft, c: Vector3) -> float:
	var r := 0.0
	for k in lo.keys.size():
		for v in Loft4.key(lo, k):
			r = maxf(r, v.distance_to(c))
	return r
