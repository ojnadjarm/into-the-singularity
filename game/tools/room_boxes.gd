extends Node
## Writes pack/rooms/<id>.json for every hub room with lofts() (film/hall/dress.py dresses them): its drawn boxes (name,
## material, span, ws, one [lo, hi] a key), his start, its lights, its bodies' boxes by kind (a root: the end it
## grows from, its side, its twigs, for film/hall/growth.py), the bot's walk (his feet and up every 6th tick, for
## film/hall/breach.py); then quits.

const OUT := "res://pack/rooms"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var n := 0
	for r in Hub.rooms():
		if not r.has_method("lofts"):
			continue
		var f := FileAccess.open("%s/%s.json" % [OUT, r.id], FileAccess.WRITE)
		f.store_string(JSON.stringify(room(r)))
		f.close()
		n += 1
		print("ROOM_BOXES %s" % r.id)
	print("ROOM_BOXES done rooms=%d" % n)
	get_tree().quit()

## The room as data.
static func room(r: Room4) -> Dictionary:
	var boxes := []
	for lo in r.call("lofts"):
		if lo.drawn:
			boxes.append(loft(lo))
	var lights := []
	for l in r.lights():
		lights.append({"kind": l.kind, "at": _v(l.at), "w": l.w, "watts": l.watts, "reach": l.reach,
			"color": [l.color.r, l.color.g, l.color.b]})
	var space := r.space()
	var bodies := []
	for b in space.bodies:
		bodies.append(body(r, b, ""))
	for bed in space.beds:
		bodies.append(body(r, bed.tree, "tree"))
	var walk := []
	var n := [0]
	r.play(r.path, func(w: Walker4) -> void:
		if n[0] % 6 == 0:
			walk.append(_v(w.feet) + _v(w.up))
		n[0] += 1)
	return {"id": r.id, "start": _v(r.start), "heading": r.heading, "up": _v(r.up), "lamp_lit": r.lamp_lit,
		"boxes": boxes, "lights": lights, "bodies": bodies, "walk": walk}

## A drawn loft as boxes: one [lo, hi] a key (absolute), its span and ws.
static func loft(lo: Pack4.Loft) -> Dictionary:
	var keys := []
	for k in lo.keys.size():
		var a := Vector3(INF, INF, INF)
		var b := -a
		for i in lo.keys[0].size():
			var p: Vector3 = lo.keys[0][i] + (lo.keys[k][i] if k > 0 else Vector3.ZERO)
			a = a.min(p)
			b = b.max(p)
		assert(lo.keys[0].size() == 8, "%s is not a box" % lo.name)
		keys.append([_v(a), _v(b)])
	return {"name": lo.name, "material": lo.material, "span": [lo.span.x, lo.span.y], "ws": Array(lo.ws), "keys": keys}

## A body's boxes and loft names with its kind: the room's bar, slab or door, a root, a tree.
static func body(r: Room4, b: Body4, kind: String) -> Dictionary:
	if kind == "":
		kind = "root" if b is Growth4.Root else "body"
		for k in ["bar", "slab", "door"]:
			if k in r and r.get(k) == b:
				kind = k
	var shapes := []
	for m in b.parts:
		if m.base is Space4.Box:
			shapes.append([_v(m.base.lo), _v(m.base.hi)])
	var out := {"kind": kind, "lofts": b.lofts.map(func(lo: Pack4.Loft) -> String: return lo.name), "boxes": shapes}
	if b is Growth4.Root:
		out.merge({"from": b.from, "side": signf(b.aside), "twigs": b.twigs.map(func(t: Array) -> Array: return [_v(t[0]), _v(t[1]), t[2]])})
	return out

static func _v(v: Variant) -> Array:
	if v is Vector4:
		return [v.x, v.y, v.z, v.w]
	return [v.x, v.y, v.z]
