extends "res://rooms/chamber.gd"
## The slide's room: the L0 route, out on the gallery beyond the door only by sliding along w (ROUTE.md).

func _init() -> void:
	super()
	id = "slide"
	mechanic = "slide"
	path = [[{"slide": 1.0}, 70], [{"fwd": 1.0}, 104], [{"slide": 1.0}, 80], [{"fwd": 1.0}, 124], [{"slide": -1.0}, 150],
		[{"yaw": PI / 2}, 1], [{"fwd": 1.0}, 100]]

## On the gallery: the near wall's walk along the parapet.
func out(w: Walker4) -> bool:
	return w.feet.x > -6.8 and w.feet.x < -0.5 and w.feet.y > -12.5 and w.feet.y < -11.3 and absf(w.feet.z) < 0.05
