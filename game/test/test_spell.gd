extends GutTest
## M4 (T2325): the light spell: a ball of light on a 4D line (his view, leaned along w by the held slide); his slice
## cuts it as a sphere of radius sqrt(R² - dw²); it stops on the first rock of its line; leaned, it passes a wall that
## stands on his w and lights a mark beyond it; at most Spell4.MAX alive.

const E := 1e-6

var _ticks := 0

func after_each() -> void:
	Lamp4.found = []
	Loft4.slice_at(0.0)
	var e := InputEventKey.new()
	e.physical_keycode = KEY_C
	e.pressed = false
	Input.parse_input_event(e)
	Input.flush_buffered_events()

## A floor, a wall 0.2 thick at x 1.5 on w -0.15..0.15 only, a far wall at x 5 on every w.
static func _walled() -> Space4:
	var s := Space4.new()
	s.add_slab(Vector3(-5, -5, -1), Vector3(9, 5, 0))
	s.add(Space4.Box.new(Vector4(1.5, -5, 0, -0.15), Vector4(1.7, 5, 3, 0.15)))
	s.add_slab(Vector3(5, -5, 0), Vector3(5.5, 5, 3))
	return s

## n ticks of intent d on w with the spell.
static func _run(sp: Spell4, w: Walker4, d: Dictionary, n: int) -> void:
	for t in n:
		var i := Intent.new()
		for k in d:
			i.set(k, d[k])
		sp.before(w, i)
		w.tick(i)
		sp.step(w, i)

## Where along from + dir t the line first enters a box (4D slab clipping) and how long it stays in it, or INF.
static func _enters(lo: Vector4, hi: Vector4, from: Vector4, dir: Vector4) -> Vector2:
	var t0 := 0.0
	var t1 := INF
	for a in 4:
		if absf(dir[a]) < 1e-12:
			if from[a] < lo[a] or from[a] > hi[a]:
				return Vector2(INF, 0.0)
			continue
		var u := (lo[a] - from[a]) / dir[a]
		var v := (hi[a] - from[a]) / dir[a]
		t0 = maxf(t0, minf(u, v))
		t1 = minf(t1, maxf(u, v))
	return Vector2(t0, t1 - t0) if t0 < t1 else Vector2(INF, 0.0)

func test_his_slice_cuts_the_ball_as_a_sphere_of_radius_sqrt_r2_minus_dw2_at_5_offsets() -> void:
	var sp := Spell4.new()
	var view: Spell4.View = sp.view()
	add_child_autofree(view)
	var s := Space4.new()
	var w := Walker4.new(s, Vector4.ZERO, Vector3(0, 0, 1))
	var b := sp.cast(Vector4(3, 0, 1, 0), Vector4(1, 0, 0, 0))
	for share in [0.0, 0.24, -0.6, 0.9, -0.998]:
		var dw: float = share * Spell4.R
		var want := sqrt(Spell4.R * Spell4.R - dw * dw)
		assert_almost_eq(Spell4.radius(dw), want, E, "dw %s" % dw)
		# drawn: the ball dw off the slice
		b.at.w = 0.7 + dw
		Loft4.slice_at(0.7)
		view.draw(sp, w)
		assert_true(view.cores[0].visible, "dw %s: in his slice" % dw)
		assert_almost_eq(view.cores[0].scale.x, want, 1e-5, "dw %s drawn" % dw)
	assert_gt(Spell4.radius(0.24 * Spell4.R), Spell4.radius(-0.6 * Spell4.R), "it shrinks as it leaves")
	for dw in [Spell4.R, -Spell4.R, 0.8, -3.0]:
		assert_eq(Spell4.radius(dw), 0.0, "dw %s: a point, then nothing" % dw)
		# drawn a hair past it: 0.7 + R - 0.7 is not R in floats
		b.at.w = 0.7 + dw * 1.001
		view.draw(sp, w)
		assert_false(view.cores[0].visible, "dw %s drawn" % dw)

func test_it_stops_at_the_first_rock_on_its_4d_line() -> void:
	seed(7)
	var s := Space4.new()
	var boxes := []
	for k in 60:
		var c := Vector4(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7), randf_range(-2, 2))
		var h := Vector4(randf_range(0.6, 2.2), randf_range(0.6, 2.2), randf_range(0.6, 2.2), randf_range(0.3, 1.2))
		# none about his place
		if absf(c.x) < h.x + 0.5 and absf(c.y) < h.y + 0.5 and absf(c.z) < h.z + 0.5 and absf(c.w) < h.w + 0.5:
			continue
		boxes.append([c - h, c + h])
		s.add(Space4.Box.new(c - h, c + h))
	var w := Walker4.new(s, Vector4.ZERO, Vector3(0, 0, 1))
	var landed := 0
	var leaned := 0
	for n in 500:
		var dir := Vector4(randfn(0, 1), randfn(0, 1), randfn(0, 1), randfn(0, 0.5)).normalized()
		var first := Vector2(INF, 0.0)
		for b in boxes:
			var e := _enters(b[0], b[1], Vector4.ZERO, dir)
			if e.x < first.x:
				first = e
		# a corner shaved thinner than its steps is no test of the stop
		if first.x > 40.0 or first.y < 0.2:
			continue
		var sp := Spell4.new()
		var ball := sp.cast(Vector4.ZERO, dir)
		for t in 400:
			sp.step(w, Intent.new())
			assert_false(s.solid(ball.at), "in rock at %s" % ball.at)
			if ball.landed:
				break
		assert_true(ball.landed, "line %s flew past rock %s along it" % [dir, first.x])
		assert_almost_eq(ball.flown, first.x, 1e-3, "line %s" % dir)
		assert_almost_eq((ball.at - dir * first.x).length(), 0.0, 1e-3, "off its line: %s" % ball.at)
		landed += 1
		leaned += int(absf(dir.w) > 0.2)
	assert_gt(landed, 100, "landed")
	assert_gt(leaned, 40, "landed on a leaned line")

func test_with_no_rock_on_its_line_it_goes_out_far_along_it() -> void:
	var sp := Spell4.new()
	var w := Walker4.new(Space4.new(), Vector4.ZERO, Vector3(0, 0, 1))
	var ball := sp.cast(Vector4.ZERO, Vector4(0.6, 0, 0, 0.8))
	for t in ceili(Spell4.FAR / (Spell4.SPEED * Walker4.DT)) + 2:
		sp.step(w, Intent.new())
	assert_almost_eq(ball.flown, Spell4.FAR, 0.2)
	assert_eq(sp.balls.size(), 0, "gone, no mark in the air")

func test_a_leaned_cast_passes_a_wall_that_blocks_at_his_w_and_lights_the_mark_beyond() -> void:
	var s := _walled()
	# the mark: a place on the far wall's face, on his own w
	var mark := Vector4(4.99, 0.3, 1.2, 0.0)
	var w := Walker4.new(s, Vector4.ZERO, Vector3(0, 0, 1))
	assert_almost_eq(w.basis()[2].x, 1.0, E, "he faces the walls")
	var sp := Spell4.new()
	_run(sp, w, {"cast": true}, 3)
	assert_eq(sp.balls.size(), 0, "held, nothing flies")
	_run(sp, w, {}, 60)
	var straight := sp.balls[0]
	assert_true(straight.landed)
	assert_almost_eq(straight.at.x, 1.5, 1e-3, "straight, it stops on the wall at his w")
	assert_eq(straight.at.w, 0.0)
	assert_eq(sp.lit(s, mark), 0.0, "the wall shades the mark")
	assert_has(w.events, "cast")
	assert_has(w.events, "impact")

	sp = Spell4.new()
	_run(sp, w, {"cast": true, "slide": 1.0}, 24)
	assert_almost_eq(sp.lean, 24 * Spell4.LEAN * Walker4.DT, 1e-5, "the held slide leans the aim")
	assert_eq(w.feet.w, 0.0, "held, the slide is the aim's, not his")
	var crossed := [NAN]
	for t in 90:
		_run(sp, w, {}, 1)
		var b := sp.balls[0]
		assert_false(s.solid(b.at), "in rock at %s" % b.at)
		if is_nan(crossed[0]) and b.at.x >= 1.5:
			crossed[0] = b.at.w
	var leaned := sp.balls[0]
	assert_gt(crossed[0], 0.15, "it meets the wall's x off the wall's w")
	assert_true(leaned.landed)
	assert_almost_eq(leaned.at.x, 5.0, 1e-3, "it lands on the far wall")
	assert_almost_eq(leaned.at.w, tan(0.2) * (5.0 - Spell4.HAND.z), 0.1, "as far along w as its lean took it")
	assert_almost_eq(sp.lit(s, mark), Light4.gain(leaned.at.w, Spell4.REACH), E, "its light on the mark, by its w")
	assert_gt(sp.lit(s, mark), 0.3)
	assert_eq(sp.lean, 0.0, "let go, the aim is level again")
	# the wall still shades a mark from a spell on the near side
	sp.cast(Vector4(0.5, 0, 1.2, 0), Vector4(0, 1, 0, 0))
	assert_eq(sp.lit(s, Vector4(4.99, 3.0, 1.2, 3.0)), 0.0, "a mark too far along w for any of them")

## T2363, the cost: he holds MAX lights; a cast takes one; with none left a cast is dry; a light is his again when its mark has burned out.
func test_he_holds_four_lights_a_cast_takes_one_and_it_comes_back_when_its_mark_burns_out() -> void:
	var s := _walled()
	var w := Walker4.new(s, Vector4.ZERO, Vector3(0, 0, 1))
	var sp := Spell4.new()
	assert_eq(sp.left(), Spell4.MAX)
	var first: Spell4.Ball
	for n in 7:
		_run(sp, w, {"cast": true}, 1)
		_run(sp, w, {}, 2)
		if n == 0:
			first = sp.balls[0]
		assert_lte(sp.balls.size(), Spell4.MAX)
		assert_eq(sp.left(), maxi(Spell4.MAX - n - 1, 0), "cast %d" % n)
	assert_eq(sp.balls.size(), Spell4.MAX)
	assert_has(sp.balls, first, "the oldest burns on: a fifth cast does not put it out")
	assert_eq(w.events.count("cast"), Spell4.MAX)
	assert_eq(w.events.count("dry"), 7 - Spell4.MAX, "with none left a cast is dry")
	assert_null(sp.cast(Vector4.ZERO, Vector4(1, 0, 0, 0)))
	assert_gt(Lamp4.found.size(), 0, "in flight and in its flash it finds the dust beside the cut")
	_run(sp, w, {}, ceili(Spell4.EMBER_AT * Walker4.HZ) + 60)
	assert_eq(Lamp4.found.size(), 0, "an ember finds none")
	assert_eq(sp.balls.size(), Spell4.MAX)
	_run(sp, w, {}, ceili((Spell4.MARK + 1.0) * Walker4.HZ))
	assert_eq(sp.balls.size(), 0, "their marks burn out")
	assert_eq(Lamp4.found.size(), 0)
	assert_eq(sp.left(), Spell4.MAX, "every light is his again")
	_run(sp, w, {"cast": true}, 1)
	_run(sp, w, {}, 2)
	assert_eq(sp.balls.size(), 1, "and flies")

func test_the_cast_key_through_the_input_map_and_the_player() -> void:
	var p := Player4.new(_walled(), Vector4.ZERO)
	p.set_physics_process(false)
	add_child_autofree(p)
	var sp: Spell4 = p.mechanics[0]
	var e := InputEventKey.new()
	e.physical_keycode = KEY_C
	e.pressed = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	for t in 10:
		p.step()
	assert_almost_eq(sp.held, 10 * Walker4.DT, 1e-5)
	assert_eq(sp.balls.size(), 0)
	e = InputEventKey.new()
	e.physical_keycode = KEY_C
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	p.step()
	assert_eq(sp.balls.size(), 1, "let go, it flies")
	assert_eq(sp.held, 0.0)
	for t in 30:
		if not p.shock.hold():
			p.step()
	assert_true(sp.balls[0].landed)
	assert_almost_eq(sp.balls[0].at.x, 1.5, 1e-3)

func test_its_light_finds_dust_farther_along_w_than_his_lamp_does() -> void:
	assert_eq(Lamp4.found.size(), 0)
	var span := Vector2(0.5, 1.0)
	assert_almost_eq(Lamp4.dust(span, 0.3, Spell4.DUST), 1.0 - 0.2 / Spell4.DUST, E, "a spell at w 0.3 finds a body from w 0.5 on")
	assert_eq(Lamp4.dust(span, 0.5 - Spell4.DUST, Spell4.DUST), 0.0)
	assert_eq(Lamp4.dust(span, 0.0, 0.3), 0.0, "his lamp at w 0 does not")
	assert_gt(Lamp4.dust(span, 0.0, Spell4.DUST), 0.0)

## T2363: the hall draws stone no one walks (walls, ruins) that its colliders leave out; a cast stops on it too.
func test_in_the_hall_a_cast_stops_on_the_first_stone_drawn_on_its_line() -> void:
	var r := Hub.find("")
	var w := r.walker()
	for t in 70:
		var i := Intent.new()
		i.fwd = 1.0
		w.tick(i)
	var e := w.eye()
	var a := Vector3(e.x, e.y, e.z)
	var cuts := []
	for lo in Pack4.read("res://pack/chamber.glb").lofts:
		if lo.drawn and lo.material in ["stone", "step", "iron", "root"]:
			var v := Loft4.cut(lo, e.w)
			if not v.is_empty():
				cuts.append([lo.tris, v])
	seed(3)
	var landed := 0
	for n in 200:
		var d := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()
		var first := INF
		for c in cuts:
			var tris: PackedInt32Array = c[0]
			var v: PackedVector3Array = c[1]
			for t in range(0, tris.size(), 3):
				var h = Geometry3D.ray_intersects_triangle(a, d, v[tris[t]], v[tris[t + 1]], v[tris[t + 2]])
				if h != null:
					first = minf(first, a.distance_to(h))
		if first > 40.0:
			continue
		var sp := Spell4.new()
		var ball := sp.cast(e, Vector4(d.x, d.y, d.z, 0.0))
		for t in 400:
			sp.step(w, Intent.new())
			if ball.landed:
				break
		assert_true(ball.landed and ball.t < Spell4.MARK, "line %s flew past the stone drawn %.2f m along it" % [d, first])
		assert_lt(ball.flown, first + 0.05, "line %s: through drawn stone" % d)
		landed += 1
	assert_gt(landed, 60, "lines with stone drawn on them")

## T2363, the wick's room: in the hub, its card names the cast; its bot's path ends out, never in rock.
func test_the_wick_room_loads_from_the_hub_and_its_path_ends_out() -> void:
	var r := Hub.find("spell")
	assert_not_null(r)
	assert_has(Hub.rooms().map(func(x: Room4) -> String: return x.id), "spell")
	assert_eq(Mechanic4.find("spell").room, "res://rooms/spell.gd")
	var keys := Hub.keys(r)
	assert_has(keys.map(func(k: Array) -> String: return k[1]), Hub.VERBS["cast"][1], "its card names the cast")
	assert_has(keys.map(func(k: Array) -> String: return k[1]), "slide", "and the keys that lean it")
	var s := r.space()
	var w := r.play(r.path, func(v: Walker4) -> void: assert_true(s.is_free(v.feet, v.up), "in rock at %s" % v.feet))
	assert_true(r.wick.lit, "the leaned cast lit the wick")
	assert_almost_eq(r.door.shift, r.wick.open, E, "its door stepped aside")
	assert_true(r.out(w), "not out, at %s" % w.feet)
	assert_has(w.events, "wick")
	assert_gt(r.mech().balls[0].at.w, r.SCREEN.y, "it landed beside the screen's w")

## Only a leaned cast: the same path cast plain stops on the screen; walking, sliding and plain casts from every w he
## can reach light nothing; no path part but the lean differs.
func test_the_wick_room_is_solved_only_by_a_leaned_cast() -> void:
	var r := Hub.find("spell")
	var plain := r.path.map(func(p: Array) -> Array: return [p[0].merged({"slide": 0.0}, true), p[1]])
	var w := r.play(plain)
	var sp: Spell4 = r.mech()
	assert_false(r.wick.lit, "a plain cast lit the wick")
	assert_false(r.out(w), "out without the lean")
	assert_almost_eq(sp.balls[0].at.x, r.STONE[9][0].x, 1e-2, "the plain cast stops on the screen")
	assert_eq(sp.balls[0].at.w, 0.0)
	# no cast at all
	var walked := r.path.map(func(p: Array) -> Array: return [p[0].merged({"cast": false}, true), p[1]])
	assert_false(r.out(r.play(walked)), "out without a cast")
	# as far as he can slide either way, then every plain cast a look gives
	var room := r.space().slide_room(r.start, r.up)
	assert_lt(maxf(room.x, room.y), r.SCREEN.y, "he cannot slide past the screen's w")
	for side in [-1.0, 1.0]:
		for yaw in [-0.5, 0.0, 0.5]:
			for pitch in [-0.3, 0.0, 0.4, 0.9]:
				w = r.play([[{"slide": side}, 40], [{"yaw": yaw, "pitch": pitch}, 1], [{"cast": true}, 12], [{}, 400]])
				assert_almost_eq(absf(w.feet.w), 0.3, 1e-3, "slid to his floor's end")
				assert_false(r.wick.lit, "a plain cast from w %s, yaw %s pitch %s lit the wick" % [w.feet.w, yaw, pitch])
				assert_eq(r.door.shift, 0.0)
	# the lean alone opens it: too little meets the screen
	w = r.play([[{"cast": true}, 2], [{"cast": true, "slide": 1.0}, 12], [{}, 200]])
	assert_false(r.wick.lit, "a lean of %s passed the screen" % (12 * Spell4.LEAN * Walker4.DT))
	w = r.play([[{"cast": true}, 2], [{"cast": true, "slide": 1.0}, 30], [{}, 200]])
	assert_true(r.wick.lit)

## T2368: the wick's fire shows from his w once it has caught, by the light that reaches there; cold, and from a slice
## its light does not reach, it does not.
func test_a_lit_wick_s_fire_shows_from_his_w() -> void:
	var r := Hub.find("spell")
	r.walker()
	var fire: Spell4.Fire = r.inlays()[0]
	add_child_autofree(fire)
	fire._process(Spell4.GO)
	assert_false(fire.visible, "a cold wick shows")
	assert_eq(fire.shows(0.0), 0.0)
	r.wick.lit = true
	for i in 12:
		fire._process(Spell4.GO / 10.0)
	assert_true(fire.visible and fire.ghost.is_visible_in_tree(), "the lit wick's fire is drawn")
	assert_gt(fire.shows(0.0), 0.5, "from his w, %s along w from it" % r.WICK.w)
	assert_almost_eq(fire.shows(r.WICK.w), 1.0, E, "whole at its own w")
	assert_eq(fire.shows(r.WICK.w - r.FIRE[1]), 0.0, "none where its light does not reach")
	r.wick.lit = false

## T2368: the door's opening is its own event: it waits until the wick's fire is up, then takes DOOR s; "wick", "door",
## "open" in that order, each once.
func test_the_door_steps_aside_after_the_fire_is_up_as_its_own_event() -> void:
	var r := Hub.find("spell")
	var at := {}
	var w := r.play(r.path.slice(0, 4) + [[{}, 300]], func(v: Walker4) -> void:
		for e in ["wick", "door", "open"]:
			if not at.has(e) and e in v.events:
				at[e] = _ticks
		if r.wick.lit and r.wick.t < Spell4.GO:
			assert_eq(r.door.shift, 0.0, "the door moved %s s after the wick caught" % r.wick.t)
		_ticks += 1)
	for e in ["wick", "door", "open"]:
		assert_eq(w.events.count(e), 1, e)
	assert_almost_eq((at.door - at.wick) * Walker4.DT, Spell4.GO, 2.5 * Walker4.DT, "the fire rises first")
	assert_almost_eq((at.open - at.door) * Walker4.DT, Spell4.DOOR, 2.5 * Walker4.DT, "then the door takes its time")
	assert_almost_eq(r.door.shift, r.wick.open, E)
