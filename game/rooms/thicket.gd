extends Room4
## Hood's room, the thicket: a corridor on every w, dark, five roots across it wall to wall; past them a pit with a fat
## root over it. He lights his lamp and the thicket flees into the room beside; the bridge flees too as he nears. At the
## edge he hoods: the bridge comes home and he crosses in the dark, by the cold light down a shaft over the pit. He
## starts over 4 m from the thicket, so a lit lamp sends it off only as he steps up. A flame behind him and one past the
## pit, each over 4 m from any root, light the roots when his lamp does not. Out of sight of the chamber, 60 m along x.

const X0 := 60.0
## Floors before and after the pit, the side walls, the ceiling and the end walls, a shaft over the pit, on every w.
const STONE := [
	[Vector4(X0 - 3.0, -1.0, -0.4, -60), Vector4(X0 + 8.0, 1.0, 0, 60)],
	[Vector4(X0 + 11.0, -1.0, -0.4, -60), Vector4(X0 + 16.0, 1.0, 0, 60)],
	[Vector4(X0 - 3.0, -1.3, -3.0, -60), Vector4(X0 + 16.0, -1.0, 2.6, 60)],
	[Vector4(X0 - 3.0, 1.0, -3.0, -60), Vector4(X0 + 16.0, 1.3, 2.6, 60)],
	[Vector4(X0 - 3.0, -1.3, 2.6, -60), Vector4(X0 + 7.7, 1.3, 2.9, 60)],
	[Vector4(X0 + 11.3, -1.3, 2.6, -60), Vector4(X0 + 16.0, 1.3, 2.9, 60)],
	[Vector4(X0 + 7.7, -1.3, 2.6, -60), Vector4(X0 + 8.0, 1.3, 7.3, 60)],
	[Vector4(X0 + 11.0, -1.3, 2.6, -60), Vector4(X0 + 11.3, 1.3, 7.3, 60)],
	[Vector4(X0 + 8.0, -1.3, 2.6, -60), Vector4(X0 + 11.0, -1.0, 7.0, 60)],
	[Vector4(X0 + 8.0, 1.0, 2.6, -60), Vector4(X0 + 11.0, 1.3, 7.0, 60)],
	[Vector4(X0 + 8.0, -1.3, 7.0, -60), Vector4(X0 + 11.0, 1.3, 7.3, 60)],
	[Vector4(X0 - 3.3, -1.3, -0.4, -60), Vector4(X0 - 3.0, 1.3, 2.9, 60)],
	[Vector4(X0 + 16.0, -1.3, -0.4, -60), Vector4(X0 + 16.3, 1.3, 2.9, 60)],
]
## Roots: solid box lo, hi (w -0.25..0.25), the end it grows from, the side it flees to, its twigs (to the wall,
## floor or ceiling from a point on it, radius).
const ROOTS := [
	[Vector4(X0 + 1.85, -0.995, 0.3, -0.25), Vector4(X0 + 2.15, 0.995, 0.62, 0.25), -1, 1.0,
		[[Vector3(X0 + 2.0, 0.3, 0.46), Vector3(X0 + 1.7, 0.98, 1.4), 0.06], [Vector3(X0 + 2.0, -0.4, 0.46), Vector3(X0 + 2.3, -0.7, 0.02), 0.07]]],
	[Vector4(X0 + 2.38, -0.995, 1.05, -0.25), Vector4(X0 + 2.72, 0.995, 1.42, 0.25), 1, -1.0,
		[[Vector3(X0 + 2.55, -0.2, 1.24), Vector3(X0 + 2.4, -0.6, 2.58), 0.07], [Vector3(X0 + 2.55, 0.5, 1.24), Vector3(X0 + 2.9, 0.98, 0.5), 0.05]]],
	[Vector4(X0 + 2.9, -0.995, 0.55, -0.25), Vector4(X0 + 3.3, 0.995, 0.95, 0.25), -1, 1.0,
		[[Vector3(X0 + 3.1, 0.6, 0.75), Vector3(X0 + 3.0, 0.4, 0.02), 0.08]]],
	[Vector4(X0 + 3.4, -0.45, 0.005, -0.25), Vector4(X0 + 3.7, -0.15, 2.595, 0.25), 1, -1.0,
		[[Vector3(X0 + 3.55, -0.3, 1.8), Vector3(X0 + 3.6, 0.98, 2.2), 0.06], [Vector3(X0 + 3.55, -0.3, 0.9), Vector3(X0 + 3.3, -0.98, 1.6), 0.05]]],
	[Vector4(X0 + 3.84, -0.995, 1.5, -0.25), Vector4(X0 + 4.16, 0.995, 1.85, 0.25), 1, 1.0,
		[[Vector3(X0 + 4.0, -0.3, 1.68), Vector3(X0 + 4.2, -0.6, 2.58), 0.06], [Vector3(X0 + 4.0, 0.2, 1.68), Vector3(X0 + 3.8, 0.7, 0.02), 0.07]]],
]
## The fat root over the pit, its top level with the floors, grown from the far side.
const BRIDGE := [Vector4(X0 + 8.005, -0.32, -0.45, -0.25), Vector4(X0 + 10.995, 0.32, 0.0, 0.25)]
## The flames: where (pack), w, watts, reach along w.
const FLAMES := [[Vector3(X0 - 2.85, 0.0, 1.9), 0.0, 160.0, 1.5], [Vector3(X0 + 15.85, 0.0, 1.9), 0.0, 120.0, 1.5]]
## Cold light down the shaft, over 4 m above the bridge: where (pack), w, watts, colour (the hall's moon).
const MOON := [Vector3(X0 + 9.5, 0.0, 6.8), 0.0, 700.0, Color(0.34, 0.5, 1.0)]
const WOBBLE := 0.12

var _s: Space4

func _init() -> void:
	id = "thicket"
	mechanic = "hood"
	start = Vector4(X0 - 2.5, 0, 0, 0)
	heading = 0.0
	lamp_lit = false
	path = [[{"lamp": true}, 1], [{"fwd": 1.0}, 250], [{"lamp": true}, 1], [{}, 80], [{"fwd": 1.0}, 160]]

func space() -> Space4:
	if _s == null:
		_s = Space4.new()
		for b in STONE:
			_s.add(Space4.Box.new(b[0], b[1]))
		breach(_s)
		for r in ROOTS:
			Growth4.root("thicket_root_%d" % _s.bodies.size(), r[0], r[1], r[2], r[3], r[4], WOBBLE).add_to(_s)
		Growth4.root("thicket_bridge", BRIDGE[0], BRIDGE[1], 1, 1.0).add_to(_s)
		for f in FLAMES:
			Growth4.keep(_s, Vector4(f[0].x, f[0].y, f[0].z, f[1]), f[3])
	return _s

## The two flames, then the cold shaft over the pit and its bounce off the bridge and the pale lips, three times the
## rule's 5 %; no fill: he comes in hooded, in the dark.
func lights() -> Array[Room4.Lit]:
	var out: Array[Room4.Lit] = []
	for f in FLAMES:
		out.append(Room4.Lit.new("flame", f[0], f[1], f[2], f[3]))
	out.append(Room4.Lit.new("shaft", MOON[0], MOON[1], MOON[2], 100.0, MOON[3]))
	var bounce := RoomRig4.bounce_of(out[-1], space())
	bounce.watts *= 3.0
	out.append(bounce)
	return out

## Him at the start in the dark, every root at home.
func walker() -> Walker4:
	space()
	for b in _s.bodies:
		b.shift = 0.0
	if mech():
		mech().lit = false
		mech()._was = false
	var w := super()
	w.sea = -5.0
	return w

## On the far floor.
func out(w: Walker4) -> bool:
	return w.feet.x > X0 + 11.5 and absf(w.feet.z) < 0.05

## The stone as lofts to draw (the roots' are their bodies').
static func lofts() -> Array[Pack4.Loft]:
	var out: Array[Pack4.Loft] = []
	for b in STONE:
		out.append(box_loft("thicket_stone_%d" % out.size(), "stone", b[0], b[1]))
	return out
