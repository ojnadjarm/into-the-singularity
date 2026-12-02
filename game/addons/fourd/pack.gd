class_name Pack4
extends RefCounted
## 4D bodies read from a pack (a glb written by film/hall/export.py; format in film/hall/pack.py).

const GLB := 0x46546C67
const FLOAT := 5126
## Pack coordinates are z up: (x, y, z) to Godot's (x, z, -y).
const TO_GODOT := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))

## A mesh with keys along w: a cut at w mixes keys k and k+1 about ws[k] <= w <= ws[k+1].
class Loft:
	var name: String
	var material: String
	var drawn: bool
	var ws: PackedFloat32Array
	## Where it exists; it holds its end keys out to there.
	var span: Vector2
	## w past the span over which it shrinks to its centre; 0: square ends.
	var taper: float
	## Key 0 as it is, later keys as displacements from it (glTF morph targets).
	var keys: Array[PackedVector3Array] = []
	var uv: PackedVector2Array
	## x: the paint anchor's third axis, y: tone.
	var uv2: PackedVector2Array
	var part: PackedFloat32Array
	## The lamps' light baked at each vertex (their light's vector, their mean energy), or empty; lamp: their colour.
	var light: PackedVector4Array
	var lamp: Color
	## m from the camera to its box's centre past which it is not drawn; 0: at any distance.
	var far := 0.0
	## Extra cut vertices, two ints each: a vertex of key k, a vertex of key k+1.
	var pairs: PackedInt32Array
	## The cut's triangles over the vertices, then the pairs.
	var tris: PackedInt32Array

## A body of tetrahedra, cut by any slice.
class Tet:
	var name: String
	var material: String
	var drawn: bool
	var points: PackedVector3Array
	var w: PackedFloat32Array
	var uv: PackedVector2Array
	var uv2: PackedVector2Array
	var part: PackedFloat32Array
	## Four point indices a tet.
	var tets: PackedInt32Array
	## Each tet's outward direction.
	var hints: PackedVector4Array

var lofts: Array[Loft] = []
var tets: Array[Tet] = []

var _gltf: Dictionary
var _bin: PackedByteArray

## The pack at path, or null when it is not a pack.
static func read(path: String) -> Pack4:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() < 20 or bytes.decode_u32(0) != GLB:
		push_error("Pack4: not a glb: %s" % path)
		return null
	var p := Pack4.new()
	var n := bytes.decode_u32(12)
	p._gltf = JSON.parse_string(bytes.slice(20, 20 + n).get_string_from_utf8())
	p._bin = bytes.slice(20 + n + 8)
	for m in p._gltf.meshes:
		var e: Dictionary = m.extras.fourd
		var a: Dictionary = m.primitives[0].attributes
		if e.kind == "tet":
			p.tets.append(p._tet(m, e, a))
		else:
			p.lofts.append(p._loft(m, e, a))
	return p

## The first loft named so, or null.
func loft(name: String) -> Loft:
	for lo in lofts:
		if lo.name == name:
			return lo
	return null

func _loft(m: Dictionary, e: Dictionary, a: Dictionary) -> Loft:
	var lo := Loft.new()
	lo.name = m.name
	lo.material = e.material
	lo.drawn = e.drawn
	lo.ws = PackedFloat32Array(e.ws)
	lo.span = Vector2(e.span[0], e.span[1])
	lo.taper = e.taper
	lo.keys.append(_typed(a.POSITION, TYPE_PACKED_VECTOR3_ARRAY))
	for t in m.primitives[0].get("targets", []):
		lo.keys.append(_typed(t.POSITION, TYPE_PACKED_VECTOR3_ARRAY))
	lo.uv = _typed(a.TEXCOORD_0, TYPE_PACKED_VECTOR2_ARRAY)
	lo.uv2 = _typed(a.TEXCOORD_1, TYPE_PACKED_VECTOR2_ARRAY)
	lo.part = _bytes(a._PART).to_float32_array()
	if a.has("_LIGHT"):
		lo.light = _typed(a._LIGHT, TYPE_PACKED_VECTOR4_ARRAY)
		lo.lamp = Color(e.lamp[0], e.lamp[1], e.lamp[2])
	lo.far = e.get("far", 0.0)
	if e.cut.pairs != null:
		lo.pairs = _bytes(e.cut.pairs).to_int32_array()
	lo.tris = _bytes(e.cut.tris).to_int32_array()
	return lo

func _tet(m: Dictionary, e: Dictionary, a: Dictionary) -> Tet:
	var t := Tet.new()
	t.name = m.name
	t.material = e.material
	t.drawn = e.drawn
	t.points = _typed(a.POSITION, TYPE_PACKED_VECTOR3_ARRAY)
	t.w = _bytes(a._W).to_float32_array()
	t.uv = _typed(a.TEXCOORD_0, TYPE_PACKED_VECTOR2_ARRAY)
	t.uv2 = _typed(a.TEXCOORD_1, TYPE_PACKED_VECTOR2_ARRAY)
	t.part = _bytes(a._PART).to_float32_array()
	t.tets = _bytes(e.tets).to_int32_array()
	t.hints = _typed(e.hints, TYPE_PACKED_VECTOR4_ARRAY)
	return t

## An accessor's raw bytes (4-byte components, tightly packed).
func _bytes(i: int) -> PackedByteArray:
	var acc: Dictionary = _gltf.accessors[i]
	var view: Dictionary = _gltf.bufferViews[int(acc.bufferView)]
	var at := int(view.byteOffset) + int(acc.get("byteOffset", 0))
	var comps: int = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[acc.type]
	return _bin.slice(at, at + int(acc.count) * comps * 4)

## A float accessor as a packed vector array, in one copy: its bytes behind a Variant header.
func _typed(i: int, type: int) -> Variant:
	assert(int(_gltf.accessors[i].componentType) == FLOAT)
	var head := PackedByteArray()
	head.resize(8)
	head.encode_u32(0, type)
	head.encode_u32(4, int(_gltf.accessors[i].count))
	head.append_array(_bytes(i))
	return bytes_to_var(head)
