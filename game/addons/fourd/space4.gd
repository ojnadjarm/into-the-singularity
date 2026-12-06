class_name Space4
extends RefCounted
## Colliders in 4D (pack coordinates): solids with a span in w (boxes, flights whose steps each have their own span, ramps), carved air, and the walker's queries.

## The highest riser he walks up.
const STEP := 0.3
## Half-size of his body across and along w.
const BODY := 0.25
## His body runs from feet + STEP + LIFT to feet + HEAD along his up.
const LIFT := 0.02
const HEAD := 1.6
## Grid cell (m) the shapes are found by.
const CELL := 2.0
const NONE := Vector2(INF, -INF)
## What an empty cell holds (read only).
const _EMPTY := []
## A shadow's segment leaves out this much at each end (the light's fitting, the face it falls on); pieces a shape
## other than a box is asked along it.
const SHADE_END := 0.001
const SHADE_STEP := 0.05

## A 4D box: on every w of [lo.w, hi.w].
class Box:
	var lo: Vector4
	var hi: Vector4

	func _init(a: Vector4, b: Vector4) -> void:
		lo = a
		hi = b

	func aabb() -> AABB:
		return AABB(Vector3(lo.x, lo.y, lo.z), Vector3(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z))

	func solid(p: Vector4) -> bool:
		return p.x >= lo.x and p.x <= hi.x and p.y >= lo.y and p.y <= hi.y and p.z >= lo.z and p.z <= hi.z and p.w >= lo.w and p.w <= hi.w

	## The w spans of what the 3D box a..b overlaps.
	func blocks(a: Vector3, b: Vector3) -> PackedVector2Array:
		if a.x < hi.x and b.x > lo.x and a.y < hi.y and b.y > lo.y and a.z < hi.z and b.z > lo.z:
			return PackedVector2Array([Vector2(lo.w, hi.w)])
		return PackedVector2Array()

	## Tops under p for an axis up: (height along up, w from, w to).
	func tops(p: Vector3, up: Vector3) -> PackedVector3Array:
		var ax := up.abs().max_axis_index()
		if absf(up[ax]) < 0.999:
			return PackedVector3Array()
		for i in 3:
			if i != ax and (p[i] < lo[i] or p[i] > hi[i]):
				return PackedVector3Array()
		return PackedVector3Array([Vector3(hi[ax] if up[ax] > 0.0 else -lo[ax], lo.w, hi.w)])

## n steps from foot (the middle of the first riser's base) along `along`, rising along `up`; step i is a box
## (i run .. (i + 1) run + lap along, i rise - th .. (i + 1) rise up) on the w of spans[i].
class Flight:
	var foot: Vector3
	var along: Vector3
	var up: Vector3
	var across: Vector3
	var n: int
	var run: float
	var rise: float
	var width: float
	var th: float
	var lap: float
	var spans: PackedVector2Array

	func _init(foot_: Vector3, along_: Vector3, up_: Vector3, n_: int, run_: float, rise_: float, width_: float, th_: float,
			spans_: PackedVector2Array, lap_ := 0.0) -> void:
		foot = foot_
		along = along_
		up = up_
		across = along_.cross(up_)
		n = n_
		run = run_
		rise = rise_
		width = width_
		th = th_
		spans = spans_
		lap = lap_

	func local(p: Vector3) -> Vector3:
		var d := p - foot
		return Vector3(d.dot(along), d.dot(up), d.dot(across))

	func aabb() -> AABB:
		return Space4._frame_aabb(self, Vector3(0.0, -th, -width / 2.0), Vector3(n * run + lap, n * rise, width / 2.0))

	func solid(p: Vector4) -> bool:
		var q := local(Vector3(p.x, p.y, p.z))
		if absf(q.z) > width / 2.0:
			return false
		var j := floori(q.x / run)
		for i in [j - 1, j]:
			if i >= 0 and i < n and q.x >= i * run and q.x <= (i + 1) * run + lap and q.y >= i * rise - th and q.y <= (i + 1) * rise \
					and p.w >= spans[i].x and p.w <= spans[i].y:
				return true
		return false

	func blocks(a: Vector3, b: Vector3) -> PackedVector2Array:
		var out := PackedVector2Array()
		var l := Space4._local_box(self, a, b)
		if l[0].z >= width / 2.0 or l[1].z <= -width / 2.0:
			return out
		for i in range(maxi(0, floori((l[0].x - lap) / run)), mini(n - 1, floori(l[1].x / run)) + 1):
			if l[0].x < (i + 1) * run + lap and l[1].x > i * run and l[0].y < (i + 1) * rise and l[1].y > i * rise - th:
				out.append(spans[i])
		return out

	func tops(p: Vector3, up_: Vector3) -> PackedVector3Array:
		var out := PackedVector3Array()
		if up.dot(up_) < 0.999:
			return out
		var q := local(p)
		if absf(q.z) > width / 2.0:
			return out
		for i in range(maxi(0, floori((q.x - lap) / run)), mini(n - 1, floori(q.x / run)) + 1):
			if q.x >= i * run and q.x <= (i + 1) * run + lap:
				out.append(Vector3(foot.dot(up) + (i + 1) * rise, spans[i].x, spans[i].y))
		return out

## A slanted floor: rise over length from its foot, th thick; its w window (half hw) leans dw over its length.
class Ramp:
	var foot: Vector3
	var along: Vector3
	var up: Vector3
	var across: Vector3
	var length: float
	var rise: float
	var width: float
	var th: float
	var w0: float
	var dw: float
	var hw: float

	func _init(foot_: Vector3, along_: Vector3, up_: Vector3, length_: float, rise_: float, width_: float, th_: float, w0_: float,
			dw_: float, hw_: float) -> void:
		foot = foot_
		along = along_
		up = up_
		across = along_.cross(up_)
		length = length_
		rise = rise_
		width = width_
		th = th_
		w0 = w0_
		dw = dw_
		hw = hw_

	func local(p: Vector3) -> Vector3:
		var d := p - foot
		return Vector3(d.dot(along), d.dot(up), d.dot(across))

	func aabb() -> AABB:
		return Space4._frame_aabb(self, Vector3(0.0, minf(0.0, rise) - th, -width / 2.0), Vector3(length, maxf(0.0, rise), width / 2.0))

	func solid(p: Vector4) -> bool:
		var q := local(Vector3(p.x, p.y, p.z))
		var dy := q.y - rise / length * q.x
		return q.x >= 0.0 and q.x <= length and absf(q.z) <= width / 2.0 and dy <= 0.0 and dy >= -th \
			and absf(p.w - w0 - dw / length * q.x) <= hw

	func blocks(a: Vector3, b: Vector3) -> PackedVector2Array:
		var l := Space4._local_box(self, a, b)
		if l[0].z >= width / 2.0 or l[1].z <= -width / 2.0:
			return PackedVector2Array()
		# the x along it where the box meets its slab
		var x := Space4._within(rise / length, l[0].y, l[1].y + th)
		x = Vector2(maxf(maxf(x.x, l[0].x), 0.0), minf(minf(x.y, l[1].x), length))
		if x.x > x.y:
			return PackedVector2Array()
		var k := dw / length
		return PackedVector2Array([Vector2(w0 + minf(k * x.x, k * x.y) - hw, w0 + maxf(k * x.x, k * x.y) + hw)])

	func tops(p: Vector3, up_: Vector3) -> PackedVector3Array:
		if up.dot(up_) < 0.999:
			return PackedVector3Array()
		var q := local(p)
		if q.x < 0.0 or q.x > length or absf(q.z) > width / 2.0:
			return PackedVector3Array()
		var c := w0 + dw / length * q.x
		return PackedVector3Array([Vector3(foot.dot(up) + rise / length * q.x, c - hw, c + hw)])

var shapes: Array = []
## Loose bodies (Body4) whose shapes are among `shapes`.
var bodies: Array = []
## Seals in its floors (Seal4.Mark).
var seals: Array = []
## Soil beds a seed is planted in (Sow4.Bed, M9).
var beds: Array = []
## Moth swarms (Moth4.Swarm, M10).
var swarms: Array = []
## Wheels that turn a body through w (Wheel4.Wheel, M11).
var wheels: Array = []
## Wicks a landed light lights (Spell4.Wick, M4).
var wicks: Array = []
## The slice's w over a point while he walks a bent slice (Twist4), else none: his body is then asked place by place at
## the w there, with no thickness along w.
var field := Callable()
## The stone its pack draws with no collider (the hall's walls and ruins), or null: a light lands on it (Spell4).
var drawn: Drawn4
var air: Array[Box] = []
var _grid := {}
var _air_grid := {}
var _columns := {}
var _built := false
var _lo := Vector3i.ZERO
var _hi := Vector3i.ZERO

## The colliders export.py writes (res://pack/chamber.json).
static func read(path: String) -> Space4:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if d == null:
		push_error("Space4: no colliders at %s" % path)
		return null
	var s := Space4.new()
	for b in d["boxes"]:
		s.add(Box.new(Vector4(b[0], b[1], b[2], b[3]), Vector4(b[4], b[5], b[6], b[7])))
	s.drawn = Drawn4.of(path.get_basename() + ".glb")
	return s

## Spans for n steps: step i on w0 + dw (i + 0.5) +- hw.
static func leaning(n: int, w0 := 0.0, dw := 0.0, hw := INF) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(Vector2(w0 + dw * (i + 0.5) - hw, w0 + dw * (i + 0.5) + hw))
	return out

func add(shape: Object) -> void:
	shapes.append(shape)
	_built = false

func remove(shape: Object) -> void:
	shapes.erase(shape)
	_built = false

## A 3D box on every w.
func add_slab(lo: Vector3, hi: Vector3) -> void:
	add(Box.new(Vector4(lo.x, lo.y, lo.z, -INF), Vector4(hi.x, hi.y, hi.z, INF)))

## Air carved out of rock: once there is any, all that is not air is rock.
func add_air(lo: Vector4, hi: Vector4) -> void:
	air.append(Box.new(lo, hi))
	_built = false

func solid(p: Vector4) -> bool:
	for sh in _at(_grid, Vector3(p.x, p.y, p.z)):
		if sh.solid(p):
			return true
	return not air.is_empty() and not _in_air(p)

## Any solid on the 3D segment from..to (its ends left out by 1 mm) at any w within reach of w, skip's shapes aside:
## a thick light at `from` throws a far shadow on `to`.
func shaded(from: Vector3, to: Vector3, w: float, reach: float, skip := {}) -> bool:
	var d := to - from
	var n := d.length()
	if n < 2.0 * SHADE_END:
		return false
	var a := from + d / n * SHADE_END
	var b := to - d / n * SHADE_END
	var on := Vector2(w - reach, w + reach)
	if not _built:
		_build()
	var ca := _cell(a.min(b))
	var cb := _cell(a.max(b))
	var seen := {}
	for x in range(ca.x, cb.x + 1):
		for y in range(ca.y, cb.y + 1):
			for z in range(ca.z, cb.z + 1):
				for sh in _grid.get(Vector3i(x, y, z), []):
					if not seen.has(sh) and not skip.has(sh):
						seen[sh] = true
						if _meets(sh, a, b, on):
							return true
	return false

## The segment a..b meets the shape on a w of on: a box (moved or not) exactly, any other shape by pieces of SHADE_STEP.
static func _meets(sh: Object, a: Vector3, b: Vector3, on: Vector2) -> bool:
	if sh is Box:
		return sh.lo.w <= on.y and sh.hi.w >= on.x and _through(sh.lo, sh.hi, a, b)
	if sh is Body4.Moved and sh.base is Box:
		return sh.base.lo.w + sh.shift <= on.y and sh.base.hi.w + sh.shift >= on.x and _through(sh.base.lo, sh.base.hi, a, b)
	var hit := func(p: Vector3, q: Vector3) -> bool:
		for s in sh.blocks(p.min(q), p.max(q)):
			if s.x <= on.y and s.y >= on.x:
				return true
		return false
	if not hit.call(a, b):
		return false
	var k := ceili(a.distance_to(b) / SHADE_STEP)
	for i in k:
		if hit.call(a.lerp(b, float(i) / k), a.lerp(b, float(i + 1) / k)):
			return true
	return false

## The segment a..b passes through the inside of the box lo..hi (slab clipping, a touch on its faces is no meeting).
static func _through(lo: Vector4, hi: Vector4, a: Vector3, b: Vector3) -> bool:
	var t0 := 0.0
	var t1 := 1.0
	for i in 3:
		var d := b[i] - a[i]
		if absf(d) < 1e-12:
			if a[i] <= lo[i] or a[i] >= hi[i]:
				return false
			continue
		var u := (lo[i] - a[i]) / d
		var v := (hi[i] - a[i]) / d
		t0 = maxf(t0, minf(u, v))
		t1 = minf(t1, maxf(u, v))
		if t0 >= t1:
			return false
	return true

## His body stands at feet (his own up an axis) without touching a solid; with air, his middle at feet + up is all air.
func is_free(feet: Vector4, up: Vector3) -> bool:
	if field.is_valid():
		return _free_bent(feet, up)
	var box := _body(feet, up)
	for sh in _near(box[0], box[1]):
		for s in sh.blocks(box[0], box[1]):
			if s.x < feet.w + BODY and s.y > feet.w - BODY:
				return false
	if air.is_empty():
		return true
	var ax := up.abs().max_axis_index()
	var c := feet + Vector4(up.x, up.y, up.z, 0.0)
	for k in 8:
		var o := Vector4(0, 0, 0, BODY if k & 4 else -BODY)
		o[(ax + 1) % 3] = BODY if k & 1 else -BODY
		o[(ax + 2) % 3] = BODY if k & 2 else -BODY
		if not _in_air(c + o):
			return false
	return _in_air(c)

## His body on a bent slice: a 5 x 5 grid of columns over his feet BODY / 2 apart, each from STEP + LIFT to HEAD along
## up at the field's w there (the pilot's bend.ts stands); with air, each column's middle is air.
func _free_bent(feet: Vector4, up: Vector3) -> bool:
	var ax := up.abs().max_axis_index()
	var box := _body(feet, up)
	var near := _near(box[0], box[1])
	for i in 5:
		for j in 5:
			var a := Vector3(feet.x, feet.y, feet.z)
			a[(ax + 1) % 3] += (i - 2) * BODY / 2.0
			a[(ax + 2) % 3] += (j - 2) * BODY / 2.0
			var w: float = field.call(a)
			var b := a
			a[ax] = box[0][ax]
			b[ax] = box[1][ax]
			for sh in near:
				for s in sh.blocks(a, b):
					if s.x <= w and s.y >= w:
						return false
			var m := (a + b) / 2.0
			if not air.is_empty() and not _in_air(Vector4(m.x, m.y, m.z, w)):
				return false
	return true

## The top he stands on at feet: the highest not above feet + STEP along up; -INF where there is none.
func ground(feet: Vector4, up: Vector3) -> float:
	var p := Vector3(feet.x, feet.y, feet.z)
	var top := p.dot(up) + STEP + 1e-6
	var best := -INF
	var w: float = field.call(p) if field.is_valid() else feet.w
	for sh in _column(p, up):
		for t in sh.tops(p, up):
			if w >= t.y and w <= t.z and t.x <= top and t.x > best:
				best = t.x
	return best

## How far he may slide back and on along w: free all the way, on the same ground (solids only).
func slide_room(feet: Vector4, up: Vector3) -> Vector2:
	var w := feet.w
	var room := Vector2(-INF, INF)
	var box := _body(feet, up)
	for sh in _near(box[0], box[1]):
		for s in sh.blocks(box[0], box[1]):
			room = _bar(room, Vector2(s.x - BODY, s.y + BODY), w)
	var p := Vector3(feet.x, feet.y, feet.z)
	var g := ground(feet, up)
	var top := p.dot(up) + STEP + 1e-6
	var on := Vector2(w, w)
	var holds := PackedVector2Array()
	for sh in _column(p, up):
		for t in sh.tops(p, up):
			if absf(t.x - g) < 1e-5:
				holds.append(Vector2(t.y, t.z))
			elif t.x > g and t.x <= top:
				room = _bar(room, Vector2(t.y, t.z), w)
	if g > -INF:
		var grew := true
		while grew:
			grew = false
			for s in holds:
				if s.x <= on.y and s.y >= on.x and (s.x < on.x or s.y > on.y):
					on = Vector2(minf(on.x, s.x), maxf(on.y, s.y))
					grew = true
		room = Vector2(maxf(room.x, on.x), minf(room.y, on.y))
	return Vector2(maxf(w - room.x, 0.0), maxf(room.y - w, 0.0))

## room cut short by a span s it may not enter (all of it gone when s holds w).
static func _bar(room: Vector2, s: Vector2, w: float) -> Vector2:
	if s.x >= w:
		return Vector2(room.x, minf(room.y, s.x))
	if s.y <= w:
		return Vector2(maxf(room.x, s.y), room.y)
	return Vector2(w, w)

## The x where c x lies in lo..hi.
static func _within(c: float, lo: float, hi: float) -> Vector2:
	if c > 0.0:
		return Vector2(lo / c, hi / c)
	if c < 0.0:
		return Vector2(hi / c, lo / c)
	return Vector2(-INF, INF) if lo <= 0.0 and hi >= 0.0 else NONE

## The world box of a frame's local box a..b.
static func _frame_aabb(f: Object, a: Vector3, b: Vector3) -> AABB:
	var out := AABB(f.foot + f.along * a.x + f.up * a.y + f.across * a.z, Vector3.ZERO)
	for k in 8:
		var q := Vector3(b.x if k & 1 else a.x, b.y if k & 2 else a.y, b.z if k & 4 else a.z)
		out = out.expand(f.foot + f.along * q.x + f.up * q.y + f.across * q.z)
	return out

## The world box a..b in a frame's local axes, as its local bounds (exact when the frame is axis-aligned).
static func _local_box(f: Object, a: Vector3, b: Vector3) -> Array[Vector3]:
	var h := (b - a) / 2.0
	var c: Vector3 = f.local((a + b) / 2.0)
	var e := Vector3(f.along.abs().dot(h), f.up.abs().dot(h), f.across.abs().dot(h))
	return [c - e, c + e]

## His body's 3D box at feet for an axis up.
func _body(feet: Vector4, up: Vector3) -> Array[Vector3]:
	var ax := up.abs().max_axis_index()
	var a := Vector3(feet.x, feet.y, feet.z) - Vector3.ONE * BODY
	var b := Vector3(feet.x, feet.y, feet.z) + Vector3.ONE * BODY
	var s := signf(up[ax])
	a[ax] = feet[ax] + minf(s * (STEP + LIFT), s * HEAD)
	b[ax] = feet[ax] + maxf(s * (STEP + LIFT), s * HEAD)
	return [a, b]

func _in_air(p: Vector4) -> bool:
	for b in _at(_air_grid, Vector3(p.x, p.y, p.z)):
		if b.solid(p):
			return true
	return false

func _build() -> void:
	_grid.clear()
	_air_grid.clear()
	_columns.clear()
	_lo = Vector3i.ZERO
	_hi = Vector3i.ZERO
	for sh in shapes:
		_put(_grid, sh, sh.aabb())
		_lo = _lo.min(_cell(sh.aabb().position))
		_hi = _hi.max(_cell(sh.aabb().end))
	for b in air:
		_put(_air_grid, b, b.aabb())
	_built = true

static func _cell(p: Vector3) -> Vector3i:
	return Vector3i((p / CELL).floor())

static func _put(grid: Dictionary, sh: Object, box: AABB) -> void:
	var a := _cell(box.position)
	var b := _cell(box.end)
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			for z in range(a.z, b.z + 1):
				var k := Vector3i(x, y, z)
				if not grid.has(k):
					grid[k] = []
				grid[k].append(sh)

func _at(grid: Dictionary, p: Vector3) -> Array:
	if not _built:
		_build()
	return grid.get(_cell(p), _EMPTY)

## The shapes in the column of cells through p along an axis up, each once (kept).
func _column(p: Vector3, up: Vector3) -> Array:
	if not _built:
		_build()
	var ax := up.abs().max_axis_index()
	var c := _cell(p)
	var key := Vector4i(ax, c[(ax + 1) % 3], c[(ax + 2) % 3], 0)
	if not _columns.has(key):
		var out := []
		for i in range(_lo[ax], _hi[ax] + 1):
			c[ax] = i
			for sh in _grid.get(c, []):
				if not out.has(sh):
					out.append(sh)
		_columns[key] = out
	return _columns[key]

## The shapes whose cells meet the box a..b, each once.
func _near(a: Vector3, b: Vector3) -> Array:
	if not _built:
		_build()
	var ca := _cell(a)
	var cb := _cell(b)
	if ca == cb:
		return _grid.get(ca, [])
	var out := []
	for x in range(ca.x, cb.x + 1):
		for y in range(ca.y, cb.y + 1):
			for z in range(ca.z, cb.z + 1):
				for sh in _grid.get(Vector3i(x, y, z), []):
					if not out.has(sh):
						out.append(sh)
	return out
