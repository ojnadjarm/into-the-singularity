class_name Cuts4
extends RefCounted
## Where a room can be dressed off its floor (T2327), found by rule in the stone it draws (its pack's lofts, so the breach's cut as it shows): crowns (a wall's or a
## block's top no one can stand on, the broken ones too; edge: it ends over a drop, out: toward it) and hangs (an underside with air under it). Pack coordinates, z up.

## The grid of what is drawn, m; a site's column on the plan, m.
const VOX := 0.3
const COL := 0.6
## m from his route past which nothing is a site.
const FAR := 46.0
## m from his route within which nothing is a site: nothing stands or hangs in his face.
const NEAR := 2.4
## m from his route within which no crown lower than HIGH over it is a site: what stands at his eye stays small.
const LOW_NEAR := 5.5
const HIGH := 2.6
## m of air a crown needs over it, a hang under it; the most a hang's air is measured.
const OVER := 2.1
const UNDER := 1.2
const DEEPEST := 12.0
## m a crown stands over every floor he walks near it, when he could stand on it.
const ABOVE := 1.5
## m down beside a crown from which its side is an edge.
const DROP := 0.9

const CHAMBER := preload("res://rooms/chamber.gd")

var sites: Array[Sites4.Site] = []

static var _scans := {}

## What a pack's lofts draw, scanned once: {vox: {Vector3i: true}, flats: [[Vector3 at, Vector2 span]]} (flats: level stone, one a column and a height).
static func scan(key: String, lofts: Array) -> Dictionary:
	if _scans.has(key):
		return _scans[key]
	var vox := {}
	var flats := {}
	for lo: Pack4.Loft in lofts:
		if not lo.drawn or lo.keys.size() != 1 or lo.material in ["cloak", "bone", "mist", "ghost"]:
			continue
		var v := lo.keys[0]
		var stone := lo.material == "stone"
		for i in range(0, lo.tris.size() - 2, 3):
			var a := v[lo.tris[i]]
			var b := v[lo.tris[i + 1]]
			var c := v[lo.tris[i + 2]]
			var n := (b - a).cross(c - a)
			var level := stone and absf(n.z) > 0.8 * n.length()
			var k := maxi(1, ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / VOX))
			for x in k + 1:
				for y in k + 1 - x:
					var p := a + (b - a) * (float(x) / k) + (c - a) * (float(y) / k)
					vox[Vector3i((p / VOX).floor())] = true
					if level:
						var f := Vector3i(floori(p.x / COL), floori(p.y / COL), roundi(p.z / 0.2))
						if not flats.has(f):
							flats[f] = [Vector3((f.x + 0.5) * COL, (f.y + 0.5) * COL, p.z), lo.span]
	_scans[key] = {"vox": vox, "flats": flats.values()}
	return _scans[key]

## The sites of what is drawn about a route, none in the clear boxes, none where he can stand by a floor he walks (floors: Sites4's flooded sites).
static func find(scanned: Dictionary, space: Space4, route: Array, clear: Array[AABB], floors: Array) -> Cuts4:
	var out := Cuts4.new()
	var vox: Dictionary = scanned.vox
	var walked := {}
	for s: Sites4.Site in floors:
		var c := Vector2i(floori(s.at.x / COL), floori(s.at.y / COL))
		walked[c] = maxf(walked.get(c, -INF), s.at.z)
	# the tops of every column: what a crown's side drops to
	var tops := {}
	var crowns: Array = []
	for f: Array in scanned.flats:
		var p: Vector3 = f[0]
		var near := INF
		var w := 0.0
		var foot := 0.0
		for r in route:
			var d := Vector3(r[0], r[1], r[2]).distance_to(p)
			if d < near:
				near = d
				w = r[3]
				foot = r[2]
		if near > FAR or near < NEAR:
			continue
		var c := Vector3i((p / VOX).floor())
		var over := 0.0
		for k in range(2, 20):
			if vox.has(c + Vector3i(0, 0, k)):
				break
			over = k * VOX
		var under := 0.0
		for k in range(2, int(DEEPEST / VOX)):
			if vox.has(c - Vector3i(0, 0, k)):
				break
			under = k * VOX
		var span: Vector2 = f[1]
		var whole := span.x < -50.0 and span.y > 50.0
		var sw := 0.0 if whole else (span.x + span.y) / 2.0
		var reach := 1e4 if whole else (span.y - span.x) / 2.0
		if over >= OVER and (near >= LOW_NEAR or p.z >= foot + HIGH):
			var col := Vector2i(floori(p.x / COL), floori(p.y / COL))
			if not tops.has(col):
				tops[col] = []
			tops[col].append(p.z)
			crowns.append([p, sw, reach, over, near, w, col])
		if under >= UNDER and not _in(clear, p):
			# what hangs here ends over his head where he walks
			var long := under
			for k in range(1, int(under / VOX) + 9):
				var q := p - Vector3(0, 0, k * VOX)
				if space.solid(Vector4(q.x, q.y, q.z, w)):
					long = minf(long, k * VOX - 2.4)
					break
			if long >= 0.6:
				var s := _site(out, "hang", p, sw, reach, near, route)
				s.head = long
	for cr in crowns:
		var p: Vector3 = cr[0]
		var col: Vector2i = cr[6]
		if _in(clear, p):
			continue
		# he could stand here: only well over the floors he walks beside it
		var w: float = cr[5]
		if space.solid(Vector4(p.x, p.y, p.z - 0.1, w)) and not space.solid(Vector4(p.x, p.y, p.z + 0.2, w)) and not space.solid(Vector4(p.x, p.y, p.z + 1.2, w)):
			var floor_ := -INF
			for x in range(-3, 4):
				for y in range(-3, 4):
					floor_ = maxf(floor_, walked.get(col + Vector2i(x, y), -INF))
			if floor_ == -INF or p.z < floor_ + ABOVE:
				continue
		elif walked.has(col) and absf(walked[col] - p.z) < 0.5:
			continue
		var open := Vector3.ZERO
		var drop := 0.0
		for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
			var next := -DEEPEST
			for z in tops.get(col + d, []):
				if z < p.z + 0.5:
					next = maxf(next, z)
			var side := Vector3i((p / VOX).floor()) + Vector3i(d.x * 2, d.y * 2, 1)
			if p.z - next >= DROP and not vox.has(side) and not vox.has(side + Vector3i(0, 0, 2)):
				open += Vector3(d.x, d.y, 0)
				drop = maxf(drop, p.z - next)
		var s := _site(out, "crown", p, cr[1], cr[2], cr[4], route)
		s.head = cr[3]
		if open != Vector3.ZERO and open.length() < 1.9:
			# its edge: at the column's side, facing the drop (toward him, of two)
			if open.length() > 1.1:
				open = Vector3(open.x, 0, 0) if absf(open.x * s.out.x) > absf(open.y * s.out.y) else Vector3(0, open.y, 0)
			s.edge = true
			s.out = open.normalized()
			s.along = s.out.cross(s.up)
			s.at = p + s.out * COL * 0.25
			s.wall = drop
	return out

## What a room's stage draws, scanned: the chamber's pack under a room in it, and its own.
static func of(room: Room4) -> Dictionary:
	var own := scan(room.id, Dressed4.lofts(room)) if room.has_method("lofts") else {"vox": {}, "flats": []}
	if not room is CHAMBER:
		return own
	var hall := scan("", Pack4.read("res://pack/chamber.glb").lofts if not _scans.has("") else [])
	return {"vox": hall.vox.merged(own.vox), "flats": hall.flats + own.flats}

static func _in(clear: Array[AABB], p: Vector3) -> bool:
	for b in clear:
		if b.has_point(p):
			return true
	return false

## A site at p: out toward his route's nearest point on the plan, room: m to it.
static func _site(to: Cuts4, kind: String, p: Vector3, w: float, reach: float, near: float, route: Array) -> Sites4.Site:
	var s := Sites4.Site.new()
	s.kind = kind
	s.at = p
	s.up = Vector3(0, 0, 1)
	var toward := Vector3.RIGHT
	var best := INF
	for r in route:
		var d := Vector3(r[0], r[1], r[2]) - p
		if d.length() < best and Vector2(d.x, d.y).length() > 0.3:
			best = d.length()
			toward = Vector3(d.x, d.y, 0).normalized()
	s.out = toward
	s.along = s.out.cross(s.up)
	s.w = w
	s.reach = reach
	s.room = near
	s.lot = hash([roundi(p.x * 20.0), roundi(p.y * 20.0), roundi(p.z * 20.0), kind])
	to.sites.append(s)
	return s
