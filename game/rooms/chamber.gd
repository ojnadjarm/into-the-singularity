extends Room4
## Rooms in the chamber (res://pack/chamber.json): the L0 flight's lower half lies on its side on w < 0.75 (film/hall/route.py).

const RUN := 6.7 / 23
const RISE := 4.58 / 23
## The L0 start on the low landing, facing the flight.
const START := Vector4(7.6, -8.5, -4.6, 0.0)

static var _space: Space4
static var _drawn: Array[Pack4.Loft]
## The hall rig's lights that reach none of it, left unbuilt (T2262: each still sampled its shadow over the whole frame).
var unlit: Array = []

func _init() -> void:
	start = START
	heading = PI
	key = true

func space() -> Space4:
	if _space == null:
		_space = Space4.read("res://pack/chamber.json")
	return _space

func turns() -> Array:
	return chamber_turns()

## Its lofts as drawn (res://pack/chamber.glb).
func drawn() -> Array[Pack4.Loft]:
	if _drawn.is_empty():
		_drawn = Pack4.read("res://pack/chamber.glb").lofts
	return _drawn

## None of its own: the hall's rig lights it.
func lights() -> Array[Room4.Lit]:
	return []

## The lower half on its side (treads facing +y, climbing along -x) and the upper half hung upside down from 2.4 m over
## the top landing (treads facing -z, climbing along +x).
static func chamber_turns() -> Array:
	var side := PackedVector2Array()
	side.resize(10)
	side.fill(Vector2(-60.0, 0.75))
	var hung := PackedVector2Array()
	hung.resize(12)
	hung.fill(Vector2(-60.0, 2.35))
	return [Space4.Flight.new(Vector3(6.5, -9.6, -3.8), Vector3(-1, 0, 0), Vector3(0, 1, 0), 10, RUN, RISE, 2.6, 0.5, side, 0.03),
		Space4.Flight.new(Vector3(6.5 - 23 * RUN, -8.5, -4.6 + 23 * RISE + 2.4), Vector3(1, 0, 0), Vector3(0, 0, -1), 12, RUN, RISE, 2.6, 0.5,
			hung, 0.03)]
