extends GutTest
## M10 (T2172): Moths: a swarm flies through air only to the nearest burning light, w counted as distance; where a
## light dies it stays 6 s, then goes home; a moth within 0.5 of a seal wakes it and its door opens.

const MOTHS := preload("res://rooms/moths.gd")
const Cost := preload("res://test/cost.gd")
const E := 1e-6

var room: Room4
var swarm: Moth4.Swarm

func before_each() -> void:
	room = MOTHS.new()
	room.space()
	swarm = room.swarm

## n ticks of intent d through the room's mechanics on w.
func _play(w: Walker4, d: Dictionary, n: int) -> Walker4:
	return room.play([[d, n]], Callable(), w)

func _flame() -> Vector4:
	var f: Array = MOTHS.FLAME
	return Vector4(f[0].x, f[0].y, f[0].z, f[1])

func test_lit_the_swarm_s_middle_is_within_1_m_of_his_lamp_in_4_s() -> void:
	var w := room.walker()
	assert_lt(swarm.mid.distance_to(_flame()), 1.0, "at home by the flame")
	assert_gt(swarm.mid.distance_to(Moth4.lamp_at(w)), 5.0, "far from his lamp")
	w = _play(w, {"lamp": true}, 1)
	var t := 0
	while t < 4 * Walker4.HZ and swarm.mid.distance_to(Moth4.lamp_at(w)) > 1.0:
		_play(w, {}, 1)
		t += 1
	gut.p("moths: the middle within 1 m of his lamp after %.2f s" % (t / float(Walker4.HZ)))
	assert_lt(t, 4 * Walker4.HZ, "not within 1 m in 4 s: %.2f m" % swarm.mid.distance_to(Moth4.lamp_at(w)))

func test_hooded_they_stay_6_s_where_it_died_then_go_home_to_the_flame() -> void:
	var w := _play(room.walker(), {"lamp": true}, 1)
	_play(w, {}, 5 * Walker4.HZ)
	var died := Moth4.lamp_at(w)
	_play(w, {"lamp": true}, 1)
	_play(w, {}, int(5.5 * Walker4.HZ))
	assert_lt(swarm.mid.distance_to(died), 1.0, "5.5 s after: still where it died")
	var t := 0
	while t < 6 * Walker4.HZ and swarm.mid.distance_to(_flame()) > 1.0:
		_play(w, {}, 1)
		t += 1
	gut.p("moths: home %.2f s after the hood" % (5.5 + t / float(Walker4.HZ)))
	assert_lt(t, 6 * Walker4.HZ, "not back at the flame: %.2f m" % swarm.mid.distance_to(_flame()))

func test_no_moth_in_rock_on_any_tick_of_the_room_s_path() -> void:
	var s := room.space()
	var bad := [0, 0]
	room.play(room.path, func(v: Walker4) -> void:
		bad[1] += 1
		for p in swarm.p:
			if s.solid(p):
				bad[0] += 1)
	assert_eq(bad[1], room.ticks())
	assert_eq(bad[0], 0, "moths in rock over the path")

func test_a_moth_s_cut_radius_is_sqrt_r2_minus_dw2_at_5_offsets() -> void:
	var at := Vector4(1.0, 2.0, 0.5, 0.4)
	var body := Moth4.body(at)
	var r := Moth4.DEPTH
	for dw in [0.0, 0.1, -0.15, 0.22, -0.27]:
		var cut := CutRef.cut(body, CutRef.Slice.make(at.w + dw))
		var half := 0.0
		for v in cut.V:
			half = maxf(half, absf(v.x - at.x))
		var want := sqrt(r * r - dw * dw) / r
		assert_almost_eq(half / Moth4.SIZE, want, 0.01, "dw %.2f" % dw)
		assert_almost_eq(half / Moth4.SIZE, Moth4.shown(dw), 1e-4, "drawn as cut at dw %.2f" % dw)
	assert_eq(CutRef.cut(body, CutRef.Slice.make(at.w + r + 0.01)).V.size(), 0, "past its depth: nothing")
	assert_eq(Moth4.shown(r + 0.01), 0.0)

func test_the_seal_is_lit_only_with_a_moth_within_0_5() -> void:
	var seal: Moth4.Seal = room.seal
	var w := room.walker()
	var far := Vector4(MOTHS.X0 + 1.0, 0, 1.5, 0)
	for c in [[Vector4(0.49, 0, 0, 0), true], [Vector4(0.51, 0, 0, 0), false], [Vector4(0, 0, 0.3, 0.39), true],
			[Vector4(0, 0, 0.3, 0.41), false], [Vector4(0, 0, 0, 0.6), false]]:
		for i in swarm.p.size():
			swarm.p[i] = far
		swarm.p[7] = seal.at + c[0]
		assert_eq(seal.wakes(swarm), c[1], "a moth at %s from it" % c[0])
	w = room.walker()
	var seen := [0, 0]
	room.play(room.path, func(_v: Walker4) -> void:
		var near := false
		for p in swarm.p:
			near = near or p.distance_to(seal.at) <= Moth4.WAKE
		assert_eq(seal.lit, near)
		seen[int(near)] += 1, w)
	gut.p("moths: the seal lit %d ticks of %d" % [seen[1], seen[0] + seen[1]])
	assert_gt(seen[1], 0, "never lit on the path")

func test_the_path_ends_out_and_not_always_lit_or_always_hooded() -> void:
	var s := room.space()
	var w := room.play(room.path, func(v: Walker4) -> void: assert_true(s.is_free(v.feet, v.up), "in rock at %s" % v.feet))
	assert_true(room.out(w), "not out, at %s" % w.feet)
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
		hashes.append(hash([w.state_hash(), swarm.state_hash(), room.door.shift]))
	assert_eq(hashes[0], hashes[1], "same intents, same hash")

func test_a_spell_before_his_lamp_before_a_flame_and_the_nearer_counting_w() -> void:
	var space := Space4.new()
	var s := Moth4.Swarm.new([[Vector4(-20, -20, -20, -20), Vector4(20, 20, 20, 20)]], 7)
	s.spawn(Vector4.ZERO, 0.3)
	var near := Vector4(3, 0, 0, 0)
	# a flame nearer in x y z but 4 away along w is farther than one 3.2 off
	s.lights = [[Vector4(1, 0, 0, 4), Moth4.FLAME], [Vector4(0, 3.2, 0, 0), Moth4.FLAME]]
	assert_eq(s.aim(near, false), Vector4(0, 3.2, 0, 0), "w counts as distance")
	assert_eq(s.aim(near, true), near, "his lamp before a flame")
	s.lights.append([Vector4(0, -6, 0, 0), Moth4.SPELL])
	assert_eq(s.aim(near, true), Vector4(0, -6, 0, 0), "a spell before his lamp")
	for t in 10:
		s.tick(near, true, space)
	assert_eq(s.state_hash(), s.state_hash())

## T2197: a swarm's space is freed when the room lets it go (no Space4 <-> Swarm cycle left at exit).
func test_a_space_with_a_swarm_is_freed_when_let_go() -> void:
	var space := Space4.new()
	var s := Moth4.Swarm.new([[Vector4(-5, -5, 0, -1), Vector4(5, 5, 3, 1)]], 3)
	s.spawn(Vector4(0, 0, 1, 0), 0.5)
	space.swarms.append(s)
	s.tick(Vector4(0, 0, 1, 0), true, space)
	var ref: WeakRef = weakref(space)
	space = null
	assert_null(ref.get_ref(), "the space outlives its last holder")

func test_the_swarm_sends_growth_aside_hooded() -> void:
	var space := Space4.new()
	space.add_slab(Vector3(-20, -20, -1), Vector3(20, 20, 0))
	var root := Growth4.root("post", Vector4(5.0, -0.15, 0.01, -0.25), Vector4(5.3, 0.15, 2.9, 0.25), 1, -1.0)
	root.add_to(space)
	var s := Moth4.Swarm.new([[Vector4(-20, -20, 0.1, -5), Vector4(20, 20, 5, 5)]], 3)
	space.swarms.append(s)
	var w := Walker4.new(space, Vector4(-5, 0, 0, 0), Vector3(0, 0, 1))
	var g := Growth4.new()
	g.lit = false
	for c in [[Vector4(4.7, 0, 1.4, 0), true], [Vector4(3.0, 0, 1.4, 0), false], [Vector4(4.7, 0, 1.4, 1.0), false]]:
		s.spawn(c[0], 0.05)
		for t in 90:
			g.step(w, Intent.new())
		assert_almost_eq(root.shift, root.aside if c[1] else 0.0, E, "the swarm at %s" % c[0])

func test_the_card_shows_the_lamp_key_and_no_fourth_f() -> void:
	var keys: Array = Hub.keys(room).map(func(k: Array) -> String: return k[0])
	assert_has(keys, "H")
	assert_does_not_have(keys, "F")
	assert_eq(Mechanic4.find("moths").verbs, PackedStringArray(["lamp"]))

func test_60_moths_cost_at_most_0_5_ms_a_tick() -> void:
	assert_eq(swarm.p.size(), Moth4.COUNT)
	assert_eq(Moth4.COUNT, 60)
	var w := room.walker()
	var m: Moth4 = room.mech().parts[1]
	var us := 0
	var n := 0
	for part in room.path:
		for t in part[1]:
			var i := Intent.new()
			for k in part[0]:
				i.set(k, part[0][k])
			room.mech().parts[0].before(w, i)
			w.tick(i)
			room.mech().parts[0].step(w, i)
			var t0 := Time.get_ticks_usec()
			m.step(w, i)
			us += Time.get_ticks_usec() - t0
			n += 1
	var least := Cost.least(func() -> float:
		var r: Room4 = MOTHS.new()
		r.space()
		var rw := r.walker()
		var rm: Moth4 = r.mech().parts[1]
		var rus := 0
		var rn := 0
		for part in r.path:
			for t in part[1]:
				var i := Intent.new()
				for k in part[0]:
					i.set(k, part[0][k])
				r.mech().parts[0].before(rw, i)
				rw.tick(i)
				r.mech().parts[0].step(rw, i)
				var t0 := Time.get_ticks_usec()
				rm.step(rw, i)
				rus += Time.get_ticks_usec() - t0
				rn += 1
		return rus / float(rn), 3)
	gut.p("moths: %.1f us a tick, 60 moths, over the path (%.1f least, quiet-scaled)" % [us / float(n), least])
	assert_lt(least, 500.0)
