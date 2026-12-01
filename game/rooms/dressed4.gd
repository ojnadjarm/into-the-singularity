class_name Dressed4
extends RefCounted
## A room's lofts as drawn: its dressed pack (res://pack/rooms/<id>.glb, film/hall/dress.py from tools/room_boxes.tscn)
## when it has one, else its boxes (lofts()); none for a room without lofts().

static var _packs := {}

static func path(r: Room4) -> String:
	return "res://pack/rooms/%s.glb" % r.id

static func lofts(r: Room4) -> Array[Pack4.Loft]:
	var out: Array[Pack4.Loft] = []
	if not r.has_method("lofts"):
		return out
	if FileAccess.file_exists(path(r)):
		if not _packs.has(r.id):
			_packs[r.id] = Pack4.read(path(r)).lofts
		out.assign(_packs[r.id])
	else:
		out.assign(r.call("lofts"))
	return out
