class_name Void4
extends RefCounted
## The void (A16): the sky where nothing else is drawn, the rest of the Well hanging in ochre haze, changing with the
## slice's w (materials/void.gdshader over the faces tools/void_bake.gd shot of the game's own hall).

const SHADER := preload("res://materials/void.gdshader")
const FACES := "res://pack/void/w%d.png"
const LAYERS := 3
## The haze's colour, linear: the hall's air (pack/rig.json).
const HAZE := Color(0.62, 0.45, 0.24)

## A face's side in the baked sheet (3 x 2 faces, each in a gutter), px.
const FACE := 1024
const GUTTER := 8

static var _far: CubemapArray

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

## The void as env's sky (the light on the room stays env's own); nothing without the pack's faces.
static func hang(env: Environment) -> void:
	if far() == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("far", far())
	mat.set_shader_parameter("haze", Look4.shown(HAZE))
	env.sky = Sky.new()
	env.sky.sky_material = mat
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	# a shaft's mist shows against it; what the room's haze takes of the void is given back
	env.volumetric_fog_sky_affect = 1.0
	mat.set_shader_parameter("gain", exp(env.volumetric_fog_density * env.volumetric_fog_length))
