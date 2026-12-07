extends Room4
## Hold fast's second room, the raft: a ledge on w -0.6..0.6, then a gap with nothing under it on any w but a banded
## slab on w -0.45..0.45, and a far ledge only on w 1.9..2.9. He stands on the slab, holds it and slides 2.4: it carries
## him over w with no floor to the far ledge. Out of sight of the chamber, 30 m along x.

const X0 := 30.0
## The near and far ledges, the pillars along both sides on every w, the far ledge's door frame.
const STONE := [
	[Vector4(X0 - 3.0, -1.2, -0.4, -0.6), Vector4(X0, 1.2, 0, 0.6)],
	[Vector4(X0 + 1.8, -1.2, -0.4, 1.9), Vector4(X0 + 5.0, 1.2, 0, 2.9)],
	[Vector4(X0 + 4.6, -1.2, 0, 1.9), Vector4(X0 + 5.0, -0.6, 2.4, 2.9)],
	[Vector4(X0 + 4.6, 0.6, 0, 1.9), Vector4(X0 + 5.0, 1.2, 2.4, 2.9)],
	[Vector4(X0 + 4.6, -0.6, 2.0, 1.9), Vector4(X0 + 5.0, 0.6, 2.4, 2.9)],
]
const PILLARS := [-2.5, -0.5, 1.5, 3.5, 5.5]
const SLAB := [Vector4(X0, -0.9, -0.25, -0.45), Vector4(X0 + 1.8, 0.9, 0, 0.45)]
const BANDS := [0.3, 0.9, 1.5]
const BAND := Vector3(0.05, 0.015, 0.015)

var slab: Body4
var _s: Space4

func _init() -> void:
	id = "raft"
	key = true
	shafts = true
	mechanic = "hold"
	start = Vector4(X0 - 1.5, 0, 0, 0)
	heading = 0.0
	path = [[{"fwd": 1.0}, 60], [{"pitch": -1.2}, 1], [{"use": true}, 1], [{"use": true, "slide": 1.0}, 120], [{}, 1],
		[{"pitch": 1.2}, 1], [{"fwd": 1.0}, 90]]

func space() -> Space4:
	if _s == null:
		_s = Space4.new()
		for b in _stone():
			_s.add(Space4.Box.new(b[0], b[1]))
		breach(_s)
		var lofts: Array[Pack4.Loft] = [box_loft("slab", "stone", SLAB[0], SLAB[1])]
		for x in BANDS:
			var lo := Vector4(X0 + x - BAND.x, SLAB[0].y - BAND.y, SLAB[0].z - BAND.z, SLAB[0].w)
			var hi := Vector4(X0 + x + BAND.x, SLAB[1].y + BAND.y, SLAB[1].z + BAND.z, SLAB[1].w)
			lofts.append(band_loft("slab_band_%d" % lofts.size(), lo, hi, 0, BAND.y))
		slab = Body4.new(lofts, [Space4.Box.new(SLAB[0], SLAB[1])])
		slab.add_to(_s)
	return _s

## Him at the start, the slab back at the near ledge, nothing held.
func walker() -> Walker4:
	space()
	slab.shift = 0.0
	if mech():
		mech().let_go()
	var w := super()
	w.sea = -5.0
	return w

## A cage lantern under the first arch behind him, a moon down the nave onto the far ledge's door (the way on: from
## his start it lights the far arches) and its bounce.
func lights() -> Array[Room4.Lit]:
	var moon := Room4.Lit.new("moon", Vector3(X0 + 0.6, -0.8, 4.2), 2.4, 2500.0, 4.0, RoomRig4.COLD,
		Vector3(X0 + 4.8, 0.1, 1.0), 60.0)
	return [Room4.Lit.new("flame", Vector3(X0 - 2.35, 0.0, 3.4), 0.0, 400.0, RoomRig4.FLAME_REACH), moon,
		RoomRig4.bounce_of(moon, space())]

## On the far ledge.
func out(w: Walker4) -> bool:
	return w.feet.x > X0 + 2.5 and w.feet.w > 1.9 and w.feet.w < 2.9 and absf(w.feet.z) < 0.05

## The stone as boxes: ledges, the door frame and a pillar each side every 2 m.
static func _stone() -> Array:
	var out := STONE.duplicate()
	for x in PILLARS:
		for y in [-1.9, 1.6]:
			out.append([Vector4(X0 + x, y, -3.0, -60), Vector4(X0 + x + 0.3, y + 0.3, 3.5, 60)])
	return out

## The stone as lofts to draw (the slab's are its body's).
static func lofts() -> Array[Pack4.Loft]:
	var out: Array[Pack4.Loft] = []
	for b in _stone():
		out.append(box_loft("raft_stone_%d" % out.size(), "stone", b[0], b[1]))
	return out
