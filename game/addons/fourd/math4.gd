class_name Math4
extends RefCounted
## 4D maths on Vector4: plane rotations, Gram-Schmidt, slice radius and signed distances.

## Rotate x by phi in the plane of orthonormal u, v (u turns toward v).
static func rotate_plane(x: Vector4, u: Vector4, v: Vector4, phi: float) -> Vector4:
	var xu := x.dot(u)
	var xv := x.dot(v)
	var c := cos(phi) - 1.0
	var s := sin(phi)
	return x + u * (c * xu - s * xv) + v * (c * xv + s * xu)

## Gram-Schmidt: the vectors made orthonormal, the first keeping its direction.
static func orthonormalize(vs: Array[Vector4]) -> Array[Vector4]:
	var out: Array[Vector4] = []
	for v in vs:
		for o in out:
			v -= o * v.dot(o)
		out.append(v.normalized())
	return out

## Radius of the ball a hypersphere of radius r shows in a slice at distance d from its centre.
static func slice_radius(r: float, d: float) -> float:
	return 0.0 if absf(d) >= r else sqrt(r * r - d * d)

static func sd_sphere(p: Vector4, r: float) -> float:
	return p.length() - r

static func sd_box(p: Vector4, h: Vector4) -> float:
	var q := p.abs() - h
	return q.max(Vector4.ZERO).length() + minf(q[q.max_axis_index()], 0.0)

## A hollow xyz box (wall thickness 2t) extruded over |w| < hw: sealed in 3D, open along w.
static func sd_vault(p: Vector4, h: Vector3, t: float, hw: float) -> float:
	var shell := absf(sd_box(Vector4(p.x, p.y, p.z, 0.0), Vector4(h.x, h.y, h.z, 1e9))) - t
	return maxf(shell, absf(p.w) - hw)

## Determinant of four rows: nonzero when four constraints pin a single point.
static func det4(m: Array[Vector4]) -> float:
	return Projection(m[0], m[1], m[2], m[3]).determinant()
