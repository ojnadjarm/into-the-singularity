class_name Sites4
extends RefCounted
## Where a room can be dressed (T2319), found by rule in its Space4 from the floor he can walk (flooded out from his route, pack coordinates):
## wall feet, corners, bare wall faces, low blocks' tops, open floor, the air beside the walk. Nothing is placed by hand.

## The floor's grid, m; the most cells flooded; how many cells out from the route.
const CELL := 0.4
const MOST := 2600
const OUT := 24
## A wall's foot is bare at least this far along w each way, or it is no site.
const REACHES := [1.0, 0.6, 0.35]
## m kept free about his route; the most a prop may stand out from its wall.
const WALK := 0.3
const DEEP := 0.75

class Site:
	var kind: String
	var at: Vector3
	## Out of the wall into the room; a corner's: its second wall's (its first's is along).
	var out: Vector3
	var along: Vector3
	var up: Vector3
	var w: float
	var reach: float
	## m out from the wall before the walk; m of bare wall over its foot; m of air over its foot.
	var room: float
	var wall: float
	var head: float
	## A floor's: the floor ends beside it.
	var edge := false
	## Its own number, the same every time: what stands here is drawn from it.
	var lot: int

	func frame() -> Basis:
		return Basis(along, out, up)

var space: Space4
var sites: Array[Site] = []
## Floor cells flooded.
var cells := 0
var _route := {}
var _clear: Array[AABB] = []
var _floors := {}

## The sites of a space about a route ([x, y, z, w, ux, uy, uz] each), none within the clear boxes.
static func find(space_: Space4, route: Array, clear: Array[AABB]) -> Sites4:
	var s := Sites4.new()
	s.space = space_
	s._clear = clear
	s._flood(route)
	return s

## The boxes a room's mechanics need bare: its loose bodies, seals, beds, wheels.
static func mechanics(space_: Space4) -> Array[AABB]:
	var out: Array[AABB] = []
	for b in space_.bodies:
		for m in b.parts:
			out.append((m.aabb() as AABB).grow(0.6))
	for bed in space_.beds:
		out.append((bed.box as AABB).grow(0.8))
		for b in [bed.tree, bed.seed]:
			for m in b.parts:
				out.append((m.aabb() as AABB).grow(0.6))
	for m in space_.seals:
		out.append(AABB(m.at, Vector3.ZERO).grow(1.3))
	for wh in space_.wheels:
		out.append(AABB(wh.at, Vector3.ZERO).grow(1.3))
		if wh.body and wh.body.flight:
			out.append((wh.body.flight.aabb() as AABB).grow(0.8))
	return out

func _flood(route: Array) -> void:
	var frames := {}
	var queue: Array = []
	for r in route:
		var up := Vector3(r[4], r[5], r[6])
		var ax := up.abs().max_axis_index()
		var f := [ax, signf(up[ax]), snappedf(r[3], 0.5)]
		if not frames.has(f):
			frames[f] = frames.size()
		var p := Vector3(r[0], r[1], r[2])
		var key := Vector3i((p / 1.0).floor())
		if not _route.has(key):
			_route[key] = []
		_route[key].append([p, r[3]])
		var i := roundi(p[(ax + 1) % 3] / CELL)
		var j := roundi(p[(ax + 2) % 3] / CELL)
		queue.append([f, i, j, p[ax] * f[1], 0])
	var seen := {}
	var floor_cells: Array = []
	var at := 0
	while at < queue.size() and floor_cells.size() < MOST:
		var q: Array = queue[at]
		at += 1
		var f: Array = q[0]
		var h := _floor(f, q[1], q[2], q[3])
		if is_nan(h):
			continue
		var key := [frames[f], q[1], q[2], roundi(h / 0.25)]
		if seen.has(key):
			continue
		seen[key] = true
		floor_cells.append([f, q[1], q[2], h])
		if q[4] < OUT:
			for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
				queue.append([f, q[1] + d[0], q[2] + d[1], h, q[4] + 1])
	cells = floor_cells.size()
	for c in floor_cells:
		_cell(c[0], c[1], c[2], c[3], seen, frames[c[0]])

## A point of a frame: i, j on its floor plan (m), h up it.
static func _p(f: Array, i: float, j: float, h: float) -> Vector3:
	var p := Vector3.ZERO
	p[(f[0] + 1) % 3] = i
	p[(f[0] + 2) % 3] = j
	p[f[0]] = h * f[1]
	return p

func _solid(p: Vector3, w: float) -> bool:
	return space.solid(Vector4(p.x, p.y, p.z, w))

## The floor's height at cell i, j within a step of h0 with room to stand on it, or NAN.
func _floor(f: Array, i: int, j: int, h0: float) -> float:
	var key := [f, i, j, roundi(h0 / 0.25)]
	if _floors.has(key):
		return _floors[key]
	var up := _p(f, 0, 0, 1)
	var p := _p(f, i * CELL, j * CELL, h0)
	var g := space.ground(Vector4(p.x, p.y, p.z, f[2]), up)
	var out := NAN
	if g > h0 - Space4.STEP - 0.06:
		var q := _p(f, i * CELL, j * CELL, g)
		if not _solid(q + up * 0.1, f[2]) and not _solid(q + up * 0.8, f[2]) and not _solid(q + up * 1.4, f[2]):
			out = g
	_floors[key] = out
	return out

## m from p to his route's nearest point on about this w.
func _walk(p: Vector3, w: float) -> float:
	var best := INF
	var c := Vector3i(p.floor())
	for x in range(c.x - 1, c.x + 2):
		for y in range(c.y - 1, c.y + 2):
			for z in range(c.z - 1, c.z + 2):
				for r in _route.get(Vector3i(x, y, z), []):
					if absf(r[1] - w) < 1.2:
						best = minf(best, (r[0] as Vector3).distance_to(p))
	return best

func _barred(p: Vector3) -> bool:
	for b in _clear:
		if b.has_point(p):
			return true
	return false

## A step or a ramp holds p: a flight is a mechanic's, never dressed.
func _stairs(p: Vector3, w: float) -> bool:
	for sh in space.shapes:
		var base: Object = sh.base if sh is Body4.Moved else sh
		if (base is Space4.Flight or base is Space4.Ramp) and sh.solid(Vector4(p.x, p.y, p.z, w)):
			return true
	return false

## How far along w each way the site holds: test.call(w) at both ends of each reach; 0: none.
func _reach(w: float, test: Callable) -> float:
	for r in REACHES:
		if test.call(w - r * 0.9) and test.call(w + r * 0.9):
			return r
	return 0.0

func _site(kind: String, at: Vector3, out: Vector3, along: Vector3, up: Vector3, w: float, reach: float) -> Site:
	var s := Site.new()
	s.kind = kind
	s.at = at
	s.out = out
	s.along = along
	s.up = up
	s.w = w
	s.reach = reach
	s.lot = hash([roundi(at.x * 20.0), roundi(at.y * 20.0), roundi(at.z * 20.0), roundi(w * 4.0), kind])
	s.room = clampf(_walk(at, w) - WALK, 0.0, DEEP)
	sites.append(s)
	return s

## A flooded cell's sites: the floor itself, and each side where a wall or a low block stands.
func _cell(f: Array, i: int, j: int, h: float, seen: Dictionary, frame: int) -> void:
	var w: float = f[2]
	var up := _p(f, 0, 0, 1)
	var mid := _p(f, i * CELL, j * CELL, h)
	if _barred(mid + up * 0.2) or _stairs(mid - up * 0.05, w):
		return
	var walls: Array = []
	var level := true
	var edge := false
	for d in [[1, 0], [0, 1], [-1, 0], [0, -1]]:
		var hn := _floor(f, i + d[0], j + d[1], h)
		if not is_nan(hn):
			level = level and absf(hn - h) < 0.06
			continue
		var dir := _p(f, d[0], d[1], 0)
		var far := mid + dir * CELL
		if not _solid(far + up * 0.3, w):
			edge = true
			continue
		# the face: between the cell's middle (air) and the next's (stone)
		var t0 := 0.0
		var t1 := CELL
		for k in 7:
			var t := (t0 + t1) / 2.0
			if _solid(mid + dir * t + up * 0.3, w):
				t1 = t
			else:
				t0 = t
		var foot := mid + dir * t1
		if _stairs(foot + dir * 0.05 + up * 0.3, w):
			continue
		if not _solid(far + up * 1.0, w):
			_ledge(f, foot, dir, up, h, w)
			continue
		walls.append([foot, dir])
	if not level:
		return
	if walls.is_empty():
		var s := _site("floor", mid, _p(f, 0, 1, 0), _p(f, 1, 0, 0), up, w, _reach(w, func(x: float) -> bool: return _solid(mid - up * 0.05, x) and not _solid(mid + up * 0.3, x)))
		if s.reach == 0.0:
			sites.pop_back()
		s.edge = edge
		s.room = clampf(_walk(mid, w) - WALK, 0.0, 3.0)
		return
	for wl in walls:
		var foot: Vector3 = wl[0]
		var dir: Vector3 = wl[1]
		var holds := func(x: float) -> bool:
			return _solid(foot + dir * 0.05 + up * 0.3, x) and _solid(foot - dir * 0.2 - up * 0.05, x) and not _solid(foot - dir * 0.2 + up * 0.3, x)
		var reach := _reach(w, holds)
		if reach == 0.0:
			continue
		var s := _site("foot", foot, -dir, (-dir).cross(up), up, w, reach)
		# the bare face over the foot, and the air before it
		for k in 8:
			var z := 0.4 + 0.3 * k
			if not _solid(foot + dir * 0.05 + up * z, w) or _solid(foot - dir * 0.06 + up * z, w) or _solid(foot - dir * 0.3 + up * z, w):
				break
			if not (_solid(foot + dir * 0.05 + up * z, w - reach * 0.9) and _solid(foot + dir * 0.05 + up * z, w + reach * 0.9)):
				break
			s.wall = z
		for k in 12:
			if _solid(foot - dir * 0.25 + up * (0.3 + 0.25 * k), w):
				break
			s.head = 0.3 + 0.25 * k
	if walls.size() >= 2 and (walls[0][1] as Vector3).dot(walls[1][1]) == 0.0:
		var a: Vector3 = walls[0][1]
		var b: Vector3 = walls[1][1]
		var corner: Vector3 = mid + a * (walls[0][0] - mid).dot(a) + b * (walls[1][0] - mid).dot(b)
		# x out along one wall, y along the other, right-handed with up
		var x := -a
		var y := -b
		if x.cross(y).dot(up) < 0.0:
			x = -b
			y = -a
		var reach := _reach(w, func(v: float) -> bool: return _solid(corner - x * 0.05 + y * 0.3 + up * 0.3, v) and _solid(corner - y * 0.05 + x * 0.3 + up * 0.3, v) and _solid(corner + (x + y) * 0.3 - up * 0.05, v))
		if reach > 0.0:
			_site("corner", corner, y, x, up, w, reach).room = clampf(_walk(corner + (x + y) * 0.2, w) - WALK, 0.0, 1.2)

## A low block beside the floor: its top, a hand in from its edge.
func _ledge(f: Array, foot: Vector3, dir: Vector3, up: Vector3, h: float, w: float) -> void:
	var top := 0.0
	for k in 15:
		top = 0.3 + 0.05 * k
		if not _solid(foot + dir * 0.12 + up * top, w):
			break
	if top < 0.36 or top > 0.98:
		return
	var at := foot + dir * 0.14 + up * (top - 0.05)
	# its true top, within a hair
	var t0 := -0.05
	var t1 := 0.05
	for k in 5:
		var t := (t0 + t1) / 2.0
		if _solid(foot + dir * 0.14 + up * (top - 0.05 + t), w):
			t0 = t
		else:
			t1 = t
	at += up * (0.05 + t0)
	if _barred(at) or _stairs(at - up * 0.03, w) or _solid(at + up * 0.5, w) or not _solid(at + dir * 0.12 - up * 0.03, w):
		return
	var reach := _reach(w, func(x: float) -> bool: return _solid(at - up * 0.03, x) and not _solid(at + up * 0.1, x))
	if reach > 0.0:
		_site("ledge", at, -dir, (-dir).cross(up), up, w, reach)

## A thing wide along a foot's wall and deep out from it fits: wall behind and floor under its ends and middle, air over them; wall: its face bare that high too.
func fits(s: Site, wide: float, deep: float, wall := 0.0) -> bool:
	if _barred(s.at + s.up * 0.2):
		return false
	for side in [-0.5, 0.0, 0.5]:
		var p: Vector3 = s.at + s.along * wide * side
		if not _solid(p - s.out * 0.05 + s.up * 0.3, s.w) or _solid(p + s.out * 0.06 + s.up * 0.3, s.w):
			return false
		if not _solid(p + s.out * deep * 0.8 - s.up * 0.05, s.w) or _solid(p + s.out * deep * 0.8 + s.up * 0.15, s.w):
			return false
		if wall > 0.0 and (not _solid(p - s.out * 0.05 + s.up * wall * 0.95, s.w) or _solid(p + s.out * 0.06 + s.up * wall * 0.95, s.w)):
			return false
		if _barred(p + s.out * deep * 0.5 + s.up * 0.2) or _stairs(p + s.out * deep * 0.8 - s.up * 0.05, s.w):
			return false
	return true

## A foot's site moved m along its wall, its room before the walk measured there.
func beside(s: Site, m: float) -> Site:
	var o := Site.new()
	o.kind = s.kind
	o.at = s.at + s.along * m
	o.out = s.out
	o.along = s.along
	o.up = s.up
	o.w = s.w
	o.reach = s.reach
	o.wall = s.wall
	o.head = s.head
	o.lot = s.lot
	o.room = clampf(_walk(o.at, o.w) - WALK, 0.0, DEEP)
	return o

## A thing r across stands free on a floor site: floor under it all round, air over it.
func stands(s: Site, r: float) -> bool:
	for d in [s.along, -s.along, s.out, -s.out]:
		var p: Vector3 = s.at + d * r
		if not _solid(p - s.up * 0.05, s.w) or _solid(p + s.up * 0.1, s.w) or _solid(p + s.up * 0.8, s.w) or _barred(p + s.up * 0.2) or _stairs(p - s.up * 0.05, s.w):
			return false
	return true

## Places in the air beside the walk for n small things, each on a w of its own near his.
func air(route: Array, n: int, seed_: int) -> Array[Site]:
	var out: Array[Site] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	if route.is_empty():
		return out
	for attempt in n * 6:
		if out.size() >= n:
			break
		var r: Array = route[rng.randi() % route.size()]
		var up := Vector3(r[4], r[5], r[6])
		var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.UP).normalized()
		var a := rng.randf() * TAU
		var p := Vector3(r[0], r[1], r[2]) + (side * cos(a) + up.cross(side) * sin(a)) * rng.randf_range(0.9, 4.5) + up * rng.randf_range(0.25, 2.6)
		if _walk(p - up * 1.0, r[3]) < 0.8 or _barred(p):
			continue
		var free := true
		for d in [Vector3.ZERO, Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
			free = free and not _solid(p + d * 0.25, r[3])
		if not free:
			continue
		var s := Site.new()
		s.kind = "air"
		s.at = p
		s.up = up
		s.out = side
		s.along = side.cross(up)
		s.w = r[3] + rng.randf_range(-1.4, 1.4)
		s.reach = rng.randf_range(0.5, 1.3)
		s.lot = rng.randi()
		out.append(s)
	return out
