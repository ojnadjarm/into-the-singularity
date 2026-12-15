class_name Fortress4
extends Node3D
## The fortress about a room (T2318, film/hall/fortress.py), a stage's child (pack coordinates): the designs of
## res://pack/fortress.glb drawn wherever res://pack/fortress.json places them for the room, each placing on its own w
## (the loft cut's shift); a design's stones and ornament within the placing's near, its masses at any distance.
## FOURD_FORTRESS=off: none.

const PACK := "res://pack/fortress.glb"
const BOOK := "res://pack/fortress.json"
## m past which its masses are not drawn.
const FAR := 420.0
## The soft key on it, whatever the room's own: its strength, its colour (T2630: from the great hole, gold, as the rooms' key).
const SOFT := 6.0
const SOFT_COLOR := Color(1.0, 0.8, 0.58)
## The share of the fill its faces turned away keep.
const FILL_UNDER := 0.45
## T2630: the void's air on it: its colour, m over which it takes most of it, the most it takes.
const HAZE := Color(0.07, 0.09, 0.16)
const HAZE_REACH := Vector2(140.0, 0.8)
const SHADER := preload("res://rooms/fortress.gdshader")
const SHADER_SEAM := preload("res://rooms/fortress_seam.gdshader")

static var on := OS.get_environment("FOURD_FORTRESS") != "off"
static var _book := {}
## {design: [near lofts, far lofts]}, a loft as {mesh, material, span, ends}.
static var _designs := {}

## A design's loft drawn at a placing, its shift its own (an instance parameter).
class Piece extends Loft4:
	## Its design's materials in this fortress, plain and seam, shared by its every placing so they draw as one.
	var looks: Array[ShaderMaterial] = []

	func fit() -> void:
		var s: Variant = get_instance_shader_parameter("shift")
		_shift = s if s != null else 0.0
		plain = holds(Loft4.w)
		# past its span it is not there: no seam's glow a field away
		var at := Loft4.w - _shift
		visible = Twist4.bent or (at > ends.x and at < ends.y)
		if looks.size() == 2:
			set_surface_override_material(0, looks[0 if plain else 1])

## The placings of a room's id ("chamber", "hall" or a hub room's).
static func placings(id: String) -> Array:
	_read()
	return _book.get("rooms", {}).get(id, [])

static func _static_init() -> void:
	Loft4.pair(SHADER, SHADER_SEAM)

static func _read() -> void:
	if not _book.is_empty() or not FileAccess.file_exists(BOOK):
		return
	_book = JSON.parse_string(FileAccess.get_file_as_string(BOOK))
	for lo in Pack4.read(PACK).lofts:
		var body := Loft4.new()
		body.build(lo)
		var at := lo.name.rfind("_", lo.name.rfind("_") - 1)
		var lod := int(lo.name.substr(at + 1, 1))
		var design: String = lo.name.left(at)
		if not _designs.has(design):
			_designs[design] = [[], []]
		_designs[design][lod].append({"mesh": body.mesh, "material": lo.material, "span": body.span, "ends": body.ends})
		body.free()

## A design's loft's materials in this fortress (its room's look): {design loft: [plain, seam]}.
var _looks := {}

func _init(id := "") -> void:
	name = "Fortress4"
	if not on:
		return
	for p: Dictionary in placings(id):
		var b: Array = p.basis
		var t := Transform3D(Basis(Vector3(b[0][0], b[1][0], b[2][0]), Vector3(b[0][1], b[1][1], b[2][1]), Vector3(b[0][2], b[1][2], b[2][2])),
			Vector3(p.at[0], p.at[1], p.at[2]))
		for lod in 2:
			if lod == 0 and p.near <= 0.0:
				continue
			for d: Dictionary in _designs[p.design][lod]:
				add_child(_piece(d, t, p.w, p.near if lod == 0 else FAR))

func _piece(d: Dictionary, t: Transform3D, w: float, far: float) -> Piece:
	var n := Piece.new()
	n.mesh = d.mesh
	n.span = d.span
	n.ends = d.ends
	if not _looks.has(d):
		Look4.dress(n, d.material)
		var mat: ShaderMaterial = d.mesh.surface_get_material(0).duplicate()
		# out in the void no room's fog, pool or key: the sky's light on it, so its masses read against the dark (in either look)
		mat.shader = SHADER
		mat.set_shader_parameter("soft_light", SOFT if Look4.rendered else SOFT * 0.3)  # painted: no stone map, so dimmer
		mat.set_shader_parameter("soft", SOFT_COLOR)
		var h := Void4.holes()[0]
		mat.set_shader_parameter("soft_from", Vector3(h.x, h.y, h.z).normalized())
		mat.set_shader_parameter("void_haze", HAZE)
		mat.set_shader_parameter("void_reach", HAZE_REACH if Look4.rendered else Vector2(140.0, 0.0))
		mat.set_shader_parameter("fill_under", FILL_UNDER)
		mat.set_shader_parameter("pool_under", 1.0)
		var seam: ShaderMaterial = mat.duplicate()
		seam.shader = SHADER_SEAM
		_looks[d] = [mat, seam]
	else:
		n.layers = 1 | Look4.LAYER.get(d.material, 0)
	n.remove_meta("look")
	n.looks.assign(_looks[d])
	n.set_surface_override_material(0, _looks[d][0])
	n.transform = t
	n.set_instance_shader_parameter("shift", w)
	n.visibility_range_end = far
	n.visibility_range_end_margin = Loft4.FADE
	n.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n
