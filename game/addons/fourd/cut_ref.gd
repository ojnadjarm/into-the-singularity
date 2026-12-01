class_name CutRef
extends RefCounted
## CPU reference of the tet cut: 4D bodies as boundary tets and their exact 3D section by any hyperplane (port of film/slicer.py).

const EPS := 1e-10

## A 4D solid's boundary: points P, tets T (four point indices a tet), an outward hint N a tet.
class Body:
	var P := PackedVector4Array()
	var T := PackedInt32Array()
	var N := PackedVector4Array()

## A 3D slice of 4D space: origin o, in-slice axes E (3), normal n; to3 adds the pivot.
class Slice:
	var o := Vector4.ZERO
	var n := Vector4(0, 0, 0, 1)
	var E: Array[Vector4] = [Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0)]
	var pivot := Vector3.ZERO

	## The slice w = const, turned by angle (rad) from the given space axis into w about the pivot.
	static func make(w := 0.0, angle := 0.0, axis := 0, pivot := Vector3.ZERO) -> Slice:
		var s := Slice.new()
		s.E[axis] = Vector4.ZERO
		s.E[axis][axis] = cos(angle)
		s.E[axis][3] = sin(angle)
		s.n = Vector4.ZERO
		s.n[axis] = -sin(angle)
		s.n[3] = cos(angle)
		s.o = Vector4(pivot.x, pivot.y, pivot.z, w)
		s.pivot = pivot
		return s

	## The slice through o + n * d across the unit normal n, its axes the space axes least along n made orthonormal.
	static func across(n: Vector4, d := 0.0) -> Slice:
		var s := Slice.new()
		var axes := [0, 1, 2, 3]
		axes.sort_custom(func(i, j): return absf(n[i]) < absf(n[j]))
		var vs: Array[Vector4] = [n]
		for i in axes.slice(0, 3):
			var e := Vector4.ZERO
			e[i] = 1.0
			vs.append(e)
		var b := Math4.orthonormalize(vs)
		s.n = b[0]
		s.E = [b[1], b[2], b[3]]
		s.o = n * d
		return s

	func to3(p: Vector4) -> Vector3:
		var r := p - o
		return Vector3(r.dot(E[0]), r.dot(E[1]), r.dot(E[2])) + pivot

## A box as 8 verts V and 12 outward triangles F.
static func box(lo: Vector3, hi: Vector3) -> Dictionary:
	var V := PackedVector3Array()
	for z in 2:
		for y in 2:
			for x in 2:
				V.append(lo + Vector3(x, y, z) * (hi - lo))
	var F := PackedInt32Array([0, 2, 1, 1, 2, 3, 4, 5, 6, 5, 7, 6, 0, 1, 4, 1, 5, 4,
		2, 6, 3, 3, 6, 7, 0, 4, 2, 2, 4, 6, 1, 3, 5, 3, 7, 5])
	return {"V": V, "F": F}

## Loft a 3D mesh along w: keys are its vertices at each w of ws; caps close star-shaped ends.
static func loft(keys: Array, ws: PackedFloat32Array, F: PackedInt32Array, caps := false) -> Body:
	var b := Body.new()
	var n: int = keys[0].size()
	var m := F.size() / 3
	for k in keys.size():
		for p in keys[k]:
			b.P.append(Vector4(p.x, p.y, p.z, ws[k]))
	for k in keys.size() - 1:
		var lo := k * n
		var hi := (k + 1) * n
		var hint := PackedVector4Array()
		var sorted := PackedInt32Array()
		for f in m:
			var nrm := _normal(keys[k], F, f) + _normal(keys[k + 1], F, f)
			hint.append(Vector4(nrm.x, nrm.y, nrm.z, 0.0))
			var s := F.slice(3 * f, 3 * f + 3)
			s.sort()
			sorted.append_array(s)
		for j in 3:
			for f in m:
				var a := sorted[3 * f]
				var bb := sorted[3 * f + 1]
				var c := sorted[3 * f + 2]
				var t: Array = [[a + lo, bb + lo, c + lo, c + hi], [a + lo, bb + lo, bb + hi, c + hi], [a + lo, a + hi, bb + hi, c + hi]][j]
				b.T.append_array(PackedInt32Array(t))
				b.N.append(hint[f])
	if caps:
		for end in [[0, -1.0], [keys.size() - 1, 1.0]]:
			var k: int = end[0]
			var mid := Vector3.ZERO
			for p in keys[k]:
				mid += p
			mid /= n
			var ci := b.P.size()
			b.P.append(Vector4(mid.x, mid.y, mid.z, ws[k]))
			for f in m:
				b.T.append_array(PackedInt32Array([F[3 * f] + k * n, F[3 * f + 1] + k * n, F[3 * f + 2] + k * n, ci]))
				b.N.append(Vector4(0, 0, 0, end[1]))
	return b

static func _normal(V: PackedVector3Array, F: PackedInt32Array, f: int) -> Vector3:
	var a := V[F[3 * f]]
	return (V[F[3 * f + 1]] - a).cross(V[F[3 * f + 2]] - a)

## Cross-section of a body: verts V, triangles F facing outward (one vertex an edge crossed).
static func cut(body: Body, sl: Slice) -> Dictionary:
	var d := PackedFloat64Array()
	for p in body.P:
		d.append((p - sl.o).dot(sl.n))
	var V := PackedVector3Array()
	var F := PackedInt32Array()
	var at := {}
	for j in body.T.size() / 4:
		var pos: Array[int] = []
		var neg: Array[int] = []
		for i in 4:
			(pos if d[body.T[4 * j + i]] >= 0.0 else neg).append(body.T[4 * j + i])
		var c := pos.size()
		if c == 0 or c == 4:
			continue
		var t := pos + neg
		var edges: Array = [[0, 1], [0, 2], [0, 3]] if c == 1 else [[3, 0], [3, 1], [3, 2]] if c == 3 else [[0, 2], [0, 3], [1, 3], [1, 2]]
		var ids: Array[int] = []
		for e in edges:
			var lo := mini(t[e[0]], t[e[1]])
			var hi := maxi(t[e[0]], t[e[1]])
			var key := lo * body.P.size() + hi
			if not at.has(key):
				at[key] = V.size()
				var s := d[lo] / (d[lo] - d[hi])
				V.append(sl.to3(body.P[lo] * (1.0 - s) + body.P[hi] * s))
			ids.append(at[key])
		var nj := body.N[j]
		var hint := Vector3(nj.dot(sl.E[0]), nj.dot(sl.E[1]), nj.dot(sl.E[2]))
		var tris := [[ids[0], ids[1], ids[2]]] if c != 2 else [[ids[0], ids[1], ids[2]], [ids[0], ids[2], ids[3]]]
		for tri in tris:
			var fn := (V[tri[1]] - V[tri[0]]).cross(V[tri[2]] - V[tri[0]])
			if fn.length_squared() <= EPS * EPS:
				continue
			if fn.dot(hint) < 0.0:
				tri.reverse()
			F.append_array(PackedInt32Array(tri))
	return {"V": V, "F": F}

## Signed volume of a closed triangle mesh.
static func volume(V: PackedVector3Array, F: PackedInt32Array) -> float:
	var s := 0.0
	for f in F.size() / 3:
		s += V[F[3 * f]].dot(V[F[3 * f + 1]].cross(V[F[3 * f + 2]]))
	return s / 6.0

## True when, points welded, every edge is shared by exactly two triangles, once each way.
static func closed(V: PackedVector3Array, F: PackedInt32Array, tol := 1e-5) -> bool:
	var weld := {}
	var w := PackedInt32Array()
	for p in V:
		var k := Vector3i((p / tol).round())
		if not weld.has(k):
			weld[k] = weld.size()
		w.append(weld[k])
	var seen := {}
	for f in F.size() / 3:
		var a := w[F[3 * f]]
		var b := w[F[3 * f + 1]]
		var c := w[F[3 * f + 2]]
		if a == b or b == c or c == a:
			continue
		for e in [Vector2i(a, b), Vector2i(b, c), Vector2i(c, a)]:
			if seen.has(e):
				return false
			seen[e] = true
	for e in seen:
		if not seen.has(Vector2i(e.y, e.x)):
			return false
	return true
