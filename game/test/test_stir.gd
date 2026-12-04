extends GutTest
## T2308: world motion: what a room is given is in its air, in sight, and costs no shadow.

func test_every_opted_room_is_given_motion_in_open_air() -> void:
	for id in Stirs.ROOMS:
		var room: Room4 = Hub.find("" if id == "chamber" else id)
		assert_not_null(room, id)
		var s := room.space()
		var items := Stir4.scatter(room, Stirs.ROOMS[id])
		assert_gt(items.size(), 0, "%s has motion" % id)
		for i in items:
			var at: Vector3 = i.get("at", i.get("from", Vector3.ZERO))
			if i.kind == "float":
				assert_false(s.solid(Vector4(at.x, at.y, at.z, room.start.w)), "%s: a fragment in stone" % id)
			if i.kind == "chain":
				assert_gt(i.length, 0.0, "%s: a chain has length" % id)
				assert_false(s.solid(Vector4(at.x, at.y, at.z - i.length - 1.9, room.start.w)), "%s: head room under a chain" % id)

func test_scatter_is_the_same_twice() -> void:
	var room: Room4 = Hub.find("seal")
	assert_eq(str(Stir4.scatter(room, Stirs.ROOMS.seal)), str(Stir4.scatter(room, Stirs.ROOMS.seal)))

func test_its_things_cast_no_shadow_and_take_no_script_time() -> void:
	var was := Look4.rendered
	Look4.rendered = true
	var stir := Stir4.new([{"kind": "float", "at": Vector3.ZERO, "size": Vector3.ONE, "w": 0.0, "reach": 1.0},
		{"kind": "chain", "at": Vector3(0, 0, 3), "length": 1.0, "w": 0.0, "reach": 1.0},
		{"kind": "grit", "from": Vector3.ZERO, "to": Vector3(1, 0, 0), "fall": 2.0, "w": 0.0, "reach": 1.0}])
	Look4.rendered = was
	assert_eq(stir.get_child_count(), 3)
	for c in stir.get_children():
		assert_eq((c as MultiMeshInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	assert_eq((stir.get_child(2) as MultiMeshInstance3D).multimesh.instance_count, Stir4.GRAINS)
	stir.free()

func test_the_oil_look_gets_none() -> void:
	var was := Look4.rendered
	Look4.rendered = false
	var stir := Stir4.new([{"kind": "float", "at": Vector3.ZERO, "size": Vector3.ONE, "w": 0.0, "reach": 1.0}])
	Look4.rendered = was
	assert_eq(stir.get_child_count(), 0)
	stir.free()
