extends Room4
## The light spell's room, the wick: a nave whose floor is a sliver of w (-0.3..0.3), so he cannot slide out of it. A
## screen wall stands across it on w -0.5..0.5; past it, on w 0.6..2.6 only, a shrine: a wick on its plinth before a
## back wall. A plain cast stops on the screen. Held and leaned ana, the light leaves his slice before the screen,
## passes where the screen is not and lands by the wick: the wick catches, its fire carries back to his w, and the
## door in the side wall steps aside along w. Out of sight of the chamber, 240 m along x.

const X0 := 240.0
const TALL := 4.0
## The w his floors are on, the screen's, the shrine's.
const NEAR := Vector2(-0.3, 0.3)
const SCREEN := Vector2(-0.5, 0.5)
const FAR := Vector2(0.6, 2.6)
## The doorway in the side wall, along x, and its height.
const DOORWAY := Vector2(X0 + 2.4, X0 + 3.6)
const LINTEL := 2.3
## Sides, back, the side wall about its doorway, the corridor's walls, on every w; then his floors, the screen, the
## shrine's floor, back wall and plinth on their own.
const STONE := [
	[Vector4(X0 - 1.3, -2.3, -0.4, -60), Vector4(X0 + 9.2, -2.0, TALL, 60)],
	[Vector4(X0 - 1.3, 2.0, -0.4, -60), Vector4(X0 + 2.4, 2.3, TALL, 60)],
	[Vector4(X0 + 3.6, 2.0, -0.4, -60), Vector4(X0 + 9.2, 2.3, TALL, 60)],
	[Vector4(X0 + 2.4, 2.0, LINTEL, -60), Vector4(X0 + 3.6, 2.3, TALL, 60)],
	[Vector4(X0 - 1.3, -2.0, -0.4, -60), Vector4(X0 - 1.0, 2.0, TALL, 60)],
	[Vector4(X0 + 2.1, 2.3, -0.4, -60), Vector4(X0 + 2.4, 6.0, 2.6, 60)],
	[Vector4(X0 + 3.6, 2.3, -0.4, -60), Vector4(X0 + 3.9, 6.0, 2.6, 60)],
	[Vector4(X0 - 1.0, -2.0, -0.4, NEAR.x), Vector4(X0 + 5.0, 2.0, 0, NEAR.y)],
	[Vector4(X0 + 2.4, 2.0, -0.4, NEAR.x), Vector4(X0 + 3.6, 6.0, 0, NEAR.y)],
	[Vector4(X0 + 5.0, -2.0, -0.4, SCREEN.x), Vector4(X0 + 5.3, 2.0, TALL, SCREEN.y)],
	[Vector4(X0 + 5.0, -2.0, -0.4, FAR.x), Vector4(X0 + 8.9, 2.0, 0, FAR.y)],
	[Vector4(X0 + 8.9, -2.0, -0.4, FAR.x), Vector4(X0 + 9.2, 2.0, TALL, FAR.y)],
	[Vector4(X0 + 7.7, -0.3, 0, FAR.x), Vector4(X0 + 8.3, 0.3, 0.8, FAR.y)],
]
## The wick's bowl on the plinth, and where its fire stands in 4D.
const BOWL := [Vector4(X0 + 7.75, -0.25, 0.8, 0.9), Vector4(X0 + 8.25, 0.25, 0.95, 1.9)]
const WICK := Vector4(X0 + 8.0, 0.0, 1.1, 1.4)
## Its fire: watts, and how far along w it carries (to his w and past it).
const FIRE := [320.0, 2.4]
## The door in the doorway, on its w.
const DOOR := [Vector4(X0 + 2.4, 2.02, 0.0, -0.5), Vector4(X0 + 3.6, 2.28, LINTEL, 0.5)]
## A moon down on the screen: where (pack), its aim, watts.
const MOON := [Vector3(X0 + 2.6, -0.8, 6.5), Vector3(X0 + 5.0, 0.2, 1.4), 1800.0]

var door: Body4
var wick: Spell4.Wick
var _s: Space4

func _init() -> void:
	id = "spell"
	mechanic = "spell"
	start = Vector4(X0 + 0.5, 0.0, 0, 0)
	heading = 0.0
	path = [[{}, 20], [{"cast": true}, 12], [{"cast": true, "slide": 1.0}, 30], [{"cast": true}, 6], [{}, 110],
		[{"fwd": 1.0}, 62], [{"yaw": PI / 2}, 1], [{"fwd": 1.0}, 110]]

func space() -> Space4:
	if _s == null:
		_s = Space4.new()
		for b in STONE:
			_s.add(Space4.Box.new(b[0], b[1]))
		breach(_s)
		var dl: Array[Pack4.Loft] = [box_loft("spell_door", "wood", DOOR[0], DOOR[1])]
		for z in [0.5, 1.8]:
			dl.append(box_loft("spell_door_band_%d" % dl.size(), "iron", Vector4(DOOR[0].x, DOOR[0].y - 0.015, z - 0.05, DOOR[0].w),
				Vector4(DOOR[1].x, DOOR[1].y + 0.015, z + 0.05, DOOR[1].w)))
		door = Body4.new(dl, [Space4.Box.new(DOOR[0], DOOR[1])])
		door.banded = false
		door.add_to(_s)
		wick = Spell4.Wick.new(WICK, door)
		_s.wicks.append(wick)
	return _s

## Him at the start, the wick cold, the door shut, every light his.
func walker() -> Walker4:
	space()
	door.shift = 0.0
	wick.lit = false
	mech().balls.clear()
	return super()

## A lantern behind him, a moon down on the screen (the wall his light must pass) and its bounce.
func lights() -> Array[Room4.Lit]:
	var moon := Room4.Lit.new("moon", MOON[0], 0.0, MOON[2], RoomRig4.FLAME_REACH, RoomRig4.COLD, MOON[1], 30.0)
	return [flame_behind(25.0), moon, RoomRig4.bounce_of(moon, space())]

## The wick's fire.
func inlays() -> Array[Node3D]:
	space()
	return [Spell4.Fire.new(wick, FIRE[0], FIRE[1])]

## In the corridor past the door.
func out(w: Walker4) -> bool:
	return w.feet.y > 3.5 and absf(w.feet.z) < 0.05

## The stone and the wick's bowl as lofts to draw (the door's are its body's).
static func lofts() -> Array[Pack4.Loft]:
	var out: Array[Pack4.Loft] = []
	for b in STONE:
		out.append(box_loft("spell_stone_%d" % out.size(), "stone", b[0], b[1]))
	out.append(box_loft("spell_bowl", "iron", BOWL[0], BOWL[1]))
	return out
