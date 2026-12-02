class_name Hand4
extends RefCounted
## The hand's mark (T2202): what use would take now, chalked on the thing before he presses: four corners, and in
## the two colours of w what E/Q will then do to it.

## A quarter of w: the step a body's way is felt out by.
const STEP := 0.25

## What use would take: "" (nothing), "hold", "plant", "take" or "wheel".
class Offer:
	var kind := ""
	var thing: Object
	## In his hand now: a held body, a wheel turning.
	var held := false
	## How far E/Q take it each way (kata, ana): w for a body, 1 or 0 quarter turns for a wheel.
	var room := Vector2.ZERO

## What a press of use would take at his look (or holds now), asked as hold, sow and the wheel ask.
static func offer(w: Walker4, hold: Hold4) -> Offer:
	var o := Offer.new()
	var body: Body4 = hold.held if hold.held else Hold4.focus(w)
	if body:
		o.kind = "hold"
		o.thing = body
		o.held = hold.held != null
		o.room = reach(body, w)
		return o
	var bed := Sow4.focus(w)
	if bed and (not bed.planted or (w.feet.w - bed.at() >= 0.0 and w.feet.w - bed.at() <= Sow4.SPROUT)):
		o.kind = "take" if bed.planted else "plant"
		o.thing = bed
		return o
	for wh in w.space.wheels:
		if wh.turning != 0:
			o.kind = "wheel"
			o.thing = wh
			o.held = true
			return o
	var at := Wheel4.focus(w)
	if at:
		o.kind = "wheel"
		o.thing = at
		o.room = Vector2(0.0 if Wheel4.refuses(at, w, at.rest - 1) else 1.0, 0.0 if Wheel4.refuses(at, w, at.rest + 1) else 1.0)
	return o

## How far along w a body can be taken each way (kata, ana), to a quarter, up to the slide cue's cap (his own way is
## the line under his feet).
static func reach(b: Body4, w: Walker4) -> Vector2:
	var out := Vector2.ZERO
	var n := int(Slide4.CAP / STEP)
	for side in 2:
		var way := -1.0 if side == 0 else 1.0
		# can_move sweeps the whole span, so a way free to k quarters is free to every k below it
		var lo := 0
		var hi := n
		while lo < hi:
			var mid := (lo + hi + 1) / 2
			if b.can_move(w.space, way * mid * STEP, w):
				lo = mid
			else:
				hi = mid - 1
		out[side] = lo * STEP
	return out
