extends GutTest
## T2319: the detail layer: what a room is given stands on its floor beside the walk, clear of stone and of its mechanics, and costs no shadow.

func _rooms() -> Array:
	var out: Array = [Hub.find("")]
	out.append_array(Hub.rooms())
	return out

func test_every_room_is_dressed_beside_the_walk() -> void:
	for room: Room4 in _rooms():
		var id := "chamber" if room.id == "" else room.id
		var s := room.space()
		var barred := Sites4.mechanics(s)
		var route := Dress4.route(room)
		var p := Dress4.of(room)
		assert_gt(p.props.size(), 30, "%s is dressed" % id)
		var in_stone := 0
		var on_walk := 0
		var in_works := 0
		for i in p.props:
			var site: String = Props4.KINDS[i.kind].site
			var at: Vector3 = i.at.origin
			var up: Vector3 = i.at.basis.z.normalized()
			var out: Vector3 = i.at.basis.y.normalized()
			if site in ["foot", "corner", "ledge"]:
				var q: Vector3 = at + up * 0.3 + out * 0.1 + (i.at.basis.x.normalized() * 0.1 if site == "corner" else Vector3.ZERO)
				if s.solid(Vector4(q.x, q.y, q.z, i.w)):
					in_stone += 1
					gut.p("%s %s %s w=%s" % [id, i.kind, at, i.w])
			if site in ["foot", "corner", "wall"] or (site == "floor" and i.kind in Dress4.STANDING):
				for r in route:
					if absf(r[3] - i.w) < Dress4.APART_W and Vector3(r[0], r[1], r[2]).distance_to(at) < Sites4.WALK:
						on_walk += 1
						break
			if site != "air":
				for b: AABB in barred:
					if b.has_point(at):
						in_works += 1
						gut.p("%s %s %s in %s" % [id, i.kind, at, b])
						break
		assert_eq(in_stone, 0, "%s: things in stone" % id)
		assert_eq(on_walk, 0, "%s: things on the walk" % id)
		assert_eq(in_works, 0, "%s: things in a mechanic" % id)

func test_what_may_lie_on_the_walk_keeps_the_relief_cap() -> void:
	for kind in ["pebbles", "straw"]:
		for m: Props4.Made in Props4.of(kind):
			assert_lte(m.tall, 0.04, kind)

func test_nothing_stands_over_the_top() -> void:
	for kind in Props4.KINDS:
		for m: Props4.Made in Props4.of(kind):
			assert_lte(m.tall, Props4.TOP + 0.01, kind)

func test_a_plan_is_the_same_twice() -> void:
	var room: Room4 = Hub.find("moths")
	var plans: Array = []
	for k in 2:
		var s := room.space()
		var route := Dress4.route(room)
		plans.append(str(Dress4.plan(Sites4.find(s, route, Sites4.mechanics(s)), Dressing.of("moths"), route, 7).props))
	assert_eq(plans[0], plans[1])

func test_its_things_cast_no_shadow() -> void:
	var was := Look4.rendered
	Look4.rendered = true
	var dress := Dress4.new(Dress4.of(Hub.find("moths")))
	Look4.rendered = was
	assert_gt(dress.get_child_count(), 0)
	for c in dress.get_children():
		assert_eq((c as MultiMeshInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		assert_gt((c as MultiMeshInstance3D).visibility_range_end, 0.0, "drawn by distance")
	dress.free()

func test_the_oil_look_gets_none() -> void:
	var was := Look4.rendered
	Look4.rendered = false
	var dress := Dress4.new(Dress4.of(Hub.find("moths")))
	Look4.rendered = was
	assert_eq(dress.get_child_count(), 0)
	dress.free()

func test_the_routes_on_file_are_the_rooms_walks() -> void:
	var room: Room4 = Hub.find("bar")
	assert_eq(str(JSON.parse_string(JSON.stringify(Routes.walk(room)))), str(Dress4.route(room)))
