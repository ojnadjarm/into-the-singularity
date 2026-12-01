extends Room4
## Rooms in the chamber (res://pack/chamber.json): the L0 flight's lower half lies on its side on w < 0.75 (film/hall/route.py).

const RUN := 6.7 / 23
const RISE := 4.58 / 23
## The L0 start on the low landing, facing the flight.
const START := Vector4(7.6, -8.5, -4.6, 0.0)

static var _space: Space4

func _init() -> void:
	start = START
	heading = PI

func space() -> Space4:
	if _space == null:
		_space = Space4.read("res://pack/chamber.json")
	return _space

func turns() -> Array:
	return chamber_turns()

## The lower half on its side: treads facing +y, climbing along -x.
static func chamber_turns() -> Array:
	var spans := PackedVector2Array()
	spans.resize(10)
	spans.fill(Vector2(-60.0, 0.75))
	return [Space4.Flight.new(Vector3(6.5, -9.6, -3.8), Vector3(-1, 0, 0), Vector3(0, 1, 0), 10, RUN, RISE, 2.6, 0.5, spans, 0.03)]
