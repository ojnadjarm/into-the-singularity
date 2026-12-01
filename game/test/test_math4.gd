extends GutTest
## Port of the pilot's test/math4.test.ts (float32 Vector4: tolerance 1e-5 for 1e-9).

const E := 1e-5
var seed := 7

func rnd() -> float:
	seed = (seed * 16807) % 2147483647
	return float(seed) / 2147483647.0 * 2.0 - 1.0

func rv() -> Vector4:
	return Vector4(rnd(), rnd(), rnd(), rnd())

func test_a_plane_rotation_keeps_lengths_and_angles() -> void:
	for i in 200:
		var uv := Math4.orthonormalize([rv(), rv()])
		var x := rv()
		var y := rv()
		var phi := rnd() * 7.0
		var rx := Math4.rotate_plane(x, uv[0], uv[1], phi)
		assert_almost_eq(rx.length(), x.length(), E)
		assert_almost_eq(rx.dot(Math4.rotate_plane(y, uv[0], uv[1], phi)), x.dot(y), E)

func test_a_plane_rotation_turns_u_into_v_and_fixes_the_other_two_directions() -> void:
	var b := Math4.orthonormalize([rv(), rv(), rv(), rv()])
	var r := Math4.rotate_plane(b[0], b[0], b[1], PI / 2.0)
	assert_almost_eq(r.dot(b[1]), 1.0, E)
	for fixed: Vector4 in [b[2], b[3]]:
		assert_almost_eq((Math4.rotate_plane(fixed, b[0], b[1], 1.3) - fixed).length(), 0.0, E)

func test_a_hypersphere_slice_is_a_ball_of_radius_sqrt_r2_minus_d2() -> void:
	var r := 1.3
	for d: float in [0.0, 0.4, 0.9, 1.29]:
		var rho := Math4.slice_radius(r, d)
		assert_almost_eq(rho, sqrt(r * r - d * d), E)
		for i in 50:
			var dir := Vector4(rnd(), rnd(), rnd(), 0.0).normalized()
			assert_almost_eq(Math4.sd_sphere(dir * rho + Vector4(0, 0, 0, d), r), 0.0, E)
	assert_eq(Math4.slice_radius(r, 1.3), 0.0)
	assert_eq(Math4.slice_radius(r, -2.0), 0.0)

func test_a_tilted_slice_of_a_hypersphere_is_still_a_ball() -> void:
	var b := Math4.orthonormalize([rv(), rv(), rv(), rv()])
	var d := 0.5
	var rho := Math4.slice_radius(1.3, d)
	for i in 50:
		var c := Vector3(rnd(), rnd(), rnd()).normalized()
		var p := b[3] * d + (b[0] * c.x + b[1] * c.y + b[2] * c.z) * rho
		assert_almost_eq(Math4.sd_sphere(p, 1.3), 0.0, E)

func test_box_distance_inside_negative_face_and_corner_exact() -> void:
	var h := Vector4(1, 1, 1, 1)
	assert_almost_eq(Math4.sd_box(Vector4.ZERO, h), -1.0, E)
	assert_almost_eq(Math4.sd_box(Vector4(3, 0, 0, 0), h), 2.0, E)
	assert_almost_eq(Math4.sd_box(Vector4(2, 2, 2, 2), h), 2.0, E)

func test_the_vault_is_sealed_in_its_slice_and_open_along_w() -> void:
	var h := Vector3(1.5, 1.25, 1.5)
	for i in 101:
		var dir := Vector4(rnd(), 0, rnd(), 0).normalized()
		var crossed := false
		var t := 0.0
		while t < 4.0:
			crossed = crossed or Math4.sd_vault(dir * t, h, 0.07, 1.0) < 0.0
			t += 0.01
		assert_true(crossed, "every level path out of the vault meets a wall")
	var w := 0.0
	while w <= 3.0:
		assert_true(Math4.sd_vault(Vector4(0, 0, 0, w), h, 0.07, 1.0) > 0.3, "the path along w is free")
		w += 0.01

func test_two_planes_in_4d_meet_in_exactly_one_point() -> void:
	var sheets: Array[Vector4] = [Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1), Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0)]
	assert_ne(Math4.det4(sheets), 0.0)
	var flat: Array[Vector4] = [Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1), Vector4(0, 0, 1, 1), Vector4(1, 0, 0, 0)]
	assert_eq(Math4.det4(flat), 0.0)
