extends SceneTree
## T2319 census (godot --headless -s res://dress/census.gd): each prop kind's triangles, and what every room is given (sites, props, marks, triangles, ms to plan).

func _init() -> void:
	for kind in Props4.KINDS:
		print("PROP %s %s" % [kind, " ".join(Props4.of(kind).map(func(m: Props4.Made) -> String: return "%d(%.2fx%.2fx%.2f)" % [m.tris, m.wide, m.deep, m.tall]))])
	var rooms: Array[Room4] = [Hub.find("")]
	rooms.append_array(Hub.rooms())
	for r in rooms:
		var p := Dress4.of(r)
		var by := {}
		var tris := 0
		for i in p.props:
			by[i.kind] = by.get(i.kind, 0) + 1
			tris += Props4.of(i.kind)[i.variant].tris
		var kinds := by.keys()
		kinds.sort_custom(func(a: String, b: String) -> bool: return by[a] > by[b])
		print("ROOM %s %s cells=%d sites=%d props=%d marks=%d tris=%d ms=%.0f | %s" % ["chamber" if r.id == "" else r.id, p.kinds, p.cells, p.sites, p.props.size(), p.marks.size(), tris, p.ms,
			" ".join(kinds.map(func(k: String) -> String: return "%s:%d" % [k, by[k]]))])
	quit()
