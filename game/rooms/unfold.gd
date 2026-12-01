extends Room4
## Overturn's first room, the unfold: a ledge, a 3 m gap with nothing under it, a doorway past it. Mid-gap a stone stub
## 0.4 m long, there on every w he can reach (3 m along w), iron-banded every 0.6 m along w. A wheel at the edge turns
## it a quarter turn in (x, w): its length along w swings out into the room, a 3 m bridge at his w; he walks over.
## Out of sight of the other rooms, 180 m along x.

const X0 := 180.0
const CEIL := 5.0
## The gap along x, the pit's floor.
const GAP := Vector2(X0 + 3.0, X0 + 6.0)
const PIT := -6.0
## The far wall, its doorway's half width and top.
const END := X0 + 10.0
const DOOR := [0.6, 2.2]
## The stub: its middle, its half length along x, its top at the ledges' height; five stones along w (its own), each
## [w from, w to, half width, depth], so what the turn brings in from along w has its own shape.
const MID := Vector4(X0 + 4.5, 0.0, 0.0, 0.0)
const HALF_X := 0.2
const STONES := [[-1.5, -0.9, 0.5, 0.22], [-0.9, -0.3, 0.72, 0.34], [-0.3, 0.3, 0.8, 0.3], [0.3, 0.9, 0.64, 0.4], [0.9, 1.5, 0.58, 0.2]]
## The iron bands at the stones' joints: half thickness along w, how far they stand off the stone.
const BAND := 0.04
const OFF := 0.02
## The wheel at the edge, to his left, its axle across the way.
const WHEEL := Vector3(X0 + 2.4, 1.6, 1.4)

var wheel: Wheel4.Wheel
var _s: Space4

func _init() -> void:
	id = "unfold"
	mechanic = "overturn"
	start = Vector4(X0, 0, 0, 0)
	heading = 0.0
	path = [[{"fwd": 1.0}, 60], [{"yaw": PI / 2}, 1], [{"use": true, "slide": 1.0}, 1], [{"use": true}, 52], [{}, 1],
		[{"yaw": -PI / 2}, 1], [{"fwd": 1.0}, 120]]

## The stub, its stones and bands, as a body the wheel turns about mid (the top of its middle).
static func stub(mid: Vector4) -> Wheel4.Turned:
	var t := Wheel4.Turned.new(mid, 0)
	for s in STONES:
		t.add(mid + Vector4(-HALF_X, -s[2], -s[3], s[0]), mid + Vector4(HALF_X, s[2], 0, s[1]), "stone")
	for i in range(1, STONES.size()):
		var y: float = maxf(STONES[i - 1][2], STONES[i][2]) + OFF
		var z: float = maxf(STONES[i - 1][3], STONES[i][3]) + OFF
		var w: float = STONES[i][0]
		t.add(mid + Vector4(-HALF_X - OFF, -y, -z, w - BAND), mid + Vector4(HALF_X + OFF, y, OFF, w + BAND), "iron", false)
	return t

func space() -> Space4:
	if _s == null:
		_s = Space4.new()
		for b in _stone():
			_s.add(Space4.Box.new(b[0], b[1]))
		wheel = Wheel4.Wheel.new(WHEEL, Vector3(0, 1, 0), stub(MID))
		_s.wheels.append(wheel)
	return _s

## Him at the start, the stub at rest across the gap.
func walker() -> Walker4:
	space()
	wheel.put(_s, 0)
	if mech():
		mech().reset()
	return super()

## On the far ledge.
func out(w: Walker4) -> bool:
	return w.feet.x > GAP.y + 0.5 and absf(w.feet.z) < 0.05

## The moon down into the gap, a flame by the far doorway, a low fill by the wheel.
func lights() -> Array[Room4.Lit]:
	return [Room4.Lit.new("shaft", Vector3(X0 + 4.5, -0.6, CEIL - 0.3), 0.0, 380.0, 100.0, Color(0.34, 0.5, 1.0)),
		Room4.Lit.new("flame", Vector3(END - 0.25, -1.2, 1.9), 0.0, 150.0),
		Room4.Lit.new("fill", Vector3(X0 + 1.0, 0.8, 2.6), 0.0, 30.0)]

## Stone: the two ledges, the pit's floor, the walls and the doorway, the ceiling, the wheel's post.
static func _stone() -> Array:
	var y: float = DOOR[0]
	return [
		[Vector4(X0 - 1.0, -2.0, -0.4, -60), Vector4(GAP.x, 2.0, 0, 60)],
		[Vector4(GAP.y, -2.0, -0.4, -60), Vector4(END, 2.0, 0, 60)],
		[Vector4(GAP.x, -2.0, PIT - 0.4, -60), Vector4(GAP.y, 2.0, PIT, 60)],
		[Vector4(X0 - 1.3, -2.3, PIT - 0.4, -60), Vector4(END + 2.0, -2.0, CEIL, 60)],
		[Vector4(X0 - 1.3, 2.0, PIT - 0.4, -60), Vector4(END + 2.0, 2.3, CEIL, 60)],
		[Vector4(X0 - 1.3, -2.0, -0.4, -60), Vector4(X0 - 1.0, 2.0, CEIL, 60)],
		[Vector4(END, -2.0, -0.4, -60), Vector4(END + 0.3, -y, CEIL, 60)],
		[Vector4(END, y, -0.4, -60), Vector4(END + 0.3, 2.0, CEIL, 60)],
		[Vector4(END, -y, DOOR[1], -60), Vector4(END + 0.3, y, CEIL, 60)],
		[Vector4(END + 0.3, -2.0, -0.4, -60), Vector4(END + 2.0, 2.0, 0, 60)],
		[Vector4(END + 2.0, -2.3, -0.4, -60), Vector4(END + 2.3, 2.3, CEIL, 60)],
		[Vector4(X0 - 1.3, -2.3, CEIL, -60), Vector4(END + 2.3, 2.3, CEIL + 0.3, 60)],
		[Vector4(WHEEL.x - 0.12, WHEEL.y + 0.25, 0, -60), Vector4(WHEEL.x + 0.12, 2.0, WHEEL.z + 0.2, 60)],
	]

## The stone as lofts to draw (the stub is its wheel's).
static func lofts() -> Array[Pack4.Loft]:
	var out: Array[Pack4.Loft] = []
	for b in _stone():
		out.append(box_loft("unfold_stone_%d" % out.size(), "stone", b[0], b[1]))
	return out
