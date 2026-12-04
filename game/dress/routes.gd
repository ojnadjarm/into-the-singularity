class_name Routes
extends RefCounted
## A room's route (T2319): where its path takes him, as the detail layer's data (dress/route_tool.gd keeps them in routes.json).

static func walk(room: Room4) -> Array:
	var twin: Room4 = room.get_script().new()
	var out: Array = []
	var last := [Vector4.INF]
	var note := func(w: Walker4) -> void:
		var f := w.feet
		var at := Vector3(f.x, f.y, f.z)
		var here: float = w.space.field.call(at) if w.space.field.is_valid() else f.w
		var p := Vector4(f.x, f.y, f.z, here)
		var was: Vector4 = last[0]
		if was == Vector4.INF or Vector3(was.x, was.y, was.z).distance_to(at) >= 0.3 or absf(was.w - here) >= 0.25:
			last[0] = p
			out.append([snappedf(f.x, 0.01), snappedf(f.y, 0.01), snappedf(f.z, 0.01), snappedf(here, 0.01), w.up.x, w.up.y, w.up.z])
	note.call(twin.walker())
	if not twin.path.is_empty():
		twin.play(twin.path, note)
	return out
