class_name Room4
extends RefCounted
## A mechanic's test room: a level, his start, and the bot's path that ends out (the pilot's demos pattern).

var id := ""
var mechanic := ""
var start: Vector4
var up := Vector3(0, 0, 1)
var heading := 0.0
## [{Intent field: value}, ticks] parts, at 60 Hz.
var path: Array = []

func space() -> Space4:
	return null

## The flights whose up he turns to.
func turns() -> Array:
	return []

func out(_w: Walker4) -> bool:
	return false

func ticks() -> int:
	var n := 0
	for p in path:
		n += p[1]
	return n

## Him at the start, facing the heading.
func walker() -> Walker4:
	var w := Walker4.new(space(), start, up)
	w.slice.yaw(heading)
	w.turns = turns()
	return w

## A path played on w (a new walker by default); each(w) after every tick.
func play(p: Array, each := Callable(), w: Walker4 = null) -> Walker4:
	if w == null:
		w = walker()
	for part in p:
		var i := Intent.new()
		for k in part[0]:
			i.set(k, part[0][k])
		for t in part[1]:
			w.tick(i)
			if each.is_valid():
				each.call(w)
	return w
