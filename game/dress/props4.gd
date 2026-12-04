class_name Props4
extends RefCounted
## The dressing's props (T2319): each kind a maker of a Clay by seed, in the wall's frame (x along it, y out from it, z up, the origin at its foot).
## KINDS: where a kind sits (foot: on the floor against a wall; corner; wall: on its face, wall m of it bare above its foot; ledge: on a low block's top;
## floor: flat, under the relief cap; air: adrift), how many of it are made, far: m per m of its size past which it is not drawn.

const STONE := Color(1.0, 1.0, 1.0)
const DUST := Color(0.24, 0.215, 0.18)
const WOOD := Color(0.07, 0.044, 0.027)
const OLD_WOOD := Color(0.09, 0.07, 0.052)
const CLAY := Color(0.13, 0.07, 0.042)
const GLAZE := Color(0.036, 0.05, 0.052)
const WAX := Color(0.27, 0.24, 0.18)
const BONE := Color(0.26, 0.245, 0.205)
const PAGE := Color(0.24, 0.21, 0.16)
const LEATHER := [Color(0.06, 0.028, 0.019), Color(0.024, 0.036, 0.032), Color(0.04, 0.033, 0.052), Color(0.075, 0.054, 0.026)]
## Dyes long faded: madder, woad, weld, undyed, verdigris.
const CLOTH := [Color(0.085, 0.03, 0.026), Color(0.028, 0.04, 0.066), Color(0.11, 0.08, 0.034), Color(0.075, 0.068, 0.057), Color(0.034, 0.05, 0.036)]
const SACK := Color(0.12, 0.1, 0.074)
const IRON := Color(0.05, 0.045, 0.042)
const RUST := Color(0.085, 0.045, 0.027)
const ROOT := Color(0.075, 0.055, 0.04)
const MOSS := Color(0.036, 0.054, 0.024)
const SOOT := Color(0.015, 0.014, 0.013)
## Broken stone's grit on a cut: the stone's own, a little darker.
const GRIT := Color(0.8, 0.78, 0.74)
## No prop stands higher: over it the stone is the ruin kit's.
const FLAME := Color(1.0, 0.5, 0.14)
const TOP := 2.2

const KINDS := {
	"rubble": {"site": "foot", "n": 4, "far": 34.0},
	"skirt": {"site": "foot", "n": 5, "far": 20.0},
	"dust": {"site": "foot", "n": 3, "far": 30.0},
	"blocks": {"site": "foot", "n": 4, "far": 34.0},
	"pots": {"site": "foot", "n": 4, "far": 32.0},
	"candles": {"site": "foot", "n": 4, "far": 40.0},
	"bones": {"site": "foot", "n": 4, "far": 32.0},
	"books": {"site": "foot", "n": 4, "far": 34.0},
	"stool": {"site": "foot", "n": 2, "far": 30.0},
	"bench": {"site": "foot", "n": 2, "far": 26.0},
	"crate": {"site": "foot", "n": 3, "far": 30.0},
	"barrel": {"site": "foot", "n": 3, "far": 30.0},
	"bucket": {"site": "foot", "n": 2, "far": 36.0},
	"sacks": {"site": "foot", "n": 3, "far": 30.0},
	"chains": {"site": "foot", "n": 2, "far": 30.0},
	"rags": {"site": "foot", "n": 3, "far": 30.0},
	"roots": {"site": "foot", "n": 4, "far": 26.0, "wall": 1.2},
	"moss": {"site": "foot", "n": 4, "far": 30.0},
	"planks": {"site": "foot", "n": 3, "far": 22.0, "wall": 2.0},
	"ladder": {"site": "foot", "n": 2, "far": 20.0, "wall": 2.2},
	"spears": {"site": "foot", "n": 2, "far": 20.0, "wall": 2.2},
	"heap": {"site": "corner", "n": 3, "far": 34.0},
	"shelf": {"site": "wall", "n": 3, "far": 26.0, "wall": 1.7},
	"banner": {"site": "wall", "n": 4, "far": 24.0, "wall": 2.2},
	"shackle": {"site": "wall", "n": 3, "far": 26.0, "wall": 1.8},
	"hook": {"site": "wall", "n": 2, "far": 30.0, "wall": 2.0},
	"sconce": {"site": "wall", "n": 2, "far": 30.0, "wall": 1.9},
	"creeper": {"site": "wall", "n": 3, "far": 22.0, "wall": 2.2},
	"ledge_candles": {"site": "ledge", "n": 3, "far": 40.0},
	"ledge_pots": {"site": "ledge", "n": 3, "far": 34.0},
	"ledge_books": {"site": "ledge", "n": 3, "far": 34.0},
	"pebbles": {"site": "floor", "n": 4, "far": 26.0},
	"straw": {"site": "floor", "n": 3, "far": 22.0},
	"bit": {"site": "air", "n": 6, "far": 110.0},
	"candelabra": {"site": "foot", "n": 3, "far": 44.0},
	"drum": {"site": "foot", "n": 3, "far": 40.0},
	"amphora": {"site": "foot", "n": 3, "far": 40.0},
	"spill": {"site": "brink", "n": 4, "far": 60.0},
	"rafter": {"site": "brink", "n": 4, "far": 70.0},
	"stump": {"site": "crown", "n": 4, "far": 60.0},
	"crest": {"site": "crown", "n": 4, "far": 50.0},
	"vigil": {"site": "crown", "n": 3, "far": 80.0},
	"drape": {"site": "face", "n": 5, "far": 60.0},
	"fall": {"site": "face", "n": 4, "far": 50.0},
	"chain": {"site": "hang", "n": 6, "far": 50.0},
	"tendril": {"site": "hang", "n": 4, "far": 44.0},
	"shred": {"site": "hang", "n": 4, "far": 50.0},
	"shard": {"site": "drift", "n": 6, "far": 130.0},
}
## The sites of the cut (Cuts4): brink: on a crown's edge (y out over the drop); crown: on it; face: hung from its edge down its side (z down from 0);
## hang: under an underside; drift: adrift over it. Their things are not darkened to a foot.
const CUT := ["brink", "crown", "face", "hang", "drift"]

## A made prop: its mesh, its box (wide along the wall, deep out from it, tall), its triangles.
class Made:
	var mesh: ArrayMesh
	var wide: float
	var deep: float
	var tall: float
	## m it hangs under its origin.
	var long: float
	var tris: int

static var _made := {}

## Every kind made (before a plan is made off the main thread).
static func all() -> void:
	for k in KINDS:
		of(k)

## The variants of a kind, made once.
static func of(kind: String) -> Array:
	if not _made.has(kind):
		var out: Array = []
		for k in KINDS[kind].n:
			var clay: Clay = Callable(Props4, kind).call(hash(kind) % 9973 + 31 * k, k)
			var m := Made.new()
			var lo := Vector3.INF
			var hi := -Vector3.INF
			for p in clay.v:
				lo = lo.min(p)
				hi = hi.max(p)
			m.wide = maxf(-lo.x, hi.x) * 2.0
			m.deep = hi.y
			m.tall = hi.z
			m.long = -lo.z
			m.tris = clay.v.size() / 3
			m.mesh = clay.mesh(KINDS[kind].site not in ["air", "face", "hang", "drift"])
			out.append(m)
		_made[kind] = out
	return _made[kind]

static func _at(x: float, y: float, z := 0.0, yaw := 0.0, tilt := Basis.IDENTITY) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, yaw) * tilt, Vector3(x, y, z))

## Small broken stone strewn over a patch.
static func _fines(c: Clay, n: int, wide: float, y0: float, y1: float, size := 0.05) -> void:
	for k in n:
		var s := c.r(0.4, 1.0) * size
		c.rock(Vector3(c.r(-wide, wide) / 2.0, c.r(y0, y1), s * 0.3), Vector3(s, s * c.r(0.6, 1.0), s * c.r(0.5, 0.9)), c.tone(STONE))

static func rubble(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var wide: float = [0.9, 0.6, 1.3, 0.75][k]
	var deep: float = [0.5, 0.36, 0.55, 0.42][k]
	c.rock(Vector3(0, 0.02, 0.0), Vector3(wide * 1.1, deep * 1.9, 0.16), DUST, true, Clay.MATTE)
	for i in [9, 6, 13, 8][k]:
		var y := c.r(0.06, deep * 0.8)
		var s := c.r(0.1, 0.26) * (1.3 - y / deep)
		c.rock(Vector3(c.r(-wide, wide) * 0.42, y, s * 0.35 + c.r(0, 0.16) * (1.0 - y / deep)), Vector3(s * c.r(1.0, 1.6), s, s * c.r(0.6, 1.0)), c.tone(STONE), i < 3)
	_fines(c, 9, wide * 1.1, deep * 0.5, deep, 0.06)
	return c

## What gathers along every wall's foot: a low bank of dust, a few fallen bits.
static func skirt(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	c.rock(Vector3(c.r(-0.1, 0.1), 0.0, 0.0), Vector3(0.7, c.r(0.5, 0.8), c.r(0.22, 0.42)), c.tone(DUST, 0.1), false, Clay.MATTE)
	_fines(c, 2 + k % 3, 0.6, 0.1, 0.4, 0.09)
	if k > 2:
		var s := c.r(0.08, 0.14)
		c.rock(Vector3(c.r(-0.2, 0.2), 0.1, s * 0.3), Vector3(s * 1.4, s, s * 0.7), c.tone(STONE))
	return c

static func dust(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var wide: float = [1.1, 0.7, 1.6][k]
	c.rock(Vector3(0, 0.0, -0.02), Vector3(wide, 0.7, 0.2), DUST, true, Clay.MATTE)
	c.rock(Vector3(wide * c.r(-0.3, 0.3), 0.04, -0.01), Vector3(wide * 0.5, 0.5, 0.3), c.tone(DUST), true, Clay.MATTE)
	_fines(c, 5, wide, 0.1, 0.36, 0.035)
	return c

static func blocks(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var x := -0.3
	for i in [1, 2, 3, 2][k]:
		var size := Vector3(c.r(0.28, 0.46), c.r(0.18, 0.26), c.r(0.14, 0.22))
		var lean := Basis(Vector3.RIGHT, c.r(-0.5, 0.2)) * Basis(Vector3.UP, c.r(-0.25, 0.25))
		var at := _at(x + size.x / 2.0, 0.2 + c.r(0, 0.1), size.z * 0.55 + (0.12 if i == 2 else 0.0), c.r(-0.5, 0.5), lean if i > 0 else Basis.IDENTITY)
		c.box(at, size, c.tone(STONE, 0.1), Clay.STONE, 0.14)
		x += size.x * c.r(0.6, 1.0)
	c.rock(Vector3(0, 0.02, 0), Vector3(0.9, 0.5, 0.07), DUST, true, Clay.MATTE)
	_fines(c, 8, 0.9, 0.05, 0.45)
	return c

## A jar's profile (radius, height) for a m tall one.
static func _jar(tall: float, fat: float, neck: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(0.0, 0.0), Vector2(fat * 0.5, 0.0)])
	for s in [0.12, 0.3, 0.5, 0.68, 0.8]:
		out.append(Vector2(fat * (0.55 + 0.45 * sin(PI * minf(s / 0.62, 1.0) * 0.5 + (0.0 if s < 0.62 else (s - 0.62) * 3.2))), tall * s))
	out.append_array([Vector2(neck, tall * 0.9), Vector2(neck * 1.25, tall), Vector2(neck * 1.05, tall * 0.99)])
	return out

static func _shards(c: Clay, n: int, x: float, y: float, col: Color, spread := 0.2) -> void:
	for i in n:
		var at := Vector3(x + c.r(-spread, spread), maxf(0.03, y + c.r(-spread, spread)), 0.006)
		var a := c.r(0, TAU)
		var s := c.r(0.025, 0.07)
		var p: Array[Vector3] = []
		for j in 3:
			p.append(at + Vector3(cos(a + j * 2.1) * s, sin(a + j * 2.1) * s, c.r(0.0, 0.025)))
		c.tri(p[0], p[1], p[2], Vector3.BACK, c.tone(col))

static func pots(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var col: Color = [CLAY, GLAZE, CLAY, c.tone(CLAY, 0.3)][k]
	match k:
		0:
			c.lathe(_at(-0.14, 0.2), _jar(0.42, 0.15, 0.05), 10, col)
			c.lathe(_at(0.16, 0.16), _jar(0.24, 0.1, 0.045), 9, c.tone(GLAZE))
		1:
			# broken open: its far side gone, its shards about it
			c.lathe(_at(0.0, 0.2), _jar(0.38, 0.16, 0.06).slice(0, 6), 10, col, 4.0, 1.4)
			_shards(c, 9, 0.05, 0.22, col)
		2:
			# on its side
			c.lathe(_at(0.0, 0.22, 0.13, c.r(-0.6, 0.6), Basis(Vector3.RIGHT, PI / 2.0 - 0.1)), _jar(0.44, 0.14, 0.05), 10, col)
			c.lathe(_at(-0.32, 0.14), _jar(0.18, 0.09, 0.05), 8, c.tone(col))
			_shards(c, 4, 0.2, 0.3, col)
		3:
			for i in 3:
				c.lathe(_at(-0.24 + 0.24 * i, 0.14 + c.r(0, 0.1)), _jar(c.r(0.16, 0.3), c.r(0.08, 0.11), 0.04), 8, c.tone([CLAY, GLAZE, CLAY][i]))
			_shards(c, 5, 0.0, 0.3, CLAY)
	return c

## A dead candle: a stub, its top melted, its wick, the wax run down it.
static func _candle(c: Clay, x: float, y: float, z: float, tall: float, r: float) -> void:
	var col := c.tone(WAX, 0.1)
	c.lathe(_at(x, y, z), PackedVector2Array([Vector2(r * 1.5, 0.0), Vector2(r * 1.05, tall * 0.12), Vector2(r, tall * 0.9), Vector2(r * 1.15, tall), Vector2(r * 0.5, tall - r * 0.5), Vector2(0.0, tall - r * 0.6)]), 7, col)
	c.bar(Vector3(x, y, z + tall - r * 0.6), Vector3(x + 0.004, y, z + tall + 0.008), 0.003, 0.003, SOOT)
	if tall > 0.09 and c.r(0, 1) < 0.6:
		c.lathe(_at(x, y, z + tall + 0.004), PackedVector2Array([Vector2(0.0, 0.0), Vector2(r * 0.5, r * 0.7), Vector2(r * 0.3, r * 1.7), Vector2(0.0, r * 2.8)]), 5, FLAME, Clay.FLAME)
	for i in 2:
		var a := c.r(0, TAU)
		var from := Vector3(x + cos(a) * r, y + sin(a) * r, z + tall * 0.95)
		c.tube(PackedVector3Array([from, from - Vector3(0, 0, tall * c.r(0.3, 0.8))]), PackedFloat32Array([r * 0.3, r * 0.45]), 4, col)

static func _candles(c: Clay, n: int, x: float, y: float, z: float, dish: bool) -> void:
	var spread := 0.035 * sqrt(float(n)) + 0.03
	if dish:
		c.lathe(_at(x, y, z), PackedVector2Array([Vector2(0.0, 0.0), Vector2(spread + 0.05, 0.0), Vector2(spread + 0.07, 0.022), Vector2(spread + 0.055, 0.02), Vector2(0.0, 0.012)]), 9, IRON, Clay.IRON)
	c.lathe(_at(x, y, z + (0.012 if dish else 0.0), c.r(0, TAU)), PackedVector2Array([Vector2(spread + 0.07, 0.0), Vector2(spread + 0.05, 0.008), Vector2(spread * 0.6, 0.014), Vector2(0.0, 0.016)]), 7, c.tone(WAX, 0.1))
	for i in n:
		var a := TAU * i / n + c.r(-0.4, 0.4)
		var d := spread * c.r(0.3, 1.0) if n > 1 else 0.0
		_candle(c, x + cos(a) * d, y + sin(a) * d, z + 0.012, c.r(0.04, 0.2), c.r(0.014, 0.024))

static func candles(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	_candles(c, [5, 3, 7, 1][k], 0.0, 0.17, 0.0, k == 1)
	if k == 2:
		_candles(c, 3, 0.3, 0.12, 0.0, false)
	return c

static func _long_bone(c: Clay, a: Vector3, b: Vector3, r := 0.012) -> void:
	var d := b - a
	c.tube(PackedVector3Array([a, a + d * 0.07, a + d * 0.2, a + d * 0.8, a + d * 0.93, b]), PackedFloat32Array([r * 1.2, r * 1.9, r, r, r * 1.8, r * 1.1]), 5, c.tone(BONE, 0.1))

static func bones(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	for i in [3, 2, 5, 1][k]:
		var a := Vector3(c.r(-0.35, 0.25), c.r(0.06, 0.4), 0.018)
		var yaw := c.r(0, PI)
		_long_bone(c, a, a + Vector3(cos(yaw), absf(sin(yaw)) * 0.4, 0.0) * c.r(0.2, 0.4), c.r(0.009, 0.014))
	if k != 1:
		# ribs: a cage's arcs still standing in a row, some fallen
		for i in [5, 0, 3, 7][k]:
			var x: float = -0.2 + 0.065 * i
			var path := PackedVector3Array()
			var rr := PackedFloat32Array()
			var fallen := c.r(0, 1) > 0.7
			for j in 7:
				var t := j / 6.0 * 2.3
				var p := Vector3(0.0, 0.16 - 0.13 * cos(t), 0.13 * sin(t) + 0.01)
				if fallen:
					p = Vector3(p.z - 0.07, p.y + 0.1, 0.012)
				path.append(Vector3(x, 0.05, 0) + p)
				rr.append(0.007 - 0.0005 * j)
			c.tube(path, rr, 4, c.tone(BONE, 0.1))
		# the spine's knuckles along the wall
		for i in 6:
			c.rock(Vector3(-0.22 + 0.07 * i + c.r(-0.01, 0.01), 0.05 + c.r(0, 0.03), 0.02), Vector3(0.045, 0.04, 0.035), c.tone(BONE, 0.1), false, Clay.MATTE)
	return c

static func _book(c: Clay, at: Transform3D, size: Vector3, col: Color) -> void:
	c.box(at * Transform3D(Basis.IDENTITY, Vector3(0, 0, size.z * 0.44)), Vector3(size.x, size.y, size.z * 0.12), col)
	c.box(at * Transform3D(Basis.IDENTITY, Vector3(0, 0, -size.z * 0.44)), Vector3(size.x, size.y, size.z * 0.12), col)
	c.box(at * Transform3D(Basis.IDENTITY, Vector3(-size.x * 0.47, 0, 0)), Vector3(size.x * 0.06, size.y, size.z), col)
	c.box(at * Transform3D(Basis.IDENTITY, Vector3(size.x * 0.01, 0, 0)), Vector3(size.x * 0.92, size.y * 0.94, size.z * 0.76), c.tone(PAGE, 0.1))

static func _scroll(c: Clay, a: Vector3, yaw: float, open: float) -> void:
	var d := Vector3(cos(yaw), sin(yaw), 0)
	var side := Vector3(-d.y, d.x, 0)
	c.tube(PackedVector3Array([a, a + d * 0.24]), PackedFloat32Array([0.016, 0.016]), 6, PAGE)
	if open > 0.0:
		c.quad(a + Vector3(0, 0, 0.004), a + d * 0.24 + Vector3(0, 0, 0.004), a + d * 0.24 + side * open + Vector3(0, 0, 0.003), a + side * open + Vector3(0, 0, 0.003), Vector3.BACK, c.tone(PAGE, 0.1))
		c.tube(PackedVector3Array([a + side * open, a + side * open + d * 0.24]), PackedFloat32Array([0.009, 0.009]), 5, PAGE)

static func _books(c: Clay, n: int, x: float, y: float, z: float) -> void:
	var h := z
	for i in n:
		var size := Vector3(c.r(0.17, 0.25), c.r(0.13, 0.18), c.r(0.03, 0.065))
		_book(c, _at(x + c.r(-0.02, 0.02), y + c.r(-0.02, 0.02), h + size.z / 2.0, c.r(-0.5, 0.5)), size, LEATHER[c.rng.randi() % 4])
		h += size.z

static func books(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	match k:
		0:
			_books(c, 4, -0.1, 0.16, 0.0)
			_scroll(c, Vector3(0.12, 0.1, 0.016), 0.4, 0.0)
		1:
			# one lies open, its leaves fanned
			for s in [-1.0, 1.0]:
				c.box(_at(s * 0.085, 0.22, 0.02, 0.0, Basis(Vector3.UP, s * 0.16)), Vector3(0.17, 0.24, 0.028), c.tone(PAGE, 0.08))
			c.box(_at(0.0, 0.22, 0.004), Vector3(0.36, 0.25, 0.008), LEATHER[0])
			_scroll(c, Vector3(-0.34, 0.12, 0.016), 1.2, 0.15)
		2:
			_books(c, 2, -0.2, 0.15, 0.0)
			_book(c, _at(0.1, 0.07, 0.11, 0.0, Basis(Vector3.RIGHT, PI / 2.0 - 0.25)), Vector3(0.2, 0.15, 0.05), LEATHER[2])
			_book(c, _at(0.28, 0.2, 0.025, 0.7), Vector3(0.22, 0.16, 0.05), LEATHER[1])
		3:
			for i in 4:
				_scroll(c, Vector3(-0.2 + 0.11 * i, 0.08 + c.r(0, 0.14), 0.016 + (0.03 if i == 1 else 0.0)), c.r(0.2, 1.3), 0.12 if i == 3 else 0.0)
	return c

## A three-legged stool standing at the origin.
static func _stool(c: Clay, legs := 3) -> void:
	c.lathe(_at(0, 0, 0.38), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.16, 0.0), Vector2(0.165, 0.035), Vector2(0.0, 0.04)]), 9, c.tone(WOOD))
	for i in legs:
		var a := TAU * i / 3.0 + 0.3
		c.bar(Vector3(cos(a) * 0.1, sin(a) * 0.1, 0.38), Vector3(cos(a) * 0.17, sin(a) * 0.17, 0.0), 0.035, 0.035, c.tone(WOOD))

static func stool(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var s := Clay.new(seed_)
	_stool(s, 3 if k == 0 else 2)
	if k == 0:
		c.add(s, _at(0.0, 0.24))
	else:
		# tipped over, a leg broken off beside it
		c.add(s, _at(0.0, 0.42, 0.165, 0.5, Basis(Vector3.RIGHT, PI / 2.0)))
		c.bar(Vector3(-0.4, 0.12, 0.02), Vector3(-0.1, 0.2, 0.02), 0.035, 0.035, c.tone(WOOD), Clay.MATTE, 0.2)
	return c

static func bench(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	if k == 0:
		# broken in the middle: both halves down to the floor
		for s in [-1.0, 1.0]:
			c.bar(Vector3(s * 0.62, 0.2, 0.36), Vector3(s * 0.04, 0.2 + s * 0.03, 0.03), 0.26, 0.04, c.tone(OLD_WOOD), Clay.MATTE, 0.1)
			c.bar(Vector3(s * 0.56, 0.1, 0.36), Vector3(s * 0.6, 0.08, 0.0), 0.05, 0.05, c.tone(WOOD))
			c.bar(Vector3(s * 0.56, 0.3, 0.36), Vector3(s * 0.6, 0.33, 0.0), 0.05, 0.05, c.tone(WOOD))
	else:
		c.bar(Vector3(-0.6, 0.18, 0.4), Vector3(0.6, 0.18, 0.4), 0.26, 0.04, c.tone(OLD_WOOD), Clay.MATTE, 0.05)
		for s in [-1.0, 1.0]:
			c.bar(Vector3(s * 0.48, 0.08, 0.38), Vector3(s * 0.52, 0.06, 0.0), 0.05, 0.05, c.tone(WOOD))
			c.bar(Vector3(s * 0.48, 0.28, 0.38), Vector3(s * 0.52, 0.31, 0.0), 0.05, 0.05, c.tone(WOOD))
		_candles(c, 2, 0.3, 0.18, 0.42, false)
	return c

static func crate(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var s := Clay.new(seed_)
	var size := 0.46
	# its sides of three boards each, the top and (broken) one side open
	for side in [0, 1, 2, 3]:
		if side == 3 and k > 0:
			continue
		var turn := Basis(Vector3.BACK, PI / 2.0 * side)
		for i in 3:
			if k == 2 and side == 1 and i == 2:
				continue
			var z := size * (i + 0.5) / 3.0
			var a := turn * Vector3(-size / 2.0, size / 2.0, z)
			var b := turn * Vector3(size / 2.0, size / 2.0, z)
			s.bar(a, b, 0.02, size / 3.0 - 0.012, s.tone(OLD_WOOD, 0.2))
	s.box(_at(0, 0, 0.012), Vector3(size, size, 0.024), s.tone(OLD_WOOD))
	for cx in [-1.0, 1.0]:
		for cy in [-1.0, 1.0]:
			s.bar(Vector3(cx, cy, 0) * size * 0.47, Vector3(cx * size * 0.47, cy * size * 0.47, size), 0.035, 0.035, s.tone(WOOD))
	c.add(s, _at(0.0, 0.3, 0.0, c.r(-0.3, 0.3)))
	if k > 0:
		for i in 2 + k:
			var a := Vector3(c.r(-0.6, 0.3), c.r(0.1, 0.5), 0.012 + 0.02 * i)
			c.bar(a, a + Vector3(c.r(0.3, 0.44), c.r(-0.15, 0.15), 0.0), size / 3.0 - 0.012, 0.02, c.tone(OLD_WOOD, 0.2), Clay.MATTE, 0.3)
	return c

static func _barrel(c: Clay, tall: float, arc := TAU) -> void:
	var p := PackedVector2Array()
	for i in 7:
		var t := i / 6.0
		p.append(Vector2(0.19 + 0.055 * sin(PI * t), tall * t))
	c.lathe(Transform3D.IDENTITY, p, 12, c.tone(OLD_WOOD), Clay.MATTE, arc)
	c.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0, tall * 0.94), Vector2(0.2, tall * 0.94)]), 12, c.tone(WOOD), Clay.MATTE, arc)
	c.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.19, 0.0)]), 12, WOOD)
	for t in [0.14, 0.5, 0.86]:
		var rr := 0.195 + 0.055 * sin(PI * t)
		c.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(rr, tall * t - 0.02), Vector2(rr + 0.006, tall * t - 0.02), Vector2(rr + 0.006, tall * t + 0.02), Vector2(rr, tall * t + 0.02)]), 12, c.tone(RUST, 0.3), Clay.IRON)

static func barrel(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var s := Clay.new(seed_)
	match k:
		0:
			_barrel(s, 0.62)
			c.add(s, _at(0.0, 0.3))
		1:
			# staved in: a third of its side gone, the staves on the floor
			_barrel(s, 0.62, 4.3)
			c.add(s, _at(0.0, 0.3, 0.0, 2.0))
			for i in 3:
				var a := Vector3(c.r(-0.5, 0.2), c.r(0.42, 0.56), 0.012)
				c.bar(a, a + Vector3(0.5, c.r(-0.2, 0.2), 0.012), 0.07, 0.016, c.tone(OLD_WOOD, 0.2))
		2:
			_barrel(s, 0.56)
			c.add(s, _at(-0.05, 0.3, 0.245, 0.25, Basis(Vector3.UP, PI / 2.0)))
			c.rock(Vector3(0.3, 0.14, 0.03), Vector3(0.12, 0.1, 0.08), STONE)
	return c

static func bucket(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var s := Clay.new(seed_)
	s.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.13, 0.25), Vector2(0.118, 0.25), Vector2(0.095, 0.02), Vector2(0.0, 0.02)]), 10, s.tone(OLD_WOOD))
	s.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.126, 0.19), Vector2(0.132, 0.19), Vector2(0.135, 0.22), Vector2(0.129, 0.22)]), 10, RUST, Clay.IRON)
	var path := PackedVector3Array()
	var rr := PackedFloat32Array()
	for i in 7:
		var a := PI * i / 6.0
		path.append(Vector3(cos(a) * 0.13, sin(a) * 0.05, 0.25 + sin(a) * 0.1))
		rr.append(0.005)
	s.tube(path, rr, 4, IRON, Clay.IRON)
	c.add(s, _at(0.0, 0.2) if k == 0 else _at(0.0, 0.3, 0.12, 0.4, Basis(Vector3.RIGHT, PI / 2.0 + 0.12)))
	return c

static func sacks(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	for i in [2, 1, 3][k]:
		var x: float = -0.22 * ([2, 1, 3][k] - 1) + 0.44 * i
		var tall := c.r(0.34, 0.5)
		c.rock(Vector3(x, 0.18, tall * 0.42), Vector3(0.42, 0.34, tall), c.tone(SACK, 0.12), true, Clay.MATTE)
		c.tube(PackedVector3Array([Vector3(x, 0.17, tall * 0.8), Vector3(x + 0.03, 0.2, tall * 0.98), Vector3(x + 0.06, 0.24, tall * 1.06)]), PackedFloat32Array([0.07, 0.035, 0.06]), 6, c.tone(SACK, 0.12))
	return c

## A chain's links along a path, 5 cm each, every other one turned.
static func _chain(c: Clay, path: PackedVector3Array, sway := 0.0) -> void:
	var total := 0.0
	for i in path.size() - 1:
		total += path[i].distance_to(path[i + 1])
	var n := maxi(1, roundi(total / 0.045))
	for i in n:
		var t0 := float(i) / n * (path.size() - 1)
		var t1 := float(i + 1) / n * (path.size() - 1)
		var a := path[int(t0)].lerp(path[mini(int(t0) + 1, path.size() - 1)], fmod(t0, 1.0))
		var b := path[mini(int(t1), path.size() - 1)].lerp(path[mini(int(t1) + 1, path.size() - 1)], fmod(t1, 1.0) if int(t1) < path.size() - 1 else 0.0)
		var d := (b - a).normalized()
		var side := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
		if i % 2:
			side = d.cross(side)
		var s0 := sway * float(i) / n
		var s1 := sway * float(i + 1) / n
		a -= d * 0.006
		b += d * 0.006
		for s in [-1.0, 1.0]:
			c.tube(PackedVector3Array([a, a.lerp(b, 0.25) + side * s * 0.013, a.lerp(b, 0.75) + side * s * 0.013, b]), PackedFloat32Array([0.0045, 0.0045, 0.0045, 0.0045]), 3, c.tone(IRON, 0.25), Clay.IRON,
				PackedFloat32Array([s0, s0, s1, s1]), false)

## A ring of iron about at, in the plane across its normal.
static func _ring(c: Clay, at: Vector3, normal: Vector3, r: float, thick: float, sway := 0.0, arc := TAU) -> void:
	var u := normal.cross(Vector3.BACK if absf(normal.z) < 0.9 else Vector3.RIGHT).normalized()
	var w := normal.cross(u)
	var path := PackedVector3Array()
	var rr := PackedFloat32Array()
	var sw := PackedFloat32Array()
	for i in 9:
		var a := arc * i / 8.0
		path.append(at + (u * cos(a) + w * sin(a)) * r)
		rr.append(thick)
		sw.append(sway)
	c.tube(path, rr, 4, c.tone(IRON, 0.2), Clay.IRON, sw, false)

static func chains(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	# a coil on the floor, its end run off along the wall
	var path := PackedVector3Array()
	for i in 26 if k == 0 else 16:
		var a := i * 0.7
		var rad := 0.05 + 0.007 * i
		path.append(Vector3(cos(a) * rad, 0.24 + sin(a) * rad * 0.8, 0.012 + 0.004 * (i % 5)))
	for i in 5:
		path.append(Vector3(0.25 + 0.09 * i, 0.12 + 0.02 * sin(i * 1.7), 0.012))
	_chain(c, path)
	_ring(c, path[path.size() - 1] + Vector3(0.05, 0, 0.0), Vector3.BACK, 0.05, 0.008, 0.0, 5.2)
	return c

static func rags(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var col: Color = [CLOTH[3], CLOTH[0], SACK][k]
	c.rock(Vector3(0.0, 0.2, 0.03), Vector3(0.5, 0.36, 0.13), c.tone(col), true, Clay.MATTE)
	c.rock(Vector3(0.14, 0.14, 0.07), Vector3(0.28, 0.2, 0.12), c.tone(col, 0.25), true, Clay.MATTE)
	# a fold run up the wall where it was thrown
	c.quad(Vector3(-0.2, 0.012, 0.0), Vector3(0.02, 0.012, 0.0), Vector3(0.0, 0.02, 0.26), Vector3(-0.15, 0.02, 0.2), Vector3.UP, c.tone(col, 0.2))
	return c

## A root from a to about b, wandering on the plane across `across`, thinning to its tip; its twigs.
static func _root(c: Clay, a: Vector3, b: Vector3, r: float, across: Vector3, twigs := 2) -> void:
	var path := PackedVector3Array()
	var rr := PackedFloat32Array()
	var side := (b - a).cross(across).normalized()
	var n := 8
	for i in n:
		var t := float(i) / (n - 1)
		path.append(a.lerp(b, t) + side * sin(t * c.r(4.0, 9.0) + c.r(0, 6.0)) * a.distance_to(b) * 0.09 * sin(PI * t))
		rr.append(r * (1.0 - 0.85 * t))
	c.tube(path, rr, 4, c.tone(ROOT, 0.2))
	for i in twigs:
		var j := c.rng.randi_range(2, n - 3)
		var tip := path[j] + (side * (1.0 if c.r(0, 1) > 0.5 else -1.0) + (b - a).normalized() * 0.8) * a.distance_to(b) * c.r(0.15, 0.3)
		c.tube(PackedVector3Array([path[j], path[j].lerp(tip, 0.5) + across * 0.0, tip]), PackedFloat32Array([rr[j] * 0.6, rr[j] * 0.35, 0.002]), 3, c.tone(ROOT, 0.2))

static func roots(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	# out of the joint at the wall's foot: over the floor, and up the wall
	for i in [3, 2, 4, 3][k]:
		var x := c.r(-0.3, 0.3)
		_root(c, Vector3(x, 0.0, 0.025), Vector3(x + c.r(-0.5, 0.5), c.r(0.25, 0.5), 0.008), c.r(0.018, 0.034), Vector3.BACK)
	for i in [2, 3, 1, 4][k]:
		var x := c.r(-0.3, 0.3)
		_root(c, Vector3(x, 0.012, 0.0), Vector3(x + c.r(-0.4, 0.4), 0.006, c.r(0.5, 1.15)), c.r(0.014, 0.028), Vector3.UP)
	c.rock(Vector3(0.0, 0.02, 0.0), Vector3(0.5, 0.2, 0.09), c.tone(ROOT, 0.2), true, Clay.MATTE)
	return c

static func moss(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var wide: float = [0.7, 0.45, 1.0, 0.6][k]
	for i in [7, 5, 10, 6][k]:
		var s := c.r(0.1, 0.26)
		if c.r(0, 1) > 0.4:
			c.rock(Vector3(c.r(-wide, wide) / 2.0, c.r(0.02, 0.3), 0.0), Vector3(s * 1.3, s, c.r(0.05, 0.1)), c.tone(MOSS, 0.3), true, Clay.MATTE)
		else:
			c.rock(Vector3(c.r(-wide, wide) / 2.0, 0.0, c.r(0.02, 0.45)), Vector3(s * 1.2, 0.05, s), c.tone(MOSS, 0.3), true, Clay.MATTE)
	return c

static func planks(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	for i in [3, 2, 4][k]:
		var x: float = -0.25 + 0.2 * i + c.r(-0.04, 0.04)
		var tall := c.r(1.2, 1.9)
		c.bar(Vector3(x + c.r(-0.15, 0.15), c.r(0.26, 0.42), 0.0), Vector3(x, 0.025 + 0.02 * (i % 2), tall), c.r(0.12, 0.2), 0.028, c.tone(OLD_WOOD, 0.2), Clay.MATTE, 0.12)
	c.bar(Vector3(-0.45, 0.3, 0.015), Vector3(0.3, 0.46, 0.015), 0.15, 0.028, c.tone(OLD_WOOD, 0.2), Clay.MATTE, 0.15)
	return c

static func ladder(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var foot := 0.42
	var tall := 2.12
	for s in [-1.0, 1.0]:
		c.bar(Vector3(s * 0.22, foot, 0.0), Vector3(s * 0.2, 0.03, tall if (k == 0 or s < 0.0) else tall * 0.62), 0.05, 0.035, c.tone(OLD_WOOD), Clay.MATTE, 0.1)
	for i in 6:
		var t := (i + 0.7) / 6.6
		if (k == 0 and i == 2) or (k == 1 and i > 3):
			continue
		var y := lerpf(foot, 0.03, t)
		var z := tall * t
		if i == 4 and k == 0:
			# a rung hung by one end
			c.bar(Vector3(-0.21, y, z), Vector3(-0.05, y + 0.02, z - 0.3), 0.028, 0.028, c.tone(WOOD))
		else:
			c.bar(Vector3(-0.21, y, z), Vector3(0.21, y, z), 0.028, 0.028, c.tone(WOOD))
	return c

static func spears(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	for i in 2 + k:
		var x := -0.2 + 0.17 * i
		var tall := c.r(1.7, 1.95)
		var foot := Vector3(x + c.r(-0.1, 0.1), c.r(0.22, 0.34), 0.0)
		var top := Vector3(x, 0.03, tall)
		c.tube(PackedVector3Array([foot, top]), PackedFloat32Array([0.014, 0.012]), 5, c.tone(WOOD))
		if i != 1:
			var d := (top - foot).normalized()
			c.lathe(Transform3D(Basis(d.cross(Vector3.RIGHT).normalized(), d.cross(d.cross(Vector3.RIGHT)).normalized(), d), top - d * 0.02), PackedVector2Array([Vector2(0.014, 0.0), Vector2(0.03, 0.05), Vector2(0.0, 0.22)]), 4, c.tone(IRON, 0.2), Clay.IRON)
	# a round shield leant on the wall: its field halved, no beast, no face
	var at := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.32), Vector3(0.36, 0.2, 0.33))
	var col: Color = CLOTH[k]
	c.lathe(at, PackedVector2Array([Vector2(0.0, 0.03), Vector2(0.16, 0.022), Vector2(0.33, 0.0)]), 12, c.tone(col), Clay.MATTE, PI)
	c.lathe(at, PackedVector2Array([Vector2(0.0, 0.03), Vector2(0.16, 0.022), Vector2(0.33, 0.0)]), 12, c.tone(CLOTH[3]), Clay.MATTE, PI, PI)
	c.lathe(at, PackedVector2Array([Vector2(0.32, -0.006), Vector2(0.34, 0.0), Vector2(0.32, 0.008)]), 12, IRON, Clay.IRON)
	c.lathe(at, PackedVector2Array([Vector2(0.07, 0.026), Vector2(0.05, 0.06), Vector2(0.0, 0.075)]), 8, IRON, Clay.IRON)
	return c

static func heap(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	# a corner's fall: stones banked up both walls, a beam through them
	c.rock(Vector3(0.0, 0.0, 0.0), Vector3(1.5, 1.5, 0.3), DUST, true, Clay.MATTE)
	for i in [12, 16, 9][k]:
		var a := c.r(0.1, PI / 2.0 - 0.1)
		var d := c.r(0.1, 0.62)
		var s := c.r(0.12, 0.34) * (1.2 - d)
		c.rock(Vector3(-0.35 + cos(a) * d, sin(a) * d, s * 0.3 + (0.62 - d) * c.r(0.2, 0.75)), Vector3(s * c.r(1.0, 1.5), s, s * c.r(0.6, 1.0)), c.tone(STONE), i < 4)
	if k != 2:
		c.bar(Vector3(-0.3, 0.1, 0.5), Vector3(0.45, 0.6, 0.04), 0.13, 0.11, c.tone(WOOD), Clay.MATTE, 0.15)
	_fines(c, 10, 1.2, 0.3, 0.8, 0.07)
	return c

static func shelf(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var z: float = [1.25, 1.05, 1.4][k]
	var drop := 0.22 if k == 1 else 0.0
	# a board on two iron brackets; one bracket gone, it hangs askew and its things lie under it
	c.bar(Vector3(-0.42, 0.11, z), Vector3(0.42, 0.11, z - drop), 0.2, 0.026, c.tone(OLD_WOOD), Clay.MATTE, 0.06)
	for s in ([-1.0, 1.0] if k != 1 else [-1.0]):
		c.bar(Vector3(s * 0.3, 0.0, z - 0.02), Vector3(s * 0.3, 0.19, z - 0.02), 0.014, 0.014, IRON, Clay.IRON)
		c.bar(Vector3(s * 0.3, 0.01, z - 0.2), Vector3(s * 0.3, 0.17, z - 0.025), 0.012, 0.012, IRON, Clay.IRON)
	if k == 1:
		_shards(c, 7, 0.3, 0.2, CLAY)
		_book(c, _at(0.1, 0.24, 0.025, 0.5), Vector3(0.2, 0.15, 0.05), LEATHER[3])
	else:
		c.lathe(_at(-0.28, 0.11, z + 0.013), _jar(0.19, 0.07, 0.03), 8, c.tone(CLAY))
		c.lathe(_at(-0.12, 0.12, z + 0.013), _jar(0.12, 0.055, 0.035), 8, c.tone(GLAZE))
		_books(c, 2, 0.24, 0.11, z + 0.013)
		_candle(c, 0.04, 0.1, z + 0.013, 0.09, 0.016)
		if k == 2:
			_book(c, _at(0.07, 0.1, z + 0.1, 0.0, Basis(Vector3.UP, PI / 2.0 - 0.2)), Vector3(0.2, 0.14, 0.04), LEATHER[1])
	return c

static func banner(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var wide: float = [0.62, 0.5, 0.8, 0.44][k]
	var top := 2.12
	var col: Color = CLOTH[k]
	var pale: Color = CLOTH[3]
	c.bar(Vector3(-wide / 2.0 - 0.07, 0.05, top), Vector3(wide / 2.0 + 0.07, 0.05, top), 0.018, 0.018, IRON, Clay.IRON)
	for s in [-1.0, 1.0]:
		c.bar(Vector3(s * (wide / 2.0 + 0.04), 0.0, top), Vector3(s * (wide / 2.0 + 0.04), 0.06, top), 0.014, 0.014, IRON, Clay.IRON)
	# the cloth in strips torn to their own lengths; a band and a lozenge row its only device
	var strips := 6
	for i in strips:
		var x0 := -wide / 2.0 + wide * i / strips
		var x1 := x0 + wide / strips * (0.97 if i % 2 else 1.0)
		var long := c.r(0.55, 1.15) * (0.55 if c.r(0, 1) > 0.8 else 1.0)
		var rows := 5
		for j in rows:
			var z0 := top - long * j / rows
			var z1 := top - long * (j + 1) / rows
			var y0 := 0.05 + 0.012 * sin(j * 1.3 + i)
			var y1 := 0.05 + 0.012 * sin((j + 1) * 1.3 + i)
			var d0 := top - z0
			var paint := pale if (d0 > 0.14 and d0 < 0.2) or (d0 > 0.34 and d0 < 0.44 and (i + k) % 2 == 0) else col
			var end := x0 + (x1 - x0) * c.r(0.2, 0.8) if j == rows - 1 else x1
			var nn := Vector3(0, 1, 0)
			var q := [Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(end, y1, z1), Vector3(x0, y1, z1)]
			var sw := [float(j) / rows, float(j) / rows, float(j + 1) / rows, float(j + 1) / rows]
			var tint := c.tone(paint, 0.1)
			c.smooth([q[0], q[1], q[2]], [nn, nn, nn], tint, Clay.MATTE, [sw[0], sw[1], sw[2]])
			c.smooth([q[0], q[2], q[3]], [nn, nn, nn], tint, Clay.MATTE, [sw[0], sw[2], sw[3]])
	return c

static func shackle(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	for s in ([-1.0, 1.0] if k != 1 else [0.0]):
		var x: float = s * 0.3
		var top := 1.72 - 0.1 * k
		var long := c.r(0.45, 0.8)
		c.box(_at(x, 0.008, top), Vector3(0.09, 0.016, 0.09), IRON, Clay.IRON)
		_ring(c, Vector3(x, 0.035, top), Vector3.RIGHT, 0.03, 0.006)
		_chain(c, PackedVector3Array([Vector3(x, 0.04, top - 0.03), Vector3(x, 0.045, top - long)]), 1.0)
		_ring(c, Vector3(x, 0.045, top - long - 0.05), Vector3.UP, 0.05, 0.009, 1.0, 5.4)
	return c

static func hook(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var top := 1.95
	c.box(_at(0.0, 0.008, top), Vector3(0.1, 0.016, 0.1), IRON, Clay.IRON)
	c.bar(Vector3(0, 0.0, top), Vector3(0, 0.16, top + 0.03), 0.02, 0.02, IRON, Clay.IRON)
	var long := 0.4 + 0.3 * k
	_chain(c, PackedVector3Array([Vector3(0, 0.15, top + 0.02), Vector3(0, 0.15, top - long)]), 1.0)
	var path := PackedVector3Array()
	var rr := PackedFloat32Array()
	var sw := PackedFloat32Array()
	for p in [Vector3(0, 0, 0), Vector3(0, 0, -0.1), Vector3(0.02, 0, -0.17), Vector3(0.07, 0, -0.2), Vector3(0.12, 0, -0.16), Vector3(0.13, 0, -0.09)]:
		path.append(Vector3(0, 0.15, top - long) + p)
		rr.append(0.009 - 0.001 * path.size())
		sw.append(1.0)
	c.tube(path, rr, 4, IRON, Clay.IRON, sw)
	return c

static func sconce(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var z := 1.7
	# a bracket and its cup, the torch in it burnt to a stub
	c.box(_at(0.0, 0.008, z), Vector3(0.07, 0.016, 0.2), IRON, Clay.IRON)
	c.bar(Vector3(0, 0.0, z - 0.06), Vector3(0, 0.15, z + 0.02), 0.016, 0.016, IRON, Clay.IRON)
	c.lathe(_at(0.0, 0.15, z), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.05, 0.09), Vector2(0.042, 0.09), Vector2(0.0, 0.02)]), 7, IRON, Clay.IRON)
	if k == 0:
		c.tube(PackedVector3Array([Vector3(0, 0.15, z + 0.02), Vector3(0.01, 0.16, z + 0.17)]), PackedFloat32Array([0.022, 0.016]), 5, SOOT)
	return c

static func creeper(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	# out of a crack in the wall's face: roots fanned down and aside over the stone
	var from := Vector3(c.r(-0.1, 0.1), 0.012, [1.9, 1.5, 2.1][k])
	for i in [5, 4, 6][k]:
		var a := c.r(-2.4, -0.7)
		var long := c.r(0.5, 1.3)
		var to := from + Vector3(cos(a) * long * 0.7, 0.0, sin(a) * long)
		to.z = maxf(to.z, 0.15)
		_root(c, from, Vector3(to.x, 0.008, to.z), c.r(0.014, 0.026), Vector3.UP, 3)
	c.rock(from, Vector3(0.16, 0.05, 0.1), c.tone(ROOT, 0.2), false, Clay.MATTE)
	if k != 1:
		for i in 5:
			c.rock(from + Vector3(c.r(-0.4, 0.4), -0.006, c.r(-0.9, 0.0)), Vector3(c.r(0.1, 0.24), 0.03, c.r(0.08, 0.2)), c.tone(MOSS, 0.3), true, Clay.MATTE)
	return c

static func ledge_candles(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	_candles(c, [4, 2, 6][k], 0.0, 0.0, 0.0, k == 1)
	return c

static func ledge_pots(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	c.lathe(_at(0.0, 0.0), _jar([0.22, 0.3, 0.16][k], [0.09, 0.1, 0.08][k], 0.04), 9, c.tone([CLAY, GLAZE, CLAY][k]))
	if k == 2:
		_shards(c, 5, 0.15, 0.0, CLAY, 0.1)
	return c

static func ledge_books(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	_books(c, [3, 1, 2][k], 0.0, 0.0, 0.0)
	if k == 1:
		_scroll(c, Vector3(0.14, -0.05, 0.016), 1.0, 0.0)
	return c

static func pebbles(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	for i in [7, 12, 5, 9][k]:
		var s := c.r(0.012, 0.034)
		c.rock(Vector3(c.r(-0.3, 0.3), c.r(-0.3, 0.3), s * 0.25), Vector3(s * c.r(1.0, 1.8), s, s * 0.8), c.tone(STONE))
	return c

static func straw(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var col: Color = [Color(0.2, 0.15, 0.06), Color(0.16, 0.12, 0.06), Color(0.12, 0.1, 0.07)][k]
	for i in 26:
		var a := Vector3(c.r(-0.3, 0.3), c.r(-0.3, 0.3), 0.004 + 0.001 * (i % 4))
		var yaw := c.r(0, PI)
		var d := Vector3(cos(yaw), sin(yaw), 0) * c.r(0.08, 0.22)
		var side := Vector3(-d.y, d.x, 0).normalized() * 0.004
		c.quad(a - side, a + side, a + d + side, a + d - side, Vector3.BACK, c.tone(col, 0.25))
	return c

## A thing small enough to hang in the air: about its own middle.
static func bit(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	match k:
		0, 1:
			c.rock(Vector3.ZERO, Vector3(1.0, 0.7, 0.6), STONE, k == 0)
		2:
			c.tri(Vector3(-0.5, -0.3, 0.0), Vector3(0.5, -0.1, 0.1), Vector3(0.0, 0.5, -0.05), Vector3.BACK, CLAY)
			c.tri(Vector3(-0.5, -0.3, -0.08), Vector3(0.5, -0.1, 0.02), Vector3(0.0, 0.5, -0.13), Vector3.FORWARD, c.tone(CLAY))
		3:
			# a leaf of a book, curled
			for i in 3:
				c.quad(Vector3(-0.5, -0.35 + 0.23 * i, 0.03 * i * i), Vector3(0.5, -0.35 + 0.23 * i, 0.03 * i * i), Vector3(0.5, -0.12 + 0.23 * i, 0.03 * (i + 1) * (i + 1)),
					Vector3(-0.5, -0.12 + 0.23 * i, 0.03 * (i + 1) * (i + 1)), Vector3.BACK, c.tone(PAGE, 0.1))
		4:
			c.bar(Vector3(-0.5, 0, 0), Vector3(0.5, 0.05, 0.03), 0.16, 0.07, c.tone(OLD_WOOD), Clay.MATTE, 0.3)
		5:
			_ring(c, Vector3.ZERO, Vector3.BACK, 0.4, 0.08)
	return c

## A fat candle burnt low: its body, the wax down it, its flame (lit).
static func _pillar(c: Clay, x: float, y: float, z: float, tall: float, r: float, lit: bool) -> void:
	var col := c.tone(WAX, 0.12)
	c.lathe(_at(x, y, z), PackedVector2Array([Vector2(r * 1.7, 0.0), Vector2(r * 1.1, tall * 0.1), Vector2(r, tall * 0.92), Vector2(r * 1.12, tall), Vector2(r * 0.4, tall - r * 0.4), Vector2(0.0, tall - r * 0.5)]), 6, col)
	c.bar(Vector3(x, y, z + tall - r * 0.5), Vector3(x + 0.004, y, z + tall + r * 0.4), 0.006, 0.006, SOOT)
	if lit:
		c.lathe(_at(x, y, z + tall + r * 0.2), PackedVector2Array([Vector2(0.0, 0.0), Vector2(r * 0.55, r * 0.8), Vector2(r * 0.34, r * 2.2), Vector2(0.0, r * 4.0)]), 5, FLAME, Clay.FLAME)
	var a := c.r(0, TAU)
	var from := Vector3(x + cos(a) * r, y + sin(a) * r, z + tall * 0.96)
	c.tube(PackedVector3Array([from, from - Vector3(0, 0, tall * c.r(0.4, 0.9))]), PackedFloat32Array([r * 0.3, r * 0.5]), 4, col)

## An iron stand of dead and dying candles; fallen (k 2): it lies along the wall.
static func candelabra(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var s := Clay.new(seed_)
	var tall: float = [1.55, 1.25, 1.5][k]
	s.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.17, 0.04), Vector2(0.03, 0.08), Vector2(0.022, tall * 0.5), Vector2(0.045, tall * 0.53), Vector2(0.022, tall * 0.56), Vector2(0.02, tall)]), 7, c.tone(IRON, 0.2), Clay.IRON)
	var arms: int = [5, 3, 4][k]
	for i in arms:
		var a := TAU * i / arms + 0.4
		var d := Vector3(cos(a), sin(a), 0)
		var reach_ := 0.26 if i % 2 == 0 else 0.17
		var top := tall - (0.0 if i % 2 == 0 else 0.16)
		s.tube(PackedVector3Array([Vector3(0, 0, top - 0.26), d * reach_ * 0.7 + Vector3(0, 0, top - 0.3), d * reach_ + Vector3(0, 0, top - 0.12)]), PackedFloat32Array([0.014, 0.012, 0.012]), 4, IRON, Clay.IRON)
		s.lathe(_at(d.x * reach_, d.y * reach_, top - 0.12), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.012), Vector2(0.065, 0.03)]), 6, IRON, Clay.IRON)
		if k != 2 or i % 2 == 0:
			_pillar(s, d.x * reach_, d.y * reach_, top - 0.1, s.r(0.06, 0.24), 0.026, k != 2 and s.r(0, 1) < 0.75)
	if k == 2:
		c.add(s, _at(-0.7, 0.3, 0.2, 0.12, Basis(Vector3.UP, PI / 2.0 - 0.06)))
		for i in 3:
			_pillar(c, c.r(0.3, 0.8), c.r(0.15, 0.5), 0.0, c.r(0.04, 0.1), 0.028, false)
	else:
		c.add(s, _at(0.0, 0.34))
		c.lathe(_at(0.0, 0.34, 0.0, c.r(0, TAU)), PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.22, 0.012), Vector2(0.0, 0.016)]), 7, c.tone(WAX, 0.1))
	return c

## A fallen column's drums: stacked askew, one rolled off.
static func drum(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var r := 0.3
	var z := 0.0
	for i in [3, 2, 1][k]:
		var tall := c.r(0.34, 0.5)
		var rr := r * c.r(0.9, 1.0)
		var p := PackedVector2Array([Vector2(0.0, 0.0), Vector2(rr * 0.94, 0.0), Vector2(rr, 0.03), Vector2(rr, tall - 0.03), Vector2(rr * 0.94, tall), Vector2(0.0, tall)])
		c.lathe(_at(c.r(-0.05, 0.05), 0.36 + c.r(-0.03, 0.03), z, c.r(0, TAU), Basis(Vector3.RIGHT, c.r(-0.04, 0.04))), p, 10, c.tone(STONE, 0.08), Clay.STONE)
		z += tall
	if k > 0:
		var p := PackedVector2Array([Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, 0.44), Vector2(0.0, 0.44)])
		c.lathe(_at(0.72, 0.4, r, 0.3, Basis(Vector3.UP, PI / 2.0)), p, 10, c.tone(STONE, 0.08), Clay.STONE)
	c.rock(Vector3(0.2, 0.3, 0.0), Vector3(1.5, 0.9, 0.12), DUST, true, Clay.MATTE)
	_fines(c, 10, 1.4, 0.05, 0.7, 0.09)
	return c

## Tall jars left standing; one broken at the shoulder, one down.
static func amphora(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	c.lathe(_at(-0.2, 0.3), _jar([0.95, 0.8, 1.05][k], 0.25, 0.07), 10, c.tone(CLAY, 0.2))
	match k:
		0:
			c.lathe(_at(0.34, 0.26), _jar(0.6, 0.2, 0.06), 10, c.tone(GLAZE, 0.2))
		1:
			c.lathe(_at(0.36, 0.3), _jar(0.9, 0.26, 0.07).slice(0, 6), 10, c.tone(CLAY, 0.3), 4.4, 1.0)
			_shards(c, 12, 0.4, 0.4, CLAY, 0.3)
		2:
			c.lathe(_at(0.3, 0.42, 0.2, 0.5, Basis(Vector3.RIGHT, PI / 2.0 - 0.05)), _jar(0.8, 0.22, 0.07), 10, c.tone(GLAZE, 0.2))
	return c

## A broken wall's top let go: its stones banked on the crown and over its edge, a tongue of them and of dust down its face.
static func spill(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var wide: float = [2.0, 1.4, 2.6, 1.7][k]
	c.rock(Vector3(0, -0.45, 0.0), Vector3(wide * 0.9, 1.1, 0.5), GRIT, true, Clay.STONE)
	for i in [7, 5, 9, 6][k]:
		var y := c.r(-0.95, 0.22)
		var s := c.r(0.2, 0.5) * (1.0 if y < 0.0 else 0.8)
		c.rock(Vector3(c.r(-wide, wide) * 0.42, y, s * 0.3 + c.r(0.0, 0.2)), Vector3(s * c.r(1.0, 1.6), s, s * c.r(0.6, 1.0)), c.tone(STONE), i < 3)
	for i in [3, 2, 4, 2][k]:
		var size := Vector3(c.r(0.45, 0.8), c.r(0.3, 0.45), c.r(0.25, 0.38))
		var y := c.r(-0.6, 0.12)
		c.box(_at(c.r(-wide, wide) * 0.36, y, size.z * 0.5 + c.r(0.0, 0.2), c.r(-0.7, 0.7), Basis(Vector3.RIGHT, c.r(-0.5, 0.15) if y > -0.1 else c.r(-0.2, 0.2))), size, c.tone(STONE, 0.1), Clay.STONE, 0.16)
	# down the face: dust in a tongue, stones lodged in it
	var x0 := c.r(-wide, wide) * 0.2
	var long := c.r(1.2, 2.0)
	for j in 5:
		var t0 := j / 5.0
		var t1 := (j + 1) / 5.0
		var w0 := wide * 0.3 * (1.0 - t0 * 0.75)
		var w1 := wide * 0.3 * (1.0 - t1 * 0.75)
		c.quad(Vector3(x0 - w0, 0.02, -long * t0), Vector3(x0 + w0, 0.02, -long * t0), Vector3(x0 + w1 + 0.05, 0.02, -long * t1), Vector3(x0 - w1 + 0.05, 0.02, -long * t1), Vector3.UP, c.tone(GRIT, 0.1), Clay.STONE)
	for i in 4:
		var s := c.r(0.08, 0.2)
		c.rock(Vector3(x0 + c.r(-0.3, 0.3), 0.03 + s * 0.2, -c.r(0.05, long * 0.8)), Vector3(s * 1.3, s * 0.7, s), c.tone(STONE))
	_fines(c, 3, wide, -0.8, 0.1, 0.09)
	return c

## The roof's timbers where it broke: their stubs lean out over the edge, split; one hangs by its end.
static func rafter(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var n: int = [3, 2, 4, 2][k]
	for i in n:
		var x := (i - (n - 1) / 2.0) * c.r(0.7, 0.95)
		var out := c.r(0.9, 2.3)
		var rise := c.r(0.25, 1.0) * out
		var thick := c.r(0.12, 0.19)
		var a := Vector3(x, -0.7, 0.14)
		var b := Vector3(x + c.r(-0.3, 0.3), out, minf(0.3 + rise, 1.6))
		c.bar(a, b, thick, thick * 1.15, c.tone(WOOD * 0.6, 0.25), Clay.MATTE, 0.22)
		# its split end
		var d := (b - a).normalized()
		for j in 2:
			c.bar(b - d * 0.1, b + d * c.r(0.2, 0.45) + Vector3(c.r(-0.08, 0.08), 0, c.r(-0.1, 0.1)), thick * 0.3, thick * 0.3, c.tone(OLD_WOOD * 0.6, 0.2), Clay.MATTE, 0.3)
	c.bar(Vector3(-n * 0.5, -0.3, 0.1), Vector3(n * 0.5, -0.3 + c.r(-0.1, 0.1), 0.12), 0.2, 0.18, c.tone(WOOD * 0.6, 0.2), Clay.MATTE, 0.15)
	if k % 2 == 0:
		var x := c.r(-0.4, 0.4)
		c.bar(Vector3(x, 0.1, 0.1), Vector3(x + 0.25, 0.42, -c.r(1.2, 1.9)), 0.18, 0.2, c.tone(WOOD * 0.6, 0.25), Clay.MATTE, 0.2)
	for i in 4:
		var s := c.r(0.15, 0.3)
		c.rock(Vector3(c.r(-0.8, 0.8), c.r(-0.6, 0.0), s * 0.3), Vector3(s * 1.4, s, s * 0.7), c.tone(STONE))
	return c

## A sheared wall's teeth: its courses left standing in steps, their blocks loose.
static func stump(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var courses: int = [3, 2, 4, 1][k]
	var x0 := -0.9
	var x1 := 0.9
	var z := 0.0
	for j in courses:
		var tall := c.r(0.3, 0.42)
		var x := x0
		while x < x1 - 0.2:
			var long := minf(c.r(0.45, 0.8), x1 - x)
			if c.r(0, 1) < 0.88:
				c.box(_at(x + long / 2.0, -0.26 + c.r(-0.04, 0.04), z + tall / 2.0, c.r(-0.06, 0.06)), Vector3(long - 0.02, c.r(0.4, 0.5), tall - 0.015), c.tone(STONE, 0.1), Clay.STONE, 0.12)
			x += long
		z += tall
		# each course shorter, from one end or both
		if k % 2 == 0:
			x0 += c.r(0.3, 0.6)
		else:
			x1 -= c.r(0.3, 0.6)
		if j == 1:
			x1 -= c.r(0.0, 0.4)
	for i in 5:
		var s := c.r(0.12, 0.28)
		c.rock(Vector3(c.r(-0.9, 0.9), c.r(-0.5, 0.0), s * 0.3), Vector3(s * 1.4, s, s * 0.8), c.tone(STONE))
	return c

## A blade of grass or fern from a, leaning.
static func _blades(c: Clay, at: Vector3, n: int, tall: float, col: Color) -> void:
	for i in n:
		var a := c.r(0, TAU)
		var lean := Vector3(cos(a), sin(a), 0) * tall * c.r(0.2, 0.7)
		var side := Vector3(-sin(a), cos(a), 0) * 0.02
		var tip := at + lean + Vector3(0, 0, tall * c.r(0.6, 1.0))
		var mid := at + lean * 0.35 + Vector3(0, 0, tall * 0.55)
		var tint := c.tone(col, 0.3)
		c.tri(at - side, at + side, mid, Vector3(cos(a), sin(a), 0.3), tint)
		c.tri(mid - side * 0.6, mid + side * 0.6, tip, Vector3(cos(a), sin(a), 0.3), tint)
		c.tri(at - side, mid, mid - side * 0.6, Vector3(cos(a), sin(a), 0.3), tint)

## What grew on a wall's top: moss in cushions, dry grass, roots gone over its edge and down.
static func crest(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var wide: float = [1.8, 1.2, 2.4, 1.5][k]
	for i in [6, 4, 8, 5][k]:
		var s := c.r(0.16, 0.42)
		c.rock(Vector3(c.r(-wide, wide) / 2.0, c.r(-0.7, 0.05), s * 0.12), Vector3(s * 1.3, s, s * 0.6), c.tone(MOSS * 0.6, 0.3), false, Clay.MATTE)
	for i in [5, 3, 7, 4][k]:
		_blades(c, Vector3(c.r(-wide, wide) / 2.0, c.r(-0.6, 0.0), 0.05), 5, c.r(0.3, 0.7), Color(0.1, 0.095, 0.05))
	for i in [3, 2, 4, 2][k]:
		var x := c.r(-wide, wide) * 0.45
		var long := c.r(0.7, 2.0)
		_root(c, Vector3(x, -c.r(0.1, 0.6), 0.04), Vector3(x + c.r(-0.2, 0.2), 0.03, 0.02), c.r(0.03, 0.05), Vector3.BACK, 0)
		_root(c, Vector3(x, 0.03, 0.02), Vector3(x + c.r(-0.5, 0.5), 0.03, -long), c.r(0.025, 0.045), Vector3.UP, 3)
	return c

## Candles someone kept on a wall's top: burnt to stubs in their own wax, some still alight, the wax run over the edge.
static func vigil(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var n: int = [5, 4, 7][k]
	var wide: float = [1.0, 0.7, 1.5][k]
	c.lathe(_at(0.0, -0.3, 0.0, c.r(0, TAU)), PackedVector2Array([Vector2(wide * 0.18, 0.0), Vector2(wide * 0.15, 0.015), Vector2(wide * 0.08, 0.03), Vector2(0.0, 0.035)]), 9, c.tone(WAX * 0.6, 0.1))
	for i in n:
		var x := c.r(-wide, wide) * 0.3
		var y := c.r(-0.6, -0.12)
		_pillar(c, x, y, 0.02, c.r(0.08, 0.5) * (1.0 if i % 3 else 0.5), c.r(0.03, 0.055), c.r(0, 1) < 0.7)
	for i in 3:
		var x := c.r(-wide, wide) * 0.4
		var long := c.r(0.15, 0.7)
		c.tube(PackedVector3Array([Vector3(x, -0.08, 0.03), Vector3(x, 0.018, 0.0), Vector3(x + c.r(-0.03, 0.03), 0.02, -long * 0.6), Vector3(x, 0.022, -long)]), PackedFloat32Array([0.035, 0.03, 0.02, 0.028]), 4, c.tone(WAX, 0.1))
	return c

## Cloth thrown over a wall's top long ago and held there by stones: it hangs down the face in torn strips, a band its only device.
static func drape(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var wide: float = [1.0, 0.7, 1.3, 0.85, 1.6][k]
	var long: float = [3.0, 2.2, 3.8, 1.6, 2.6][k]
	var col: Color = CLOTH[k]
	var pale: Color = CLOTH[3]
	var strips := 9
	# over the top
	c.quad(Vector3(-wide / 2.0, -0.5, 0.035), Vector3(wide / 2.0, -0.5, 0.035), Vector3(wide / 2.0, 0.035, 0.03), Vector3(-wide / 2.0, 0.035, 0.03), Vector3.BACK, c.tone(col * 0.55, 0.1))
	for i in 3:
		var s := c.r(0.18, 0.3)
		c.rock(Vector3(c.r(-wide, wide) * 0.4, c.r(-0.4, -0.1), s * 0.35), Vector3(s * 1.4, s, s * 0.8), c.tone(STONE))
	for i in strips:
		var x0 := -wide / 2.0 + wide * i / strips
		var x1 := x0 + wide / strips * (0.96 if i % 2 else 1.0)
		var own := long * c.r(0.55, 1.0) * (0.5 if c.r(0, 1) > 0.85 else 1.0)
		var rows := 7
		for j in rows:
			var z0 := -own * j / rows
			var z1 := -own * (j + 1) / rows
			var y0 := 0.05 + 0.03 * sin(j * 1.1 + i * 0.9) * minf(1.0, j * 0.5)
			var y1 := 0.05 + 0.03 * sin((j + 1) * 1.1 + i * 0.9)
			var band := (-z0 > 0.3 and -z0 < 0.45) or (-z0 > long * 0.45 and -z0 < long * 0.45 + 0.3 and (i + k) % 2 == 0)
			var end := x0 + (x1 - x0) * c.r(0.2, 0.8) if j == rows - 1 else x1
			var na := Vector3(-0.55 if i % 2 else 0.55, 1, 0.2 * sin(j * 1.1 + i)).normalized()
			var nb := Vector3(0.55 if i % 2 else -0.55, 1, 0.2 * sin(j * 1.1 + i)).normalized()
			var q := [Vector3(x0, y0, z0), Vector3(x1, y0 + 0.03, z0), Vector3(end, y1 + 0.03, z1), Vector3(x0, y1, z1)]
			var sw := [sqrt(-z0) * 0.8, sqrt(-z0) * 0.8, sqrt(-z1) * 0.8, sqrt(-z1) * 0.8]
			var tint := c.tone(pale * 0.3 if band else col * (0.2 if k == 3 else 0.34), 0.2) * (1.0 - 0.35 * j / rows)
			c.smooth([q[0], q[1], q[2]], [na, nb, nb], tint, Clay.MATTE, [sw[0], sw[1], sw[2]])
			c.smooth([q[0], q[2], q[3]], [na, nb, na], tint, Clay.MATTE, [sw[0], sw[2], sw[3]])
	return c

## Roots come over a wall's top and down its face in a curtain, their ends loose in the air; moss where they hold.
static func fall(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var wide: float = [1.6, 1.0, 2.2, 1.3][k]
	var long: float = [3.2, 2.2, 4.0, 1.6][k]
	for i in [4, 3, 5, 3][k]:
		var x := c.r(-wide, wide) / 2.0
		var own := long * c.r(0.45, 1.0)
		var r := c.r(0.025, 0.055)
		_root(c, Vector3(x, -c.r(0.1, 0.5), 0.04), Vector3(x, 0.04, 0.02), r, Vector3.BACK, 0)
		var path := PackedVector3Array()
		var rr := PackedFloat32Array()
		var sw := PackedFloat32Array()
		var ph := c.r(0, 6.0)
		for j in 9:
			var t := j / 8.0
			path.append(Vector3(x + sin(t * 5.0 + ph) * 0.14 * t + c.r(-0.02, 0.02), 0.04 + 0.2 * maxf(0.0, t - 0.55), -own * t))
			rr.append(r * (1.0 - 0.9 * t))
			sw.append(sqrt(own * t) * maxf(0.0, t - 0.4) * 1.6)
		c.tube(path, rr, 4, c.tone(ROOT, 0.25), Clay.MATTE, sw)
		for j in [3, 5]:
			var tip := path[j] + Vector3(c.r(-0.4, 0.4), 0.02, -c.r(0.2, 0.6))
			c.tube(PackedVector3Array([path[j], path[j].lerp(tip, 0.5), tip]), PackedFloat32Array([rr[j] * 0.6, rr[j] * 0.35, 0.003]), 3, c.tone(ROOT, 0.25), Clay.MATTE, PackedFloat32Array([sw[j], sw[j], sw[j]]))
	return c

## A heavy chain from a down long m, its links 16 cm, every other one turned; it sways with its depth.
static func _links(c: Clay, a: Vector3, long: float, size := 0.16) -> Vector3:
	var n := maxi(1, roundi(long / (size * 0.72)))
	var step := long / n
	for i in n:
		var z0 := a.z - step * i + size * 0.14
		var z1 := a.z - step * (i + 1) - size * 0.14
		var side := (Vector3.RIGHT if i % 2 else Vector3.UP) * size * 0.3
		var path := PackedVector3Array()
		var sw := PackedFloat32Array()
		for p in [[0.0, 0.0], [0.2, 1.0], [0.8, 1.0], [1.0, 0.0], [0.8, -1.0], [0.2, -1.0], [0.0, 0.0]]:
			var z := lerpf(z0, z1, p[0])
			path.append(Vector3(a.x, a.y, z) + side * p[1])
			sw.append(sqrt(maxf(0.0, a.z - z)))
		c.tube(path, PackedFloat32Array([size * 0.085, size * 0.085, size * 0.085, size * 0.085, size * 0.085, size * 0.085, size * 0.085]), 3, c.tone(IRON, 0.3) if c.r(0, 1) > 0.25 else c.tone(RUST, 0.3), Clay.IRON, sw, false)
	return a - Vector3(0, 0, long)

## What a chain was hung for: a hook, a ring, a cage (empty), a censer (its coal alight), a bare end, a wheel of candles.
static func chain(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var long: float = [1.4, 2.4, 3.4, 4.6, 0.8, 2.0][k]
	c.box(_at(0.0, 0.0, -0.03), Vector3(0.22, 0.22, 0.06), IRON, Clay.IRON)
	var end := _links(c, Vector3(0, 0, -0.04), long - ([0.4, 0.3, 1.2, 0.5, 0.0, 0.5][k]))
	var sw := sqrt(-end.z)
	var iron := c.tone(IRON, 0.2)
	match k:
		0:
			var path := PackedVector3Array()
			var rr := PackedFloat32Array()
			var s := PackedFloat32Array()
			for p in [Vector3(0, 0, 0), Vector3(0, 0, -0.18), Vector3(0.04, 0, -0.3), Vector3(0.13, 0, -0.36), Vector3(0.22, 0, -0.28), Vector3(0.24, 0, -0.14)]:
				path.append(end + p)
				rr.append(0.028 - 0.003 * path.size())
				s.append(sw)
			c.tube(path, rr, 5, iron, Clay.IRON, s)
		1:
			_ring(c, end - Vector3(0, 0, 0.16), Vector3.UP, 0.16, 0.022, sw)
		2:
			# a cage: its hoops and bars, its door hung open
			for z in [0.0, -0.5, -1.0]:
				_ring(c, end + Vector3(0, 0, z - 0.12), Vector3.BACK, 0.3 if z < 0.0 else 0.12, 0.016, sqrt(-(end.z + z - 0.12)))
			for i in 8:
				var a := TAU * i / 8.0
				if i == 2:
					continue
				var d := Vector3(cos(a), sin(a), 0)
				c.tube(PackedVector3Array([end + d * 0.12 + Vector3(0, 0, -0.12), end + d * 0.3 + Vector3(0, 0, -0.62), end + d * 0.3 + Vector3(0, 0, -1.12)]), PackedFloat32Array([0.012, 0.012, 0.012]), 3, iron, Clay.IRON,
					PackedFloat32Array([sw, sqrt(-(end.z - 0.62)), sqrt(-(end.z - 1.12))]), false)
			c.lathe(_at(end.x, end.y, end.z - 1.14), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.3, 0.0)]), 8, iron, Clay.IRON)
		3:
			# a censer: a pierced bowl on three chains, its coal
			for i in 3:
				var a := TAU * i / 3.0
				c.tube(PackedVector3Array([end, end + Vector3(cos(a) * 0.17, sin(a) * 0.17, -0.34)]), PackedFloat32Array([0.008, 0.008]), 3, iron, Clay.IRON, PackedFloat32Array([sw, sw]), false)
			var at := _at(end.x, end.y, end.z - 0.48)
			c.lathe(at, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.02), Vector2(0.19, 0.1), Vector2(0.18, 0.16), Vector2(0.17, 0.16), Vector2(0.0, 0.07)]), 8, c.tone(IRON, 0.2), Clay.IRON)
			c.lathe(_at(end.x, end.y, end.z - 0.4), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.05, 0.05), Vector2(0.0, 0.07)]), 5, FLAME * 0.5, Clay.FLAME)
		5:
			# a wheel of candles
			for i in 3:
				var a := TAU * i / 3.0
				c.tube(PackedVector3Array([end, end + Vector3(cos(a) * 0.5, sin(a) * 0.5, -0.45)]), PackedFloat32Array([0.008, 0.008]), 3, iron, Clay.IRON, PackedFloat32Array([sw, sw]), false)
			_ring(c, end - Vector3(0, 0, 0.45), Vector3.BACK, 0.5, 0.025, sw)
			for i in 6:
				var a := TAU * i / 6.0 + 0.3
				_pillar(c, end.x + cos(a) * 0.5, end.y + sin(a) * 0.5, end.z - 0.43, c.r(0.05, 0.16), 0.024, c.r(0, 1) < 0.65)
	# every vertex under the chain's end sways with it
	for i in c.uv.size():
		if c.v[i].z < end.z - 0.001:
			c.uv[i].y = sw
	return c

## Roots through the stone overhead, hanging loose.
static func tendril(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var long: float = [1.6, 2.6, 3.6, 0.9][k]
	for i in [4, 4, 5, 3][k]:
		var x := c.r(-0.5, 0.5)
		var y := c.r(-0.5, 0.5)
		var own := long * c.r(0.4, 1.0)
		var r := c.r(0.022, 0.05)
		var path := PackedVector3Array()
		var rr := PackedFloat32Array()
		var sw := PackedFloat32Array()
		var ph := c.r(0, 6.0)
		for j in 8:
			var t := j / 7.0
			path.append(Vector3(x + sin(t * 4.0 + ph) * 0.12 * t, y + cos(t * 3.0 + ph) * 0.12 * t, -own * t))
			rr.append(r * (1.0 - 0.92 * t))
			sw.append(sqrt(own * t))
		c.tube(path, rr, 4, c.tone(ROOT, 0.25), Clay.MATTE, sw)
		for j in [3, 5]:
			var tip := path[j] + Vector3(c.r(-0.35, 0.35), c.r(-0.35, 0.35), -c.r(0.2, 0.5))
			c.tube(PackedVector3Array([path[j], path[j].lerp(tip, 0.5), tip]), PackedFloat32Array([rr[j] * 0.6, rr[j] * 0.35, 0.003]), 3, c.tone(ROOT, 0.25), Clay.MATTE, PackedFloat32Array([sw[j], sw[j], sw[j]]))
	c.rock(Vector3(0, 0, -0.04), Vector3(0.7, 0.7, 0.2), c.tone(MOSS * 0.6, 0.3), false, Clay.MATTE)
	return c

## Cloth caught overhead: what is left of a hanging, in long tatters.
static func shred(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	var long: float = [2.0, 3.0, 1.2, 4.0][k]
	var col: Color = [CLOTH[3] * 0.5, CLOTH[0], CLOTH[4], CLOTH[1]][k]
	c.bar(Vector3(-0.7, 0, -0.04), Vector3(0.7, 0, -0.04), 0.06, 0.06, c.tone(WOOD), Clay.MATTE, 0.1)
	for i in 6:
		var x0 := -0.66 + 0.22 * i
		var x1 := x0 + c.r(0.12, 0.21)
		var own := long * c.r(0.35, 1.0)
		var rows := 6
		for j in rows:
			var z0 := -0.05 - own * j / rows
			var z1 := -0.05 - own * (j + 1) / rows
			var y0 := 0.05 * sin(j * 1.2 + i * 1.7)
			var y1 := 0.05 * sin((j + 1) * 1.2 + i * 1.7)
			var end := x0 + (x1 - x0) * c.r(0.1, 0.6) if j == rows - 1 else x1
			var na := Vector3(-0.6 if i % 2 else 0.6, 1, 0).normalized()
			var nb := Vector3(0.6 if i % 2 else -0.6, 1, 0).normalized()
			var q := [Vector3(x0, y0, z0), Vector3(x1, y0 + 0.04, z0), Vector3(end, y1 + 0.04, z1), Vector3(x0 + 0.02 * j, y1, z1)]
			var sw := [sqrt(-z0), sqrt(-z0), sqrt(-z1), sqrt(-z1)]
			var tint := c.tone(col * 0.4, 0.2) * (1.0 - 0.4 * j / rows)
			c.smooth([q[0], q[1], q[2]], [na, nb, nb], tint, Clay.MATTE, [sw[0], sw[1], sw[2]])
			c.smooth([q[0], q[2], q[3]], [na, nb, na], tint, Clay.MATTE, [sw[0], sw[2], sw[3]])
	return c

## A piece of the roof still adrift where it broke, about its own middle, 1 m across: a block, a stone, a voussoir, a beam's end, two stones in their mortar, a slate.
static func shard(seed_: int, k: int) -> Clay:
	var c := Clay.new(seed_)
	match k:
		0:
			c.box(Transform3D.IDENTITY, Vector3(1.0, 0.62, 0.5), STONE, Clay.STONE, 0.3)
		1:
			c.rock(Vector3.ZERO, Vector3(1.0, 0.8, 0.7), STONE, true)
		2:
			c.box(Transform3D.IDENTITY, Vector3(0.8, 0.9, 0.55), STONE, Clay.STONE, 0.42)
		3:
			c.bar(Vector3(-0.5, 0, 0), Vector3(0.5, 0.06, 0.04), 0.2, 0.2, c.tone(WOOD), Clay.MATTE, 0.35)
		4:
			c.box(_at(-0.24, 0, 0), Vector3(0.5, 0.5, 0.4), STONE, Clay.STONE, 0.25)
			c.box(_at(0.26, 0.05, 0.03, 0.2), Vector3(0.46, 0.5, 0.42), c.tone(STONE), Clay.STONE, 0.25)
		5:
			c.box(Transform3D.IDENTITY, Vector3(1.0, 0.7, 0.07), c.tone(Color(0.5, 0.52, 0.56)), Clay.STONE, 0.3)
	return c
