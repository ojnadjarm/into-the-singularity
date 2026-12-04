extends Room4
## The twist's room (port of the pilot's stake room, T1836, along +x): two chambers open along w from 0.5 to 5.5, a
## wall from x 3 to 9 between them whose bore leans in x-w (w 1.5 at its mouth, 4.5 at its far face, 0.35 each side):
## on no level slice is it a way through. Staked at the mouth and slid ana to 4.5, the bend runs along it and he walks it.

const WALL_X0 := 3.0
const WALL_X1 := 9.0
const MOUTH_W := 1.5
## The bore climbs K along w a metre of x; BORE_HW about that; it is BORE_H half wide and BORE_Z high.
const K := 0.5
const BORE_HW := 0.35
const BORE_H := 0.5
const BORE_Z := 2.2
const FAR_W := MOUTH_W + K * (WALL_X1 - WALL_X0)
## Past this x he is out, in the corridor beyond the second chamber.
const EXIT_X := 13.0
const START := Vector4(1.5, 0, 0, MOUTH_W)
const QUAD := [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
## The solids: on every w floor, ceiling, back and side walls, the corridor's walls and end, the wall about the bore;
## then the rock past the room's w (a hair inside the walls, so its faces show in front of them).
const WALLS := [
	[Vector4(-1, -3, -0.5, -60), Vector4(15.5, 3, 0, 60), "step"],
	[Vector4(-1, -3, 2.8, -60), Vector4(15.5, 3, 3.3, 60), "stone"],
	[Vector4(-1, -3, 0, -60), Vector4(0, 3, 2.8, 60), "stone"],
	[Vector4(0, -3, 0, -60), Vector4(12, -2, 2.8, 60), "stone"],
	[Vector4(0, 2, 0, -60), Vector4(12, 3, 2.8, 60), "stone"],
	[Vector4(12, -3, 0, -60), Vector4(14.5, -0.7, 2.8, 60), "stone"],
	[Vector4(12, 0.7, 0, -60), Vector4(14.5, 3, 2.8, 60), "stone"],
	[Vector4(12, -0.7, 1.7, -60), Vector4(14.5, 0.7, 2.8, 60), "stone"],
	[Vector4(14.5, -3, 0, -60), Vector4(15.5, 3, 2.8, 60), "stone"],
	[Vector4(3, -2, 2.2, -60), Vector4(9, 2, 2.8, 60), "stone"],
	[Vector4(3, -2, 0, -60), Vector4(9, -0.5, 2.2, 60), "stone"],
	[Vector4(3, 0.5, 0, -60), Vector4(9, 2, 2.2, 60), "stone"],
	[Vector4(0.02, -1.98, 0.02, -60), Vector4(14.48, 1.98, 2.78, 0.5), "dark"],
	[Vector4(0.02, -1.98, 0.02, 5.5), Vector4(14.48, 1.98, 2.78, 60), "dark"],
]

var _space: Space4

func _init() -> void:
	id = "twist"
	mechanic = "twist"
	start = START
	# to the mouth, drive the stake, slide the rest ana to the far face's w, walk the bend through and out
	path = [[{"fwd": 1.0}, 42], [{"alt": true}, 6], [{}, 30], [{"slide": 1.0}, 150], [{}, 36], [{"fwd": 1.0}, 360]]

func space() -> Space4:
	if _space == null:
		_space = Space4.new()
		for b in WALLS:
			_space.add(Space4.Box.new(b[0], b[1]))
		breach(_space)
		# the bore's cross-section is rock below and above its leaning w window
		for side in [-1.0, 1.0]:
			_space.add(Space4.Ramp.new(Vector3(WALL_X0, 0, BORE_Z), Vector3(1, 0, 0), Vector3(0, 0, 1), WALL_X1 - WALL_X0, 0.0,
				2 * BORE_H, BORE_Z, MOUTH_W + side * (BORE_HW + 50.0), FAR_W - MOUTH_W, 50.0))
	return _space

## A flame on the wall behind him, a moon over his shoulder down the bore's line (the way on, lit as far as it opens) and its bounce.
func lights() -> Array[Room4.Lit]:
	var moon := Room4.Lit.new("moon", Vector3(0.4, -0.35, 2.05), 2.3, 600.0, 1.45, RoomRig4.COLD, Vector3(6.5, 0.1, 0.0), 20.0)
	return [flame_behind(), moon, RoomRig4.bounce_of(moon, space())]

func out(w: Walker4) -> bool:
	return w.feet.x > EXIT_X

## The solids as lofts to draw; the bore's rock as two lofts whose ends move with w.
static func lofts() -> Array[Pack4.Loft]:
	var out_: Array[Pack4.Loft] = []
	for b in WALLS:
		out_.append(loft("twist_%d" % out_.size(), b[2], Vector2(b[0].w, b[1].w), [b[0].w], [[b[0], b[1]]]))
	var lo := Vector3(WALL_X0, -BORE_H, 0)
	var hi := Vector3(WALL_X1, BORE_H, BORE_Z)
	# below the window: from x 3 (w 1.15) back to x 9 (w 4.15); above it: out from x 3 (w 1.85) to x 9 (w 4.85)
	var w0 := MOUTH_W - BORE_HW
	var w1 := MOUTH_W + BORE_HW
	out_.append(loft("twist_below", "iron", Vector2(-60, w0 + FAR_W - MOUTH_W), [w0, w0 + FAR_W - MOUTH_W],
		[[lo, hi], [Vector3(WALL_X1, lo.y, lo.z), hi]]))
	out_.append(loft("twist_above", "iron", Vector2(w1, 60), [w1, w1 + FAR_W - MOUTH_W],
		[[lo, Vector3(WALL_X0, hi.y, hi.z)], [lo, hi]]))
	return out_

## A box loft with one key a w of ws: boxes[k] = [lo, hi] (xyz) at ws[k]; square ends at its span.
static func loft(name: String, material: String, span: Vector2, ws: Array, boxes: Array) -> Pack4.Loft:
	var lo := Pack4.Loft.new()
	lo.name = name
	lo.material = material
	lo.drawn = true
	lo.span = span
	lo.ws = PackedFloat32Array(ws)
	for b in boxes:
		var v := PackedVector3Array()
		for k in 8:
			v.append(Vector3(b[1].x if k & 4 else b[0].x, b[1].y if k & 2 else b[0].y, b[1].z if k & 1 else b[0].z))
		if not lo.keys.is_empty():
			for i in 8:
				v[i] -= lo.keys[0][i]
		lo.keys.append(v)
	lo.uv.resize(8)
	lo.uv2.resize(8)
	lo.uv2.fill(Vector2(0, 1))
	lo.part.resize(8)
	for q in QUAD:
		lo.tris.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	return lo
