class_name Bearer
extends Node3D
## The bearer, static (T2280): a carved stone pilgrim under a hood and torn mantle, the crook and its lantern a prop; his 4D side is his phasing (T2283, T2285): a body unsteady across w.

## How his 4D side shows: SLABS sawn slabs out of step (T2280); ECHOES his chunks adrift into the slices beside ours, torn off in a slide, slammed home in a snap (T2285);
## SHARDS his body in thin bands thrown out across w, thinning as they go, falling back; POCKETS balls of the next slice passing through him.
enum Phasing { SLABS, ECHOES, SHARDS, POCKETS }

const MODEL := preload("res://characters/bearer/bearer.glb")
const ECHO := preload("res://characters/bearer/echo.gdshader")
const STONE := preload("res://characters/bearer/stone.gdshader")
const CLOTH := preload("res://characters/bearer/cloth.gdshader")
const EMBER := preload("res://characters/bearer/ember.gdshader")
const ECHOES := preload("res://characters/bearer/echoes.gdshader")
const CHIPS := preload("res://characters/bearer/chips.gdshader")
const GHOST := preload("res://characters/bearer/ghost.gdshader")
const SMEAR := preload("res://characters/bearer/smear.gdshader")
## His chips of grit between slices.
const GRIT := 320
## The model's metres to his (his hood's top at 1.72).
const SIZE := 0.925
const EMBERS := Color(1.0, 0.7, 0.42)
const WARM := Color(1.0, 0.56, 0.2)
## His cuts' glow, under a room's key; his one light's reach in m.
const GLOW := 0.22
const REACH := 3.5
## His echo from him (his own frame): where he stands one slice over.
const ASIDE := Vector3(0.3, 0.0, -0.14)

@export var phasing := Phasing.ECHOES:
	set(v):
		phasing = v
		_look()
## How unsteady he is in w standing still (0 whole, 1 at rest: a chunk now and then slips a slice over).
@export_range(0.0, 1.0) var unrest := 1.0
## His slide through w, signed (-1..1, the game's from his w speed): his chunks trail into the slices behind him.
@export_range(-1.0, 1.0) var slide := 0.0
## The snap back (1 falling to 0, snap() starts it): his chunks slam home, his edge flares.
@export_range(0.0, 1.0) var burst := 0.0
## His phasing's time in s; an event every 3 s.
var clock := 0.0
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
var _phased: Array[ShaderMaterial] = []
var _energy := 0.55

func _ready() -> void:
	_model = MODEL.instantiate()
	_model.scale = Vector3.ONE * SIZE
	add_child(_model)
	_horn.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_horn.cull_mode = BaseMaterial3D.CULL_DISABLED
	for slot in [-1.0, 2.0, -2.0]:
		var e: MeshInstance3D = _model.find_child("echo").duplicate()
		e.name = "echo%d" % slot
		_model.add_child(e)
	var flame: MeshInstance3D = _model.find_child("flame")
	for side in [1.0, -1.0]:
		var f := MeshInstance3D.new()
		f.name = "smear%d" % side
		f.mesh = QuadMesh.new()
		f.material_override = _shader(SMEAR, {"side": side})
		f.position = flame.position + flame.get_aabb().get_center()
		flame.get_parent().add_child(f)
	_model.add_child(_grit())
	_look()
	light.omni_range = REACH
	light.omni_attenuation = 2.0
	add_child(light)
	_dress()

## His materials and parts for his phasing.
func _look() -> void:
	if not _model:
		return
	var how: String = ["", "#define PHASE\n#define ECHOES\n", "#define PHASE\n#define SHARDS\n", "#define PHASE\n#define POCKETS\n"][phasing]
	var stone := _shader(STONE, {"glow": EMBERS, "strength": GLOW}, how)
	var looks := {"bstone": stone, "cut": stone, "ember": _shader(EMBER, {"glow": EMBERS, "strength": GLOW * 1.3}), "soot": _shader(CLOTH, {}, how),
		"void": _plain(Color.BLACK, 1.0), "wood": _plain(Color(0.085, 0.055, 0.034), 0.75), "cord": _plain(Color(0.2, 0.17, 0.12), 0.9),
		"iron": _plain(Color(0.055, 0.05, 0.048), 0.42, 0.9), "glass": _horn, "flame": _flame, "echo": _shader(ECHO, {"strength": 0.3, "tint": Color(0.86, 0.74, 0.6)} if phasing == Phasing.POCKETS else {})}
	looks.void.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if how:
		looks.void = _shader(CLOTH, {"tint": Color.BLACK}, how)
	for name in ["wood", "cord", "iron"]:
		looks[name].vertex_color_use_as_albedo = true
	_phased.clear()
	for n in _model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n
		for i in (0 if m.material_override else m.mesh.get_surface_count()):
			var look: Material = looks[m.mesh.surface_get_material(i).resource_name]
			if m.name.begins_with("echo") and phasing == Phasing.ECHOES:
				var slot := 1.0 if m.name == &"echo" else float(String(m.name).trim_prefix("echo"))
				look = _shader(ECHOES, {"slot": slot})
				look.next_pass = _shader(GHOST, {"slot": slot})
			m.set_surface_override_material(i, look)
			for p in [look, look.next_pass]:
				if p is ShaderMaterial:
					_phased.append(p)
		if m.name.begins_with("echo"):
			m.visible = phasing == Phasing.ECHOES or (phasing != Phasing.SHARDS and m.name == &"echo")
			m.position = ASIDE / SIZE if phasing == Phasing.SLABS else Vector3.ZERO
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n in _model.find_children("*", "GeometryInstance3D", true, false):
		if n.material_override:
			_phased.append(n.material_override)
	(_model.find_child("grit", true, false) as Node3D).visible = phasing == Phasing.ECHOES
	for part in ["stone", "ember"]:
		(_model.find_child(part) as Node3D).visible = phasing == Phasing.SLABS
	(_model.find_child("body") as Node3D).visible = phasing != Phasing.SLABS
	(_model.find_child("ember") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dress()

func _process(delta: float) -> void:
	clock += delta
	burst *= exp(-delta * 5.0)
	for m in _phased:
		m.set_shader_parameter("clock", clock)
		m.set_shader_parameter("unrest", unrest)
		m.set_shader_parameter("slide", slide)
		m.set_shader_parameter("burst", burst)
	if phasing == Phasing.ECHOES:
		light.light_energy = _energy * (1.0 + 0.6 * absf(slide) + 3.0 * burst)

## He snaps back into our slice.
func snap() -> void:
	burst = 1.0

## His grit: chips on his skin, the chips shader's to move.
func _grit() -> MultiMeshInstance3D:
	var chip := PrismMesh.new()
	chip.size = Vector3(0.016, 0.024, 0.007)
	var faces := (_model.find_child("echo") as MeshInstance3D).mesh.get_faces()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = chip
	mm.instance_count = GRIT
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in GRIT:
		var at := faces[rng.randi_range(0, faces.size() / 3 - 1) * 3]
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		mm.set_instance_custom_data(i, Color(at.x, at.y, at.z, rng.randf()))
	var g := MultiMeshInstance3D.new()
	g.name = "grit"
	g.multimesh = mm
	g.material_override = _shader(CHIPS, {})
	g.custom_aabb = AABB(Vector3(-1.2, -0.2, -1.0), Vector3(2.4, 2.8, 2.0))
	return g

## The prop shown or not, his one light at the flame or in his chest.
func _dress() -> void:
	if not _model:
		return
	for part in ["prop", "glass", "flame"]:
		(_model.find_child(part) as Node3D).visible = lantern
	for n in _model.find_children("smear*", "", true, false):
		n.visible = lantern and lit and phasing == Phasing.ECHOES
	var burns := lantern and lit
	_flame.albedo_color = WARM if burns else Color(0.02, 0.02, 0.02)
	_flame.emission_enabled = burns
	_flame.emission = WARM
	_flame.emission_energy_multiplier = 8.0
	_horn.emission_enabled = burns
	_horn.emission = WARM
	_horn.emission_energy_multiplier = 1.2
	light.light_color = WARM if burns else EMBERS
	_energy = 1.6 if burns else 0.55
	light.light_energy = _energy
	# whole (never sawn), his chest's light stands clear of his hands
	light.position = Vector3(0.215, 1.83, 0.52) * SIZE if burns else Vector3(0.0, 1.05, 0.42 if phasing == Phasing.SLABS else 0.68) * SIZE

static func _plain(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

## A material of one of his shaders, the rooms' rock maps on it.
static func _shader(s: Shader, params: Dictionary, defines := "") -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = s
	if defines:
		m.shader = Shader.new()
		m.shader.code = s.code.replace("shader_type spatial;", "shader_type spatial;\n" + defines)
	for k in Look4.STONE_MAPS:
		m.set_shader_parameter(k, Look4.STONE_MAPS[k])
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m
