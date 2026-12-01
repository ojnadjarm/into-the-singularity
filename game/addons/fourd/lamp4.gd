class_name Lamp4
extends Light4
## His lamp: a Light4 whose light finds the dust of what lies beside the cut within its reach along w, so he sees the
## next step before it is whole (film/hall/path/rules.py dust).

const DUST := preload("res://materials/lamp_dust.gdshader")
## The cut material's parameters the dust takes, so it is cut as its loft.
const CUT := ["keys", "keyed", "n_verts", "n_stack", "ws", "key_of", "centroid_first", "centroid_last"]
## A span past this each way: the loft is whole at every w (the pack writes 60).
const ALL := 59.0

## Off: no light and no dust.
var on := true
var _dust: Array[MeshInstance3D] = []
var _spans: Array[Vector2] = []

## How much of a body's dust the light at w finds: 1 in its span, none past reach beside it.
static func dust(span: Vector2, w: float, reach_: float) -> float:
	return clampf(1.0 - maxf(maxf(span.x - w, w - span.y), 0.0) / reach_, 0.0, 1.0)

## The w a body's dust is cut at from the slice at w: the nearest w where it is whole.
static func cut_w(span: Vector2, w: float) -> float:
	return clampf(w, span.x, span.y)

## lo's dust over its body (add it beside the body), lit by this lamp; null when lo is whole at every w.
func dust_of(lo: Pack4.Loft, body: Loft4) -> MeshInstance3D:
	if lo.span.x < -ALL and lo.span.y > ALL:
		return null
	var cut: ShaderMaterial = body.mesh.surface_get_material(0)
	var mat := ShaderMaterial.new()
	mat.shader = DUST
	for k in CUT:
		mat.set_shader_parameter(k, cut.get_shader_parameter(k))
	mat.set_shader_parameter("span", lo.span)
	var m := MeshInstance3D.new()
	m.name = lo.name + "_dust"
	m.mesh = body.mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	_dust.append(m)
	_spans.append(lo.span)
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
		var g := dust(span, w, reach) if on and cut_w(span, Loft4.w) != Loft4.w else 0.0
		_dust[i].visible = g > 0.0
		if g > 0.0:
			var mat: ShaderMaterial = _dust[i].material_override
			mat.set_shader_parameter("light", lit)
			mat.set_shader_parameter("amount", g)
			mat.set_shader_parameter("lamp_at", light.global_position)
