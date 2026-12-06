class_name Shade4
extends Node
## Far shadow (M8): a thick light (its Light4 reaches THICK or more along w) shines through the rooms beside his at
## once, so a body beside the cut throws its shadow into his. Each narrow-span loft in a thick light's beam gets a
## shadow-only twin cut where it is first whole (as the lamp's dust), shown while the slice is off its span and within
## the reach; only thick lights see the twins' layer.

const THICK := 1.5
## The twins' render layer: thin lights leave it out of their shadow casters.
const LAYER := 1 << 19
## The twin is cut this far inside the span, so the GPU's slice - shift never falls past it.
const IN := 1e-4

static var _one: Shade4
## [body Loft4, its twin, the reach it is shown within, the shift last given it].
var _twins: Array = []
var _dirty := true

## A thick light's twins kept by one Shade4 in the tree, made under its Light4 when there is none.
static func need(at: Light4) -> void:
	if is_instance_valid(_one) and _one.is_inside_tree():
		_one._dirty = true
		return
	_one = Shade4.new()
	at.add_child(_one)

## The twin's shift: the slice cuts it at the w of span nearest to where the slice meets its body (body at shift).
static func twin_shift(span: Vector2, slice: float, shift: float) -> float:
	return slice - clampf(slice - shift, span.x + IN, span.y - IN)

## A twin shows while its body's own w at is off its span and within reach of it.
static func shown(span: Vector2, at: float, reach: float) -> bool:
	return (at < span.x or at > span.y) and minf(absf(at - span.x), absf(at - span.y)) <= reach

## A light reaching THICK along w, with a shadow.
static func thick(l: Light4) -> bool:
	var light := l.get_parent() as Light3D
	return light != null and light.shadow_enabled and l.reach >= THICK

## The global box lies in the light's beam (its range, and a spot's cone).
static func in_beam(light: Light3D, box: AABB) -> bool:
	if light is DirectionalLight3D:
		return true
	var at := light.global_position
	var near := at.clamp(box.position, box.end)
	if light is OmniLight3D:
		return at.distance_to(near) <= (light as OmniLight3D).omni_range
	var spot := light as SpotLight3D
	if at.distance_to(near) > spot.spot_range:
		return false
	var to := box.get_center() - at
	var r := box.size.length() / 2.0
	if to.length() <= r:
		return true
	var off := (-light.global_basis.z).angle_to(to) - asin(r / to.length())
	return off <= deg_to_rad(spot.spot_angle)

func _ready() -> void:
	get_tree().node_added.connect(_added)

func _added(n: Node) -> void:
	if n is Loft4 or n is Light4:
		_dirty = true

func _process(_delta: float) -> void:
	if _dirty:
		_build()
	for t in _twins:
		var body: Loft4 = t[0]
		if not is_instance_valid(body):
			continue
		var s: Variant = body.get_instance_shader_parameter("shift")
		var shift: float = s if s != null else 0.0
		var on := shown(body.span, Loft4.w - shift, t[2])
		if t[1].visible != on:
			t[1].visible = on
		if on:
			var to := twin_shift(body.span, Loft4.w, shift)
			if to != t[3]:
				t[3] = to
				t[1].set_instance_shader_parameter("shift", to)

## Twins for the narrow lofts in a thick light's beam, each shown within the largest reach of those lights.
func _build() -> void:
	_dirty = false
	var lights: Array[Light4] = []
	var bodies: Array[Loft4] = []
	_walk(get_tree().root, lights, bodies)
	var had := {}
	for t in _twins:
		if is_instance_valid(t[0]):
			had[t[0]] = t
	_twins.clear()
	for b in bodies:
		if b.span.x < -Lamp4.ALL and b.span.y > Lamp4.ALL:
			continue
		var box := b.global_transform * b.get_aabb()
		var reach := 0.0
		for l in lights:
			if in_beam(l.get_parent(), box):
				reach = maxf(reach, l.reach)
		if reach == 0.0:
			continue
		var t: Array = had.get(b, [b, null, 0.0, NAN])
		if t[1] == null:
			var twin := MeshInstance3D.new()
			twin.name = b.name + "_twin"
			twin.mesh = b.mesh
			twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			twin.layers = LAYER
			twin.visible = false
			b.add_child(twin)
			t[1] = twin
		t[2] = reach
		_twins.append(t)
		had.erase(b)
	for t in had.values():
		t[1].visible = false

static func _walk(n: Node, lights: Array[Light4], bodies: Array[Loft4]) -> void:
	if n is Light4 and thick(n):
		lights.append(n)
	elif n is Loft4:
		bodies.append(n)
	for c in n.get_children():
		_walk(c, lights, bodies)

## The twins now shown.
func count() -> int:
	return _twins.filter(func(t: Array) -> bool: return is_instance_valid(t[1]) and t[1].visible).size()
