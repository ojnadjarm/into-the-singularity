class_name Seal4
extends Mechanic4
## Far shadow (M8): a seal in the floor under a thick light knows lit from shaded; while lit it holds its door shut.
## Shaded by anything within the light's reach along w, from any room beside his, its door steps aside along w.

## Seconds a door takes to open or shut.
const GO := 0.8

## A seal: where it lies (pack), its w, its light (place and w) and that light's reach, the door it holds.
class Mark:
	var at: Vector3
	var w := 0.0
	var light: Vector4
	var reach := 1.5
	var door: Body4
	## The door's shift when open: off his w, into the room beside.
	var open := 1.2
	var lit := true

	func _init(at_: Vector3, w_: float, light_: Vector4, reach_: float, door_: Body4 = null) -> void:
		at = at_
		w = w_
		light = light_
		reach = reach_
		door = door_

	## Its light reaches its w and nothing within the reach stands between.
	func sees(space: Space4) -> bool:
		return Light4.gain(light.w - w, reach) > 0.0 and not space.shaded(Vector3(light.x, light.y, light.z), at, w, reach)

func _init() -> void:
	id = "seal"
	name = "Far shadow"
	does = "A great light shines through the rooms beside yours: what stands in it there throws its shadow here. Shade the seal and its door opens."
	verbs = PackedStringArray(["slide"])
	room = "res://rooms/seal.gd"

## Each seal lit or shaded; its door moves toward shut or open, never onto him.
func step(w: Walker4, _i: Intent) -> void:
	var moved := false
	for m in w.space.seals:
		m.lit = m.sees(w.space)
		if m.door == null:
			continue
		var target: float = 0.0 if m.lit else m.open
		var most: float = absf(m.open) / GO * Walker4.DT
		var dw := clampf(target - m.door.shift, -most, most)
		if dw == 0.0:
			continue
		var was: float = m.door.shift
		m.door.shift += dw
		if w.space.is_free(w.feet, w.up):
			moved = true
		else:
			m.door.shift = was
	if moved:
		Light4.stir += 1
