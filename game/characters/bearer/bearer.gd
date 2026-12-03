class_name Bearer
extends Node3D
## The bearer, static (T2275): a carved stone pilgrim in slabs out of step under a hood and a torn mantle, his light in the cuts, his echo one slice over; the crook and its lantern a prop.

const MODEL := preload("res://characters/bearer/bearer.glb")
const ECHO := preload("res://characters/bearer/echo.gdshader")
const STONE := preload("res://characters/bearer/stone.gdshader")
## The model's metres to his (his hood's top at 1.72).
const SIZE := 0.9
const COLD := Color(0.62, 0.76, 1.0)
const WARM := Color(1.0, 0.56, 0.2)
## His cuts' glow, under a room's key; his one light's reach in m.
const GLOW := 0.3
const REACH := 3.5
## His echo from him (his own frame): where he stands one slice over.
const ASIDE := Vector3(0.34, 0.0, -0.16)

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

func _ready() -> void:
	_model = MODEL.instantiate()
	_model.scale = Vector3.ONE * SIZE
	add_child(_model)
	var looks := {"bstone": _stone(), "cut": _glow(COLD, GLOW * 0.7), "soot": _plain(Color(0.035, 0.033, 0.035), 0.97),
		"void": _plain(Color.BLACK, 1.0), "wood": _plain(Color(0.07, 0.045, 0.028), 0.7), "iron": _plain(Color(0.03, 0.03, 0.032), 0.45, 1.0),
		"flame": _flame}
	looks.void.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	looks.soot.cull_mode = BaseMaterial3D.CULL_DISABLED
	for n in _model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, looks[m.mesh.surface_get_material(i).resource_name])
	var stone: MeshInstance3D = _model.find_child("stone")
	var echo := MeshInstance3D.new()
	echo.mesh = stone.mesh
	echo.position = ASIDE / SIZE
	echo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var e := ShaderMaterial.new()
	e.shader = ECHO
	echo.material_override = e
	echo.name = "echo"
	_model.add_child(echo)
	light.omni_range = REACH
	light.omni_attenuation = 2.0
	add_child(light)
	_dress()

## The prop shown or not, his one light at the flame or in his chest.
func _dress() -> void:
	if not _model:
		return
	for part in ["prop", "flame"]:
		(_model.find_child(part) as Node3D).visible = lantern
	var burns := lantern and lit
	_flame.albedo_color = WARM if burns else Color(0.02, 0.02, 0.02)
	_flame.emission_enabled = burns
	_flame.emission = WARM
	_flame.emission_energy_multiplier = 6.0
	light.light_color = WARM if burns else COLD
	light.light_energy = 1.6 if burns else 0.35
	light.position = Vector3(0.35, 1.8, 0.5) * SIZE if burns else Vector3(0, 1.0, 0)

static func _plain(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

static func _glow(c: Color, energy: float) -> StandardMaterial3D:
	var m := _plain(Color.BLACK, 0.6)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m

## The rooms' stone on him, darker, his light about its cuts.
static func _stone() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STONE
	m.set_shader_parameter("stone_albedo", Look4.STONE_MAPS.stone_albedo)
	m.set_shader_parameter("glow", COLD)
	m.set_shader_parameter("strength", GLOW)
	return m
