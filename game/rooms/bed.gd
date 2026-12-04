extends Room4
## Sow's room, the bed: a tall hall on every w, a soil bed with one seed on it, a high doorway in the far wall 3 m up
## and nothing under it to climb. A gallery runs under the doorway only on w 2.0 to 2.5. He plants the seed at w 0 and
## slides ana: the sprout thickens into a leaning tree whose boughs are steps, whole at w 2; he climbs them onto the
## gallery. Planted at w 2, at the gallery's w it is a sprout. Out of sight of the other rooms, 120 m along x.

const X0 := 120.0
const CEIL := 6.6
## The tree's base, in the bed.
const TREE := Vector3(X0 + 4.0, 0.0, 0.0)
## The bed: its curb outside (x, y), the curb's top, the soil's top.
const BED := [Vector2(TREE.x - 0.75, TREE.x + 0.75), Vector2(-0.75, 0.6), 0.14, 0.06]
const CURB := 0.1
## The gallery: its w, its floor's top and depth.
const GALLERY := Vector2(2.0, 2.5)
const TOP := 3.0
## The doorway over the gallery in the far wall: y half width, top.
const DOOR := [0.6, 5.2]
## How far he looks down at the bed to plant.
const LOOK := -0.95
## Ticks the slide to the gallery's w takes.
const SLIDE := 110
## The moon down over the bed, a flame on the gallery's wall (only there along w), one by the way in: where (pack),
## w, watts, reach along w.
const MOON := [Vector3(TREE.x + 1.8, -0.4, CEIL - 0.3), 0.0, 450.0, 100.0, Color(0.34, 0.5, 1.0)]
const FLAMES := [[Vector3(X0 + 10.85, -1.6, TOP + 1.6), 2.25, 160.0, 1.2], [Vector3(X0 - 0.85, -2.6, 1.9), 0.0, 140.0, 100.0]]

## Cage lanterns (no shadow), each 4 m off the tree: hung behind and over his start, and in the gallery's corner on its
## w; the moon's bounce off the pale floor, three times the rule's 5 %: where (pack), w, watts.
const LANTERNS := [[Vector3(X0 - 0.2, 0.4, 3.6), 0.0, 150.0], [Vector3(X0 + 10.2, 2.5, 4.6), 2.25, 120.0]]
const POOL := 3.0

var bed: Sow4.Bed
var _s: Space4

func _init() -> void:
	id = "bed"
	key = true
	mechanic = "sow"
	start = Vector4(X0 + 1.0, Sow4.WALK, 0, 0)
	heading = 0.0
	path = [[{"fwd": 1.0}, 48], [{"pitch": LOOK}, 1], [{"use": true}, 1], [{}, 1], [{"pitch": -LOOK}, 1], [{"slide": 1.0}, SLIDE],
		[{"fwd": 1.0}, 170]]

func space() -> Space4:
	if _s == null:
		_s = Space4.new()
		for b in _stone():
			_s.add(Space4.Box.new(b[0], b[1]))
		breach(_s)
		bed = Sow4.bed(TREE, AABB(Vector3(BED[0].x, BED[1].x, 0), Vector3(BED[0].y - BED[0].x, BED[1].y - BED[1].x, BED[2])))
		_s.beds.append(bed)
	return _s

## Him at the start, the seed back on the bare bed.
func walker() -> Walker4:
	space()
	if bed.planted:
		bed.uproot(_s)
	if mech():
		mech().reset()
	return super()

## On the gallery or in the doorway past it.
func out(w: Walker4) -> bool:
	return w.feet.z > TOP - 0.1 and w.feet.x > X0 + 8.0

func lights() -> Array[Room4.Lit]:
	var out: Array[Room4.Lit] = [Room4.Lit.new("shaft", MOON[0], MOON[1], MOON[2], MOON[3], MOON[4])]
	for f in FLAMES:
		out.append(Room4.Lit.new("flame", f[0], f[1], f[2], f[3]))
	var bounce := RoomRig4.bounce_of(out[0], space())
	bounce.watts *= POOL
	out.append(bounce)
	for l in LANTERNS:
		out.append(Room4.Lit.new("lamp", l[0], l[1], l[2], RoomRig4.FLAME_REACH))
	return out

## Stone (floor, walls about the high doorway, the passage past it, the ceiling, the gallery) and the bed: [lo, hi, material].
static func _parts() -> Array:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Sow4.BOXES))
	var front: float = TREE.x + d.boughs[-1][4]
	var x1 := X0 + 11.0
	var y: float = DOOR[0]
	var out := [
		[Vector4(X0 - 1.0, -3.0, -0.4, -60), Vector4(x1, 3.0, 0, 60)],
		[Vector4(X0 - 1.3, -3.3, -0.4, -60), Vector4(x1 + 0.3, -3.0, CEIL, 60)],
		[Vector4(X0 - 1.3, 3.0, -0.4, -60), Vector4(x1 + 0.3, 3.3, CEIL, 60)],
		[Vector4(X0 - 1.3, -3.0, -0.4, -60), Vector4(X0 - 1.0, 3.0, CEIL, 60)],
		[Vector4(x1, -3.0, -0.4, -60), Vector4(x1 + 0.3, -y, CEIL, 60)],
		[Vector4(x1, y, -0.4, -60), Vector4(x1 + 0.3, 3.0, CEIL, 60)],
		[Vector4(x1, -y, -0.4, -60), Vector4(x1 + 0.3, y, TOP, 60)],
		[Vector4(x1, -y, DOOR[1], -60), Vector4(x1 + 0.3, y, CEIL, 60)],
		[Vector4(x1 + 0.3, -0.9, TOP - 0.3, -60), Vector4(x1 + 3.0, 0.9, TOP, 60)],
		[Vector4(x1 + 0.3, -1.2, TOP - 0.3, -60), Vector4(x1 + 3.0, -0.9, DOOR[1] + 0.3, 60)],
		[Vector4(x1 + 0.3, 0.9, TOP - 0.3, -60), Vector4(x1 + 3.0, 1.2, DOOR[1] + 0.3, 60)],
		[Vector4(x1 + 0.3, -1.2, DOOR[1], -60), Vector4(x1 + 3.0, 1.2, DOOR[1] + 0.3, 60)],
		[Vector4(x1 + 3.0, -1.2, TOP - 0.3, -60), Vector4(x1 + 3.3, 1.2, DOOR[1] + 0.3, 60)],
		[Vector4(X0 - 1.3, -3.3, CEIL, -60), Vector4(x1 + 0.3, 3.3, CEIL + 0.3, 60)],
		[Vector4(front, -3.0, TOP - 0.3, GALLERY.x), Vector4(x1, 3.0, TOP, GALLERY.y)],
	].map(func(b: Array) -> Array: return b + ["stone"])
	var bx: Vector2 = BED[0]
	var by: Vector2 = BED[1]
	var c: float = BED[2]
	for b in [[bx.x, bx.x + CURB, by.x, by.y], [bx.y - CURB, bx.y, by.x, by.y], [bx.x + CURB, bx.y - CURB, by.x, by.x + CURB],
			[bx.x + CURB, bx.y - CURB, by.y - CURB, by.y]]:
		out.append([Vector4(b[0], b[2], 0, -60), Vector4(b[1], b[3], c, 60), "step"])
	out.append([Vector4(bx.x + CURB, by.x + CURB, 0, -60), Vector4(bx.y - CURB, by.y - CURB, BED[3], 60), "dark"])
	return out

static func _stone() -> Array:
	return _parts().map(func(b: Array) -> Array: return [b[0], b[1]])

## The stone and the bed as lofts to draw (the tree's and the seed's are their bodies').
static func lofts() -> Array[Pack4.Loft]:
	var out: Array[Pack4.Loft] = []
	for b in _parts():
		out.append(box_loft("bed_%s_%d" % [b[2], out.size()], b[2], b[0], b[1]))
	return out
