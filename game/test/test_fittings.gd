extends GutTest
## T2362: the Overturn wheel as a built fitting, and hung cloth.

func test_the_wheel_is_built_within_its_reach_and_keeps_its_axle() -> void:
	var c := Fittings.wheel()
	assert_gt(c.v.size() / 3, 3000, "a built wheel, not a primitive")
	var far := 0.0
	for p in c.v:
		far = maxf(far, Vector2(p.x, p.y).length())
	assert_almost_eq(far, 0.625, 0.02, "its grips end past the 0.45 m rim")
	var kinds := {}
	for uv in c.uv:
		kinds[uv.x] = true
	assert_true(kinds.has(Clay.MATTE) and kinds.has(Clay.IRON), "oak and iron")

func test_a_drawn_wheel_turns_and_its_mount_stays() -> void:
	var wh := Wheel4.Wheel.new(Vector3(3, 1.6, 1.4), Vector3(0, 1, 0), Wheel4.Turned.new(Vector4.ZERO, 0))
	var nodes := Wheel4.draw(wh)
	assert_eq(nodes.size(), 2, "the wheel and its mount")
	var mount: Node3D = nodes[1]
	var was := mount.basis
	wh.spin(PI / 2.0)
	assert_eq(mount.basis, was, "the mount stays")
	assert_almost_eq(wh.node.basis.y.dot(wh.axle), 1.0, 1e-5, "the wheel turns about its axle")
	for n in nodes:
		n.free()

func test_hung_cloth_faces_out_from_its_wall_and_ends_in_a_tip() -> void:
	var c := Clay.new(3)
	c.cloth(-0.2, 0.2, 2.0, 1.0, 0.05, func(_t: float, _u: float) -> Color: return Color.WHITE)
	var low := INF
	var wide_low := 0.0
	for i in c.v.size():
		assert_gt(c.n[i].y, 0.0, "a normal out from the wall")
		low = minf(low, c.v[i].z)
	for p in c.v:
		if p.z < low + 0.03:
			wide_low = maxf(wide_low, absf(p.x))
	assert_almost_eq(low, 1.0, 0.08, "it hangs its length")
	assert_lt(wide_low, 0.2, "torn to a tip")
