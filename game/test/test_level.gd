extends GutTest
## Port of the box facts of the pilot's test/lost.test.ts: the sealed place as air carved in Space4 (pilot y up); its rooms are solved by moves along w.

## The air boxes of src/lost/level.ts at his height: x0 x1 springing z0 z1 w0 w1 rise.
const BOXES := [
	[-2, 2, 5, 0, 5, 0, 2.4, 4.5], [-2, 2, 5, 4.6, 6, 1.5, 2.4, 4.5], [-2, 2, 5, 5.6, 8.5, 0, 2.4, 4.5],
	[-0.7, 0.7, 1.7, 7.7, 9.8, 0, 2.4, 1.1], [-1, 1, 2.3, 9, 11, 0, 6.2, 1.5],
	[-0.7, 0.7, 1.7, 10.2, 12.8, 5.2, 6.2, 1.1], [-2, 2, 5, 12, 17, 5, 6.2, 4.5], [-2, 2, 5, 15, 17, 3.2, 5.8, 4.5],
	[-0.7, 0.7, 1.7, 12, 15.8, 3.2, 4, 1.1],
	[-4.8, 0.1, 1.7, 12, 13.4, 3.2, 4, 1.1], [-7, -4, 5.2, 10, 13.8, 0.6, 7, 5.2], [-6.5, -4.5, 2.4, 13.4, 14.8, 0.6, 7, 1.6],
	[-7, -4, 5.2, 14.4, 26, 0.6, 7, 5.2],
	[-6.2, -4.8, 1.7, 25.2, 28, 5, 6.2, 1.1], [-6.5, -4.5, 2.3, 27.2, 29.2, 0, 6.2, 1.5], [-6.2, -4.8, 1.7, 28.4, 30.6, 0, 1, 1.1],
	[-7.5, -3.5, 5, 29.8, 33, 0, 2.4, 4.5], [-7.5, -3.5, 5, 32.6, 34, 1.5, 2.4, 4.5], [-7.5, -3.5, 5, 33.6, 37, 0, 2.4, 4.5],
	[-6.2, -4.8, 1.9, 36.2, 39.5, 0, 0.9, 1.1],
]
## Where he starts in each room: x, z, w.
const STARTS := [Vector3(0, 1.2, 0.5), Vector3(0, 9.6, 0.5), Vector3(0, 12.9, 5.6), Vector3(-4.2, 12.7, 3.6), Vector3(-5.5, 27.9, 5.6)]
const EXIT_Z := 38.3
const STEP := 0.25

var level: Space4
var everywhere: Dictionary

func before_all() -> void:
	level = Space4.new()
	for b in BOXES:
		level.add_air(Vector4(b[0], 0, b[3], b[5]), Vector4(b[1], b[2] + b[7], b[4], b[6]))
	everywhere = reach(STARTS[0])

func stands(p: Vector3) -> bool:
	return level.is_free(Vector4(p.x, 0, p.y, p.z), Vector3.UP)

func air(x: float, z: float, w: float) -> bool:
	return not level.solid(Vector4(x, 1, z, w))

## Every place he can stand that he can reach from `from` (x, z, w) in quarter steps; with fix_w he may not move along w.
func reach(from: Vector3, fix_w := false) -> Dictionary:
	var seen := {Vector3i((from / STEP).round()): true}
	var todo: Array[Vector3] = [from]
	while not todo.is_empty():
		var p: Vector3 = todo.pop_back()
		for ax in (2 if fix_w else 3):
			for s in [-STEP, STEP]:
				var q := p
				q[ax] += s
				var k := Vector3i((q / STEP).round())
				if seen.has(k) or not stands(q):
					continue
				seen[k] = true
				todo.append(q)
	return seen

static func has(places: Dictionary, ok: Callable) -> bool:
	for k in places:
		if ok.call(Vector3(k) * STEP):
			return true
	return false

func test_every_air_box_is_joined_to_the_rest_and_the_starts_are_free() -> void:
	for s in STARTS:
		assert_true(stands(s), "start %s is in rock" % s)
		assert_true(everywhere.has(Vector3i((s / STEP).round())), "start %s not reached" % s)
	for b in BOXES:
		assert_true(has(everywhere, func(p): return p.x > b[0] and p.x < b[1] and p.y > b[3] and p.y < b[4] and p.z > b[5] and p.z < b[6]),
			"nobody reaches box %s" % [b])

func test_room_1_the_wall_seals_the_cell_in_his_slice_and_ends_in_w() -> void:
	var s: Vector3 = STARTS[0]
	assert_false(air(0, 5.3, s.z), "the wall is rock in his slice")
	assert_true(air(0, 5.3, 2), "the same spot is air further along w")
	assert_false(has(reach(s, true), func(p): return p.y > 5.6), "no way past it without moving in w")
	assert_true(has(everywhere, func(p): return p.y > 5.6), "a way past it through w")

func test_room_2_at_w_3_the_cell_has_no_door() -> void:
	assert_false(has(reach(Vector3(0, 10, 3), true), func(p): return absf(p.x) > 1 or p.y > 11 or p.y < 9))

func test_room_3_the_same_x_z_on_another_w_is_another_room() -> void:
	var s: Vector3 = STARTS[2]
	var wb := 3.6
	assert_true(stands(s) and stands(Vector3(s.x, s.y, wb)), "he can stand on the spot on both w")
	assert_true(air(1.5, s.y, s.z) and not air(1.5, s.y, wb), "room A is wide here, room B is not")
	assert_true(air(-2.5, 12.7, wb) and not air(-2.5, 12.7, s.z), "the door west exists only on B")
	assert_false(has(reach(s, true), func(p): return p.x < -3), "no way to the hall on A")
	assert_false(stands(Vector3(s.x, s.y, 4.6)), "rock between the two on this spot")
	assert_true(has(everywhere, func(p): return p.x < -3), "a way round: slide elsewhere, come back")

func test_room_5_no_single_slice_holds_a_way_out_the_moves_together_do() -> void:
	var s: Vector3 = STARTS[4]
	for w in [0.5, 2.0, 5.6]:
		assert_false(has(reach(Vector3(s.x, 28.2, w), true), func(p): return p.y > EXIT_Z), "a way out at w %s alone" % w)
	assert_true(has(everywhere, func(p): return p.y > EXIT_Z), "the exit is reached from the first cell")
	assert_false(has(reach(STARTS[0], true), func(p): return p.y > 9), "and not without w")
