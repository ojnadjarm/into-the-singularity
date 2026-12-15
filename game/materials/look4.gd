class_name Look4
extends RefCounted
## The approved hall's look as game data: the film's materials (film/well.py, hall/a84/scene.py), the dark, the
## grade (film/hall/looks/hall-wide.json), his lamp (hall/wide/scene.py). Colours are the film's, linear: Godot
## takes them through shown().

const LIT := preload("res://materials/loft_lit.gdshader")
const LIT_SEAM := preload("res://materials/loft_lit_seam.gdshader")
## The rendered look (T2248; T2254: every room's): its shader, its stone's maps, its materials over MATERIALS' (colour;
## tile: m a repeat of the maps; relief, grain, damp: loft_render.gdshader's).
const RENDER := preload("res://materials/loft_render.gdshader")
const RENDER_SEAM := preload("res://materials/loft_render_seam.gdshader")
const STONE_MAPS := {"stone_albedo": preload("res://materials/stone/albedo.jpg"), "stone_normal": preload("res://materials/stone/normal.jpg"),
	"stone_orh": preload("res://materials/stone/orh.jpg")}
const RENDER_MATERIALS := {
	"stone": {"color": Color(0.172, 0.173, 0.18), "rough": 0.85, "tile": 1.3, "relief": 1.0, "grain": 1.0, "damp": 0.4, "cracks": 1.0, "tone": TONE},
	"step": {"color": Color(0.208, 0.209, 0.217), "rough": 0.8, "tile": 1.3, "relief": 1.0, "grain": 1.0, "damp": 0.4, "cracks": 1.0, "tone": TONE},
	"iron": {"color": Color(0.085, 0.074, 0.066), "rough": 0.55, "metal": 0.45, "tile": 0.35, "relief": 1.0, "grain": 1.0, "damp": 0.0},
	"root": {"color": Color(0.026, 0.019, 0.014), "rough": 0.85, "tile": 0.5, "relief": 0.8, "grain": 0.8, "damp": 0.3, "hue": 0.6},
	"wood": {"color": Color(0.09, 0.055, 0.032), "rough": 0.75, "tile": 0.5, "relief": 0.3, "grain": 0.35, "damp": 0.0, "hue": 1.0, "fibre": true},
	"bone": {"color": Color(0.42, 0.4, 0.35), "rough": 0.55, "tile": 0.4, "relief": 0.3, "grain": 0.4, "damp": 0.0, "hue": 1.0},
	"cloak": {"color": Color(0.022, 0.024, 0.032), "rough": 0.75, "tile": 0.3, "relief": 0.25, "grain": 0.3, "damp": 0.0},
}
## The stone's share of the pack's tone, a power (loft_render.gdshader's tone): the bent rooms' bands striped every wall
## at 1 (T2262).
const TONE := 0.35
## How much of the stone maps' own hue a material keeps (theirs is a tan rock; the look's stone is cold grey).
const HUE := 0.15
## The rendered look's flames (a lantern's gold, not the paint's orange); its light on the room with no fire: the sky's
## share of it and a cold colour's (the void from every side, never the stone's own tan or the sky's violet).
const RENDER_WARM := Color(1.0, 0.68, 0.36)
const SKY_LIGHT := 0.4
const SKY_SHARE := 0.2
const FILL := Color(0.42, 0.5, 0.7)
## The key (T2254): the great hole's light, warm, from where it hangs in the sky, on every room that opens onto it.
const KEY := Color(1.0, 0.68, 0.4)
const KEY_LIGHT := 7.0
## T2272: the stone's form with his lamp off. The fill comes from one side of the sky (FILL_FROM, pack: a face turned
## away keeps FILL_UNDER of it); every room takes a soft key (SOFT: no shadow, no light of Godot's: the sky's light
## come round the stone, in the stone's shader) from the other side, SOFT_KEYED of it where the key falls too, DIM of
## it in a dark room (soft: the room's now, set by enter).
const FILL_FROM := Vector3(-0.45, -0.3, 0.84)
const FILL_UNDER := 0.24
const SOFT := Color(1.0, 0.8, 0.56)
const SOFT_LIGHT := 1.0
const SOFT_KEYED := 0.6
const SOFT_FROM := Vector3(0.55, 0.6, 0.58)
## T2362: the sky's light along a thing's edge (iron, a prop, stone against the dark): its silhouette reads where nothing else lights it.
const RIM := Color(0.016, 0.02, 0.03)
## The share of a room's fill its rim is.
const RIM_K := 0.15
## The story's keys every material takes, not the stone alone: how the room's light lies.
const LIT_STORY := ["pool", "pool_under", "face_under", "rim"]
## His lamp's watts in the rendered look by the painted one's: there the sky fills what his lamp alone lit.
const HAND := 3.4
## A dark room's share of the sky's light (a room he comes into with his lamp hooded: its dark is its mechanic).
const DIM := 0.4
## The rendered look's grade (as GRADE): the darks kept neutral, the light's own colour carried.
## T2630: the eclipse grade: the shade cold (a toward teal, b toward blue, lo_* at most), the lit warm toward gold
## (hi_* at most from hi_from up), the violet's chroma by violet (the sky's nebula a deep indigo), a shoulder over
## shoulder L by its share.
const RENDER_GRADE := {"l0": -4.0, "lk": 1.12, "a_k": 0.97, "b_k": 1.0, "deep": 0.15, "dark": 45.0, "cool_a": 0.0, "cool_b": -4.0, "cool_l": 0.3, "black": 3.6, "flame_warm": 18.0, "flame_lo": 92.0, "flame_hi": 99.0, "flame_chroma": 1.3, "flame_a": 6.0, "flame_b": 16.0,
	"lo_a": -2.5, "lo_b": -7.0, "hi_from": 45.0, "hi_a": 3.0, "hi_b": 9.0, "violet": 0.5, "shoulder": 70.0, "shoulder_k": 0.35}
## A layer: colour, scale, lo, hi, amount (half the film's: here nothing else breaks a patch up).
const WET := [Color(0.016, 0.018, 0.024), Vector3(1.7, 1.7, 0.13), 0.44, 0.6, 0.42]
const PALE := [Color(0.36, 0.35, 0.3), Vector3(2.6, 2.6, 0.22), 0.6, 0.72, 0.28]
const MATERIALS := {
	"stone": {"color": Color(0.103, 0.112, 0.131), "layers": [WET, PALE]},
	"step": {"color": Color(0.154, 0.158, 0.169), "layers": [WET, PALE], "lip": 1.2},
	"root": {"color": Color(0.042, 0.03, 0.021), "layers": [[Color(0.13, 0.095, 0.06), Vector3(2.5, 2.5, 0.7), 0.5, 0.7, 0.35],
		[Color(0.012, 0.009, 0.008), Vector3(1.3, 1.3, 1.3), 0.55, 0.72, 0.4]]},
	"dark": {"color": Color(0.004, 0.005, 0.007), "rough": 1.0, "paint": 0.0, "pit": 1.0},
	"wood": {"color": Color(0.07, 0.04, 0.022), "rough": 0.7},
	"bone": {"color": Color(0.42, 0.4, 0.35), "rough": 0.55},
	"iron": {"color": Color(0.03, 0.03, 0.034), "rough": 0.45, "metal": 0.8},
	"cloak": {"color": Color(0.022, 0.024, 0.032), "rough": 0.75},
	"sky": {"color": Color(1.0, 0.86, 0.64), "emission": 0.6, "paint": 0.0},
}
## The look's grade in Lab (atelier oil.grade): value into the dark half, chroma up (by deep more under L dark), the darks
## leaning violet-blue (by cool_a, cool_b at most, from the graded black up, cool_l lighter: blue shows darker than it is), flames (L past flame) kept.
const GRADE := {"l0": -7.0, "lk": 1.25, "a_k": 1.15, "b_k": 1.2, "deep": 0.6, "dark": 45.0, "cool_a": 9.0, "cool_b": -14.0, "cool_l": 0.6, "black": 5.6, "flame_warm": 18.0, "flame_lo": 92.0, "flame_hi": 99.0, "flame_chroma": 1.3, "flame_a": 6.0, "flame_b": 16.0}
## Steps a side of the grade's colour table.
const LUT := 32
const WHITE := Vector3(0.95047, 1.0, 1.08883)
const WARM := Color(1.0, 0.56, 0.2)
const LAMP_WATTS := 250.0
## How much his lamp lights the air (the film's 0.5 by Rig4.HAZE).
const LAMP_AIR := 0.5 * Rig4.HAZE
## m past which his lamp lights nothing.
const LAMP_RANGE := 10.0
## The look he picked ("render": rendered stone and light; "oil": painted strokes; FOURD_LOOK; the game's is its
## settings', rendered unless he changed it), and whether the room now played is drawn rendered (enter).
static var look := OS.get_environment("FOURD_LOOK").to_lower() if OS.has_environment("FOURD_LOOK") else "oil"
static var rendered := false
## The soft key's strength in the room now played.
static var soft := SOFT_LIGHT
## The room now played's mood (Mood4.of) and its stone's story (Mood4.stone); none before a room is entered.
static var mood := {}
static var story := {}
## The strokes' strength on every body dressed from now on (0: none, the bench's cost line).
static var paint := 1.0
## Render layers by material: a rig light for some materials only lights these.
const LAYER := {"stone": 2, "step": 4, "cloak": 8}

## A room is played from now on: rendered when he picked that look.
static func enter(_id := "") -> void:
	var was := rendered
	rendered = look == "render"
	var room := Hub.find(_id)
	soft = SOFT_LIGHT * (SOFT_KEYED if room and room.key else 1.0) * (DIM if room and not room.lamp_lit else 1.0)
	mood = Mood4.of(room.id) if room and rendered else {}
	story = Mood4.stone(room) if room and rendered else {}
	if was != rendered:
		_graded.clear()
		if _table:
			_table.update(_slices())

## Each stone shader with its seam twin (Loft4.fit).
static func _static_init() -> void:
	Loft4.pair(RENDER, RENDER_SEAM)
	Loft4.pair(LIT, LIT_SEAM)

## The body drawn lit, as the film's material of that name (kept on it: main's relook dresses it again).
static func dress(body: Loft4, material: String) -> void:
	var m: Dictionary = MATERIALS.get(material, MATERIALS.stone)
	body.layers = 1 | LAYER.get(material, 0)
	body.set_meta("look", material)
	var mat: ShaderMaterial = body.mesh.surface_get_material(0)
	if rendered and RENDER_MATERIALS.has(material):
		var r: Dictionary = RENDER_MATERIALS[material]
		mat.shader = RENDER
		var stony := material in ["stone", "step"]
		mat.set_shader_parameter("albedo", shown(r.color * mood.stone if stony and mood else r.color))
		mat.set_shader_parameter("emission", 0.0)
		for k in story:
			mat.set_shader_parameter(k, story[k] if stony or k in LIT_STORY else null)
		for k in ["rough", "tile", "relief", "grain", "damp"]:
			mat.set_shader_parameter(k, r[k])
		mat.set_shader_parameter("cracks", r.get("cracks", 0.0))
		mat.set_shader_parameter("metal", r.get("metal", 0.0))
		mat.set_shader_parameter("hue", r.get("hue", HUE))
		mat.set_shader_parameter("tone", r.get("tone", 1.0))
		# wood's grain runs along its length
		var box := body.mesh.get_aabb().size
		mat.set_shader_parameter("fibre", Vector3.ZERO if not r.get("fibre", false) else (Vector3.RIGHT if box.x >= box.y and box.x >= box.z else (Vector3.UP if box.y >= box.z else Vector3.BACK)))
		mat.set_shader_parameter("fill_from", Pack4.TO_GODOT * FILL_FROM.normalized())
		mat.set_shader_parameter("fill_under", FILL_UNDER)
		mat.set_shader_parameter("soft_from", Pack4.TO_GODOT * (mood.soft_from if mood else SOFT_FROM).normalized())
		mat.set_shader_parameter("soft", shown(mood.soft if mood else SOFT))
		mat.set_shader_parameter("soft_light", soft * (mood.soft_k if mood else 1.0))
		for k in STONE_MAPS:
			mat.set_shader_parameter(k, STONE_MAPS[k])
		body.fit()
		return
	mat.shader = LIT
	mat.set_shader_parameter("albedo", shown(m.color))
	mat.set_shader_parameter("rough", m.get("rough", 0.8))
	mat.set_shader_parameter("metal", m.get("metal", 0.0))
	mat.set_shader_parameter("emission", m.get("emission", 0.0))
	# a root drawn by distance is a few pixels across: no stroke fits on it
	mat.set_shader_parameter("paint", m.get("paint", 1.0) * paint * (0.0 if body.visibility_range_end > 0.0 else 1.0))
	mat.set_shader_parameter("lip", m.get("lip", 0.45))
	mat.set_shader_parameter("pit", m.get("pit", 0.0))
	var layers: Array = m.get("layers", [])
	for i in layers.size():
		var l: Array = layers[i]
		var s := "ab"[i]
		mat.set_shader_parameter("layer_" + s, shown(l[0]))
		mat.set_shader_parameter("scale_" + s, l[1])
		mat.set_shader_parameter("band_" + s, Vector3(l[2], l[3], l[4]))
	body.fit()

## A linear colour of the film as the colour Godot wants (it reads every Color as sRGB).
static func shown(c: Color) -> Color:
	return c.linear_to_srgb()

## The body as what lies beside the cut: unseen, its shadow falls.
static func beside(body: Loft4) -> void:
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

## Black sky, no ambient, the film's display curve (clip, then gamma), the grade.
static func dark() -> WorldEnvironment:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.BLACK
	env.environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.environment.adjustment_enabled = true
	env.environment.adjustment_color_correction = table()
	RenderingServer.positional_soft_shadow_filter_set_quality(ProjectSettings.get_setting("rendering/lights_and_shadows/positional_shadow/soft_shadow_filter_quality"))
	if rendered:
		lit(env.environment)
	return env

## The rendered look's light on env: the cosmos lights the room from every side and shows in damp stone (the void's own
## sky, hung after), flames and lit haze bloom.
static func lit(env: Environment) -> void:
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = SKY_SHARE
	env.ambient_light_color = shown(FILL)
	env.ambient_light_energy = SKY_LIGHT
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# the low filter: the medium one costs a room 1.5 ms (T2254, Iris Xe)
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 1.1
	env.glow_intensity = 0.5
	env.glow_bloom = 0.0
	# bicubic costs a room 0.7 ms and shows no softer
	RenderingServer.environment_glow_set_use_bicubic_upscale(false)

## His lamp in the look now: its colour, its strength; rendered, stone at a grazing light shows no texel of its shadow map.
static func relamp(l: OmniLight3D) -> void:
	l.light_color = shown(warm())
	l.shadow_normal_bias = 3.0 if rendered else 1.0
	# rendered, his cage's bars fall soft: hard, they stripe every wall
	l.shadow_blur = 2.0 if rendered else 1.0
	# rendered, his light holds near him: the room past it keeps its dark
	l.omni_attenuation = 2.7 if rendered else 2.0
	if l.get_child_count() > 0:
		(l.get_child(0) as Light4).energy = Light4.energy_of(l.get_meta("watts") * (HAND if rendered else 1.0))

## The key: the great hole's light from where it hangs (pack), shadowed.
static func key() -> DirectionalLight3D:
	var h: Array = Void4.HOLES[0]
	var from := Vector3(cos(h[2]) * cos(h[1]), cos(h[2]) * sin(h[1]), sin(h[2]))
	var k := DirectionalLight3D.new()
	k.name = "key"
	k.basis = Basis.looking_at(-from, Vector3(0, 0, 1))
	k.light_color = shown(KEY)
	k.light_energy = KEY_LIGHT
	k.shadow_enabled = true
	# one map, 2048 a side, no wide source: two splits cost 2.5 ms a frame more, a wide source 1 ms (T2254, Iris Xe)
	k.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	k.directional_shadow_max_distance = 40.0
	k.shadow_blur = 2.0
	k.shadow_normal_bias = 3.0
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	return k

## A warm light's colour in the look now.
static func warm(c := WARM) -> Color:
	return RENDER_WARM if rendered and c == WARM else c

## A display colour graded.
static func grade(c: Color) -> Color:
	var g := RENDER_GRADE if rendered else GRADE
	var t := Vector3(0.4124564 * _lin(c.r) + 0.3575761 * _lin(c.g) + 0.1804375 * _lin(c.b), 0.2126729 * _lin(c.r) + 0.7151522 * _lin(c.g) + 0.072175 * _lin(c.b),
		0.0193339 * _lin(c.r) + 0.119192 * _lin(c.g) + 0.9503041 * _lin(c.b)) / WHITE
	var f := Vector3(_f(t.x), _f(t.y), _f(t.z))
	var lab := Vector3(116.0 * f.y - 16.0, 500.0 * (f.x - f.y), 200.0 * (f.y - f.z))
	# a flame is warm: pale lit haze as bright is not one (it took the flame's yellow in a ring)
	var fl := smoothstep(g.flame_lo, g.flame_hi, lab.x) * smoothstep(g.flame_warm, 2.0 * g.flame_warm, lab.z)
	var deep: float = 1.0 + g.deep * (1.0 - smoothstep(0.0, g.dark, lab.x))
	var cool: float = smoothstep(g.black, 3.0 * g.black, lab.x) * (1.0 - smoothstep(0.5 * g.dark, g.dark, lab.x))
	lab = Vector3(maxf(lerpf(g.l0 + g.lk * lab.x + g.cool_l * cool, lab.x, fl), 0.0), lerpf(lab.y * g.a_k * deep + g.cool_a * cool, lab.y * g.flame_chroma + g.flame_a, fl),
		lerpf(lab.z * g.b_k * deep + g.cool_b * cool, lab.z * g.flame_chroma + g.flame_b, fl))
	if g.has("violet"):
		var lo := (1.0 - smoothstep(g.black, g.dark, lab.x)) * smoothstep(0.0, g.black, lab.x) * (1.0 - fl)
		var hi := smoothstep(g.hi_from, 90.0, lab.x) * (1.0 - fl)
		var vi := smoothstep(0.0, 12.0, lab.y) * smoothstep(0.0, 12.0, -lab.z)
		lab.y = lab.y * lerpf(1.0, g.violet, vi) + g.lo_a * lo + g.hi_a * hi
		lab.z = lab.z * lerpf(1.0, 0.8, vi) + g.lo_b * lo + g.hi_b * hi
		if lab.x > g.shoulder:
			lab.x += (lab.x - g.shoulder) * g.shoulder_k * (1.0 - (lab.x - g.shoulder) / (100.0 - g.shoulder))
	f.y = (lab.x + 16.0) / 116.0
	var xyz := Vector3(_inv(f.y + lab.y / 500.0), _inv(f.y), _inv(f.y - lab.z / 200.0)) * WHITE
	return Color(_srgb(3.2404542 * xyz.x - 1.5371385 * xyz.y - 0.4985314 * xyz.z), _srgb(-0.969266 * xyz.x + 1.8760108 * xyz.y + 0.041556 * xyz.z),
		_srgb(0.0556434 * xyz.x - 0.2040259 * xyz.y + 1.0572252 * xyz.z))

## The grade as the environment's colour table, made once, lifted by the player's brightness.
static func table() -> ImageTexture3D:
	if _table == null:
		_table = ImageTexture3D.new()
		_table.create(Image.FORMAT_RGB8, LUT, LUT, LUT, false, _slices())
	return _table

## The player's brightness on every frame: the colour table drawn again in place.
static func brighten(b: float) -> void:
	if b == brightness:
		return
	brightness = b
	if _table:
		_table.update(_slices())

## A graded colour lifted by a gamma b: over 1 the darks rise, under 1 they fall; black and white stay.
static func lifted(c: Color, b: float) -> Color:
	if b == 1.0:
		return c
	return Color(pow(c.r, 1.0 / b), pow(c.g, 1.0 / b), pow(c.b, 1.0 / b))

static func _slices() -> Array[Image]:
	if _graded.is_empty():
		for b in LUT:
			for g in LUT:
				for r in LUT:
					_graded.append(grade(Color(r + 0.5, g + 0.5, b + 0.5) / LUT))
	var slices: Array[Image] = []
	for b in LUT:
		var img := Image.create(LUT, LUT, false, Image.FORMAT_RGB8)
		for g in LUT:
			for r in LUT:
				img.set_pixel(r, g, lifted(_graded[(b * LUT + g) * LUT + r], brightness))
		slices.append(img)
	return slices

static var _table: ImageTexture3D
## The grade at every step of the table, before the brightness.
static var _graded := PackedColorArray()
## The player's gamma after the grade (Settings.brightness).
static var brightness := 1.0

static func _lin(v: float) -> float:
	return v / 12.92 if v < 0.04045 else pow((v + 0.055) / 1.055, 2.4)

static func _srgb(v: float) -> float:
	v = clampf(v, 0.0, 1.0)
	return v * 12.92 if v < 0.0031308 else 1.055 * pow(v, 1.0 / 2.4) - 0.055

static func _f(t: float) -> float:
	return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0

static func _inv(f: float) -> float:
	return f * f * f if f > 0.206893 else (f - 16.0 / 116.0) / 7.787

## His lamp at w: warm, with a shadow, finding the dust beside the cut (Lamp4).
static func lamp(w := 0.0, watts := LAMP_WATTS) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.set_meta("watts", watts)
	l.light_volumetric_fog_energy = LAMP_AIR
	l.omni_range = LAMP_RANGE
	l.omni_attenuation = 2.0
	l.shadow_enabled = true
	# a cube: a paraboloid loses his cage's bars on the wall
	l.omni_shadow_mode = OmniLight3D.SHADOW_CUBE
	l.add_child(Lamp4.new(w, Light4.energy_of(watts)))
	relamp(l)
	return l
