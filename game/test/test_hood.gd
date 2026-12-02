extends GutTest
## M7 (T2163): Hood: roots cannot stay where his lamp shines; lit at home they step aside along w, hooded they come home.

const THICKET := preload("res://rooms/thicket.gd")
const Cost := preload("res://test/cost.gd")
const E := 1e-6
## The test root: a post 5 m along x, its solid on w -0.25..0.25, drawn on -0.6..0.6.
const LO := Vector4(5.0, -0.15, 0.01, -0.25)
const HI := Vector4(5.3, 0.15, 2.9, 0.25)
## Ticks that settle any move (1.2 s and a margin).
const SETTLE := 90

var space: Space4
var root: Growth4.Root

func before_each() -> void:
	space = Space4.new()
	space.add_slab(Vector3(-20, -20, -1), Vector3(20, 20, 0))
	root = Growth4.root("post", LO, HI, 1, -1.0)
	root.add_to(space)

## Him with his eye d from the post's near face, at w, facing it.
func _walker(d: float, w := 0.0) -> Walker4:
	var v := Walker4.new(space, Vector4(0, 0, 0, w), Vector3(0, 0, 1))
	v.place(Vector4(LO.x - d - (v.eye().x - v.feet.x), 0, 0, w))
	return v

## n ticks of intent d through the growth (and hold before it, when given).
static func _play(w: Walker4, g: Growth4, d: Dictionary, n: int, hold: Hold4 = null) -> void:
	for t in n:
		var i := Intent.new()
		for k in d:
			i.set(k, d[k])
		if hold:
			hold.before(w, i)
		g.before(w, i)
		w.tick(i)
		if hold:
			hold.step(w, i)
		g.step(w, i)

func test_shift_0_hooded_aside_lit_at_5_distances_and_5_w_offsets_about_the_edges() -> void:
	assert_almost_eq(root.aside, -1.5, E, "aside: its drawn width 1.2 and the lamp's reach 0.3, kata")
	for c in [[3.0, 0.0, true], [3.9, 0.0, true], [3.99, 0.0, true], [4.01, 0.0, false], [4.5, 0.0, false],
			[2.0, 0.6, true], [2.0, 0.8, true], [2.0, 0.89, true], [2.0, 0.91, false], [2.0, 1.1, false]]:
		for lit in [false, true]:
			before_each()
			var w := _walker(c[0], c[1])
			var g := Growth4.new()
			g.lit = lit
			assert_almost_eq(Vector3(w.eye().x, w.eye().y, w.eye().z).distance_to(Vector3(LO.x, 0, w.eye().z)), c[0], 1e-4)
			_play(w, g, {}, SETTLE)
			var want: float = root.aside if lit and c[2] else 0.0
			assert_almost_eq(root.shift, want, E, "d %.2f w %.2f lit %s" % [c[0], c[1], lit])

func test_it_goes_aside_over_1_2_s_and_home_when_dark_and_stirs_the_shadows_only_while_it_moves() -> void:
	var w := _walker(2.0)
	var g := Growth4.new()
	var stir := Light4.stir
	_play(w, g, {}, 36)
	assert_almost_eq(root.shift, root.aside / 2.0, 1e-4, "half way at 0.6 s")
	_play(w, g, {}, 36)
	assert_almost_eq(root.shift, root.aside, E, "aside at 1.2 s")
	assert_eq(Light4.stir, stir + 72, "a stir a tick it moved")
	_play(w, g, {}, 30)
	assert_eq(Light4.stir, stir + 72, "no stir while it rests")
	_play(w, g, {"lamp": true}, 10)
	assert_false(g.lit, "one press hoods, however long held")
	_play(w, g, {}, 72)
	assert_almost_eq(root.shift, 0.0, E, "home at 1.2 s in the dark")

func test_home_solid_hooded_aside_solid_lit() -> void:
	# a stand whose body meets the post, at home and at aside
	var home := Vector4((LO.x + HI.x) / 2.0, 0, 0, 0)
	var aside := home + Vector4(0, 0, 0, root.aside)
	var up := Vector3(0, 0, 1)
	var w := _walker(2.0)
	var g := Growth4.new()
	g.lit = false
	_play(w, g, {}, SETTLE)
	assert_false(space.is_free(home, up), "hooded: solid at home")
	assert_true(space.is_free(aside, up), "hooded: free aside")
	g.lit = true
	_play(w, g, {}, SETTLE)
	assert_true(space.is_free(home, up), "lit: free at home")
	assert_false(space.is_free(aside, up), "lit: solid aside")

func test_it_never_moves_into_him_on_200_random_stands_it_waits() -> void:
	var room: Room4 = THICKET.new()
	var s := room.space()
	var roots: Array = s.bodies.filter(func(b: Body4) -> bool: return b is Growth4.Root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2163
	var stands := 0
	var waited := 0
	while stands < 200:
		for r in roots:
			r.shift = r.aside if rng.randf() < 0.5 else 0.0
		var feet := Vector4(THICKET.X0 + rng.randf_range(1.5, 4.5), rng.randf_range(-0.7, 0.7), 0.0, rng.randf_range(-2.0, 2.0))
		if not s.is_free(feet, Vector3(0, 0, 1)):
			continue
		stands += 1
		var w := Walker4.new(s, feet, Vector3(0, 0, 1))
		var g := Growth4.new()
		g.lit = rng.randf() < 0.5
		for phase in 2:
			for t in SETTLE:
				_play(w, g, {}, 1)
				assert_true(s.is_free(w.feet, w.up), "stand %d: a root in him at %s" % [stands, w.feet])
			for r in roots:
				var want: float = r.aside if g.lit and Growth4.lights(r, w.eye()) else 0.0
				waited += int(absf(r.shift - want) > E)
			g.lit = not g.lit
	gut.p("hood: %d roots waited for him over 200 stands" % waited)
	assert_gt(waited, 0, "no stand ever made a root wait")

func test_held_beats_shy_and_a_flame_keeps_its_near_growth_aside() -> void:
	root.banded = true
	var w := _walker(1.0)
	var hold := Hold4.new()
	var g := Growth4.new()
	g.hold = hold
	_play(w, g, {"use": true}, SETTLE, hold)
	assert_eq(hold.held, root, "he holds the post")
	assert_almost_eq(root.shift, 0.0, E, "held, lit: it stays")
	_play(w, g, {}, SETTLE, hold)
	assert_almost_eq(root.shift, root.aside, E, "let go, lit: it flees")
	for c in [[Vector4(4.0, 0, 2.0, 0.0), true], [Vector4(-1.0, 0, 2.0, 0.0), false], [Vector4(4.0, 0, 2.0, 2.0), false]]:
		root.kept = false
		Growth4.keep(space, c[0], 1.0)
		assert_eq(root.kept, c[1], "flame at %s" % c[0])
	root.kept = true
	g.lit = false
	_play(w, g, {}, SETTLE)
	assert_almost_eq(root.shift, root.aside, E, "kept by a flame, hooded: still aside")

func test_the_lamp_verb_is_h_or_pad_x_alone_and_the_lamp_follows_the_hood() -> void:
	var keys := {}
	var pads := {}
	# the game's own actions: Godot's ui_ ones serve its editor's widgets
	for a in InputMap.get_actions().filter(func(n: StringName) -> bool: return not String(n).begins_with("ui_")):
		for e in InputMap.action_get_events(a):
			if e is InputEventKey:
				keys[e.physical_keycode] = keys.get(e.physical_keycode, []) + [String(a)]
			elif e is InputEventJoypadButton:
				pads[e.button_index] = pads.get(e.button_index, []) + [String(a)]
	assert_eq(keys.get(KEY_H), ["lamp"])
	assert_eq(pads.get(JOY_BUTTON_X), ["lamp"])
	var g := Growth4.new()
	var lamp := Lamp4.new()
	g.lamp = lamp
	var w := _walker(10.0)
	_play(w, g, {"lamp": true}, 1)
	assert_false(lamp.on, "hooded")
	_play(w, g, {}, 1)
	_play(w, g, {"lamp": true}, 1)
	assert_true(lamp.on, "lit")
	lamp.free()

func test_the_thicket_s_path_ends_out_and_not_always_lit_or_always_hooded() -> void:
	var room: Room4 = THICKET.new()
	var s := room.space()
	var w := room.play(room.path, func(v: Walker4) -> void: assert_true(s.is_free(v.feet, v.up), "in rock at %s" % v.feet))
	assert_true(room.out(w), "not out, at %s" % w.feet)
	assert_eq(w.fell, 0)
	var presses := []
	for k in room.path.size():
		if room.path[k][0].get("lamp", false):
			presses.append(k)
	assert_eq(presses.size(), 2, "light, then hood")
	for drop in [[presses[1]], presses]:
		var p := []
		for k in room.path.size():
			p.append([room.path[k][0].merged({"lamp": false}, true) if k in drop else room.path[k][0], room.path[k][1]])
		w = room.play(p)
		assert_false(room.out(w), "out with presses %s dropped, at %s" % [drop, w.feet])
	var hashes := []
	for k in 2:
		w = room.play(room.path)
		hashes.append(hash([w.state_hash(), s.bodies.map(func(b: Body4) -> float: return b.shift)]))
	assert_eq(hashes[0], hashes[1], "same intents, same hash")

func test_six_roots_moving_cost_at_most_0_3_ms_a_tick() -> void:
	var room: Room4 = THICKET.new()
	var s := room.space()
	assert_eq(s.bodies.filter(func(b: Body4) -> bool: return b is Growth4.Root).size(), 6)
	var w := room.walker()
	var g: Growth4 = room.mech()
	# near enough that all six are lit: they all move for 1.2 s
	w.place(Vector4(THICKET.X0 + 5.0, 0, 0, 0))
	g.lit = true
	var us := 0
	for t in 72:
		var i := Intent.new()
		w.tick(i)
		var t0 := Time.get_ticks_usec()
		g.step(w, i)
		us += Time.get_ticks_usec() - t0
	for b in s.bodies:
		assert_almost_eq(b.shift, b.aside, E, "all six aside")
	var least := Cost.least(func() -> float:
		var r: Room4 = THICKET.new()
		r.space()
		var rw := r.walker()
		var rg: Growth4 = r.mech()
		rw.place(Vector4(THICKET.X0 + 5.0, 0, 0, 0))
		rg.lit = true
		var n := 0
		for t in 72:
			var i := Intent.new()
			rw.tick(i)
			var t0 := Time.get_ticks_usec()
			rg.step(rw, i)
			n += Time.get_ticks_usec() - t0
		return n / 72.0)
	gut.p("hood: %.1f us a tick, six roots moving (%.1f least, quiet-scaled)" % [us / 72.0, least])
	assert_lt(least, 300.0)
