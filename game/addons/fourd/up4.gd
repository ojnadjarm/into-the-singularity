class_name Up4
extends Mechanic4
## The up-switch: a step onto a flight whose up differs turns him and his view to it, off it onto level ground back
## (the rule is Walker4's `turns` and `rest`).

func _init() -> void:
	id = "up"
	name = "Up"
	does = "Walk onto a flight lying on its side: your up turns to it; walk off it onto level ground: it turns back."
	verbs = PackedStringArray(["fwd", "strafe"])
	room = "res://rooms/side.gd"
