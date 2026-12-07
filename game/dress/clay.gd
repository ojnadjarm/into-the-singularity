class_name Clay
extends RefCounted
## A prop's mesh in the making (T2319), in its own frame: x along the wall, y out from it, z up, the origin at the wall's foot.
## Each vertex: a colour (linear, kept as sRGB), UV.x its stuff (STONE, MATTE, IRON, FLAME), UV.y how much it sways.

const STONE := 0.0
const MATTE := 1.0
const IRON := 2.0
const FLAME := 3.0
## Woven stuff: matte, its threads and its stains the shader's.
const CLOTH := 1.25

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var rng := RandomNumberGenerator.new()

func _init(seed_ := 1) -> void:
	rng.seed = seed_

func r(lo: float, hi: float) -> float:
	return rng.randf_range(lo, hi)

## col a little lighter or darker by k each way.
func tone(col: Color, k := 0.15) -> Color:
	var f := 1.0 + r(-k, k)
	return Color(col.r * f, col.g * f, col.b * f)

func _put(p: Vector3, nn: Vector3, col: Color, kind: float, sway: float) -> void:
	v.append(p)
	n.append(nn)
	c.append(Color(col.r, col.g, col.b).linear_to_srgb())
	uv.append(Vector2(kind, sway))

## A flat triangle facing out.
func tri(a: Vector3, b: Vector3, d: Vector3, out: Vector3, col: Color, kind := MATTE, sway := 0.0) -> void:
	var nn := (d - a).cross(b - a)
	if nn.dot(out) < 0.0:
		var t := b
		b = d
		d = t
		nn = -nn
	nn = nn.normalized()
	for p in [a, b, d]:
		_put(p, nn, col, kind, sway)

## A smooth triangle: each corner its own normal and sway.
func smooth(p: Array, nn: Array, col: Color, kind := MATTE, sway: Array = [0.0, 0.0, 0.0]) -> void:
	var flip: bool = ((p[2] - p[0]) as Vector3).cross(p[1] - p[0]).dot(nn[0] + nn[1] + nn[2]) < 0.0
	for k in ([0, 2, 1] if flip else [0, 1, 2]):
		_put(p[k], nn[k], col, kind, sway[k])

func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, out: Vector3, col: Color, kind := MATTE, sway := 0.0) -> void:
	tri(a, b, d, out, col, kind, sway)
	tri(a, d, e, out, col, kind, sway)

## A box of size about at's origin, its corners knocked in by chip (a share of its least side).
func box(at: Transform3D, size: Vector3, col: Color, kind := MATTE, chip := 0.0) -> void:
	var p: Array[Vector3] = []
	var least := minf(size.x, minf(size.y, size.z))
	for k in 8:
		var q := Vector3(0.5 if k & 4 else -0.5, 0.5 if k & 2 else -0.5, 0.5 if k & 1 else -0.5) * size
		if chip > 0.0:
			q -= q.sign() * Vector3(r(0, chip), r(0, chip), r(0, chip)) * least
		p.append(at * q)
	for f in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
		var mid: Vector3 = (p[f[0]] + p[f[1]] + p[f[2]] + p[f[3]]) / 4.0
		quad(p[f[0]], p[f[1]], p[f[2]], p[f[3]], mid - at.origin, tone(col, 0.06), kind)

## A box from a to b, wide by thick: a plank, a bar.
func bar(a: Vector3, b: Vector3, wide: float, thick: float, col: Color, kind := MATTE, chip := 0.0) -> void:
	var d := (b - a).normalized()
	var side := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
	box(Transform3D(Basis(d, side, d.cross(side)), (a + b) / 2.0), Vector3(a.distance_to(b), wide, thick), col, kind, chip)

## A broken stone: a ball of 20 faces (fine: 80), cut by planes and roughened, flat faced.
func rock(at: Vector3, size: Vector3, col: Color, fine := false, kind := STONE) -> void:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var p := [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)].map(func(q: Vector3) -> Vector3: return q.normalized())
	var tris: Array = []
	for f in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6],
			[3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]:
		tris.append([p[f[0]], p[f[1]], p[f[2]]])
	if fine:
		var finer: Array = []
		for f in tris:
			var ab: Vector3 = (f[0] + f[1]).normalized()
			var bc: Vector3 = (f[1] + f[2]).normalized()
			var ca: Vector3 = (f[2] + f[0]).normalized()
			finer.append_array([[f[0], ab, ca], [f[1], bc, ab], [f[2], ca, bc], [ab, bc, ca]])
		tris = finer
	var cuts: Array[Vector4] = []
	for k in 5:
		var d := Vector3(r(-1, 1), r(-1, 1), r(-1, 1)).normalized()
		cuts.append(Vector4(d.x, d.y, d.z, r(0.5, 0.85)))
	var turn := Basis(Vector3(r(-1, 1), r(-1, 1), r(-1, 1)).normalized(), r(0, TAU))
	var ph := Vector3(r(0, 9), r(0, 9), r(0, 9))
	var shape := func(q: Vector3) -> Vector3:
		var rad := 1.0
		for cut in cuts:
			var along := q.dot(Vector3(cut.x, cut.y, cut.z))
			if along > 0.0:
				rad = minf(rad, cut.w / along)
		rad += 0.07 * sin(q.x * 9.0 + ph.x) * sin(q.z * 8.0 + ph.y) + 0.04 * sin(q.y * 17.0 + ph.z)
		return at + turn * (q * rad * 0.5) * size
	var shade := tone(col, 0.12)
	for f in tris:
		var a: Vector3 = shape.call(f[0])
		tri(a, shape.call(f[1]), shape.call(f[2]), a - at, tone(shade, 0.05), kind)

## A round limb along a path, its radius at each point, smooth; cap: its ends closed.
func tube(path: PackedVector3Array, radii: PackedFloat32Array, sides: int, col: Color, kind := MATTE, sway := PackedFloat32Array(), cap := true) -> void:
	var rings: Array = []
	var side := Vector3.ZERO
	for i in path.size():
		var d := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if i == 0:
			side = d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
		else:
			side = (side - d * side.dot(d)).normalized()
		var ring: Array = []
		for k in sides:
			ring.append((side * cos(TAU * k / sides) + d.cross(side) * sin(TAU * k / sides)))
		rings.append(ring)
	for i in path.size() - 1:
		var s0 := sway[i] if sway.size() else 0.0
		var s1 := sway[i + 1] if sway.size() else 0.0
		for k in sides:
			var k1 := (k + 1) % sides
			var a: Vector3 = path[i] + rings[i][k] * radii[i]
			var b: Vector3 = path[i] + rings[i][k1] * radii[i]
			var d: Vector3 = path[i + 1] + rings[i + 1][k1] * radii[i + 1]
			var e: Vector3 = path[i + 1] + rings[i + 1][k] * radii[i + 1]
			smooth([a, b, d], [rings[i][k], rings[i][k1], rings[i + 1][k1]], col, kind, [s0, s0, s1])
			smooth([a, d, e], [rings[i][k], rings[i + 1][k1], rings[i + 1][k]], col, kind, [s0, s1, s1])
	if cap:
		for end in [0, path.size() - 1]:
			var out := (path[end] - path[1 if end == 0 else end - 1]).normalized()
			for k in sides:
				tri(path[end], path[end] + rings[end][k] * radii[end], path[end] + rings[end][(k + 1) % sides] * radii[end], out, col, kind,
					sway[end] if sway.size() else 0.0)

## A turned shape: profile points (radius, height) about at's z, over arc radians from turn; facets: flat faces.
func lathe(at: Transform3D, profile: PackedVector2Array, sides: int, col: Color, kind := MATTE, arc := TAU, turn := 0.0) -> void:
	var n2: Array[Vector2] = []
	for i in profile.size():
		var d := (profile[mini(i + 1, profile.size() - 1)] - profile[maxi(i - 1, 0)]).normalized()
		n2.append(Vector2(d.y, -d.x))
	var steps := sides if arc >= TAU - 1e-3 else maxi(1, roundi(sides * arc / TAU))
	for k in steps:
		var a0 := turn + arc * k / steps
		var a1 := turn + arc * (k + 1) / steps
		for i in profile.size() - 1:
			var p: Array = []
			var nn: Array = []
			for q in [[i, a0], [i, a1], [i + 1, a1], [i + 1, a0]]:
				var dir := Vector3(cos(q[1]), sin(q[1]), 0.0)
				p.append(at * (dir * profile[q[0]].x + Vector3(0, 0, profile[q[0]].y)))
				nn.append(at.basis * (dir * n2[q[0]].x + Vector3(0, 0, n2[q[0]].y)).normalized())
			if profile[i].x > 1e-4 or profile[i + 1].x > 1e-4:
				smooth([p[0], p[1], p[2]], [nn[0], nn[1], nn[2]], col, kind)
				smooth([p[0], p[2], p[3]], [nn[0], nn[2], nn[3]], col, kind)

## A hung strip of cloth from x0..x1 at z top down long m, y out from the wall: pleated across (pleat m deep, folds of them), billowing a little, torn to a
## ragged tip; col: its colour at (t down it 0..1, u across it 0..1); swaying more with depth.
func cloth(x0: float, x1: float, top: float, long: float, y: float, col: Callable, pleat := 0.02, folds := 1.0, cols := 4, rows := 10) -> void:
	var ph := r(0.0, TAU)
	var tip := r(0.15, 0.85)
	var torn := r(0.55, 0.8)
	var jag := PackedFloat32Array()
	for i in cols + 1:
		jag.append(r(0.0, 0.07))
	var p: Array = []
	for j in rows + 1:
		var t := float(j) / rows
		var row: Array[Vector3] = []
		# past torn it narrows to its tip, each thread its own length
		var k := 1.0 - smoothstep(torn, 1.0, t) * 0.92
		for i in cols + 1:
			var u := float(i) / cols
			var x := lerpf(lerpf(x0, x1, tip), lerpf(x0, x1, u), k)
			var out := y + pleat * minf(1.0, t * 5.0) * sin(u * PI * 2.0 * folds + ph) + 0.6 * pleat * t * sin(t * 4.0 + ph * 1.7 + u)
			row.append(Vector3(x, out, top - long * (t - jag[i] * smoothstep(torn, 1.0, t))))
		p.append(row)
	for j in rows:
		for i in cols:
			var idx := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]
			var q: Array = []
			var nn: Array = []
			var sw: Array = []
			for a in idx:
				var i0 := maxi(a[0] - 1, 0)
				var i1 := mini(a[0] + 1, cols)
				var j0 := maxi(a[1] - 1, 0)
				var j1 := mini(a[1] + 1, rows)
				var n3: Vector3 = (p[a[1]][i1] - p[a[1]][i0]).cross(p[j0][a[0]] - p[j1][a[0]]).normalized()
				q.append(p[a[1]][a[0]])
				nn.append(n3 if n3.y >= 0.0 else -n3)
				sw.append(sqrt(long * a[1] / rows) * 0.8)
			var tint: Color = col.call((j + 0.5) / rows, (i + 0.5) / cols)
			smooth([q[0], q[1], q[2]], [nn[0], nn[1], nn[2]], tint, CLOTH, [sw[0], sw[1], sw[2]])
			smooth([q[0], q[2], q[3]], [nn[0], nn[2], nn[3]], tint, CLOTH, [sw[0], sw[2], sw[3]])

## Another clay's faces moved by at.
func add(o: Clay, at: Transform3D) -> void:
	for i in o.v.size():
		v.append(at * o.v[i])
		n.append((at.basis * o.n[i]).normalized())
	c.append_array(o.c)
	uv.append_array(o.uv)

## The mesh; grounded: its faces darken to its foot (alpha: its share of the sky's light).
func mesh(grounded := true) -> ArrayMesh:
	for i in v.size():
		c[i].a = clampf(0.45 + 0.55 * v[i].z / 0.22, 0.45, 1.0) * clampf(0.6 + 0.4 * v[i].y / 0.1, 0.6, 1.0) if grounded else 1.0
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_TEX_UV] = uv
	# T2480: each corner shared by its triangles drawn once (indexed): the same triangles, half the vertex work
	var st := SurfaceTool.new()
	st.create_from_arrays(arrays)
	st.index()
	return st.commit()
