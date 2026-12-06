class_name Lamp4
extends Light4
## His lamp: a Light4 whose light finds the dust of what lies beside the cut within its reach along w, so he sees the
## next step before it is whole (film/hall/path/rules.py dust).

const DUST := preload("res://materials/lamp_dust.gdshader")
## The cut material's parameters the dust takes, so it is cut as its loft.
const CUT := ["keys", "keyed", "n_verts", "n_stack", "ws", "key_of", "centroid_first", "centroid_last"]
## A span past this each way: the loft is whole at every w (the pack writes 60).
const ALL := 59.0
## A triangle's marks (Lamp4.marks): each edge's level in two bits (edge k faces corner k), and its face a tread.
const EDGE := 1
const NOSING := 2
const TREAD := 64

## Off: no light and no dust.
var on := true
## Other lights that find the dust, at most 4: [where (world), w, reach along w, linear colour times energy].
static var found: Array = []
var _dust: Array[MeshInstance3D] = []
var _spans: Array[Vector2] = []
## What each dust's material was last given.
var _given: Array = []

## How much of a body's dust the light at w finds: 1 in its span, none past reach beside it.
static func dust(span: Vector2, w: float, reach_: float) -> float:
	return clampf(1.0 - maxf(maxf(span.x - w, w - span.y), 0.0) / reach_, 0.0, 1.0)

## The w a body's dust is cut at from the slice at w: the nearest w where it is whole.
static func cut_w(span: Vector2, w: float) -> float:
	return clampf(w, span.x, span.y)

## A flight's up and the way it climbs, from its steps (boxes of 12 triangles in climbing order, each one's middle
## side its rise); [] when the triangles are not such boxes.
static func flight(c: PackedVector3Array, tris: PackedInt32Array) -> Array:
	var n := tris.size() / 36
	if n < 2 or tris.size() % 36 != 0:
		return []
	var first := AABB(c[tris[0]], Vector3.ZERO)
	var last := AABB(c[tris[36 * (n - 1)]], Vector3.ZERO)
	for v in 36:
		first = first.expand(c[tris[v]])
		last = last.expand(c[tris[36 * (n - 1) + v]])
	var d := last.get_center() - first.get_center()
	var axes := [0, 1, 2]
	axes.sort_custom(func(a: int, b: int) -> bool: return first.size[a] < first.size[b])
	if absf(d[axes[1]]) < 1e-6 or absf(d[axes[0]]) < 1e-6:
		return []
	var up := Vector3.ZERO
	up[axes[1]] = signf(d[axes[1]])
	var climb := Vector3.ZERO
	climb[axes[0]] = signf(d[axes[0]])
	return [up, climb]

## Each triangle's marks on the cut c: its edges where its face bends to another (never a flat face's diagonal), a
## flight's nosings (a step's tread meets its riser), its treads.
static func marks(c: PackedVector3Array, tris: PackedInt32Array) -> PackedInt32Array:
	var f := flight(c, tris)
	var nt := tris.size() / 3
	var normal := PackedVector3Array()
	normal.resize(nt)
	var faces := {}
	for t in nt:
		var a := c[tris[3 * t]]
		normal[t] = (c[tris[3 * t + 1]] - a).cross(c[tris[3 * t + 2]] - a).normalized()
		for k in 3:
			var e := _edge(c[tris[3 * t + (k + 1) % 3]], c[tris[3 * t + (k + 2) % 3]])
			if not faces.has(e):
				faces[e] = []
			faces[e].append(t)
	var out := PackedInt32Array()
	out.resize(nt)
	for t in nt:
		var m := TREAD if not f.is_empty() and normal[t].dot(f[0]) > 0.9 else 0
		for k in 3:
			var level := EDGE
			for o in faces[_edge(c[tris[3 * t + (k + 1) % 3]], c[tris[3 * t + (k + 2) % 3]])]:
				if o == t:
					continue
				if normal[t].dot(normal[o]) > 0.99:
					level = 0
				elif not f.is_empty() and maxf(normal[t].dot(f[0]) - normal[o].dot(f[1]), normal[o].dot(f[0]) - normal[t].dot(f[1])) > 1.8:
					level = NOSING
			m |= level << (2 * k)
		out[t] = m
	return out

static func _edge(a: Vector3, b: Vector3) -> String:
	var p := Vector3i((a * 1e4).round())
	var q := Vector3i((b * 1e4).round())
	return "%s%s" % [p, q] if p < q else "%s%s" % [q, p]

## lo's dust over its body (add it beside the body), lit by this lamp; null when lo is whole at every w.
func dust_of(lo: Pack4.Loft, body: Loft4) -> MeshInstance3D:
	if lo.span.x < -ALL and lo.span.y > ALL:
		return null
	var cut: ShaderMaterial = body.mesh.surface_get_material(0)
	var mat := ShaderMaterial.new()
	mat.shader = DUST
	# drawn first, only into depth: the dust shows only what an eye would see of the body
	var hid := ShaderMaterial.new()
	hid.shader = DUST
	hid.set_shader_parameter("hidden", true)
	hid.render_priority = 1
	mat.render_priority = 2
	mat.next_pass = hid
	for k in CUT:
		mat.set_shader_parameter(k, cut.get_shader_parameter(k))
		hid.set_shader_parameter(k, cut.get_shader_parameter(k))
	mat.set_shader_parameter("span", lo.span)
	hid.set_shader_parameter("span", lo.span)
	var m := MeshInstance3D.new()
	m.name = lo.name + "_dust"
	m.mesh = _marked(lo, body.mesh)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	_dust.append(m)
	_spans.append(lo.span)
	_given.append([])
	return m

## The body's mesh with a vertex for every triangle's corner: CUSTOM1 its corner (one-hot) and the triangle's marks,
## CUSTOM2 the triangle's sides (side k faces corner k) and twice its area, at the cut where lo is first whole.
static func _marked(lo: Pack4.Loft, body: Mesh) -> ArrayMesh:
	var c := Loft4.cut(lo, lo.span.x if lo.span.x > -ALL else lo.span.y)
	var mk := marks(c, lo.tris)
	var a := body.surface_get_arrays(0)
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	var pos := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var src := PackedFloat32Array()
	var corner := PackedFloat32Array()
	var sides := PackedFloat32Array()
	for t in lo.tris.size() / 3:
		var p: Array[Vector3] = [c[lo.tris[3 * t]], c[lo.tris[3 * t + 1]], c[lo.tris[3 * t + 2]]]
		var side := [p[1].distance_to(p[2]), p[2].distance_to(p[0]), p[0].distance_to(p[1]), (p[1] - p[0]).cross(p[2] - p[0]).length()]
		for k in 3:
			var i := lo.tris[3 * t + k]
			pos.append(a[Mesh.ARRAY_VERTEX][i])
			uv.append(a[Mesh.ARRAY_TEX_UV][i])
			uv2.append(a[Mesh.ARRAY_TEX_UV2][i])
			src.append_array([a[Mesh.ARRAY_CUSTOM0][2 * i], a[Mesh.ARRAY_CUSTOM0][2 * i + 1]])
			corner.append_array([float(k == 0), float(k == 1), float(k == 2), float(mk[t])])
			sides.append_array(side)
	b[Mesh.ARRAY_VERTEX] = pos
	b[Mesh.ARRAY_TEX_UV] = uv
	b[Mesh.ARRAY_TEX_UV2] = uv2
	b[Mesh.ARRAY_CUSTOM0] = src
	b[Mesh.ARRAY_CUSTOM1] = corner
	b[Mesh.ARRAY_CUSTOM2] = sides
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		| Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	m.custom_aabb = (body as ArrayMesh).custom_aabb
	return m

func _process(delta: float) -> void:
	super(delta)
	var light: Light3D = get_parent()
	light.visible = on
	var c := light.light_color.srgb_to_linear()
	var lit := Vector3(c.r, c.g, c.b) * light.light_energy
	for i in _dust.size():
		var span := _spans[i]
		# only beside the cut: in it the body itself is whole
		var beside := cut_w(span, Loft4.w) != Loft4.w
		var g := dust(span, w, reach) if on and beside else 0.0
		# the dust is drawn once, as the light that finds most of it does; each light by its own share
		var most := g
		var at := PackedVector3Array()
		var by := PackedVector3Array()
		for f in found:
			var s: float = dust(span, f[1], f[2]) if beside else 0.0
			most = maxf(most, s)
			at.append(f[0])
			by.append(f[3] * s)
		_dust[i].visible = most > 0.0
		# its material given only what changed: at rest nothing is
		var now := [lit * g / most, most, light.global_position, at, by] if most > 0.0 else []
		if most > 0.0 and now != _given[i]:
			_given[i] = now
			var mat: ShaderMaterial = _dust[i].material_override
			mat.set_shader_parameter("light", lit * g / most)
			mat.set_shader_parameter("amount", most)
			mat.set_shader_parameter("lamp_at", light.global_position)
			mat.set_shader_parameter("n_found", at.size())
			if not at.is_empty():
				for k in by.size():
					by[k] /= most
				at.resize(4)
				by.resize(4)
				mat.set_shader_parameter("found_at", at)
				mat.set_shader_parameter("found_light", by)
