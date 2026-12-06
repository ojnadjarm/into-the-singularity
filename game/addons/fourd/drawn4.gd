class_name Drawn4
extends RefCounted
## The stone a pack draws, asked along a 4D line: its lofts' triangles in a grid, each cut at the line's own w. What a
## room shows and no one walks (the hall's walls and ruins) has no collider; a light still lands on it.

## Grid cell, m.
const CELL := 1.0
## What a light passes: cloth, bone, the air's own bodies.
const THIN := ["cloak", "bone", "mist", "ghost"]
## m short of the stone a line ends.
const SKIN := 0.005

## Where the last line ended on stone, and that face's normal.
var at := Vector3.INF
var normal := Vector3.ZERO
var _path := ""
var _lofts: Array[Pack4.Loft] = []
## A loft's keys as places (Loft4.key), its stack, its cut vertices' sources.
var _keys: Array = []
var _stacks: Array = []
var _src: Array = []
## Cell -> [loft, first index of a triangle in its tris, ...].
var _grid := {}
var _built := false
var _task := -1

static var _packs := {}

## The pack at path, read and gridded once, on its first line.
static func of(path: String) -> Drawn4:
	if not _packs.has(path):
		var d := Drawn4.new()
		d._path = path
		_packs[path] = d
	return _packs[path]

## Gridded off the frame's thread, ahead of the first line (a held cast): the grid takes a third of a second.
func warm() -> void:
	if not _built and _task < 0:
		_task = WorkerThreadPool.add_task(_build)

func _build() -> void:
	if not FileAccess.file_exists(_path):
		return
	for lo in Pack4.read(_path).lofts:
		if not lo.drawn or lo.material in THIN:
			continue
		var l := _lofts.size()
		var keys := []
		for k in lo.keys.size():
			keys.append(Loft4.key(lo, k))
		var src := Loft4.sources(lo)
		_lofts.append(lo)
		_keys.append(keys)
		_stacks.append(Loft4.stack(lo))
		_src.append(src)
		for t in range(0, lo.tris.size() - 2, 3):
			# its box over every key: where it is at any w
			var box := AABB(keys[0][src[lo.tris[t]]], Vector3.ZERO)
			for key in keys:
				for c in 3:
					box = box.expand(key[src[lo.tris[t + c]]])
			var a := Vector3i((box.position / CELL).floor())
			var b := Vector3i((box.end / CELL).floor())
			for x in range(a.x, b.x + 1):
				for y in range(a.y, b.y + 1):
					for z in range(a.z, b.z + 1):
						var cell := Vector3i(x, y, z)
						if not _grid.has(cell):
							_grid[cell] = PackedInt32Array()
						_grid[cell].append(l)
						_grid[cell].append(t)

## Vertex i of loft l's cut at w.
func _vertex(l: int, i: int, w: float) -> Vector3:
	var keys: Array = _keys[l]
	if keys.size() == 1:
		return keys[0][_src[l][i]]
	var lo := _lofts[l]
	var ws: PackedFloat32Array = _stacks[l].ws
	var key: PackedInt32Array = _stacks[l].key
	var k := clampi(ws.bsearch(w, false) - 1, 0, ws.size() - 2)
	var n := lo.keys[0].size()
	var j := i - n
	var a: Vector3 = keys[key[k]][i if j < 0 else lo.pairs[2 * j]]
	var b: Vector3 = keys[key[k + 1]][i if j < 0 else lo.pairs[2 * j + 1]]
	return a.lerp(b, (w - ws[k]) / (ws[k + 1] - ws[k]))

## How far from `from` along dir (a unit) the air ends at the first stone drawn, or far: asked in pieces of a cell,
## each at its middle's w.
func first(from: Vector4, dir: Vector4, far: float) -> float:
	if not _built:
		warm()
		WorkerThreadPool.wait_for_task_completion(_task)
		_built = true
	if _grid.is_empty():
		return far
	var t := 0.0
	while t < far:
		var u := minf(t + CELL, far)
		var p := from + dir * t
		var q := from + dir * u
		var a := Vector3(p.x, p.y, p.z)
		var b := Vector3(q.x, q.y, q.z)
		var w := (p.w + q.w) / 2.0
		var best := INF
		var seen := {}
		var ca := Vector3i((a.min(b) / CELL).floor())
		var cb := Vector3i((a.max(b) / CELL).floor())
		for x in range(ca.x, cb.x + 1):
			for y in range(ca.y, cb.y + 1):
				for z in range(ca.z, cb.z + 1):
					var cell: PackedInt32Array = _grid.get(Vector3i(x, y, z), PackedInt32Array())
					for i in range(0, cell.size(), 2):
						var l := cell[i]
						var lo := _lofts[l]
						var ws: PackedFloat32Array = _stacks[l].ws
						if w < ws[0] or w > ws[-1]:
							continue
						var id := Vector2i(l, cell[i + 1])
						if seen.has(id):
							continue
						seen[id] = true
						var v0 := _vertex(l, lo.tris[id.y], w)
						var v1 := _vertex(l, lo.tris[id.y + 1], w)
						var v2 := _vertex(l, lo.tris[id.y + 2], w)
						var h = Geometry3D.segment_intersects_triangle(a, b, v0, v1, v2)
						if h != null and a.distance_squared_to(h) < best:
							best = a.distance_squared_to(h)
							at = h
							normal = (v1 - v0).cross(v2 - v0).normalized()
		if best < INF:
			# toward where it came from, whichever side the triangle faces
			if normal.dot(b - a) > 0.0:
				normal = -normal
			# along the 4D line: its 3D share is shorter where it leans
			var share := a.distance_to(b) / (u - t)
			return maxf(0.0, t + sqrt(best) / share - SKIN)
		t = u
	return far
