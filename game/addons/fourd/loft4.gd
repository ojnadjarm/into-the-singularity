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

## Marks a material's lofts carry (loft_lit's marks.gdshaderinc): joints along its faces' edges, or its thin parts as rods.
const JOINTS := 1
const RODS := 2
const MARKED := {"stone": JOINTS, "step": JOINTS, "iron": RODS}
## Two faces meet at a drawn edge past this cosine (40 degrees: a bevel's 35 is no edge, a block's corner is).
const CREASE := 0.766
## m from its axis under which a part is a rod.
const ROD := 0.04
## Lofts built from now on carry their marks (false: the bench's cost line).
static var marks := true

## The w every loft is cut at.
static var w := 0.0
## The w last given the GPU and walked.
static var _given := NAN
## Its loft's span along w.
var span := Vector2(-INF, INF)
## The ws its cut walks from first to last, and whether the cut is one shape between them (one key, no taper).
var ends := Vector2(-INF, INF)
var still := true
## Its lamps' light is baked in (Pack4.Loft.light).
var baked := false
## The lofts in the tree whose cut can change with w: the rest are one shape at every w.
static var changing: Array[Loft4] = []
## T2292: each loft shader drawn without the seam's discard and its twin with it (pair): a shader that may discard has
## the depth pass run its whole fragment, so a loft takes the twin only while the slice may be past its ends (fit).
static var _seam := {}
static var _plain := {}
## Every loft in the tree.
static var _drawn := {}
## w kept clear of its ends for the plain shader: the GPU cuts in 32-bit floats.
const EDGE_W := 1e-4
## It is drawn by the plain shader; the shift it was fitted at.
var plain := false
var _shift := 0.0
## w past its ends over which a seam holds its end shape (seam.gdshaderinc's SEAM_REACH): beyond, its cut is empty.
const REACH := 0.29
## Its cut at the slice is empty (level, past its ends and a seam's reach): its instance is not drawn, its children are.
var gone := false

## Every loft is cut at w from now on.
static func slice_at(w_: float) -> void:
	# a loft's fit changes with the slice, its shift (Body4) or a bend (refit), each fitting it itself
	if w_ == _given and w_ == w:
		return
	_given = w_
	w = w_
	RenderingServer.global_shader_parameter_set("slice_w", w_)
	for l in changing:
		if l.holds(w_) != l.plain or l.past(w_) != l.gone:
			l.fit()

## seam is plain's twin with the seam's discard.
static func pair(plain_: Shader, seam: Shader) -> void:
	_seam[plain_] = seam
	_plain[seam] = plain_

## Every loft fitted again (the slice bent or level now).
static func refit() -> void:
	for l: Loft4 in _drawn:
		l.fit()

## The slice at w cuts it level and inside its ends: the seam's discard cannot fire.
func holds(at: float) -> bool:
	return not Twist4.bent and at - _shift > ends.x + EDGE_W and at - _shift < ends.y - EDGE_W

## The slice at w is level and past its ends by more than a seam's reach.
func past(at: float) -> bool:
	return not Twist4.bent and (at - _shift < ends.x - REACH - EDGE_W or at - _shift > ends.y + REACH + EDGE_W)

## Its shader the plain one while the slice holds it, else the twin with the seam's discard; not drawn while gone.
func fit() -> void:
	var s: Variant = get_instance_shader_parameter("shift")
	_shift = s if s != null else 0.0
	plain = holds(w)
	if past(w) != gone:
		gone = not gone
		RenderingServer.instance_set_visible(get_instance(), is_visible_in_tree() and not gone)
	var mat := mesh.surface_get_material(0) as ShaderMaterial if mesh else null
	if mat == null:
		return
	var p: Shader = _plain.get(mat.shader, mat.shader)
	if _seam.has(p):
		mat.shader = p if plain else _seam[p]

func _enter_tree() -> void:
	if baked:
		layers = layers & ~1 | BAKED
	if not still or ends.x > -Lamp4.ALL or ends.y < Lamp4.ALL:
		changing.append(self)
	_drawn[self] = true
	fit()

func _notification(what: int) -> void:
	# Godot shows the instance again as the tree's visibility changes
	if gone and (what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_WORLD):
		RenderingServer.instance_set_visible(get_instance(), false)

func _exit_tree() -> void:
	changing.erase(self)
	_drawn.erase(self)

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
		# under a texel of a rig light's shadow: drawn, never cast
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	var drawn: int = MARKED.get(lo.material, 0) if marks else 0
	# joints on a still loft only: their planes lie in key 0
	drawn = 0 if drawn == JOINTS and not still else drawn
	var planes: ImageTexture
	if drawn == JOINTS:
		planes = _edges(arrays, lo.tris)
	elif drawn == RODS:
		drawn = RODS if _rods(arrays) else 0
	if drawn == RODS:
		format |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT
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
	mat.set_shader_parameter("marked", drawn)
	mat.set_shader_parameter("box_at", box.position)
	mat.set_shader_parameter("box_size", box.size)
	if planes:
		mat.set_shader_parameter("joint_planes", planes)
	am.surface_set_material(0, mat)
	mesh = am

## Two of each triangle's barycentrics as planes over its corners' places, those of two edges drawn (a crease past
## CREASE, or no triangle beyond; a plane of 1 for none), never a diagonal inside a face: texels 2i, 2i + 1 of the
## texture returned, i its first (provoking) corner; a triangle whose corners are all some other's first gets its own
## copy of one. The vertex stream keeps its size: every pass reads it.
static func _edges(arrays: Array, tris: PackedInt32Array) -> ImageTexture:
	var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var nt := tris.size() / 3
	var normal := PackedVector3Array()
	normal.resize(nt)
	for t in nt:
		var a := pos[tris[3 * t]]
		normal[t] = (pos[tris[3 * t + 1]] - a).cross(pos[tris[3 * t + 2]] - a).normalized()
	# per corner: 1 where the edge opposite it is drawn
	var draw := PackedByteArray()
	draw.resize(3 * nt)
	draw.fill(1)
	var seen := {}
	var n := pos.size()
	for c in 3 * nt:
		var t := c / 3
		var i := tris[3 * t + (c + 1) % 3]
		var j := tris[3 * t + (c + 2) % 3]
		var k := mini(i, j) * n + maxi(i, j)
		var o: int = seen.get(k, -1)
		if o < 0:
			seen[k] = c
		elif o < 3 * nt:
			var flat := normal[t].dot(normal[o / 3]) > CREASE
			draw[c] = 0 if flat else 1
			draw[o] = 0 if flat else 1
			seen[k] = 3 * nt
	var ab: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
	var part: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM1]
	var light: Variant = arrays[Mesh.ARRAY_CUSTOM2]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var out := tris.duplicate()
	var first := PackedByteArray()
	first.resize(n)
	var planes := PackedFloat32Array()
	for t in nt:
		var k := 0
		while k < 3 and first[out[3 * t + k]]:
			k += 1
		var corner: Array[int] = [out[3 * t + k % 3], out[3 * t + (k + 1) % 3], out[3 * t + (k + 2) % 3]]
		var bits := draw[3 * t + k % 3] | draw[3 * t + (k + 1) % 3] << 1 | draw[3 * t + (k + 2) % 3] << 2
		if k == 3:
			var v: int = corner[0]
			corner[0] = pos.size()
			pos.append(pos[v])
			uv.append(uv[v])
			uv2.append(uv2[v])
			ab.append_array([ab[2 * v], ab[2 * v + 1]])
			part.append(part[v])
			if light != null:
				light.append_array([light[4 * v], light[4 * v + 1], light[4 * v + 2], light[4 * v + 3]])
			first.append(0)
		first[corner[0]] = 1
		for e in 3:
			out[3 * t + e] = corner[e]
		var p3 := [pos[corner[0]], pos[corner[1]], pos[corner[2]]]
		var nn: Vector3 = (p3[1] - p3[0]).cross(p3[2] - p3[0])
		var q := nn.length_squared()
		var two := [0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0]
		var at := 0
		for x in 3:
			if at < 2 and bits & (1 << x) and q > 0.0:
				# b_x: 0 on the edge opposite corner x, 1 at x
				var y: Vector3 = p3[(x + 1) % 3]
				var g: Vector3 = nn.cross(p3[(x + 2) % 3] - y) / q
				two[4 * at] = g.x
				two[4 * at + 1] = g.y
				two[4 * at + 2] = g.z
				two[4 * at + 3] = -g.dot(y)
				at += 1
		planes.append(corner[0])
		planes.append_array(two)
	var texels := PackedFloat32Array()
	texels.resize(ceili(2.0 * pos.size() / ROW) * ROW * 4)
	for t in nt:
		var v := int(planes[9 * t])
		for e in 8:
			texels[8 * v + e] = planes[9 * t + 1 + e]
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_CUSTOM0] = ab
	arrays[Mesh.ARRAY_CUSTOM1] = part
	arrays[Mesh.ARRAY_CUSTOM2] = light
	arrays[Mesh.ARRAY_INDEX] = out
	return ImageTexture.create_from_image(Image.create_from_data(ROW, texels.size() / 4 / ROW, false, Image.FORMAT_RGBAF, texels.to_byte_array()))

## A thin part (a rod, a chain, a cage's bar: under ROD m from its own axis) holds in CUSTOM3 each vertex's offset
## from its axis and 1, so the cut can draw it no thinner than a pixel and a half; false when the loft has none.
static func _rods(arrays: Array) -> bool:
	var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var part: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM1]
	var of := {}
	for v in pos.size():
		if not of.has(part[v]):
			of[part[v]] = []
		of[part[v]].append(v)
	var off := PackedFloat32Array()
	off.resize(4 * pos.size())
	var any := false
	for vs: Array in of.values():
		var c := Vector3.ZERO
		for v in vs:
			c += pos[v]
		c /= vs.size()
		# the axis: from the vertex farthest from the centre to the one farthest from it
		var a := c
		for v in vs:
			a = pos[v] if pos[v].distance_squared_to(c) > a.distance_squared_to(c) else a
		var b := a
		for v in vs:
			b = pos[v] if pos[v].distance_squared_to(a) > b.distance_squared_to(a) else b
		# then from the mean of its half about a to the mean of the half about b
		var ends := [Vector3.ZERO, Vector3.ZERO]
		var count := [0, 0]
		for v in vs:
			var e := int((pos[v] - c).dot(b - a) > 0.0)
			ends[e] += pos[v]
			count[e] += 1
		var d := (b - a).normalized()
		if count[0] and count[1]:
			d = (ends[1] / count[1] - ends[0] / count[0]).normalized()
		var r := PackedVector3Array()
		var thin := true
		for v in vs:
			var p := pos[v] - c
			r.append(p - d * p.dot(d))
			thin = thin and r[-1].length() < ROD
		if not thin:
			continue
		any = true
		for i in vs.size():
			off[4 * vs[i]] = r[i].x
			off[4 * vs[i] + 1] = r[i].y
			off[4 * vs[i] + 2] = r[i].z
			off[4 * vs[i] + 3] = 1.0
	if any:
		arrays[Mesh.ARRAY_CUSTOM3] = off
	return any
