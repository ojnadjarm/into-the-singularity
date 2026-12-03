class_name Bearer
extends Node3D
## The bearer, static (T2280): a carved stone pilgrim sawn in slabs out of step, a hood and torn mantle fallen on him, his light warm inside the cuts, his echo one slice over; the crook and its lantern a prop.

const MODEL := preload("res://characters/bearer/bearer.glb")
const ECHO := preload("res://characters/bearer/echo.gdshader")
const STONE := preload("res://characters/bearer/stone.gdshader")
const CLOTH := preload("res://characters/bearer/cloth.gdshader")
const EMBER := preload("res://characters/bearer/ember.gdshader")
## The model's metres to his (his hood's top at 1.72).
const SIZE := 0.925
const EMBERS := Color(1.0, 0.7, 0.42)
const WARM := Color(1.0, 0.56, 0.2)
## His cuts' glow, under a room's key; his one light's reach in m.
const GLOW := 0.22
const REACH := 3.5
## His echo from him (his own frame): where he stands one slice over.
const ASIDE := Vector3(0.3, 0.0, -0.14)

## He carries the crook and its lantern.
var lantern := true:
	set(v):
		lantern = v
		_dress()
## The lantern burns: his one light is its flame, not his cuts.
var lit := false:
	set(v):
		lit = v
		_dress()
var light := OmniLight3D.new()
var _model: Node3D
var _flame := StandardMaterial3D.new()
var _horn := _plain(Color(0.16, 0.1, 0.05, 0.75), 0.35)

func _ready() -> void:
	_model = MODEL.instantiate()
	_model.scale = Vector3.ONE * SIZE
	add_child(_model)
	_horn.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_horn.cull_mode = BaseMaterial3D.CULL_DISABLED
	var stone := _shader(STONE, {"glow": EMBERS, "strength": GLOW})
	var looks := {"bstone": stone, "cut": stone, "ember": _shader(EMBER, {"glow": EMBERS, "strength": GLOW * 1.3}), "soot": _shader(CLOTH, {}),
		"void": _plain(Color.BLACK, 1.0), "wood": _plain(Color(0.085, 0.055, 0.034), 0.75), "cord": _plain(Color(0.2, 0.17, 0.12), 0.9),
		"iron": _plain(Color(0.055, 0.05, 0.048), 0.42, 0.9), "glass": _horn, "flame": _flame, "echo": _shader(ECHO, {})}
	looks.void.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for name in ["wood", "cord", "iron"]:
		looks[name].vertex_color_use_as_albedo = true
	for n in _model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, looks[m.mesh.surface_get_material(i).resource_name])
	var echo: MeshInstance3D = _model.find_child("echo")
	echo.position = ASIDE / SIZE
	echo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(_model.find_child("ember") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.omni_range = REACH
	light.omni_attenuation = 2.0
	add_child(light)
	_dress()

## The prop shown or not, his one light at the flame or in his chest.
func _dress() -> void:
	if not _model:
		return
	for part in ["prop", "glass", "flame"]:
		(_model.find_child(part) as Node3D).visible = lantern
	var burns := lantern and lit
	_flame.albedo_color = WARM if burns else Color(0.02, 0.02, 0.02)
	_flame.emission_enabled = burns
	_flame.emission = WARM
	_flame.emission_energy_multiplier = 8.0
	_horn.emission_enabled = burns
	_horn.emission = WARM
	_horn.emission_energy_multiplier = 1.2
	light.light_color = WARM if burns else EMBERS
	light.light_energy = 1.6 if burns else 0.55
	light.position = Vector3(0.215, 1.83, 0.52) * SIZE if burns else Vector3(0.0, 1.05, 0.42) * SIZE

static func _plain(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

## A material of one of his shaders, the rooms' rock maps on it.
static func _shader(s: Shader, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = s
	for k in Look4.STONE_MAPS:
		m.set_shader_parameter(k, Look4.STONE_MAPS[k])
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m
