class_name Loft4
extends MeshInstance3D
## A loft (Pack4.Loft) cut on the GPU at the one global slice w (loft_cut.gdshader); cut() is its CPU twin.

const SHADER := preload("res://addons/fourd/loft_cut.gdshader")
const ROW := 4096
const MAX_STACK := 9
## m over which a loft with a far fades out past it (film/hall/export.py's FADE).
const FADE := 2.0
## The render layer of a loft with the lamps' light baked in: it leaves layer 1, the only one the rig's lamps light.
const BAKED := 1 << 18
const TINT := {"stone": Color(0.58, 0.6, 0.64), "step": Color(0.7, 0.64, 0.52), "iron": Color(0.32, 0.32, 0.36),
	"root": Color(0.55, 0.38, 0.22), "cloak": Color(0.42, 0.36, 0.5), "wood": Color(0.55, 0.38, 0.2),
	"dark": Color(0.1, 0.1, 0.12), "sky": Color(0.9, 0.8, 0.6)}

## The w every loft is cut at.
static var w := 0.0
## Its loft's span along w.
var span := Vector2(-INF, INF)
## The ws its cut walks from first to last, and whether the cut is one shape between them (one key, no taper).
var ends := Vector2(-INF, INF)
var still := true
## Its lamps' light is baked in (Pack4.Loft.light).
var baked := false
## The lofts in the tree whose cut can change with w: the rest are one shape at every w.
static var changing: Array[Loft4] = []

## Every loft is cut at w from now on.
static func slice_at(w_: float) -> void:
	w = w_
	RenderingServer.global_shader_parameter_set("slice_w", w_)

func _enter_tree() -> void:
	if baked:
		layers = layers & ~1 | BAKED
	if not still or ends.x > -Lamp4.ALL or ends.y < Lamp4.ALL:
		changing.append(self)

func _exit_tree() -> void:
	changing.erase(self)

## Its cut differs somewhere between slices a and b (a <= b), its body's shift taken off.
func changes(a: float, b: float) -> bool:
	var s: Variant = get_instance_shader_parameter("shift")
	if s != null:
		a -= s
		b -= s
	if still:
		return (a < ends.x) != (b < ends.x) or (a > ends.y) != (b > ends.y)
	return b >= ends.x and a <= ends.y

## The ws the cut walks and the key at each (-1, -2: the first, last key's centroid): held out to the span, tapered past it.
static func stack(lo: Pack4.Loft) -> Dictionary:
	var ws := lo.ws.duplicate()
	var key := PackedInt32Array(range(ws.size()))
	if lo.span.x < ws[0]:
		ws.insert(0, lo.span.x)
		key.insert(0, 0)
	if lo.span.y > ws[-1]:
		ws.append(lo.span.y)
		key.append(key[-1])
	if lo.taper > 0.0:
		ws.insert(0, ws[0] - lo.taper)
		key.insert(0, -1)
		ws.append(ws[-1] + lo.taper)
		key.append(-2)
	return {"ws": ws, "key": key}

## Key k's absolute positions (the pack keeps later keys as displacements from key 0).
static func key(lo: Pack4.Loft, k: int) -> PackedVector3Array:
	if k == 0:
		return lo.keys[0]
	if k < 0:
		var c := centroid(lo, 0 if k == -1 else lo.keys.size() - 1)
		var out := PackedVector3Array()
		out.resize(lo.keys[0].size())
		out.fill(c)
		return out
	var out := lo.keys[k].duplicate()
	for i in out.size():
		out[i] += lo.keys[0][i]
	return out

static func centroid(lo: Pack4.Loft, k: int) -> Vector3:
	var s := Vector3.ZERO
	for p in key(lo, k):
		s += p
	return s / lo.keys[0].size()

## Each cut vertex's two sources: (i, i) for a vertex, (a, b) for a pair.
static func sources(lo: Pack4.Loft) -> PackedInt32Array:
	var n := lo.keys[0].size()
	var src := PackedInt32Array(range(n))
	for j in lo.pairs.size() / 2:
		src.append(lo.pairs[2 * j])
	return src

## The cut at w on the CPU: the vertices tris index (none past the span), as film/hall/pack.py's cut.
static func cut(lo: Pack4.Loft, w: float) -> PackedVector3Array:
	var s := stack(lo)
	var ws: PackedFloat32Array = s.ws
	if w < ws[0] or w > ws[-1]:
		return PackedVector3Array()
	var k := clampi(ws.bsearch(w, false) - 1, 0, ws.size() - 2)
	var t := (w - ws[k]) / (ws[k + 1] - ws[k])
	var a := key(lo, s.key[k])
	var b := key(lo, s.key[k + 1])
	var n := a.size()
	var out := PackedVector3Array()
	out.resize(n + lo.pairs.size() / 2)
	for i in n:
		out[i] = a[i].lerp(b[i], t)
	for j in lo.pairs.size() / 2:
		out[n + j] = a[lo.pairs[2 * j]].lerp(b[lo.pairs[2 * j + 1]], t)
	return out

## The mesh and material for lo.
func build(lo: Pack4.Loft) -> void:
	name = lo.name
	span = lo.span
	var s := stack(lo)
	ends = Vector2(s.ws[0], s.ws[-1])
	still = lo.keys.size() == 1 and lo.taper <= 0.0
	baked = not lo.light.is_empty()
	if lo.far > 0.0:
		visibility_range_end = lo.far
		visibility_range_end_margin = FADE
		visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	assert(s.ws.size() <= MAX_STACK, "Loft4: %s holds more than %d ws" % [lo.name, MAX_STACK])
	var n := lo.keys[0].size()
	var src := sources(lo)
	var ab := PackedFloat32Array()
	ab.resize(src.size() * 2)
	var pos := PackedVector3Array()
	pos.resize(src.size())
	var uv := PackedVector2Array()
	uv.resize(src.size())
	var uv2 := PackedVector2Array()
	uv2.resize(src.size())
	var part := PackedFloat32Array()
	part.resize(src.size())
	var light := PackedFloat32Array()
	if baked:
		light.resize(src.size() * 4)
	# a part's anchor from near 0, for the paint's float precision: the pack's run into the tens of thousands
	var base := {}
	for v in src.size():
		var a := src[v]
		ab[2 * v] = a
		ab[2 * v + 1] = v if v < n else lo.pairs[2 * (v - n) + 1]
		pos[v] = lo.keys[0][a]
		var p := lo.part[a]
		if not base.has(p):
			base[p] = (lo.uv[a] / 64.0).floor() * 64.0
		uv[v] = lo.uv[a] - base[p]
		part[v] = fmod(p, 4096.0)
		uv2[v] = lo.uv2[a]
		if baked:
			var l := lo.light[a]
			light[4 * v] = l.x
			light[4 * v + 1] = l.y
			light[4 * v + 2] = l.z
			light[4 * v + 3] = l.w
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_CUSTOM0] = ab
	arrays[Mesh.ARRAY_CUSTOM1] = part
	arrays[Mesh.ARRAY_INDEX] = lo.tris
	var format := Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	if baked:
		arrays[Mesh.ARRAY_CUSTOM2] = light
		format |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, format)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	var box := AABB(lo.keys[0][0], Vector3.ZERO)
	var keyed := lo.keys.size() > 1
	var texels := PackedFloat32Array()
	if keyed:
		texels.resize(ceili(lo.keys.size() * n / float(ROW)) * ROW * 4)
	for k in lo.keys.size():
		var ps := key(lo, k)
		for i in n:
			box = box.expand(ps[i])
			if keyed:
				var t := (k * n + i) * 4
				texels[t] = ps[i].x
				texels[t + 1] = ps[i].y
				texels[t + 2] = ps[i].z
	if keyed:
		var img := Image.create_from_data(ROW, texels.size() / 4 / ROW, false, Image.FORMAT_RGBAF, texels.to_byte_array())
		mat.set_shader_parameter("keys", ImageTexture.create_from_image(img))
	am.custom_aabb = box
	var ws: PackedFloat32Array = s.ws.duplicate()
	var ko: PackedInt32Array = s.key.duplicate()
	ws.resize(MAX_STACK)
	ko.resize(MAX_STACK)
	mat.set_shader_parameter("keyed", keyed)
	mat.set_shader_parameter("n_verts", n)
	mat.set_shader_parameter("n_stack", s.ws.size())
	mat.set_shader_parameter("ws", ws)
	mat.set_shader_parameter("key_of", ko)
	mat.set_shader_parameter("centroid_first", centroid(lo, 0) if lo.taper > 0.0 else Vector3.ZERO)
	mat.set_shader_parameter("centroid_last", centroid(lo, lo.keys.size() - 1) if lo.taper > 0.0 else Vector3.ZERO)
	mat.set_shader_parameter("tint", TINT.get(lo.material, Color(0.6, 0.6, 0.6)))
	mat.set_shader_parameter("baked", baked)
	mat.set_shader_parameter("lamp", Vector3(lo.lamp.r, lo.lamp.g, lo.lamp.b))
	am.surface_set_material(0, mat)
	mesh = am
