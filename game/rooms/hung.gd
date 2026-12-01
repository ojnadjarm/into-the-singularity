extends "res://rooms/chamber.gd"
## The flip's room: from the top landing at w 1.4 (where no upright flight goes on) he flips onto the upper half hung
## upside down, climbs it, and off its top end flips back down onto step 10; out there only over the hung flight.

## Step 10, the turning tread: its tread's height and its run along x.
const TREAD := -4.6 + 11 * RISE
const RUN10 := Vector2(6.5 - 11 * RUN, 6.5 - 10 * RUN)

func _init() -> void:
	super()
	id = "hung"
	mechanic = "up"
	start = Vector4(-1.0, -8.5, -0.02, 1.4)
	heading = 0.0
	path = [[{"fwd": 1.0}, 112], [{}, 60]]

func out(w: Walker4) -> bool:
	return w.up == Vector3(0, 0, 1) and absf(w.height() - TREAD) < 1e-3 and w.feet.x > RUN10.x and w.feet.x < RUN10.y
