extends Room4
## Moths' room, the shut cell: a stone cell on every w, dark (he comes in hooded), the far door 5 m off held shut. In
## its left wall a blind niche, a seal in its floor; behind the niche's back, only from w 0.6 ana, a flue too narrow
## for him runs to a flame at w 1.6, where the moths live. He lights his lamp: specks swell out of the niche, past the
## seal (the far door opens and shuts) and about his lamp. At the door he hoods: they stay 6 s where it died, then go
## home past the seal, the door steps aside along w, he walks out. Out of sight of the other rooms, 150 m along x.

const SEAL_ROOM := preload("res://rooms/seal.gd")
const X0 := 150.0
const CEIL := 2.8
## The niche's mouth in the wall at y 1.5 (x, z), how deep it goes (y), the w from which its back is open.
const MOUTH := [Vector2(X0 + 3.5, X0 + 4.1), Vector2(0.9, 1.5)]
const BACK := 2.4
const OPEN_W := 0.6
## The cell's stone, the front wall about the doorway, the corridor past it, the niche: on every w.
const STONE := [
	[Vector4(X0 - 0.3, -1.8, -0.3, -60), Vector4(X0 + 6.3, 1.8, 0, 60)],
	[Vector4(X0 - 0.3, -1.8, CEIL, -60), Vector4(X0 + 6.3, 1.8, CEIL + 0.3, 60)],
	[Vector4(X0 - 0.3, -1.8, 0, -60), Vector4(X0, 1.8, CEIL, 60)],
	[Vector4(X0, -1.8, 0, -60), Vector4(X0 + 6.0, -1.5, CEIL, 60)],
	[Vector4(X0, 1.5, 0, -60), Vector4(X0 + 3.5, 1.8, CEIL, 60)],
	[Vector4(X0 + 4.1, 1.5, 0, -60), Vector4(X0 + 6.0, 1.8, CEIL, 60)],
	[Vector4(X0 + 3.5, 1.5, 0, -60), Vector4(X0 + 4.1, 1.8, 0.9, 60)],
	[Vector4(X0 + 3.5, 1.5, 1.5, -60), Vector4(X0 + 4.1, 1.8, CEIL, 60)],
	[Vector4(X0 + 6.0, -1.8, 0, -60), Vector4(X0 + 6.3, -0.6, CEIL, 60)],
	[Vector4(X0 + 6.0, 0.6, 0, -60), Vector4(X0 + 6.3, 1.8, CEIL, 60)],
	[Vector4(X0 + 6.0, -0.6, 2.2, -60), Vector4(X0 + 6.3, 0.6, CEIL, 60)],
	[Vector4(X0 + 6.3, -1.2, -0.3, -60), Vector4(X0 + 9.8, 1.2, 0, 60)],
	[Vector4(X0 + 6.3, -1.2, 0, -60), Vector4(X0 + 9.5, -0.9, 2.5, 60)],
	[Vector4(X0 + 6.3, 0.9, 0, -60), Vector4(X0 + 9.5, 1.2, 2.5, 60)],
	[Vector4(X0 + 6.3, -1.2, 2.5, -60), Vector4(X0 + 9.8, 1.2, 2.8, 60)],
	[Vector4(X0 + 9.5, -1.2, 0, -60), Vector4(X0 + 9.8, 1.2, 2.5, 60)],
	[Vector4(X0 + 3.4, 1.8, 0.6, -60), Vector4(X0 + 4.2, BACK, 0.9, 60)],
	[Vector4(X0 + 3.2, 1.8, 0.6, -60), Vector4(X0 + 3.5, BACK + 0.3, 1.8, 60)],
	[Vector4(X0 + 4.1, 1.8, 0.6, -60), Vector4(X0 + 4.4, BACK + 0.3, 1.8, 60)],
	[Vector4(X0 + 3.4, 1.8, 1.5, -60), Vector4(X0 + 4.2, BACK + 0.3, 1.8, 60)],
	[Vector4(X0 + 3.4, BACK, 0.6, -60), Vector4(X0 + 4.2, BACK + 0.3, 1.8, OPEN_W)],
]
## Unseen: the cell and the flue shut along w (he and they keep to the cell's w; they cross w only in the niche, the
## flue only ana of w 1), the flue's sides, the flame's chamber.
const HIDDEN := [
	[Vector4(X0, -1.5, 0, 0.45), Vector4(X0 + 6.0, 1.5, CEIL, 60)],
	[Vector4(X0, -1.5, 0, -60), Vector4(X0 + 6.0, 1.5, CEIL, -0.45)],
	[Vector4(X0 + 3.5, BACK + 0.3, 0.9, -60), Vector4(X0 + 4.1, 5.0, 1.5, 1.0)],
	[Vector4(X0 + 3.2, BACK + 0.3, 0.6, -60), Vector4(X0 + 3.5, 5.0, 1.8, 60)],
	[Vector4(X0 + 4.1, BACK + 0.3, 0.6, -60), Vector4(X0 + 4.4, 5.0, 1.8, 60)],
	[Vector4(X0 + 3.2, BACK + 0.3, 0.6, -60), Vector4(X0 + 4.4, 5.0, 0.9, 60)],
	[Vector4(X0 + 3.2, BACK + 0.3, 1.5, -60), Vector4(X0 + 4.4, 5.0, 1.8, 60)],
	[Vector4(X0 + 1.7, 4.7, -0.3, -60), Vector4(X0 + 5.9, 7.5, 0, 60)],
	[Vector4(X0 + 1.7, 4.7, 2.6, -60), Vector4(X0 + 5.9, 7.5, 2.9, 60)],
	[Vector4(X0 + 1.7, 4.7, 0, -60), Vector4(X0 + 2.0, 7.5, 2.6, 60)],
	[Vector4(X0 + 5.6, 4.7, 0, -60), Vector4(X0 + 5.9, 7.5, 2.6, 60)],
	[Vector4(X0 + 2.0, 7.2, 0, -60), Vector4(X0 + 5.6, 7.5, 2.6, 60)],
	[Vector4(X0 + 2.0, 4.7, 0, -60), Vector4(X0 + 3.5, 5.0, 2.6, 60)],
	[Vector4(X0 + 4.1, 4.7, 0, -60), Vector4(X0 + 5.6, 5.0, 2.6, 60)],
	[Vector4(X0 + 3.5, 4.7, 0, -60), Vector4(X0 + 4.1, 5.0, 0.9, 60)],
	[Vector4(X0 + 3.5, 4.7, 1.5, -60), Vector4(X0 + 4.1, 5.0, 2.6, 60)],
]
## The ways the moths fly through: the cell, the niche, the flue, the flame's chamber.
const WAYS := [
	[Vector4(X0 + 0.15, -1.35, 0.15, -0.4), Vector4(X0 + 5.85, 1.35, 2.65, 0.4)],
	[Vector4(X0 + 3.6, 1.2, 1.0, -0.4), Vector4(X0 + 4.0, 2.65, 1.4, 1.9)],
	[Vector4(X0 + 3.6, 2.5, 1.0, 1.1), Vector4(X0 + 4.0, 5.2, 1.4, 1.9)],
	[Vector4(X0 + 2.15, 5.1, 0.15, 1.1), Vector4(X0 + 5.45, 7.05, 2.45, 2.1)],
]
## The flame in the chamber: where (pack), w, watts, reach along w.
const FLAME := [Vector3(X0 + 3.8, 6.4, 1.2), 1.6, 60.0, 1.0]
## The seal in the niche's floor at its mouth: its middle (where it wakes), half its side.
const SEAL := [Vector4(X0 + 3.8, 1.75, 1.15, 0.0), 0.22]
## The door in the doorway, on its w; a little gap about it.
const DOOR := [Vector4(X0 + 6.02, -0.58, 0.0, -0.5), Vector4(X0 + 6.28, 0.58, 2.18, 0.5)]
## A faint cold light high in the cell, cold light in the corridor past the door: where, w, watts, colour.
const COLD := Color(0.34, 0.5, 1.0)
const GLOOM := [Vector3(X0 + 3.0, 0.0, 1.6), 0.0, 14.0]
const BEYOND := [Vector3(X0 + 8.2, 0.0, 2.45), 0.0, 260.0]

var swarm: Moth4.Swarm
var seal: Moth4.Seal
var door: Body4
var _s: Space4

func _init() -> void:
	id = "moths"
	mechanic = "moths"
	start = Vector4(X0 + 0.6, 0.0, 0, 0)
	heading = 0.0
	lamp_lit = false
	path = [[{"lamp": true}, 1], [{}, 239], [{"fwd": 1.0}, 118], [{"lamp": true}, 1], [{}, 470], [{"fwd": 1.0}, 150]]

func space() -> Space4:
	if _s == null:
		_s = Space4.new()
		for b in STONE + HIDDEN:
			_s.add(Space4.Box.new(b[0], b[1]))
		var dl: Array[Pack4.Loft] = [box_loft("moths_door", "wood", DOOR[0], DOOR[1])]
		for z in [0.5, 1.8]:
			dl.append(box_loft("moths_door_band_%d" % dl.size(), "iron", Vector4(DOOR[0].x - 0.015, DOOR[0].y, z - 0.05, DOOR[0].w),
				Vector4(DOOR[1].x + 0.015, DOOR[1].y, z + 0.05, DOOR[1].w)))
		door = Body4.new(dl, [Space4.Box.new(DOOR[0], DOOR[1])])
		door.banded = false
		door.add_to(_s)
		swarm = Moth4.Swarm.new(WAYS, 2172)
		var f: Vector3 = FLAME[0]
		swarm.lights = [[Vector4(f.x, f.y, f.z, FLAME[1]), Moth4.FLAME]]
		seal = Moth4.Seal.new(SEAL[0], door, MOUTH[1].x + 0.004)
		swarm.seals.append(seal)
		swarm.spawn(swarm.lights[0][0], 0.5)
		_s.swarms.append(swarm)
	return _s

## Him at the start in the dark, the moths at home, the door shut.
func walker() -> Walker4:
	space()
	door.shift = 0.0
	seal.lit = false
	seal._left = 0.0
	swarm.spawn(swarm.lights[0][0], 0.5)
	mech().parts[0].lit = false
	mech().parts[0]._was = false
	return super()

## His lamp's hood, then the moths: they see the lamp as the hood leaves it.
func mech() -> Mechanic4:
	if _mech == null:
		var b: Mechanic4 = SEAL_ROOM.Both.new()
		b.id = mechanic
		var m: Moth4 = Mechanic4.find("moths")
		m.hood = Mechanic4.find("hood")
		b.parts.assign([m.hood, m])
		_mech = b
	return _mech

## The flame the moths live by (unseen from his w), a faint cold light in the cell, the cold corridor past the door.
func lights() -> Array[Room4.Lit]:
	return [Room4.Lit.new("flame", FLAME[0], FLAME[1], FLAME[2], FLAME[3]),
		Room4.Lit.new("fill", GLOOM[0], GLOOM[1], GLOOM[2], 100.0, COLD),
		Room4.Lit.new("shaft", BEYOND[0], BEYOND[1], BEYOND[2], 100.0, COLD)]

## In the corridor past the door.
func out(w: Walker4) -> bool:
	return w.feet.x > X0 + 6.8 and absf(w.feet.z) < 0.05

## The stone and the seal as lofts to draw (the door's are its body's).
static func lofts() -> Array[Pack4.Loft]:
	var out: Array[Pack4.Loft] = []
	for b in STONE:
		out.append(box_loft("moths_stone_%d" % out.size(), "stone", b[0], b[1]))
	var c: Vector4 = SEAL[0]
	var h: float = SEAL[1]
	var z: float = MOUTH[1].x
	out.append(box_loft("moths_seal", "step", Vector4(c.x - h, c.y - h, z - 0.02, -60), Vector4(c.x + h, c.y + h, z + 0.004, 60)))
	out.append(box_loft("moths_seal_rim", "iron", Vector4(c.x - h - 0.05, c.y - h - 0.05, z - 0.02, -60),
		Vector4(c.x + h + 0.05, c.y - h, z + 0.008, 60)))
	return out
