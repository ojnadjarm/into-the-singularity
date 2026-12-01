extends "res://rooms/chamber.gd"
## The up room: at w 0 the L0 flight's lower half lies on its side; out on its top tread, his up turned to the flight's.

func _init() -> void:
	super()
	id = "side"
	mechanic = "up"
	path = [[{"fwd": 1.0}, 150]]

func out(w: Walker4) -> bool:
	return w.up == Vector3(0, 1, 0) and absf(w.height() - (-9.6 + 10 * RISE)) < 1e-3
