extends Room4
## Overturn's second room: a ledge over a pit; from its edge a flight of eight climbs to a blank wall, and the only door
## is low in that wall, at the pit's floor 2.6 m down. A wheel on the ledge turns the flight in (z, w) about its middle:
## a quarter turn closes it into a slab (its height laid along w), a half turn opens it again hanging upside down, its
## treads facing down, from over the ledge's edge to the door. He flips onto it (M1b), climbs it down and flips off it
## onto the pit's floor by the door. Out of sight of the other rooms, 210 m along x.

const X0 := 210.0
const CEIL := 5.0
## The ledge's edge, the flight's foot there; steps, run, rise, width, thickness under a tread, its span along w.
const EDGE := X0 + 4.0
const STEPS := 8
const RUN := 0.35
const RISE := 0.3
const WIDTH := 1.6
const TH := 0.3
const SPAN := Vector2(-0.3, 0.3)
## The blank wall at the flight's top, the pit's floor, the low doorway's half width and height.
const WALL := EDGE + STEPS * RUN
const PIT := -2.6
const DOOR := [0.9, 1.9]
## The wheel on the ledge, to his left.
const WHEEL := Vector3(X0 + 3.0, 1.6, 1.4)

var wheel: Wheel4.Wheel
var _s: Space4

func _init() -> void:
	id = "overturn"
	mechanic = "overturn"
	start = Vector4(X0 + 1.0, 0, 0, 0)
	heading = 0.0
	path = [[{"fwd": 1.0}, 50], [{"yaw": PI / 2}, 1], [{"use": true, "slide": 1.0}, 1], [{"use": true}, 52],
		[{"use": true, "slide": 1.0}, 1], [{"use": true}, 52], [{}, 1], [{"yaw": -PI / 2}, 1], [{"fwd": 1.0}, 300]]

## The flight from foot (the middle of its first riser's base, at the ledge's edge) as a body the wheel turns about
## its middle in (z, w).
static func flight(foot: Vector3) -> Wheel4.Turned:
	var spans := PackedVector2Array()
	spans.resize(STEPS)
	spans.fill(SPAN)
	var fl := Space4.Flight.new(foot, Vector3(1, 0, 0), Vector3(0, 0, 1), STEPS, RUN, RISE, WIDTH, TH, spans)
	var mid := Vector4(foot.x + STEPS * RUN / 2.0, foot.y, foot.z + (STEPS * RISE - TH) / 2.0, (SPAN.x + SPAN.y) / 2.0)
	var t := Wheel4.Turned.new(mid, 2)
	t.add_flight(fl, "step")
	return t

func space() -> Space4:
	if _s == null:
		_s = Space4.new()
		for b in _stone():
			_s.add(Space4.Box.new(b[0], b[1]))
		wheel = Wheel4.Wheel.new(WHEEL, Vector3(0, 1, 0), flight(Vector3(EDGE, 0, 0)))
		_s.wheels.append(wheel)
	return _s

## Him at the start, the flight upright.
func walker() -> Walker4:
	space()
	var w := super()
	wheel.put(_s, 0, w)
	if mech():
		mech().reset()
	return w

## Through the low doorway, on his feet.
func out(w: Walker4) -> bool:
	return w.feet.x > WALL + 0.5 and absf(w.feet.z - PIT) < 0.05 and w.up == Vector3(0, 0, 1)

## A flame in the low passage past the door, the moon over the flight, a low fill by the wheel.
func lights() -> Array[Room4.Lit]:
	return [Room4.Lit.new("flame", Vector3(WALL + 1.6, -0.9, PIT + 1.8), 0.0, 170.0),
		Room4.Lit.new("shaft", Vector3(EDGE + 1.2, -0.8, CEIL - 0.3), 0.0, 380.0, 100.0, Color(0.34, 0.5, 1.0)),
		Room4.Lit.new("fill", Vector3(X0 + 1.5, 0.8, 2.6), 0.0, 30.0)]

## Stone: the ledge, the pit's floor running on through the door, the walls, the blank wall with its low doorway, the
## low passage, the ceiling, the wheel's post.
static func _stone() -> Array:
	var y: float = DOOR[0]
	var top: float = PIT + DOOR[1]
	var far := WALL + 3.0
	return [
		[Vector4(X0 - 1.0, -2.0, -0.4, -60), Vector4(EDGE, 2.0, 0, 60)],
		[Vector4(X0 - 1.0, -2.0, PIT - 0.4, -60), Vector4(far, 2.0, PIT, 60)],
		[Vector4(X0 - 1.3, -2.3, PIT - 0.4, -60), Vector4(WALL, -2.0, CEIL, 60)],
		[Vector4(X0 - 1.3, 2.0, PIT - 0.4, -60), Vector4(WALL, 2.3, CEIL, 60)],
		[Vector4(X0 - 1.3, -2.0, PIT - 0.4, -60), Vector4(X0 - 1.0, 2.0, CEIL, 60)],
		[Vector4(WALL, -2.3, PIT - 0.4, -60), Vector4(WALL + 0.3, -y, CEIL, 60)],
		[Vector4(WALL, y, PIT - 0.4, -60), Vector4(WALL + 0.3, 2.3, CEIL, 60)],
		[Vector4(WALL, -y, top, -60), Vector4(WALL + 0.3, y, CEIL, 60)],
		[Vector4(WALL + 0.3, -1.2, PIT - 0.4, -60), Vector4(far, -0.9, top + 0.3, 60)],
		[Vector4(WALL + 0.3, 0.9, PIT - 0.4, -60), Vector4(far, 1.2, top + 0.3, 60)],
		[Vector4(WALL + 0.3, -1.2, top, -60), Vector4(far, 1.2, top + 0.3, 60)],
		[Vector4(far, -1.2, PIT - 0.4, -60), Vector4(far + 0.3, 1.2, top + 0.3, 60)],
		[Vector4(X0 - 1.3, -2.3, CEIL, -60), Vector4(WALL + 0.3, 2.3, CEIL + 0.3, 60)],
		[Vector4(WHEEL.x - 0.12, WHEEL.y + 0.25, 0, -60), Vector4(WHEEL.x + 0.12, 2.0, WHEEL.z + 0.2, 60)],
	]

## The stone as lofts to draw (the flight is its wheel's).
static func lofts() -> Array[Pack4.Loft]:
	var out: Array[Pack4.Loft] = []
	for b in _stone():
		out.append(box_loft("overturn_stone_%d" % out.size(), "stone", b[0], b[1]))
	return out
