extends GutTest
## Port of the frame tests of the pilot's test/camera.test.ts (float32 Vector4: tolerance 1e-5 for 1e-9).

const E := 1e-5

func test_the_slice_frame_stays_orthonormal_through_many_turns_and_lifts() -> void:
	var s := Slice4.new()
	for i in 5000:
		s.lift = (sin(i * 0.37) + 1.0) / 2.0
		s.yaw(sin(i) * 0.2)
		s.look(cos(i * 1.7) * 0.1)
	var b := s.basis()
	for i in 4:
		for j in 4:
			assert_almost_eq(b[i].dot(b[j]), 1.0 if i == j else 0.0, E)

func test_fully_lifted_a_side_step_is_a_step_along_w_only() -> void:
	var s := Slice4.new()
	s.lift = 1.0
	s.move(1.0, 0.0)
	assert_almost_eq(s.pos.w, 1.0, E)
	assert_almost_eq(s.pos.x, 0.0, E)
	assert_almost_eq(s.pos.length(), Vector2(1.0, Slice4.EYE).length(), E)

func test_level_returns_to_a_slice_with_no_w() -> void:
	var s := Slice4.new()
	s.lift = 0.8
	s.yaw(1.1)
	s.level()
	var b := s.basis()
	assert_almost_eq(b[0].w, 0.0, E)
	assert_almost_eq(b[2].w, 0.0, E)
	assert_almost_eq(b[3].w, 1.0, E)
