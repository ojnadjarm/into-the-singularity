class_name AnaLight
extends Node
## T2309, T2313: a light through an opening as a 4D beam from its spot along its way, at its Light4's w: a mouth MOUTH
## m in radius and MOUTH_W of its reach along w, spread by TAN across and to its reach along w at its floor; the slice cuts
## it whole near its w and in a bell begun below the light past the mouth along w (cone.glslinc, an AirPass term); its
## spot's angle the cut's on its floor (none when the bell ends above it); it bows toward the great hole, its ends kept;
## the boxes near its beam shade it as far shadows do (within its reach along w); motes in it. Under its SpotLight3D,
## beside its Light4.

const MOTES := preload("res://atmos/ana_motes.gdshader")
## tan of its spread across, its mouth's radius (m) and its mouth's half along w by its reach (the seal: whole from
## its oculus at w -0.24..2.64, narrow at its oculus at w 0 widening down).
const TAN := 0.2
const MOUTH := 0.6
const MOUTH_W := 0.8
## Its light in the air by the root of its light's energy and gain along w, and the mood's beam (a dim shaft still reads).
const POWER := 0.12
## The air lit about it by its scatter, by its light in the air at its skin (strongest at its mouth).
const AURA := 0.6
## How much wider than it its aura reaches (cone.glslinc's AURA).
const AURA_WIDE := 1.35
## The most boxes that shade it, and how many motes it holds.
const BOXES := 24
const MOTE_N := 260
const MOTE_GAIN := 1.6
## Bent beams: its bow toward the great hole at the walk's end (m off its axis halfway down by its length), and the
## share of it at its start.
const BOW := 0.12
const LEAN_START := 0.45

var term := AirTerm.new()
## m along its way to its floor.
var length := 6.0
## How far it bows toward the great hole (Fall4).
var lean := Vector3.ZERO
var _spot: SpotLight3D
var _l4: Light4
var _bodies: Array[Loft4] = []
var _motes: MultiMeshInstance3D
var _seen := NAN
## Its way as hung.
var _way := Vector3.DOWN

## The ana-light of spot (its Light4 its first child), length m to its floor; the spot lights no haze from now on.
static func at(spot: SpotLight3D, length_: float) -> AnaLight:
	var a := AnaLight.new()
	a.length = length_
	spot.light_volumetric_fog_energy = 0.0
	spot.add_child(a)
	return a

func _ready() -> void:
	_spot = get_parent()
	_l4 = _spot.get_child(0)
	_way = -_spot.global_basis.z.normalized()
	term.kind = AirTerm.CONE
	_motes = _make_motes()
	# under a plain Node it stands in the world: where its light is, shown when its spot is hidden
	_motes.transform = _spot.global_transform
	add_child(_motes)
	AirPass.add(term)

func _exit_tree() -> void:
	AirPass.drop(term)

func _process(_delta: float) -> void:
	if _bodies.is_empty() and is_nan(_seen):
		_gather()
	var apex := _spot.global_position
	var way := _way
	var bent := bend()
	if bent != lean:
		lean = bent
		_seen = NAN
	var dw := _l4.w - Loft4.w
	var c := _spot.light_color.srgb_to_linear()
	var e := sqrt(_l4.energy * Light4.gain(dw, _l4.reach)) * POWER * float(Look4.mood.get("beam", 1.0))
	var boxes := PackedFloat32Array()
	for b in _bodies:
		if not is_instance_valid(b) or not b.is_visible_in_tree():
			continue
		var box := b.global_transform * b.get_aabb()
		var s: Variant = b.get_instance_shader_parameter("shift")
		var shift: float = s if s != null else 0.0
		# out of its reach along w, or under its floor: it shades nothing
		var off := maxf(maxf(b.span.x + shift - Loft4.w, Loft4.w - b.span.y - shift), 0.0)
		if off > _l4.reach or _below(box, apex, way):
			continue
		boxes.append_array([box.position.x, box.position.y, box.position.z, clampf(b.span.x + shift, -1e4, 1e4),
			box.end.x, box.end.y, box.end.z, clampf(b.span.y + shift, -1e4, 1e4)])
	term.boxes = boxes
	term.vecs = PackedFloat32Array([apex.x, apex.y, apex.z, AirTerm.CONE, way.x, way.y, way.z, TAN,
		c.r * e, c.g * e, c.b * e, dw, lean.x, lean.y, lean.z, length,
		0.0, term.boxes.size() / 8, _l4.reach, Loft4.w, MOUTH, mouth_w(), spread_w(), AURA])
	var r := AURA_WIDE * (MOUTH + length * TAN) + lean.length() * length * length / 4.0
	term.bounds = AABB(apex, Vector3.ZERO).expand(apex + way * length).grow(r)
	if Loft4.w != _seen:
		_seen = Loft4.w
		_fit(dw)

## Its bow toward the great hole now (m off its axis at h: h (length - h) by it): the hole's way off its own, BOW by the
## walk's depth.
func bend() -> Vector3:
	if Fall4.now.is_empty():
		return Vector3.ZERO
	var f := Vector3(Fall4.now[0].x, Fall4.now[0].y, Fall4.now[0].z).normalized()
	return (f - _way * f.dot(_way)) * 4.0 * BOW / length * lerpf(LEAN_START, 1.0, Fall4.depth)

## Its mouth's half along w, and how much wider along w it gets per m down (its reach at its floor).
func mouth_w() -> float:
	return MOUTH_W * _l4.reach

func spread_w() -> float:
	return (1.0 - MOUTH_W) * _l4.reach / length

## Every corner of box lies past the floor along the way.
func _below(box: AABB, apex: Vector3, way: Vector3) -> bool:
	for k in 8:
		if (box.get_endpoint(k) - apex).dot(way) < length - 0.05:
			return false
	return true

## The spot's angle the cut's on its floor; none lit there when the bell ends above it.
func _fit(dw: float) -> void:
	var r := MOUTH + length * TAN
	var r2 := r * r * (1.0 - dw * dw / (_l4.reach * _l4.reach))
	_spot.visible = r2 > 0.0025
	if _spot.visible:
		_spot.spot_angle = rad_to_deg(atan(sqrt(r2) / length))
	var m := _motes.multimesh.mesh.material as ShaderMaterial
	m.set_shader_parameter("apex", _spot.global_position)
	m.set_shader_parameter("axis", _way)
	m.set_shader_parameter("light_w", _l4.w)
	m.set_shader_parameter("lean", lean)
	m.set_shader_parameter("to_floor", length)
	m.set_shader_parameter("mouth", Vector3(MOUTH, mouth_w(), spread_w()))
	m.set_shader_parameter("gain", MOTE_GAIN * sqrt(Light4.gain(dw, _l4.reach)))

## The box lofts in its beam near its cone (the BOXES nearest its axis).
func _gather() -> void:
	_seen = INF
	var apex := _spot.global_position
	var way := _way
	var reach := AABB(apex, Vector3.ZERO).expand(apex + way * length).grow(MOUTH + length * TAN + 0.5)
	var found: Array = []
	var stage := _spot.get_parent().get_parent()
	for n in stage.find_children("*", "MeshInstance3D", true, false):
		var l := n as Loft4
		if l == null or l.mesh == null or l.mesh.get_faces().size() != 36:
			continue
		var box := l.global_transform * l.get_aabb()
		if not box.intersects(reach) or not Shade4.in_beam(_spot, box):
			continue
		var to := box.get_center() - apex
		found.append([(to - way * to.dot(way)).length(), l])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for f in found.slice(0, BOXES):
		_bodies.append(f[1])

## MOTE_N motes through its beam, from the light to its floor.
func _make_motes() -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2309
	var quad := QuadMesh.new()
	quad.size = Vector2(0.018, 0.018)
	var mat := ShaderMaterial.new()
	mat.shader = MOTES
	mat.set_shader_parameter("tint", _spot.light_color)
	mat.set_shader_parameter("tan_a", TAN)
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = MOTE_N
	var side := Vector3.RIGHT
	for i in MOTE_N:
		var t := sqrt(rng.randf_range(0.04, 1.0))
		var p := Vector3(0.0, 0.0, -length * t) + (side * (MOUTH + length * TAN * t) * sqrt(rng.randf())).rotated(Vector3.FORWARD, rng.randf() * TAU)
		mm.set_instance_transform(i, Transform3D(Basis(), p))
	var out := MultiMeshInstance3D.new()
	out.name = "motes"
	out.multimesh = mm
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out
