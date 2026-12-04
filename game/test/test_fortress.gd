extends GutTest
## The fortress about a room (T2318, Fortress4): its placings drawn from the book, each on its own w, none casting a shadow.

func test_a_room_has_its_fortress() -> void:
	var f := Fortress4.new("raft")
	add_child_autofree(f)
	var ps := Fortress4.placings("raft")
	assert_gt(ps.size(), 20, "the book places the raft's")
	assert_gte(f.get_child_count(), ps.size(), "a body a placing at least")
	var shifts := {}
	for n: GeometryInstance3D in f.get_children():
		assert_eq(n.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		assert_gt(n.visibility_range_end, 0.0, "none drawn past its range")
		shifts[n.get_instance_shader_parameter("shift")] = true
	assert_gt(shifts.size(), 10, "each placing on its own w")

func test_no_room_no_fortress() -> void:
	var f := Fortress4.new("nowhere")
	add_child_autofree(f)
	assert_eq(f.get_child_count(), 0)

func test_past_its_span_it_is_not_drawn() -> void:
	var f := Fortress4.new("raft")
	add_child_autofree(f)
	var was := Loft4.w
	var n: Loft4 = f.get_child(0)
	var shift: float = n.get_instance_shader_parameter("shift")
	Loft4.w = shift
	n.fit()
	assert_true(n.visible, "there on its own w")
	Loft4.w = shift + n.ends.y + 1.0
	n.fit()
	assert_false(n.visible, "gone past its span")
	Loft4.w = was
