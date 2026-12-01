class_name Hold4
extends Mechanic4
## Hold fast (M6): use on an iron-banded body before him holds it while use is held; its shift follows his slide, so it
## keeps the shape he sees and comes with him along w; let go, it stays. A slide that takes it into rock stops both.

## How far before his eye a body is taken, and how much its boxes are grown for the look to find them.
const REACH := 2.0
const GRACE := 0.15

var held: Body4
var _was := false
var _w := 0.0
var _fell := 0
var _pushed := false

func _init() -> void:
	id = "hold"
	name = "Hold fast"
	does = "Look at an iron-banded thing within 2 m and hold F (or RB): slide with E/Q and it comes with you along w; let go and it stays there."
	verbs = PackedStringArray(["use", "slide"])
	room = "res://rooms/bar.gd"

## The banded body his look meets first within REACH, at his w; null for none.
static func focus(w: Walker4) -> Body4:
	var e := w.eye()
	var f: Vector4 = w.basis()[2]
	var best: Body4
	var near := INF
	for b in w.space.bodies:
		if b.banded:
			var t: float = b.hit(Vector3(e.x, e.y, e.z), Vector3(f.x, f.y, f.z).normalized(), w.feet.w, REACH, GRACE)
			if t < near:
				near = t
				best = b
	return best

## Lets go of what he holds, and forgets the use held.
func let_go() -> void:
	held = null
	_was = false

func before(w: Walker4, i: Intent) -> void:
	var press := i.use and not _was
	_was = i.use
	if held == null and press:
		held = focus(w)
	if held == null:
		return
	if not i.use:
		held = null
		return
	i.use = false
	_w = w.feet.w
	_fell = w.fell
	var dw := w.to_world(w.slice.A * i.slide * Walker4.SLIDE * Walker4.DT).w
	if dw != 0.0 and not held.can_move(w.space, dw, w):
		i.slide = 0.0
		if not _pushed:
			w.events.append("refused")
		_pushed = true
	else:
		_pushed = false

func step(w: Walker4, _i: Intent) -> void:
	if held == null:
		return
	if w.fell != _fell:
		let_go()
		return
	held.shift += w.feet.w - _w
