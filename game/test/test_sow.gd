extends GutTest
## M9 (T2171): Sow: a seed planted in a soil bed is a tree along w, not along time: nothing kata of where he plants it,
## a sprout at his w, waist-high at +1, boughs to climb at +2, a roof at +3.

const BED := preload("res://rooms/bed.gd")
const E := 1e-6
## The test bed: its tree's base at ORIGIN, planted at W0.
const ORIGIN := Vector3(5.0, 0.0, 0.0)
const W0 := 0.7

var space: Space4
var bed: Sow4.Bed

func before_each() -> void:
	space = Space4.new()
	space.add_slab(Vector3(-20, -20, -1), Vector3(20, 20, 0))
	bed = Sow4.bed(ORIGIN, AABB(ORIGIN + Vector3(-0.6, -0.6, 0), Vector3(1.2, 1.2, 0.14)))
	space.beds.append(bed)

## The drawn tree's top over its base, cut at w (-INF where nothing is cut).
func _top(w: float) -> float:
	var top := -INF
	for lo in bed.tree.lofts:
		for p in bed.tree.cut(lo, w):
			top = maxf(top, p.z - ORIGIN.z)
	return top

func test_the_cut_s_height_over_the_bed_at_minus_0_5_0_1_2_3() -> void:
	bed.plant(space, W0)
	assert_eq(_top(W0 - 0.5), -INF, "kata of it: nothing")
	var h := [_top(W0), _top(W0 + 1.0), _top(W0 + 2.0), _top(W0 + 3.0)]
	gut.p("sow: tree height %.2f %.2f %.2f %.2f m at +0 +1 +2 +3" % h)
	assert_between(h[0], 0.1, 0.5, "a sprout at +0")
	assert_between(h[1], 0.8, 1.3, "waist-high at +1")
	assert_between(h[2], 3.0, 3.8, "boughs to 3 m at +2")
	assert_gt(h[3], 4.3, "a roof at +3")
	assert_eq(_top(W0 + Sow4.LAST + 0.1), -INF, "past its span: nothing")

func test_he_stands_only_on_whole_boughs() -> void:
	bed.plant(space, W0)
	var up := Vector3(0, 0, 1)
	assert_eq(bed.boughs.size(), 10)
	for i in bed.boughs.size():
		var b: Space4.Box = bed.boughs[i]
		assert_almost_eq(b.hi.z, 0.3 * (i + 1), 1e-4, "bough %d: a step a riser up" % i)
		var at := Vector3((b.lo.x + b.hi.x) / 2.0, Sow4.WALK, b.hi.z)
		assert_lt(space.ground(Vector4(at.x, at.y, at.z, W0 + Sow4.WHOLE - 0.05), up), b.hi.z - 0.01, "bough %d not whole yet: no footing" % i)
		assert_almost_eq(space.ground(Vector4(at.x, at.y, at.z, W0 + Sow4.WHOLE + 0.05), up), b.hi.z, E, "bough %d whole: footing" % i)
		assert_almost_eq(space.ground(Vector4(at.x, at.y, at.z, W0 + Sow4.LAST - 0.05), up), b.hi.z, E, "bough %d at the roof" % i)
		# the drawn bough's top over his walk equals its footing
		var top := -INF
		for p in bed.tree.cut(bed.tree.lofts[0], W0 + Sow4.WHOLE + 0.05):
			if absf(p.x - at.x) < 0.08 and absf(p.y - at.y) < 0.2:
				top = maxf(top, p.z)
		assert_almost_eq(top, b.hi.z, 0.04, "bough %d drawn where he stands" % i)

func test_planted_at_w_0_the_path_ends_out_planted_at_w_2_it_does_not() -> void:
	var room: Room4 = BED.new()
	var s := room.space()
	var w := room.play(room.path, func(v: Walker4) -> void: assert_true(s.is_free(v.feet, v.up), "in rock at %s" % v.feet))
	assert_true(room.out(w), "not out, at %s" % w.feet)
	assert_eq(w.fell, 0)
	assert_true(room.bed.planted)
	assert_almost_eq(room.bed.at(), 0.0, E, "planted at w 0")
	# the same path with the slide before the plant: it plants at w 2
	var late := room.path.duplicate()
	var k := late.find_custom(func(p: Array) -> bool: return p[0].get("use", false))
	var j := late.find_custom(func(p: Array) -> bool: return p[0].get("slide", 0.0) > 0.0)
	assert_gt(j, k, "the path plants, then slides")
	late.insert(1, late.pop_at(j))
	w = room.play(late)
	assert_true(room.bed.planted)
	assert_gt(room.bed.at(), 2.0, "planted at w 2")
	assert_false(room.out(w), "out planted at w 2, at %s" % w.feet)
	w = room.play(room.path.map(func(p: Array) -> Array: return [p[0].merged({"use": false}, true), p[1]]))
	assert_false(room.bed.planted)
	assert_false(room.out(w), "out with nothing planted, at %s" % w.feet)

func test_uproot_gives_the_seed_back_and_leaves_no_collider() -> void:
	var room: Room4 = BED.new()
	var s := room.space()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2171
	var pts := []
	for k in 200:
		pts.append(Vector4(BED.TREE.x + rng.randf_range(-0.5, 4.0), rng.randf_range(-1.0, 0.3), rng.randf_range(0.0, 3.5), rng.randf_range(1.9, 3.0)))
	var w := room.walker()
	var before := pts.map(func(p: Vector4) -> bool: return s.solid(p))
	assert_true(room.bed.seed.shown and not room.bed.tree.shown, "a seed on the bare bed")
	var aim := [[{"fwd": 1.0}, room.path[0][1]], [{"pitch": BED.LOOK}, 1]]
	room.play(aim + [[{"use": true}, 1], [{}, 1]], Callable(), w)
	assert_true(room.bed.planted and room.bed.tree.shown and not room.bed.seed.shown, "planted: the tree, no seed")
	var grown := pts.map(func(p: Vector4) -> bool: return s.solid(p))
	assert_ne(grown, before, "the tree's boughs and trunk stand at +2")
	# one along w it is no sprout: use does not take it back
	room.play([[{"slide": 1.0}, 50], [{"use": true}, 1], [{}, 1]], Callable(), w)
	assert_true(room.bed.planted, "not taken back at +1")
	room.play([[{"slide": -1.0}, 40], [{"use": true}, 1], [{}, 1]], Callable(), w)
	assert_almost_eq(w.feet.w, 10 * Walker4.SLIDE * Walker4.DT, 1e-4)
	assert_false(room.bed.planted, "taken back at the sprout")
	assert_true(room.bed.seed.shown and not room.bed.tree.shown, "the seed back on the bed")
	assert_false(s.bodies.has(room.bed.tree))
	assert_eq(pts.map(func(p: Vector4) -> bool: return s.solid(p)), before, "no collider left")
	assert_eq(w.events.filter(func(e: String) -> bool: return e in ["planted", "uprooted"]), ["planted", "uprooted"])

func test_f_plants_and_the_blink_never_sees_that_press() -> void:
	var room: Room4 = BED.new()
	var w := room.walker()
	var blink := Blink4.new()
	var sow: Sow4 = room.mech()
	room.play([[{"fwd": 1.0}, room.path[0][1]], [{"pitch": BED.LOOK}, 1]], Callable(), w)
	for t in 30:
		var i := Intent.new()
		i.use = true
		i.slide = 1.0 if t > 0 else 0.0
		sow.before(w, i)
		blink.before(w, i)
		w.tick(i)
	assert_true(room.bed.planted)
	assert_false(blink.held, "the held F is the plant's")
	assert_almost_eq(w.feet.w, 29 * Walker4.SLIDE * Walker4.DT, 1e-4, "he slides with F held")

func test_same_intents_twice_same_hash() -> void:
	var room: Room4 = BED.new()
	var hashes := []
	for k in 2:
		var w := room.play(room.path)
		hashes.append(hash([w.state_hash(), room.bed.planted, room.bed.at()]))
	assert_eq(hashes[0], hashes[1])

func test_the_hub_card_says_f_plants() -> void:
	assert_has(Hub.keys(BED.new()), ["F", "plant / take back"])

func test_planting_add_and_grid_cost_at_most_2_ms_once() -> void:
	var room: Room4 = BED.new()
	var s := room.space()
	room.walker()
	s.solid(Vector4.ZERO)
	var t0 := Time.get_ticks_usec()
	room.bed.plant(s, 0.0)
	s.solid(Vector4(BED.TREE.x, 0, 1, 2))
	var us := Time.get_ticks_usec() - t0
	gut.p("sow: planting %d us (add and grid)" % us)
	assert_lt(us, 2000)
