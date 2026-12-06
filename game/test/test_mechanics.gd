extends GutTest
## M1 (T2152): the mechanic frame (port of the pilot's demos pattern): the registry, each mechanic's room and its bot path, the slide's floor cue.

const IDS := ["slide", "up", "hold", "sow", "overturn", "blink", "twist", "hood", "seal", "moths", "spell"]
const INTENT := ["strafe", "fwd", "slide", "yaw", "pitch", "turn", "use", "alt", "lamp", "blink", "cast"]

func test_the_registry_lists_its_mechanics_in_order_each_found_by_its_id() -> void:
	var ids := Mechanic4.all().map(func(m: Mechanic4) -> String: return m.id)
	assert_eq(ids, IDS)
	for m in Mechanic4.all():
		assert_eq(Mechanic4.find(m.id).id, m.id)
		assert_true(m.name != "" and m.does != "", m.id)
		assert_gt(m.verbs.size(), 0, "%s reads no verb" % m.id)
		for v in m.verbs:
			assert_has(INTENT, v, "%s reads %s, not an Intent field" % [m.id, v])
	assert_null(Mechanic4.find("nope"))
	assert_null(Mechanic4.find(""))

func test_each_mechanic_s_room_path_ends_out_within_30_s_never_in_rock() -> void:
	for m in Mechanic4.all():
		var room: Room4 = load(m.room).new()
		assert_eq(room.mechanic, m.id, "%s's room is %s's" % [m.id, room.mechanic])
		assert_lte(room.ticks(), 30 * Walker4.HZ, "%s: path %d ticks" % [m.id, room.ticks()])
		var s := room.space()
		var w := room.play(room.path, func(v: Walker4) -> void: assert_true(s.is_free(v.feet, v.up), "%s: in rock at %s" % [m.id, v.feet]))
		assert_true(room.out(w), "%s: not out, at %s up %s" % [m.id, w.feet, w.up])

func test_the_slide_room_is_not_out_without_its_slides() -> void:
	var room: Room4 = load(Mechanic4.find("slide").room).new()
	var path := room.path.map(func(p: Array) -> Array: return [p[0].merged({"slide": 0.0}, true), p[1]])
	assert_false(room.out(room.play(path)))

func test_the_up_room_is_not_out_without_the_turn() -> void:
	var room: Room4 = load(Mechanic4.find("up").room).new()
	var w := room.walker()
	w.turns = []
	assert_false(room.out(room.play(room.path, Callable(), w)), "out without turning his up")

func test_the_slide_cue_equals_slide_room_at_20_places() -> void:
	var room: Room4 = load(Mechanic4.find("slide").room).new()
	var s := room.space()
	var cue: Slide4 = Mechanic4.find("slide")
	var seen := {}
	var places := [0]
	var every := room.ticks() / 20
	var t := [0]
	room.play(room.path, func(w: Walker4) -> void:
		t[0] += 1
		if t[0] % every != 0 or places[0] >= 20:
			return
		places[0] += 1
		cue.step(w, Intent.new())
		assert_gt(cue.marks.size(), 0, "no mark at %s" % w.feet)
		assert_eq(cue.marks[0][0], w.feet, "the first mark is not under his feet")
		for mk in cue.marks:
			assert_eq(mk[1], s.slide_room(mk[0], w.up), "the cue at %s" % mk[0])
		seen[cue.marks[0][1]] = true)
	assert_eq(places[0], 20)
	assert_gt(seen.size(), 3, "the cue hardly changed along the route: %s" % [seen.keys()])

func test_the_cue_s_bars_grow_with_the_room_up_to_a_cap() -> void:
	assert_eq(Slide4.bar(Vector2.ZERO), Vector2.ZERO)
	assert_lt(Slide4.bar(Vector2(0.5, 0)).x, Slide4.bar(Vector2(1.0, 0)).x)
	assert_eq(Slide4.bar(Vector2(INF, INF)), Slide4.bar(Vector2(Slide4.CAP, Slide4.CAP)))
