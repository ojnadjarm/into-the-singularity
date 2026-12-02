extends Room4
## Far shadow's room, the seal: a hall on every w, dark (he comes in hooded) but for a slanting shaft of moonlight
## through an oculus, thick along w (reach 1.8 about w 1.2). As he comes in, the teeth of a flight's shadow lie on the
## empty floor; one slide ana and the flight (w 0.8..1.6) stands on them. Past it a seal in the floor, lit, holds the far door shut; over the
## seal a banded slab hangs on its chains at w 2.6, too far along w to shade w 0. He slides to it, holds it, carries it
## to 1.2 and lets go: back at w 0 its shadow lies on the seal, the door steps aside along w, he walks out. Out of sight
## of the chamber, 90 m along x.

const X0 := 90.0
## The shaft: where (pack), w, watts, reach along w, colour (the hall's moon).
const SHAFT := [Vector3(X0 + 6.6, -1.6, 6.5), 1.2, 1600.0, 1.8, Color(0.34, 0.5, 1.0)]
## The oculus in the ceiling it shines through: x, y.
const OCULUS := [Vector2(X0 + 5.8, X0 + 7.5), Vector2(-1.5, -0.5)]
const CEIL := 5.0
## Floor, sides, back, the far wall about its doorway, the corridor past it, on every w.
const STONE := [
	[Vector4(X0 - 1.0, -3.0, -0.4, -60), Vector4(X0 + 12.7, 3.0, 0, 60)],
	[Vector4(X0 - 1.3, -3.3, -0.4, -60), Vector4(X0 + 13.0, -3.0, CEIL, 60)],
	[Vector4(X0 - 1.3, 3.0, -0.4, -60), Vector4(X0 + 13.0, 3.3, CEIL, 60)],
	[Vector4(X0 - 1.3, -3.0, -0.4, -60), Vector4(X0 - 1.0, 3.0, CEIL, 60)],
	[Vector4(X0 + 12.7, -3.0, -0.4, -60), Vector4(X0 + 13.0, -0.6, CEIL, 60)],
	[Vector4(X0 + 12.7, 0.6, -0.4, -60), Vector4(X0 + 13.0, 3.0, CEIL, 60)],
	[Vector4(X0 + 12.7, -0.6, 2.4, -60), Vector4(X0 + 13.0, 0.6, CEIL, 60)],
	[Vector4(X0 + 12.7, -0.6, -0.4, -60), Vector4(X0 + 13.0, 0.6, 2.4, -0.5)],
	[Vector4(X0 + 12.7, -0.6, -0.4, 0.5), Vector4(X0 + 13.0, 0.6, 2.4, 60)],
	[Vector4(X0 + 12.7, -0.6, -0.4, -60), Vector4(X0 + 13.0, 0.6, 0, 60)],
	[Vector4(X0 + 13.0, -0.9, -0.4, -60), Vector4(X0 + 17.0, 0.9, 0, 60)],
	[Vector4(X0 + 13.0, -1.2, -0.4, -60), Vector4(X0 + 17.0, -0.9, 2.6, 60)],
	[Vector4(X0 + 13.0, 0.9, -0.4, -60), Vector4(X0 + 17.0, 1.2, 2.6, 60)],
	[Vector4(X0 + 13.0, -1.2, 2.6, -60), Vector4(X0 + 17.0, 1.2, 2.9, 60)],
	[Vector4(X0 + 17.0, -1.2, -0.4, -60), Vector4(X0 + 17.3, 1.2, 2.9, 60)],
]
## The teaching flight: foot, steps, run, rise, width, its span along w.
const FLIGHT := [Vector3(X0 + 4.6, 1.05, 0.0), 5, 0.35, 0.35, 0.9, Vector2(0.8, 1.6)]
## The seal in the floor: its middle, half its side.
const SEAL := [Vector3(X0 + 8.63, 0.84, 0.004), 0.5]
## The slab over it on w 2.45..2.75, its bands, its chains up to the ceiling (x, y).
const SLAB := [Vector4(X0 + 7.49, -0.22, 1.15, 2.45), Vector4(X0 + 8.99, 0.98, 1.35, 2.75)]
const BANDS := [0.3, 0.75, 1.2]
const BAND := Vector3(0.05, 0.015, 0.015)
const CHAINS := [Vector2(X0 + 7.6, -0.1), Vector2(X0 + 8.88, -0.1), Vector2(X0 + 7.6, 0.86), Vector2(X0 + 8.88, 0.86)]
## A flame by the far door: where (pack), w, watts, reach along w.
const FLAME := [Vector3(X0 + 12.45, -1.1, 1.9), 0.0, 60.0, 1.5]
## The door in the far doorway, on its w.
const DOOR := [Vector4(X0 + 12.72, -0.6, 0.0, -0.5), Vector4(X0 + 12.98, 0.6, 2.4, 0.5)]

var slab: Body4
var door: Body4
var seal: Seal4.Mark
var _s: Space4

## Hold fast, then the seals: this room plays two mechanics.
class Both extends Mechanic4:
	var parts: Array[Mechanic4] = []

	func before(w: Walker4, i: Intent) -> void:
		for m in parts:
			m.before(w, i)

	func step(w: Walker4, i: Intent) -> void:
		for m in parts:
			m.step(w, i)

func _init() -> void:
	id = "seal"
	mechanic = "seal"
	start = Vector4(X0 + 0.3, 0.2, 0, 0)
	heading = 0.0
	lamp_lit = false
	path = [[{"fwd": 1.0}, 164], [{"slide": 1.0}, 130], [{"pitch": -0.5}, 1], [{"use": true}, 1],
		[{"use": true, "slide": -1.0}, 70], [{}, 1], [{"pitch": 0.5}, 1], [{"slide": -1.0}, 60], [{}, 50], [{"fwd": 1.0}, 180]]

func space() -> Space4:
	if _s == null:
		_s = Space4.new()
		for b in STONE + _ceiling():
			_s.add(Space4.Box.new(b[0], b[1]))
		var f: Array = FLIGHT
		_s.add(Space4.Flight.new(f[0], Vector3(1, 0, 0), Vector3(0, 0, 1), f[1], f[2], f[3], f[4], f[3],
			Space4.leaning(f[1], (f[5].x + f[5].y) / 2.0, 0.0, (f[5].y - f[5].x) / 2.0)))
		var lofts: Array[Pack4.Loft] = [box_loft("seal_slab", "stone", SLAB[0], SLAB[1])]
		for x in BANDS:
			var lo := Vector4(SLAB[0].x + x - BAND.x, SLAB[0].y - BAND.y, SLAB[0].z - BAND.z, SLAB[0].w)
			var hi := Vector4(SLAB[0].x + x + BAND.x, SLAB[1].y + BAND.y, SLAB[1].z + BAND.z, SLAB[1].w)
			lofts.append(box_loft("seal_slab_band_%d" % lofts.size(), "iron", lo, hi))
		for c in CHAINS:
			lofts.append(box_loft("seal_chain_%d" % lofts.size(), "iron", Vector4(c.x - 0.02, c.y - 0.02, SLAB[1].z, SLAB[0].w),
				Vector4(c.x + 0.02, c.y + 0.02, CEIL, SLAB[1].w)))
		slab = Body4.new(lofts, [Space4.Box.new(SLAB[0], SLAB[1])])
		slab.add_to(_s)
		var dl: Array[Pack4.Loft] = [box_loft("seal_door", "wood", DOOR[0], DOOR[1])]
		for z in [0.5, 1.9]:
			dl.append(box_loft("seal_door_band_%d" % dl.size(), "iron", Vector4(DOOR[0].x - 0.015, DOOR[0].y, z - 0.05, DOOR[0].w),
				Vector4(DOOR[1].x + 0.015, DOOR[1].y, z + 0.05, DOOR[1].w)))
		door = Body4.new(dl, [Space4.Box.new(DOOR[0], DOOR[1])])
		door.banded = false
		door.add_to(_s)
		var l: Vector3 = SHAFT[0]
		seal = Seal4.Mark.new(SEAL[0], 0.0, Vector4(l.x, l.y, l.z, SHAFT[1]), SHAFT[3], door)
		_s.seals.append(seal)
	return _s

## The ceiling about the oculus.
static func _ceiling() -> Array:
	var x: Vector2 = OCULUS[0]
	var y: Vector2 = OCULUS[1]
	return [[Vector4(X0 - 1.3, -3.3, CEIL, -60), Vector4(x.x, 3.3, CEIL + 0.3, 60)],
		[Vector4(x.y, -3.3, CEIL, -60), Vector4(X0 + 13.0, 3.3, CEIL + 0.3, 60)],
		[Vector4(x.x, -3.3, CEIL, -60), Vector4(x.y, y.x, CEIL + 0.3, 60)],
		[Vector4(x.x, y.y, CEIL, -60), Vector4(x.y, 3.3, CEIL + 0.3, 60)]]

## Him at the start, the slab back on its w, the door shut, nothing held.
func walker() -> Walker4:
	space()
	slab.shift = 0.0
	door.shift = 0.0
	seal.lit = true
	mech().parts[0].let_go()
	return super()

func mech() -> Mechanic4:
	if _mech == null:
		var b := Both.new()
		b.id = mechanic
		b.parts = [Mechanic4.find("hold"), Mechanic4.find("seal")]
		_mech = b
	return _mech

## The moonlight down the oculus, a flame by the far door, the moon's bounce; no fill.
func lights() -> Array[Room4.Lit]:
	var moon := Room4.Lit.new("shaft", SHAFT[0], SHAFT[1], SHAFT[2], SHAFT[3], SHAFT[4])
	return [moon, Room4.Lit.new("flame", FLAME[0], FLAME[1], FLAME[2], FLAME[3]),
		RoomRig4.bounce_of(moon, space(), SHAFT[0].z - CEIL + 0.1)]

## In the corridor past the door.
func out(w: Walker4) -> bool:
	return w.feet.x > X0 + 13.5 and absf(w.feet.z) < 0.05

## The stone, the flight's steps and the seal as lofts to draw (the slab's and the door's are their bodies').
static func lofts() -> Array[Pack4.Loft]:
	var out: Array[Pack4.Loft] = []
	for b in STONE + _ceiling():
		out.append(box_loft("seal_stone_%d" % out.size(), "stone", b[0], b[1]))
	var f: Array = FLIGHT
	for i in f[1]:
		var x: float = f[0].x + f[2] * i
		out.append(box_loft("seal_flight_%d" % i, "step", Vector4(x, f[0].y - f[4] / 2.0, maxf(f[3] * (i - 1), 0.0), f[5].x),
			Vector4(x + f[2], f[0].y + f[4] / 2.0, f[3] * (i + 1), f[5].y)))
	var c: Vector3 = SEAL[0]
	var h: float = SEAL[1]
	out.append(box_loft("seal_plate", "step", Vector4(c.x - h, c.y - h, -0.02, -60), Vector4(c.x + h, c.y + h, c.z, 60)))
	for e in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
		var lo := Vector4(c.x - h - 0.06, c.y - h - 0.06, -0.02, -60)
		var hi := Vector4(c.x + h + 0.06, c.y + h + 0.06, c.z + 0.004, 60)
		if e[0] < 0:
			hi.x = c.x - h
		elif e[0] > 0:
			lo.x = c.x + h
		elif e[1] < 0:
			hi.y = c.y - h
		else:
			lo.y = c.y + h
		out.append(box_loft("seal_rim_%d" % out.size(), "iron", lo, hi))
	return out
