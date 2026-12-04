extends GutTest
## M5 (T2157): the twist, his reality bent as w over the floor plan (ports of the pilot's bend.test.ts, demo-stake.test.ts,
## demo-bowl.test.ts), on Twist4 in rooms/twist.gd (the stake) and rooms/bowl.gd (the bowl); then its keys.
## Vectors are 32-bit floats here: the pilot's 1e-12 and 1e-9 tolerances are 1e-5.

const STAKE := preload("res://rooms/twist.gd")
const BOWL := preload("res://rooms/bowl.gd")
const Z := Vector3(0, 0, 1)
const CM_BODY := 0.15

var _seed := 5

func after_each() -> void:
	for k in [KEY_W, KEY_E, KEY_Q, KEY_R, KEY_G]:
		_key(k, false)

## The pilot's fixed sequence, so every run samples the same points.
func rnd() -> float:
	_seed = (_seed * 16807) % 2147483647
	return _seed / 2147483647.0

static func xyz(p: Vector4) -> Vector3:
	return Vector3(p.x, p.y, p.z)

## Hold one intent for some seconds.
static func hold(r: Room4, w: Walker4, secs: float, i: Dictionary) -> void:
	r.play([[i, roundi(secs * Walker4.HZ)]], Callable(), w)

## One tick with G down, then one with it up.
static func press(r: Room4, w: Walker4) -> void:
	r.play([[{"alt": true}, 1], [{}, 1]], Callable(), w)

static func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)

# --- bend.test.ts ---

func test_bend_the_march_along_a_bowl_and_a_tent_never_skips_rock_and_lands_on_the_surface() -> void:
	Room4.whole = true
	var s: Space4 = STAKE.new().space()
	Room4.whole = false
	# about the first chamber's middle: a bowl of slope 0.4, a tent of slope 1 (rays from the chamber's air)
	for c in [[Twist4.bowl(Vector4(1.5, 0, 0, 1), 0.4), 0.4, Vector3(3.5, 6, 0)], [Twist4.tent(0.4, Vector4(1.5, 0, 0, 2.4), 2.0), 1.0, Vector3(2.8, 1.1, 0)]]:
		var f: Callable = c[0].at
		assert_almost_eq(Twist4.slope(f, c[2]), c[1], 0.01, "its slope")
		var hits := 0
		var skipped := 0
		for n in 100:
			var ro: Vector4
			while true:
				var q := Vector3(0.2 + 2.6 * rnd(), -1.8 + 3.6 * rnd(), 0.2 + 2.4 * rnd())
				ro = Vector4(q.x, q.y, q.z, f.call(q))
				if not s.solid(ro):
					break
			var a := TAU * rnd()
			var cz := 2.0 * rnd() - 1.0
			var r := sqrt(1.0 - cz * cz)
			var dir := Vector3(r * cos(a), r * sin(a), cz)
			var t := Twist4.march(s, f, ro, dir)
			if t >= 30.0:
				continue
			hits += 1
			var on := func(u: float) -> Vector4:
				var q := xyz(ro) + dir * u
				return Vector4(q.x, q.y, q.z, f.call(q))
			for j in int((t - 0.002) / 0.005):
				if s.solid(on.call(j * 0.005)):
					skipped += 1
					break
			assert_true(s.solid(on.call(t + 0.002)) and not s.solid(on.call(t - 0.002)), "ray %d: the hit at %.3f is not on the surface" % [n, t])
		assert_gt(hits, 95, "%d of 100 rays hit" % hits)
		assert_lt(skipped, 3, "%d rays passed rock before their hit" % skipped)

func test_bend_walking_a_left_bowl_moves_w_on_the_slice_and_a_level_slice_never_does() -> void:
	var path := [[{"strafe": 1.0}, 42], [{"fwd": 1.0}, 30]]
	for k in [0.4, 0.0, -1.0]:
		var r: Room4 = STAKE.new()
		var w := r.walker()
		var t := r.mech() as Twist4
		if k >= 0.0:
			t.stay = true
			t.k = k
			t.c = Vector4(0.0, -1.5, 0.0, STAKE.START.w)
		var w0 := t.slice(w).at(xyz(w.feet))
		r.play(path, Callable(), w)
		var p := w.feet
		assert_gt(Vector2(p.x - STAKE.START.x, p.y - STAKE.START.y).length(), 1.5, "he walked: %s" % p)
		if k > 0.0:
			assert_almost_eq(p.w, t.slice(w).at(xyz(p)), 1e-5, "on the slice")
			assert_gt(absf(p.w - w0), 0.1, "the walk moved him in w: %s -> %s" % [w0, p.w])
		else:
			assert_eq(p.w, STAKE.START.w, "a level slice: w never changes")

# cut-math.js (~/drop/T1819, T1819's sketch one dimension down), the few lines this test reads: a band is
# [x0, x1, its middle w at x0, its lean, its half-width in w].
static func _rect(x0: float, x1: float, w0: float, w1: float) -> Array:
	return [x0, x1, (w0 + w1) / 2.0, 0.0, (w1 - w0) / 2.0]

static func _inside(b: Array, x: float, w: float) -> bool:
	return x >= b[0] and x <= b[1] and absf(w - (b[2] + b[3] * (x - b[0]))) <= b[4] + 1e-9

static func _is_air(x: float, w: float) -> bool:
	for b in [_rect(0.5, 3, 0.5, 5.5), _rect(9, 11.5, 0.5, 5.5), [3.0, 9.0, 1.5, 0.5, 0.35]]:
		if _inside(b, x, w):
			return true
	return false

static func _cm_tent(wb: float, sx: float, sw: float, r: float) -> Callable:
	return func(x: float) -> float: return wb + (sw - wb) * maxf(0.0, 1.0 - absf(x - sx) / r)

static func _stands_on(f: Callable, x: float) -> bool:
	for d in [-CM_BODY, 0.0, CM_BODY]:
		if not _is_air(x + d, f.call(x + d)):
			return false
	return true

static func _cm_joined(f: Callable, xa: float, xb: float, n := 400) -> bool:
	for i in n + 1:
		var x := xa + (xb - xa) * i / n
		if not _is_air(x, f.call(x)):
			return false
	return true

## The sketch's place in 4D as Space4 solids: its x is x, its w is w, 4 wide in y about 0, any height.
static func _sketch() -> Space4:
	var s := Space4.new()
	for b in [[Vector4(-1, -3, -10, -60), Vector4(13, -2, 10, 60)], [Vector4(-1, 2, -10, -60), Vector4(13, 3, 10, 60)],
			[Vector4(-1, -2, -10, -60), Vector4(0.5, 2, 10, 60)], [Vector4(11.5, -2, -10, -60), Vector4(13, 2, 10, 60)],
			[Vector4(0.5, -2, -10, -60), Vector4(11.5, 2, 10, 0.5)], [Vector4(0.5, -2, -10, 5.5), Vector4(11.5, 2, 10, 60)]]:
		s.add(Space4.Box.new(b[0], b[1]))
	for side in [-1.0, 1.0]:
		s.add(Space4.Ramp.new(Vector3(3, 0, 10), Vector3(1, 0, 0), Z, 6.0, 0.0, 4.0, 20.0, 1.5 + side * 50.35, 3.0, 50.0))
	return s

func test_bend_stands_and_joined_agree_with_cut_math_js_on_its_stake_place() -> void:
	var s := _sketch()
	var staked := _cm_tent(4.5, 3, 1.5, 6)
	var x := 0.0
	while x < 12.0:
		assert_almost_eq(Twist4.tent(4.5, Vector4(3, 0, 0, 1.5), 6.0).at(Vector3(x, 0, 0)), staked.call(x), 1e-5, "tent on its line is the sketch's")
		x += 0.37
	var slices: Array = [staked, _cm_tent(2, 6, 3.5, 4)]
	for lw in [0.6, 1.5, 3.0, 4.5, 5.4]:
		slices.append(func(_x: float) -> float: return lw)
	var decided := 0
	for f in slices:
		var field := func(q: Vector3) -> float: return f.call(q.x)
		var z := 0.3
		while z < 11.7:
			var me := Twist4.stands(s, field, Vector4(z, 0, 0, 0))
			if _cm_joined(f, z - 0.3, z + 0.3):
				assert_true(me and _stands_on(f, z), "stands at %s" % z)
				decided += 1
			if not _is_air(z, f.call(z)):
				assert_true(not me and not _stands_on(f, z), "in the rock at %s" % z)
				decided += 1
			z += 0.05
		for i in 100:
			var za := 12.0 * rnd()
			var zb := 12.0 * rnd()
			assert_eq(Twist4.joined(s, field, Vector3(za, 0, 0), Vector3(zb, 0, 0)), _cm_joined(f, za, zb), "joined %s -> %s" % [za, zb])
	assert_gt(decided, 800, "%d spots decided" % decided)
	# the stake's fact: no level slice joins the chambers, the staked one does
	var a := Vector3(1.5, 0, 0)
	var b := Vector3(10.5, 0, 0)
	var lw := 0.5
	while lw <= 5.5:
		assert_false(Twist4.joined(s, Twist4.flat(lw).at, a, b), "level %s" % lw)
		lw += 0.05
	assert_true(Twist4.joined(s, func(q: Vector3) -> float: return staked.call(q.x), a, b))
	assert_true(Twist4.joined(s, Twist4.tent(4.5, Vector4(3, 0, 0, 1.5), 6.0).at, a, b))

# --- demo-stake.test.ts ---

func test_stake_on_no_level_slice_is_there_a_way_through_the_bore_a_pocket_shorter_than_2() -> void:
	var s: Space4 = STAKE.new().space()
	var a := Vector3(STAKE.WALL_X0 - 1, 0, 0)
	var b := Vector3(STAKE.WALL_X1 + 1, 0, 0)
	var w := 0.5
	while w <= 5.5:
		assert_false(Twist4.joined(s, Twist4.flat(w).at, a, b), "level w %s joins the chambers" % w)
		var run := 0.0
		var longest := 0.0
		var x: float = STAKE.WALL_X0
		while x <= STAKE.WALL_X1:
			run = 0.0 if s.solid(Vector4(x, 0, 1, w)) else run + 0.01
			longest = maxf(longest, run)
			x += 0.01
		assert_lt(longest, 2.0, "a pocket %.2f long at w %s" % [longest, w])
		w += 0.05

func test_stake_staked_at_the_mouth_and_slid_the_straight_way_is_air_and_the_bot_walks_it() -> void:
	var r: Room4 = STAKE.new()
	var a := Vector3(STAKE.WALL_X0 - 1, 0, 0)
	var b := Vector3(STAKE.WALL_X1 + 1, 0, 0)
	assert_true(Twist4.joined(r.space(), Twist4.tent(STAKE.FAR_W, Vector4(STAKE.WALL_X0, 0, 0, STAKE.MOUTH_W), Twist4.R).at, a, b), "the bend joins the chambers")
	var t := r.mech() as Twist4
	var through := [false]
	r.play(r.path, func(w: Walker4) -> void:
		if t.staked and w.feet.x > STAKE.WALL_X1:
			through[0] = true)
	assert_true(through[0], "he crossed the wall on his bend")

func test_stake_on_his_bend_w_follows_the_slice_step_by_step_his_floor_speed_is_walk_over_hypot_1_slope() -> void:
	var r: Room4 = STAKE.new()
	var w := r.walker()
	r.play(r.path.slice(0, 4), Callable(), w)
	var t := r.mech() as Twist4
	assert_true(t.staked, "staked")
	var s := t.slice(w)
	var steps := 0
	while w.feet.x < STAKE.WALL_X1:
		var p0 := w.feet
		var k := Twist4.slope(s.at, xyz(p0))
		r.play([[{"fwd": 1.0}, 1]], Callable(), w)
		var p := w.feet
		assert_almost_eq(p.w, s.at(xyz(p)), 1e-5, "w is the slice's at x %s" % p.x)
		if p0.x < t.stake.x + Twist4.R - Walker4.WALK * Walker4.DT:
			assert_gt(p.w, p0.w, "walking carried him ana at x %s" % p.x)
		assert_almost_eq(Vector2(p.x - p0.x, p.y - p0.y).length(), Walker4.WALK * Walker4.DT / Vector2(1, k).length(), 1e-5, "floor speed at slope %s" % k)
		steps += 1
		if steps > 600:
			fail_test("stuck on the bend at %s" % p)
			return
	assert_almost_eq(w.feet.w, STAKE.FAR_W, 0.3, "at the far end's w")

func test_stake_no_stake_driven_walking_never_changes_w_and_a_slide_moves_him_as_in_the_pilot() -> void:
	var r: Room4 = STAKE.new()
	var w := r.walker()
	for n in 600:
		var w0 := w.feet.w
		r.play([[{"strafe": rnd() * 2 - 1, "fwd": rnd() * 2 - 1, "yaw": rnd() - 0.5}, 1]], Callable(), w)
		assert_eq(w.feet.w, w0)
	w.place(STAKE.START)
	hold(r, w, 1.0, {"slide": 1.0})
	assert_almost_eq(w.feet.w, STAKE.START.w + Walker4.SLIDE, 1e-5, "slid")
	assert_false((r.mech() as Twist4).staked)

func test_stake_standing_on_it_a_slide_moves_only_the_rest_of_his_reality_g_again_pulls_it_level_on_his_w() -> void:
	var r: Room4 = STAKE.new()
	var w := r.walker()
	var t := r.mech() as Twist4
	press(r, w)
	var p0 := w.feet
	assert_true(t.staked)
	assert_eq(t.stake, p0)
	hold(r, w, 1.5, {"slide": 1.0})
	assert_eq(w.feet, p0, "he stays where he stood")
	assert_almost_eq(t.wb, p0.w + 1.5 * Walker4.SLIDE, 0.03, "the rest slid ana")
	hold(r, w, 1.0, {"fwd": 1.0})
	var lw := w.feet.w
	assert_gt(lw, p0.w, "walking off the stake carries him along the bend")
	press(r, w)
	assert_false(t.staked)
	assert_eq(w.feet.w, lw, "pulled, he keeps his w")
	assert_eq(t.slice(w).at(Vector3(9, 1.5, 0)), lw, "and his reality is level on it")

func test_stake_a_slide_is_held_to_a_bend_of_slope_1_at_most() -> void:
	for dir in [1.0, -1.0]:
		var r: Room4 = STAKE.new()
		var w := r.walker()
		r.play(r.path.slice(0, 3), Callable(), w)
		hold(r, w, 12.0, {"slide": dir})
		var t := r.mech() as Twist4
		assert_lte(absf(t.wb - t.stake.w), Twist4.R * Twist4.KMAX + 1e-9, "wb %s from %s" % [t.wb, t.stake.w])
		var s := t.slice(w)
		for i in 300:
			var q := Vector3(12 * rnd(), -2 + 4 * rnd(), 0)
			assert_lte(Twist4.slope(s.at, q), Twist4.KMAX + 1e-4, "slope at %s" % q)

func test_stake_the_bot_s_path_ends_out_within_30_s() -> void:
	var r: Room4 = STAKE.new()
	var w := r.play(r.path)
	assert_true(r.out(w), "out at %s" % w.feet)
	assert_lte(r.ticks(), 30 * Walker4.HZ)

# --- demo-bowl.test.ts ---

## The straight way from his start to a lamp is air on bend b, and b holds the lamp's alcove there.
static func _shows(s: Space4, b: Twist4.Bent, l: Vector4) -> bool:
	return Twist4.joined(s, b.at, xyz(BOWL.START), Vector3(l.x, l.y, 0)) and absf(b.at(xyz(l)) - l.w) < BOWL.ALCOVE_H

## The bends from his start, ana (dir 1) or kata (-1), at most the bowl's max, that show a lamp's alcove.
static func _opening(s: Space4, l: Vector4, dir: float) -> Array:
	var out := []
	for i in 41:
		var k := dir * Twist4.BOWL_MAX * i / 40.0
		if _shows(s, Twist4.bowl(BOWL.START, k), l):
			out.append(k)
	return out

func test_bowl_level_from_the_start_the_far_wall_shows_the_empty_alcove_only() -> void:
	var s: Space4 = BOWL.new().space()
	var sw: float = BOWL.START.w
	assert_eq(sw, BOWL.ALCOVE_W[1], "he starts on the empty alcove's w")
	assert_true(Twist4.joined(s, Twist4.flat(sw).at, xyz(BOWL.START), Vector3(BOWL.GOLD.x, 0, 0)), "the way ahead runs into the empty alcove")
	var t := Twist4.march(s, Twist4.flat(sw).at, BOWL.START + Vector4(0, 0, 1.6, 0), Vector3(1, 0, 0))
	assert_gt(BOWL.START.x + t, 10.5, "the look ahead ends at the alcove's back")
	for l in [BOWL.GOLD, BOWL.EYE]:
		assert_false(_shows(s, Twist4.flat(sw), l), "%s not on his slice" % l)
	for i in 2000:
		var x := 9.2 + 1.7 * rnd()
		var y := -2.0 + 4.0 * rnd()
		if not s.solid(Vector4(x, y, 1, sw)):
			assert_lt(absf(y), 1.0, "air at %s %s is the empty alcove" % [x, y])

func test_bowl_a_bend_ana_shows_the_gold_s_alcove_one_kata_the_cold_eye_s() -> void:
	var r: Room4 = BOWL.new()
	var s := r.space()
	var ana := _opening(s, BOWL.GOLD, 1.0)
	var kata := _opening(s, BOWL.EYE, -1.0)
	assert_gt(ana.size(), 0, "some bend ana joins him to the gold")
	assert_gt(kata.size(), 0, "some bend kata joins him to the cold eye")
	for k in ana:
		assert_false(_shows(s, Twist4.bowl(BOWL.START, k), BOWL.EYE), "the ana bend %s never shows the eye" % k)
	var w := r.walker()
	r.play([r.path[0]], Callable(), w)
	var tip: float = (r.mech() as Twist4).k
	assert_true(kata.any(func(k: float) -> bool: return absf(k - tip) < 0.011), "the bot's kata tip %s in %s" % [tip, kata])

func test_bowl_held_and_tipped_he_never_moves_walking_with_it_held_never_changes_w() -> void:
	var r: Room4 = BOWL.new()
	var w := r.walker()
	var t := r.mech() as Twist4
	var p0 := w.feet
	hold(r, w, 0.5, {"turn": true, "slide": 1.0})
	assert_gt(t.k, 0.15, "tipped ana")
	hold(r, w, 1.5, {"turn": true, "slide": -1.0})
	assert_true(t.k < -0.3 and t.k >= -Twist4.BOWL_MAX, "tipped kata %s, never past the max" % t.k)
	hold(r, w, 0.5, {"turn": true})
	assert_eq(w.feet, p0, "his x y z and w are where they were")
	assert_eq(w.slice.lift, 0.0, "the look stays level")
	for i in 600:
		var w0 := w.feet.w
		r.play([[{"strafe": rnd() * 2 - 1, "fwd": rnd() * 2 - 1, "yaw": rnd() - 0.5, "turn": true, "slide": rnd() * 2 - 1 if rnd() < 0.3 else 0.0}, 1]], Callable(), w)
		assert_eq(w.feet.w, w0, "walking with the bowl held")
	assert_ne(Vector2(w.feet.x, w.feet.y), Vector2(p0.x, p0.y), "he walked")
	hold(r, w, 2.0, {})
	assert_eq(t.k, 0.0, "let go, it is level again")

func test_bowl_left_in_place_walking_rides_it_and_he_stops_at_rock_on_it() -> void:
	var r: Room4 = BOWL.new()
	var w := r.walker()
	var t := r.mech() as Twist4
	hold(r, w, 1.2, {"turn": true, "slide": 1.0})
	assert_eq(t.k, Twist4.BOWL_MAX)
	hold(r, w, 0.1, {"turn": true, "alt": true})
	assert_true(t.stay, "G leaves it")
	hold(r, w, 1.0, {})
	assert_eq(t.k, Twist4.BOWL_MAX, "left, it does not ease level")
	hold(r, w, 5.0, {"fwd": 1.0})
	var p := w.feet
	var s := t.slice(w)
	assert_almost_eq(p.w, s.at(xyz(p)), 1e-5, "w is the bowl's at his place")
	assert_gt(p.w, BOWL.START.w + 1.5, "the walk carried him ana")
	assert_true(Twist4.stands(r.space(), s.at, p) and not Twist4.stands(r.space(), s.at, p + Vector4(0.1, 0, 0, 0)), "stopped at rock at x %s" % p.x)
	assert_true(not r.out(w) and p.x < 9.0, "short of the alcoves: the bend is too steep for them")
	hold(r, w, 0.1, {"alt": true})
	assert_false(t.stay)
	hold(r, w, 2.0, {})
	assert_eq(t.k, 0.0)
	assert_eq(w.feet.w, p.w, "taken back, he keeps his w")
	# a gentler bend left in place carries him up into the gold's alcove
	var h: Room4 = BOWL.new()
	var v := h.walker()
	hold(h, v, 0.6, {"turn": true, "slide": 1.0})
	hold(h, v, 0.1, {"turn": true, "alt": true})
	hold(h, v, 6.0, {"fwd": 1.0})
	assert_true(h.out(v), "out at %s" % v.feet)

func test_bowl_a_slide_kata_reaches_the_cold_eye_s_alcove_not_the_way_out() -> void:
	var r: Room4 = BOWL.new()
	var w := r.walker()
	hold(r, w, 1.65, {"slide": -1.0})
	assert_almost_eq(w.feet.w, BOWL.EYE.w, 0.1, "on the eye's w")
	for i in 360:
		if w.feet.x > BOWL.IN_X:
			break
		r.play([[{"fwd": 1.0}, 1]], Callable(), w)
	assert_gt(w.feet.x, BOWL.IN_X, "in the eye's alcove")
	assert_false(r.out(w))

func test_bowl_the_bot_s_path_ends_out_within_30_s() -> void:
	var r: Room4 = BOWL.new()
	var w := r.play(r.path)
	assert_true(r.out(w), "out at %s" % w.feet)
	assert_lte(r.ticks(), 30 * Walker4.HZ)

# --- new: the keys ---

func test_keys_r_with_e_tips_the_bowl_g_drives_the_stake_and_g_again_pulls_it() -> void:
	var r: Room4 = STAKE.new()
	var p := Player4.new(r.space(), r.start)
	add_child_autofree(p)
	var t: Twist4
	for m in p.mechanics:
		if m is Twist4:
			t = m
	assert_not_null(t, "the player carries the twist")
	var feed := func(keys: Array, ticks: int) -> void:
		for k in [KEY_R, KEY_E, KEY_G]:
			_key(k, keys.has(k))
		Input.flush_buffered_events()
		for i in ticks:
			p.step()
	feed.call([KEY_R, KEY_E], 30)
	assert_gt(t.k, 0.15, "R held, E tips the bowl ana")
	assert_eq(p.walker.feet.w, r.start.w, "and does not slide him")
	feed.call([], 60)
	assert_eq(t.k, 0.0)
	feed.call([KEY_G], 1)
	feed.call([], 1)
	assert_true(t.staked, "G drives the stake")
	feed.call([KEY_E], 30)
	assert_gt(t.wb, r.start.w + 0.5, "E slides the rest")
	feed.call([KEY_G], 1)
	feed.call([], 1)
	assert_false(t.staked, "G again pulls it")
