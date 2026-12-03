class_name Void4
extends RefCounted
## The void (A16): the sky where nothing else is drawn, the rest of the Well hanging in a quiet dark, changing with the
## slice's w (materials/void.gdshader over the faces tools/void_bake.gd shot of the game's own hall).

const SHADER := preload("res://materials/void.gdshader")
const FACES := "res://pack/void/w%d.png"
const LAYERS := 3

## A face's side in the baked sheet (3 x 2 faces, each in a gutter), px.
const FACE := 1024
const GUTTER := 8

## The painted skies (tools/sky_paint.py), a sphere in two halves, and the one hung (FOURD_SKY=a|d).
const SKY := "res://pack/void/sky-%s-%s.jpg"
static var sky := OS.get_environment("FOURD_SKY").to_lower() if OS.has_environment("FOURD_SKY") else "d"

## Its veils (near, far), each in two halves.
const VEIL := "res://pack/void/veil-%s-%s-%s.png"
## Where its stars crowd (void.gdshader lays them), in two halves.
const STARS := "res://pack/void/stars-%s-%s.png"
## The black holes (tools/sky_paint.py's designs: a the halo, b the maelstrom, c the gyre; T2246: all three hung), each
## with how its disk moves, and where they hang: yaw and pitch (pack), the half of its canvas (radians), its roll. More
## sky objects: a row here and a canvas.
const HOLE := "res://pack/void/hole-%s.png"
const HOLE_FLOW := "res://pack/void/hole-%s-flow.png"
const GRAIN := "res://pack/void/grain.png"
const HOLES := [["a", 1.15, 0.56, 0.6, 0.5], ["b", -1.7, 0.42, 0.3, -0.6], ["c", 3.35, 0.2, 0.26, 2.2]]
## How far a hole bends the light about it, by the half of its canvas (void.gdshader's REACH).
const HOLE_REACH := 2.5
## Spots that light the haze: the most the sky reads (void.gdshader's beams).
const BEAMS := 4

static var _far: CubemapArray
static var _painted: Array[ImageTexture] = []
static var _veils := {}
static var _deep := {}

## The baked faces as one cube per w, read once; none without the pack's faces.
static func far() -> CubemapArray:
	if _far == null and FileAccess.file_exists(FACES % 0):
		var faces: Array[Image] = []
		for k in LAYERS:
			var img := Image.new()
			img.load_png_from_buffer(FileAccess.get_file_as_bytes(FACES % k))
			for f in 6:
				var tile := FACE + 2 * GUTTER
				var face := img.get_region(Rect2i(f % 3 * tile + GUTTER, f / 3 * tile + GUTTER, FACE, FACE))
				# the bake looks out as a camera does, a cube map is mirrored
				if f == 2 or f == 3:
					face.flip_y()
				else:
					face.flip_x()
				faces.append(face)
		_far = CubemapArray.new()
		_far.create_from_images(faces)
	return _far

## The painted sky's halves (over, under), read once; none without the pack's.
static func painted() -> Array[ImageTexture]:
	if _painted.is_empty() and FileAccess.file_exists(SKY % [sky, "over"]):
		for half in ["over", "under"]:
			var img := Image.new()
			img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(SKY % [sky, half]))
			img.generate_mipmaps()
			_painted.append(ImageTexture.create_from_image(img))
	return _painted

## The painted sky's veils by uniform (veil_near, veil_near_under, ...), read once; none without the pack's.
static func veils() -> Dictionary:
	if _veils.is_empty() and FileAccess.file_exists(VEIL % [sky, "near", "over"]):
		for name in ["near", "far"]:
			for half in ["over", "under"]:
				var img := Image.new()
				img.load_png_from_buffer(FileAccess.get_file_as_bytes(VEIL % [sky, name, half]))
				_veils["veil_%s%s" % [name, "" if half == "over" else "_under"]] = ImageTexture.create_from_image(img)
	return _veils

## The painted sky's stars and black holes on mat; none without the pack's.
static func deepen(mat: ShaderMaterial) -> void:
	if _deep.is_empty():
		for half in ["over", "under"]:
			if FileAccess.file_exists(STARS % [sky, half]):
				_deep["stars" if half == "over" else "stars_under"] = _read(STARS % [sky, half])
		if FileAccess.file_exists(GRAIN):
			_deep["noise"] = _read(GRAIN)
		if FileAccess.file_exists(HOLE % HOLES[0][0]):
			_deep["hole"] = _layers(HOLE)
			_deep["hole_flow"] = _layers(HOLE_FLOW)
	for k: String in _deep:
		mat.set_shader_parameter(k, _deep[k])
	var at: Array[Vector4] = []
	var x: Array[Vector4] = []
	for h: Array in HOLES:
		var d := Pack4.TO_GODOT * Vector3(cos(h[2]) * cos(h[1]), cos(h[2]) * sin(h[1]), sin(h[2]))
		var side := d.cross(Vector3.UP).normalized().rotated(d, h[4])
		at.append(Vector4(d.x, d.y, d.z, h[3]))
		x.append(Vector4(side.x, side.y, side.z, cos(HOLE_REACH * h[3]) if _deep.has("hole") else 2.0))
	mat.set_shader_parameter("hole_at", at)
	mat.set_shader_parameter("hole_x", x)

## The black holes as hung: the way to each (world) and the half of its canvas (radians, as w).
static func holes() -> Array[Vector4]:
	var out: Array[Vector4] = []
	for h: Array in HOLES:
		var d := Pack4.TO_GODOT * Vector3(cos(h[2]) * cos(h[1]), cos(h[2]) * sin(h[1]), sin(h[2]))
		out.append(Vector4(d.x, d.y, d.z, h[3]))
	return out

## The holes' canvases at path, a layer each.
static func _layers(path: String) -> Texture2DArray:
	var layers: Array[Image] = []
	for h: Array in HOLES:
		var img := Image.new()
		img.load_png_from_buffer(FileAccess.get_file_as_bytes(path % h[0]))
		img.convert(Image.FORMAT_RGBA8)
		img.generate_mipmaps()
		layers.append(img)
	var out := Texture2DArray.new()
	out.create_from_images(layers)
	return out

static func _read(path: String) -> ImageTexture:
	var img := Image.new()
	img.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

## mat's sky seen from eye, the haze lit by spots (their first BEAMS; meta "lit": the m down each its beam is lit from and
## to) hiding it.
static func follow(mat: ShaderMaterial, eye: Vector3, spots: Array) -> void:
	var at: Array[Vector4] = []
	var way: Array[Vector4] = []
	var light: Array[Vector2] = []
	for k in BEAMS:
		var s: SpotLight3D = spots[k] if k < spots.size() else null
		if s == null or not s.is_visible_in_tree():
			at.append(Vector4.ZERO)
			way.append(Vector4.ZERO)
			light.append(Vector2.ZERO)
			continue
		var o := s.global_position
		var u := -s.global_basis.z.normalized()
		var c := s.light_color
		var lit: Vector2 = s.get_meta("lit", Vector2(0.0, s.spot_range))
		at.append(Vector4(o.x, o.y, o.z, lit.x))
		way.append(Vector4(u.x, u.y, u.z, tan(deg_to_rad(s.spot_angle))))
		light.append(Vector2(s.light_energy * s.light_volumetric_fog_energy * (0.3 * c.r + 0.59 * c.g + 0.11 * c.b), lit.y))
	mat.set_shader_parameter("eye", eye)
	mat.set_shader_parameter("beam_at", at)
	mat.set_shader_parameter("beam_way", way)
	mat.set_shader_parameter("beam_light", light)

## The void as env's sky (the light on the room stays env's own); nothing without the pack's faces.
static func hang(env: Environment) -> void:
	if far() == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("far", far())
	env.sky = Sky.new()
	env.sky.sky_material = mat
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	# it moves of its own (TIME): its light on the room taken over frames, never each frame whole
	env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	# a shaft's mist shows against it; what the room's haze takes of the void is given back
	env.volumetric_fog_sky_affect = 1.0
	mat.set_shader_parameter("gain", exp(env.volumetric_fog_density * env.volumetric_fog_length))
