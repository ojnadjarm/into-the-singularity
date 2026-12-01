class_name Up4
extends Mechanic4
## The up-switch: a step onto a flight whose up differs turns him and his view to it, onto one hung overhead flips him,
## off it onto level ground back (the rule is Walker4's `turns` and `rest`; rooms side.gd and hung.gd).

func _init() -> void:
	id = "up"
	name = "Up"
	does = "Walk onto a flight lying on its side: your up turns to it; off an edge under one hung upside down: you flip onto it; walk off it onto level ground: it turns back."
	verbs = PackedStringArray(["fwd", "strafe"])
	room = "res://rooms/side.gd"
