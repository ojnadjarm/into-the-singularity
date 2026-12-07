extends "res://rooms/chamber.gd"
## Hold fast's room, the barred door: a cell on the chamber's floor before its door, its front wall pierced by a doorway
## that is open only on w -0.4..0.4, a bar across it (one oak beam, three iron bands) on the same w. Slid, the bar is
## gone and so is the doorway; held and slid 0.7, the bar comes along; let go and slid back, the doorway is open and out
## to the gallery.

## The cell's sides, back and front wall about the doorway on every w; the doorway's fill off its w.
const WALLS := [
	[Vector4(-2.9, -7.2, 0, -60), Vector4(-2.6, -4.1, 3, 60)],
	[Vector4(-0.6, -7.2, 0, -60), Vector4(-0.3, -4.1, 3, 60)],
	[Vector4(-2.9, -4.4, 0, -60), Vector4(-0.3, -4.1, 3, 60)],
	[Vector4(-2.6, -7.2, 0, -60), Vector4(-1.95, -6.9, 3, 60)],
	[Vector4(-1.05, -7.2, 0, -60), Vector4(-0.6, -6.9, 3, 60)],
	[Vector4(-1.95, -7.2, 2.2, -60), Vector4(-1.05, -6.9, 3, 60)],
	[Vector4(-1.95, -7.2, 0, -60), Vector4(-1.05, -6.9, 2.2, -0.4)],
	[Vector4(-1.95, -7.2, 0, 0.4), Vector4(-1.05, -6.9, 2.2, 60)],
]
## The bar, against the wall across the doorway and both jambs, and its three iron bands.
const BAR := [Vector4(-2.2, -6.9, 0.55, -0.4), Vector4(-0.8, -6.9 + 0.16, 0.8, 0.4)]
const BANDS := [-1.95, -1.5, -1.05]
const BAND := Vector3(0.035, 0.012, 0.012)
## The oak's tone over the wood's colour.
const OAK := 0.75
const FLOOR := -0.00038
## The cage lantern under the vault's boss, behind and over his start.
const LANTERN := Vector3(-1.5, -4.75, 3.25)

var bar: Body4
var _s: Space4

func _init() -> void:
	super()
	id = "bar"
	unlit = ["beam", "shaft"]
	mechanic = "hold"
	start = Vector4(-1.5, -5.0, FLOOR, 0.0)
	heading = -PI / 2
	path = [[{"fwd": 1.0}, 25], [{"pitch": -0.85}, 1], [{"use": true}, 1], [{"use": true, "slide": 1.0}, 35], [{}, 1],
		[{"pitch": 0.85}, 1], [{"slide": -1.0}, 35], [{"fwd": 1.0}, 200]]

func space() -> Space4:
	if _s == null:
		_s = Space4.read("res://pack/chamber.json")
		for b in WALLS:
			_s.add(Space4.Box.new(b[0], b[1]))
		breach(_s)
		var lofts: Array[Pack4.Loft] = [box_loft("bar", "wood", BAR[0], BAR[1])]
		lofts[0].uv2.fill(Vector2(0, OAK))
		for x in BANDS:
			var lo := Vector4(x - BAND.x, BAR[0].y, BAR[0].z - BAND.z, BAR[0].w)
			var hi := Vector4(x + BAND.x, BAR[1].y + BAND.y, BAR[1].z + BAND.z, BAR[1].w)
			lofts.append(band_loft("bar_band_%d" % lofts.size(), lo, hi, 0, BAND.y))
		bar = Body4.new(lofts, [Space4.Box.new(BAR[0], BAR[1])])
		bar.add_to(_s)
	return _s

## Him at the start, the bar back across the doorway, nothing held.
func walker() -> Walker4:
	space()
	bar.shift = 0.0
	if mech():
		mech().let_go()
	return super()

## A cage lantern hung behind and over him (his shadow leads, the vault is warm), a moon beyond the doorway in under
## its lintel, the bar's shadow across it, and its bounce; on the hall's rig, so none thick.
func lights() -> Array[Room4.Lit]:
	var moon := Room4.Lit.new("moon", Vector3(-2.4, -8.4, 3.3), 0.0, 1000.0, RoomRig4.FLAME_REACH, RoomRig4.COLD,
		Vector3(-1.2, -6.15, 0.0), 40.0)
	return [Room4.Lit.new("flame", LANTERN, 0.0, 22.0, RoomRig4.FLAME_REACH), moon, RoomRig4.bounce_of(moon, space())]

## On the gallery beyond the chamber's door, as the slide room's.
func out(w: Walker4) -> bool:
	return w.feet.x > -6.8 and w.feet.x < -0.5 and w.feet.y > -12.5 and w.feet.y < -11.3 and absf(w.feet.z) < 0.05

## The walls as lofts to draw (the bar's are its body's).
static func lofts() -> Array[Pack4.Loft]:
	var out: Array[Pack4.Loft] = []
	for b in WALLS:
		out.append(box_loft("bar_wall_%d" % out.size(), "stone", b[0], b[1]))
	return out
