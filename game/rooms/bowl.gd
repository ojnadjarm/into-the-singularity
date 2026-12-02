extends Room4
## The bowl's room (port of the pilot's bowl hall, T1835, along +x): a hall open along w from 0.5 to 5.5, three alcoves
## at its far end on w 1, 3 and 5: he starts on the empty one's; a bowl tipped ana shows the gold (the way out), kata the
## cold eye; left in place, he walks up it.

const TWIST := preload("res://rooms/twist.gd")
const HALL_X := 9.0
const ALCOVE_X := 11.0
const ALCOVE_W := [1.0, 3.0, 5.0]
const ALCOVE_H := 0.6
const START := Vector4(1.5, 0, 0, 3.0)
const GOLD := Vector4(10.3, 0, 1.4, 5.0)
const EYE := Vector4(10.3, 0, 1.4, 1.0)
## Past this x he is in an alcove: the gold's lets him out.
const IN_X := 9.5
const WALLS := [
	[Vector4(-1, -3, -0.5, -60), Vector4(12, 3, 0, 60), "step"],
	[Vector4(-1, -3, 2.8, -60), Vector4(12, 3, 3.3, 60), "stone"],
	[Vector4(-1, -3, 0, -60), Vector4(0, 3, 2.8, 60), "stone"],
	[Vector4(0, -3, 0, -60), Vector4(12, -2, 2.8, 60), "stone"],
	[Vector4(0, 2, 0, -60), Vector4(12, 3, 2.8, 60), "stone"],
	[Vector4(9, -2, 0, -60), Vector4(11, -0.9, 2.8, 60), "stone"],
	[Vector4(9, 0.9, 0, -60), Vector4(11, 2, 2.8, 60), "stone"],
	[Vector4(9, -0.9, 2.2, -60), Vector4(11, 0.9, 2.8, 60), "stone"],
	[Vector4(11, -2, 0, -60), Vector4(12, 2, 2.8, 60), "stone"],
	[Vector4(9, -0.9, 0, -60), Vector4(11, 0.9, 2.2, 0.4), "stone"],
	[Vector4(9, -0.9, 0, 1.6), Vector4(11, 0.9, 2.2, 2.4), "stone"],
	[Vector4(9, -0.9, 0, 3.6), Vector4(11, 0.9, 2.2, 4.4), "stone"],
	[Vector4(9, -0.9, 0, 5.6), Vector4(11, 0.9, 2.2, 60), "stone"],
	[Vector4(0.02, -1.98, 0.02, -60), Vector4(8.98, 1.98, 2.78, 0.5), "dark"],
	[Vector4(0.02, -1.98, 0.02, 5.5), Vector4(8.98, 1.98, 2.78, 60), "dark"],
]

var _space: Space4

func _init() -> void:
	id = "bowl"
	mechanic = "twist"
	start = START
	# bend kata: the cold eye; tip it ana: the gold; let go, slide ana to the gold's w, walk in
	path = [[{"turn": true, "slide": -1.0}, 36], [{"turn": true}, 72], [{"turn": true, "slide": 1.0}, 72], [{"turn": true}, 84],
		[{}, 60], [{"slide": 1.0}, 99], [{"fwd": 1.0}, 240]]

func space() -> Space4:
	if _space == null:
		_space = Space4.new()
		for b in WALLS:
			_space.add(Space4.Box.new(b[0], b[1]))
	return _space

## A flame on the wall behind him, a moon from over his start raking the hall's length of wall and floor (the bend's read) and its bounce.
func lights() -> Array[Room4.Lit]:
	var moon := Room4.Lit.new("moon", Vector3(0.4, -0.5, 2.4), 3.0, 700.0, 2.6, RoomRig4.COLD, Vector3(7.0, 1.95, 0.9), 50.0)
	return [flame_behind(), moon, RoomRig4.bounce_of(moon, space())]

## In the gold's alcove.
func out(w: Walker4) -> bool:
	return w.feet.x > IN_X and w.feet.w > ALCOVE_W[2] - 1.0

static func lofts() -> Array[Pack4.Loft]:
	var out_: Array[Pack4.Loft] = []
	for b in WALLS:
		out_.append(TWIST.loft("bowl_%d" % out_.size(), b[2], Vector2(b[0].w, b[1].w), [b[0].w], [[b[0], b[1]]]))
	return out_
