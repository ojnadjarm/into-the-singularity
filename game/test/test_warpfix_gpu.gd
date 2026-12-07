extends GutTest
## T2476: the Fall's warp (shock.glsl, as imported) on a frame that holds its own uv: none at rest, a great beat bends
## space about the great hole, bounded, round it and not far round, none with the hole behind him.

const SHADER := preload("res://fx/shock.glsl")
const SIZE := Vector2i(160, 90)
## The play's projection: fov 75 (height), 16:9.
const P11 := 1.3032
const P00 := P11 * 9.0 / 16.0

var rd: RenderingDevice
var shader: RID

func before_all() -> void:
	rd = RenderingServer.create_local_rendering_device()
	if rd:
		shader = rd.shader_create_from_spirv(SHADER.get_spirv())

func after_all() -> void:
	if rd:
		rd.free_rid(shader)
		rd.free()

## The pass on a frame whose texels hold their uv, sky depth, no shell, lens or rings: each pixel's uv shift (uv).
func _shift(hole: Vector3, rad: float) -> PackedVector2Array:
	var pipe := rd.compute_pipeline_create(shader)
	var f := RDTextureFormat.new()
	f.width = SIZE.x
	f.height = SIZE.y
	f.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	var out := rd.texture_create(f, RDTextureView.new())
	var uvs := PackedFloat32Array()
	for y in SIZE.y:
		for x in SIZE.x:
			uvs.append_array([(x + 0.5) / SIZE.x, (y + 0.5) / SIZE.y, 0.0, 1.0])
	f.format = RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	var frame := rd.texture_create(f, RDTextureView.new(), [uvs.to_byte_array()])
	var zero := PackedFloat32Array()
	zero.resize(SIZE.x * SIZE.y)
	f.format = RenderingDevice.DATA_FORMAT_R32_SFLOAT
	var depth := rd.texture_create(f, RDTextureView.new(), [zero.to_byte_array()])
	var s := RDSamplerState.new()
	s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	var linear := rd.sampler_create(s)
	var fall := rd.uniform_buffer_create(16, PackedFloat32Array([hole.x, hole.y, hole.z, rad]).to_byte_array())
	var us: Array[RDUniform] = []
	for b in 4:
		var u := RDUniform.new()
		u.binding = b
		u.uniform_type = [RenderingDevice.UNIFORM_TYPE_IMAGE, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER][b]
		for id in [[out], [linear, frame], [linear, depth], [fall]][b]:
			u.add_id(id)
		us.append(u)
	var set := rd.uniform_set_create(us, shader, 0)
	var pc := PackedFloat32Array()
	pc.resize(24)
	pc.append_array([P00, P11, -0.0002, 0.05, 0.0, 0.0, 0.0, 0.0])
	var bytes := pc.to_byte_array()
	var list := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(list, pipe)
	rd.compute_list_bind_uniform_set(list, set, 0)
	rd.compute_list_set_push_constant(list, bytes, bytes.size())
	rd.compute_list_dispatch(list, SIZE.x / 8 + 1, SIZE.y / 8 + 1, 1)
	rd.compute_list_end()
	rd.submit()
	rd.sync()
	var got := rd.texture_get_data(out, 0)
	var shift := PackedVector2Array()
	for y in SIZE.y:
		for x in SIZE.x:
			var o := (y * SIZE.x + x) * 8
			shift.append(Vector2(got.decode_half(o), got.decode_half(o + 2)) - Vector2((x + 0.5) / SIZE.x, (y + 0.5) / SIZE.y))
	for r in [set, fall, linear, depth, frame, out, pipe]:
		rd.free_rid(r)
	return shift

## The angle (rad) off way of pixel i's ray (view).
func _off(i: int, way: Vector3) -> float:
	var n := Vector2((i % SIZE.x + 0.5) / SIZE.x, (i / SIZE.x + 0.5) / SIZE.y) * 2.0 - Vector2.ONE
	return Vector3(n.x / P00, n.y / P11, -1.0).normalized().angle_to(way)

## The most a pixel is shifted, of those whose ray stands inside [from, to] rad off way.
func _most(shift: PackedVector2Array, way: Vector3, from: float, to: float) -> float:
	var m := 0.0
	for i in shift.size():
		var a := _off(i, way)
		if a >= from and a <= to:
			m = maxf(m, shift[i].length())
	return m

func test_at_rest_no_warp() -> void:
	if rd == null:
		pending("needs a GPU: tools/gpu-test.sh res://test/test_warpfix_gpu.gd")
		return
	var hole := Vector3(0.35, 0.2, -1.0).normalized()
	assert_lt(_most(_shift(hole, 0.0), hole, 0.0, PI), 2e-3, "no swell: the frame as drawn (a stale shock.glsl import bends it)")

func test_a_great_beat_bends_round_the_hole_not_far_round() -> void:
	if rd == null:
		pending("needs a GPU: tools/gpu-test.sh res://test/test_warpfix_gpu.gd")
		return
	var hole := Vector3(0.35, 0.2, -1.0).normalized()
	var shift := _shift(hole, Fall4.GULP.x * Fall4.SWAY)
	var near := _most(shift, hole, 0.0, 0.7)
	var far := _most(shift, hole, 1.1, PI)
	assert_between(near, 0.01, 0.06, "seen, never a broken view (uv)")
	assert_lt(far, 0.2 * near, "far round the hole space stands")

func test_the_hole_behind_him_bends_nothing_in_sight() -> void:
	if rd == null:
		pending("needs a GPU: tools/gpu-test.sh res://test/test_warpfix_gpu.gd")
		return
	var hole := Vector3(0.0, 0.0, 1.0)
	assert_lt(_most(_shift(hole, Fall4.GULP.x * Fall4.SWAY), hole, 0.0, PI), 2e-3)
