extends SceneTree
## T2319: every room's route as data (godot --headless -s res://dress/route_tool.gd): its path played on a room of its own, his feet where he walked
## ([x, y, z, w, ux, uy, uz]; w: the slice's there on a bent one), a point each 0.3 m or 0.25 along w, to res://dress/routes.json.

func _init() -> void:
	var out := {}
	var rooms: Array[Room4] = [Hub.find("")]
	rooms.append_array(Hub.rooms())
	for r in rooms:
		out["chamber" if r.id == "" else r.id] = Routes.walk(r)
	var f := FileAccess.open("res://dress/routes.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "", false) + "\n")
	f.close()
	for id in out:
		print("ROUTE %s points=%d" % [id, out[id].size()])
	quit()
