extends "res://rooms/chamber.gd"
## The blink's room: a cell on the chamber's floor before the door, its front wall on every w within 1.5 of his and rock
## on w 0.4..1.5 each side of his, so neither a walk nor a slide leaves it; a blink of 2 does, then one back to w 0 at the
## door (open only near w 0) and out on the gallery.

## The walls added to the chamber, (lo, hi) pack boxes: the cell's sides and back on every w, its front wall, the rock.
const WALLS := [
	[Vector4(-2.9, -7.2, 0, -60), Vector4(-2.6, -4.1, 3, 60)],
	[Vector4(-0.6, -7.2, 0, -60), Vector4(-0.3, -4.1, 3, 60)],
	[Vector4(-2.9, -4.4, 0, -60), Vector4(-0.3, -4.1, 3, 60)],
	[Vector4(-2.9, -7.2, 0, -1.5), Vector4(-0.3, -6.9, 3, 1.5)],
	[Vector4(-2.6, -6.9, 0, 0.4), Vector4(-0.6, -4.4, 3, 1.5)],
	[Vector4(-2.6, -6.9, 0, -1.5), Vector4(-0.6, -4.4, 3, -0.4)],
]
const QUAD := [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]

## The bounce's share of the rule's, inside four walls 2 m apart.
const SHUT := 0.1
## The floor's top under the cell.
const FLOOR := -0.00038

static var _cell: Space4

func _init() -> void:
	super()
	id = "blink"
	unlit = ["beam", "shaft"]
	mechanic = "blink"
	start = Vector4(-1.5, -5.0, FLOOR, 0.0)
	heading = -PI / 2
	path = [[{"blink": true, "slide": 1.0}, 50], [{}, 1], [{"fwd": 1.0}, 140], [{"blink": true, "slide": -1.0}, 50], [{}, 1],
		[{"fwd": 1.0}, 60]]

func space() -> Space4:
	if _cell == null:
		_cell = Space4.read("res://pack/chamber.json")
		for b in WALLS:
			_cell.add(Space4.Box.new(b[0], b[1]))
		breach(_cell)
	return _cell

## A flame behind him, a moon down through the ceiling's break onto the walled-up doorway, its bounce (the cell is
## shut round it: a share of the rule's); on the hall's rig, so none thick.
func lights() -> Array[Room4.Lit]:
	var moon := Room4.Lit.new("moon", Vector3(-1.9, -4.2, 6.0), 0.0, 3000.0, RoomRig4.FLAME_REACH, RoomRig4.COLD,
		Vector3(-1.8, -6.9, 1.3), 25.0)
	var bounce := RoomRig4.bounce_of(moon, space())
	bounce.watts *= SHUT
	return [flame_behind(15.0), moon, bounce]

## On the gallery beyond the door, as the slide room's.
func out(w: Walker4) -> bool:
	return w.feet.x > -6.8 and w.feet.x < -0.5 and w.feet.y > -12.5 and w.feet.y < -11.3 and absf(w.feet.z) < 0.05

## The walls as lofts to draw: one key, square ends at their span.
static func lofts() -> Array[Pack4.Loft]:
	var out: Array[Pack4.Loft] = []
	for b in WALLS:
		var lo := Pack4.Loft.new()
		lo.name = "blink_wall_%d" % out.size()
		lo.material = "stone"
		lo.drawn = true
		lo.span = Vector2(b[0].w, b[1].w)
		lo.ws = PackedFloat32Array([(b[0].w + b[1].w) / 2.0])
		var v := PackedVector3Array()
		for k in 8:
			v.append(Vector3(b[1].x if k & 4 else b[0].x, b[1].y if k & 2 else b[0].y, b[1].z if k & 1 else b[0].z))
		lo.keys.append(v)
		lo.uv.resize(8)
		lo.uv2.resize(8)
		lo.uv2.fill(Vector2(0, 1))
		lo.part.resize(8)
		for q in QUAD:
			lo.tris.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
		out.append(lo)
	return out
