extends "res://rooms/chamber.gd"
## The whole hall (res://pack/hall.glb) about the chamber: he plays the chamber (its colliders, its route, its stair) and
## sees the hall past the chamber's bay, as the hall bench draws it.

## The chamber's box (pack coordinates, film/hall/export.py BAY): the hall's faces inside it are the chamber's.
const BAY := AABB(Vector3(-7.0, -14.5, -6.5), Vector3(16.0, 13.5, 14.5))
## Drawn whole in both packs: the chamber's are kept.
const BESIDE := ["ghost", "mist"]

static var _hall: Array[Pack4.Loft]

func _init() -> void:
	super()
	id = "hall"

## The chamber's lofts but its roots (the hall's own, by distance), then the hall's but those beside the cut and its
## faces inside the bay.
func drawn() -> Array[Pack4.Loft]:
	if _hall.is_empty():
		for lo in super():
			if lo.name != "root":
				_hall.append(lo)
		for lo in Pack4.read("res://pack/hall.glb").lofts:
			if lo.material in BESIDE:
				continue
			if lo.name != "root":
				lo.tris = outside(lo)
			if not lo.tris.is_empty():
				_hall.append(lo)
	return _hall

## The loft's triangles with a corner outside the bay (a pair's corner as its key-0 vertex).
static func outside(lo: Pack4.Loft) -> PackedInt32Array:
	var k := lo.keys[0]
	var inside := PackedByteArray()
	inside.resize(k.size() + lo.pairs.size() / 2)
	var lo_b := BAY.position
	var hi_b := BAY.end
	for i in k.size():
		var p := k[i]
		inside[i] = int(p.x >= lo_b.x and p.y >= lo_b.y and p.z >= lo_b.z and p.x <= hi_b.x and p.y <= hi_b.y and p.z <= hi_b.z)
	for j in lo.pairs.size() / 2:
		inside[k.size() + j] = inside[lo.pairs[2 * j]]
	var out := PackedInt32Array()
	var t := lo.tris
	for i in range(0, t.size(), 3):
		if inside[t[i]] + inside[t[i + 1]] + inside[t[i + 2]] < 3:
			out.append(t[i])
			out.append(t[i + 1])
			out.append(t[i + 2])
	return out
