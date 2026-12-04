extends GutTest
## T2309: what drifts in a room is dust on the fall: the same seed gives the same specks (the same frame), a mood's count
## by the tier; a beam leans across its way toward the great hole, more the deeper the walk.

func test_the_same_seed_gives_the_same_specks() -> void:
	var a := FallDust.specks(64).surface_get_arrays(0)
	var b := FallDust.specks(64).surface_get_arrays(0)
	assert_eq(a[Mesh.ARRAY_VERTEX], b[Mesh.ARRAY_VERTEX])
	assert_eq(a[Mesh.ARRAY_INDEX], b[Mesh.ARRAY_INDEX])

func test_a_room_s_motes_are_dust_on_the_fall_its_count_by_the_tier() -> void:
	var was := LensPass.tier
	LensPass.tier = "medium"
	var m := Mood4.of("raft")
	var d := Mood4.motes(m)
	assert_eq((d.mesh.surface_get_material(0) as ShaderMaterial).shader, FallDust.SHADER)
	assert_eq(d.mesh.surface_get_array_len(0), 4 * int(m.motes.n) * 3)
	d.free()
	LensPass.tier = was

func test_a_beam_leans_across_its_way_toward_the_hole_more_the_deeper() -> void:
	var stage := Node3D.new()
	var rig := Node3D.new()
	stage.add_child(rig)
	var spot := SpotLight3D.new()
	spot.basis = Basis(Vector3.RIGHT, -PI / 2.0)
	spot.add_child(Light4.new(0.0, 40.0, 1.8))
	rig.add_child(spot)
	add_child_autofree(stage)
	var a := AnaLight.at(spot, 6.0)
	var had := Fall4.now.duplicate()
	var depth := Fall4.depth
	Fall4.now = [Vector4(1, 1, 0, 0.1)] as Array[Vector4]
	Fall4.depth = 0.0
	var start := a.bend()
	Fall4.depth = 1.0
	var end := a.bend()
	assert_almost_eq(end.dot(Vector3.DOWN), 0.0, 1e-6, "across its way")
	assert_gt(end.dot(Vector3.RIGHT), 0.0, "toward the hole")
	assert_gt(end.length(), start.length(), "more the deeper")
	Fall4.now = had
	Fall4.depth = depth
