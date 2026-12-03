extends GutTest
## T2202: the hand's mark says what use will take: an offer exactly where a press of use is taken, a body's line as
## far as the hold goes.

const BAR := preload("res://rooms/bar.gd")
const BED := preload("res://rooms/bed.gd")
const UNFOLD := preload("res://rooms/unfold.gd")
const Cost := preload("res://test/cost.gd")
## The test bar: before him across +x, at his eye's height, on w -0.4..0.4.
const LO := Vector4(1.0, -0.6, 1.0, -0.4)
const HI := Vector4(1.2, 0.6, 2.0, 0.4)

var hold: Hold4
var sow: Sow4
var wheel: Wheel4
var rng := RandomNumberGenerator.new()

func before_each() -> void:
	hold = Hold4.new()
	sow = Sow4.new()
	wheel = Wheel4.new()
	rng.seed = 7

## A slab floor with the test bar on it: [space, body].
func _yard() -> Array:
	var s := Space4.new()
	s.add_slab(Vector3(-20, -20, -1), Vector3(20, 20, 0))
	var body := Body4.new([Room4.box_loft("bar", "stone", LO, HI)], [Space4.Box.new(LO, HI)])
	body.add_to(s)
	return [s, body]

## A fresh press of use through hold, sow and the wheel in the registry's order: one of them took it.
func _taken(w: Walker4) -> bool:
	var i := Intent.new()
	i.use = true
	for m in [hold, sow, wheel]:
		m.before(w, i)
	return not i.use

## 200 free stands within `spread` of `about` (w within 0.8), each looking near `aim` at a pitch within `look`: the
## offer and the press agree at every one; `after` puts the room back. Returns [stands with an offer, stands with none].
func _agree(room: Room4, about: Vector3, aim: Vector3, spread: float, look: Vector2, after := Callable()) -> Vector2i:
	var s := room.space()
	var seen := Vector2i.ZERO
	for k in 4000:
		if seen.x + seen.y == 200:
			break
		var p := Vector4(about.x + rng.randf_range(-spread, spread), about.y + rng.randf_range(-spread, spread), about.z,
			rng.randf_range(-0.8, 0.8))
		if not s.is_free(p, room.up):
			continue
		var w := Walker4.new(s, p, room.up)
		w.slice.yaw(atan2(aim.y - p.y, aim.x - p.x) + rng.randf_range(-0.5, 0.5))
		w.slice.look(rng.randf_range(look.x, look.y))
		var o := Hand4.offer(w, hold)
		assert_eq(o.kind != "", _taken(w), "%s: offer '%s' at %s" % [room.id, o.kind, p])
		seen += Vector2i(1, 0) if o.kind != "" else Vector2i(0, 1)
		hold.let_go()
		sow.reset()
		wheel.reset()
		if after.is_valid():
			after.call()
	assert_eq(seen.x + seen.y, 200, "%s: free stands" % room.id)
	assert_gt(seen.x, 20, "%s: stands with an offer" % room.id)
	assert_gt(seen.y, 20, "%s: stands with none" % room.id)
	return seen

func test_the_offer_is_exactly_where_use_is_taken_at_the_bar_the_bed_and_the_wheel() -> void:
	var bar := BAR.new()
	_agree(bar, Vector3(-1.5, -5.6, bar.start.z), Vector3(-1.5, -6.8, 0.7), 0.9, Vector2(-1.2, 0.2))
	var bed := BED.new()
	var s := bed.space()
	var at := Vector3(BED.TREE.x - 1.3, -0.3, 0.0)
	_agree(bed, at, BED.TREE, 0.6, Vector2(-1.2, -0.6), func() -> void:
		if bed.bed.planted:
			bed.bed.uproot(s))
	bed.bed.plant(s, 0.2)
	_agree(bed, at, BED.TREE, 0.6, Vector2(-1.2, -0.6), func() -> void:
		if not bed.bed.planted:
			bed.bed.plant(s, 0.2))
	var unfold := UNFOLD.new()
	_agree(unfold, Vector3(UNFOLD.X0 + 2.2, 0.3, 0.0), UNFOLD.WHEEL, 0.6, Vector2(-0.6, 0.4))

func test_the_bed_offers_plant_bare_and_take_only_at_the_sprout() -> void:
	var bed := BED.new()
	var w := bed.play(bed.path.slice(0, 2))
	assert_eq(Hand4.offer(w, hold).kind, "plant")
	bed.bed.plant(bed.space(), w.feet.w)
	assert_eq(Hand4.offer(w, hold).kind, "take")
	bed.bed.uproot(bed.space())
	bed.bed.plant(bed.space(), w.feet.w - 1.0)
	assert_eq(Hand4.offer(w, hold).kind, "", "one along w it is no sprout")

func test_a_body_before_a_wheel_is_the_body_s() -> void:
	var y := _yard()
	var body: Body4 = y[1]
	y[0].wheels.append(Wheel4.Wheel.new(Vector3(1.6, 0.0, 1.5), Vector3(1, 0, 0), Wheel4.Turned.new(Vector4(8, 0, 0, 0), 0)))
	var w := Walker4.new(y[0], Vector4.ZERO, Vector3(0, 0, 1))
	var o := Hand4.offer(w, hold)
	assert_eq(o.kind, "hold")
	assert_eq(o.thing, body)
	assert_true(_taken(w))
	assert_eq(hold.held, body, "F took the body too")
	hold.let_go()
	body.banded = false
	assert_eq(Hand4.offer(w, hold).kind, "wheel", "a plain body: the wheel behind it")

func test_a_held_body_keeps_its_offer_when_he_looks_away() -> void:
	var y := _yard()
	var w := Walker4.new(y[0], Vector4.ZERO, Vector3(0, 0, 1))
	assert_true(_taken(w))
	w.slice.yaw(PI)
	var o := Hand4.offer(w, hold)
	assert_eq(o.kind, "hold")
	assert_true(o.held)
	assert_eq(o.thing, y[1])

func test_the_bar_s_line_is_how_far_the_hold_goes() -> void:
	var y := _yard()
	var body: Body4 = y[1]
	# rock on the bar's own x y z from 1.1 ana of its span on
	y[0].add(Space4.Box.new(Vector4(LO.x, LO.y, LO.z, 1.5), Vector4(HI.x, HI.y, HI.z, 3.0)))
	var w := Walker4.new(y[0], Vector4.ZERO, Vector3(0, 0, 1))
	var r := Hand4.reach(body, w)
	assert_eq(r.x, Slide4.CAP, "kata: free to the cap")
	assert_eq(r.y, 1.0, "ana: the last quarter before the rock")
	for t in 200:
		var i := Intent.new()
		i.use = true
		i.slide = 1.0
		hold.before(w, i)
		w.tick(i)
		hold.step(w, i)
	assert_gte(body.shift + 1e-3, r.y, "the line promised more than the hold gave")
	assert_lt(body.shift, r.y + Hand4.STEP, "the line stopped a quarter short")

func test_the_offer_costs_under_a_tenth_of_a_ms_with_the_bar_before_him() -> void:
	var room := BAR.new()
	var w := room.play(room.path.slice(0, 2))
	assert_eq(Hand4.offer(w, hold).kind, "hold")
	var us := Cost.least(func() -> float:
		var t := Time.get_ticks_usec()
		for k in 600:
			Hand4.offer(w, hold)
		return (Time.get_ticks_usec() - t) / 600.0)
	gut.p("hand: offer %.1f us a tick" % us)
	assert_lt(us, 100.0)

## The strokes of a colour.
static func _of(s: Array, c: Color) -> int:
	return s.filter(func(k: Array) -> bool: return k[3] == c).size()

func test_the_mark_is_four_corners_and_a_line_only_the_ways_it_can_go() -> void:
	var o := Hand4.Offer.new()
	o.kind = "hold"
	o.room = Vector2(0.0, 1.0)
	var s := Hand4.strokes(o, Vector3.ZERO, Vector3.RIGHT, Vector3.UP)
	assert_eq(_of(s, Hand4.CHALK), 8, "four corners, two arms each")
	assert_eq(_of(s, Slide4.CHALK_KATA), 0, "no way kata: no blue")
	assert_eq(_of(s, Slide4.CHALK_ANA), 2, "one along w: a line and its tick")
	for k in s:
		assert_gt(k[0].distance_to(k[1]), 0.0)
	# open: an arm is ARM long; held: the arms meet
	assert_almost_eq(s[0][0].distance_to(s[0][1]), Hand4.ARM, 1e-6)
	o.held = true
	s = Hand4.strokes(o, Vector3.ZERO, Vector3.RIGHT, Vector3.UP)
	assert_almost_eq(s[0][0].distance_to(s[0][1]), Hand4.FRAME, 1e-6)

func test_a_wheel_s_mark_is_a_quarter_arc_each_way_it_turns_and_a_bed_s_ticks_rise_toward_ana() -> void:
	var o := Hand4.Offer.new()
	o.kind = "wheel"
	o.room = Vector2(1.0, 0.0)
	var s := Hand4.strokes(o, Vector3.ZERO, Vector3.RIGHT, Vector3.UP, 0.5)
	assert_eq(_of(s, Slide4.CHALK_KATA), Hand4.ARC + 1, "the arc and its tick")
	assert_eq(_of(s, Slide4.CHALK_ANA), 0, "refused toward ana: no arc")
	var blue := s.filter(func(k: Array) -> bool: return k[3] == Slide4.CHALK_KATA)
	assert_lt(blue[0][0].distance_to(Vector3.UP * 0.5), 1e-6, "from the rim's top")
	assert_lt(blue[Hand4.ARC - 1][1].distance_to(Vector3.LEFT * 0.5), 1e-6, "a quarter toward kata")
	o = Hand4.Offer.new()
	o.kind = "plant"
	s = Hand4.strokes(o, Vector3.ZERO, Vector3.RIGHT, Vector3.UP)
	assert_eq(_of(s, Slide4.CHALK_KATA), 0, "nothing kata of a seed")
	var ticks := s.filter(func(k: Array) -> bool: return k[3] == Slide4.CHALK_ANA).slice(1)
	assert_eq(ticks.size(), 3)
	assert_lt(ticks[0][0].distance_to(ticks[0][1]), ticks[1][0].distance_to(ticks[1][1]))
	assert_lt(ticks[1][0].distance_to(ticks[1][1]), ticks[2][0].distance_to(ticks[2][1]))

func test_the_bar_s_mark_lies_on_the_bar_and_stays_until_his_look_strays() -> void:
	var room := BAR.new()
	var w := room.play(room.path.slice(0, 2))
	var hand := Hand4.new()
	autofree(hand.view())
	hand.step(w, hold)
	assert_eq(hand.now.kind, "hold")
	var at: Vector3 = hand._frame[0]
	var box := AABB(Vector3(BAR.BAR[0].x, BAR.BAR[0].y, BAR.BAR[0].z), Vector3.ZERO).expand(Vector3(BAR.BAR[1].x, BAR.BAR[1].y, BAR.BAR[1].z))
	assert_true(box.grow(Hand4.LIFT + 1e-4).has_point(at), "the mark is on the bar: %s" % at)
	assert_false(box.grow(-1e-4).has_point(at), "inside the bar")
	w.slice.yaw(0.05)
	hand.step(w, hold)
	assert_eq(hand._frame[0], at, "a small look: the chalk stays")
	w.slice.look(0.9)
	hand.step(w, hold)
	assert_eq(hand.now.kind, "")
	assert_true(hand._drawn.is_empty(), "nothing before him: no mark")
