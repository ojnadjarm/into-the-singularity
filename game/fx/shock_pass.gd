class_name ShockPass
extends CompositorEffect
## T2314: the frame read again through the shells of bent space Shock4 holds (shock.glsl), after the lens, before the
## glow and the grade; nothing dispatched while nothing bends.

const SHADER := preload("res://fx/shock.glsl")
const COPY := preload("res://atmos/lens_copy.glsl")

## Up to 3 shells, each [middle or a plane's normal (world), radius or the plane's place along its normal (world),
## m wide, bend, light, end (+ 4: a plane)]; the lens, the rings' height and phase, the slam; the rings' middle (world) and
## [rad a m, round middle (m), m where they start to end, m where they end, light]: they take the third shell's place.
## Whole values replaced by Shock4, read on the render thread.
var shells: Array = []
var term := Vector4.ZERO
var feet := Vector3.ZERO
var rings := [0.0, 0.0, 0.0, 0.0, 0.0]
## The way to the great hole (world) by the rad space is bent to it (Fall4.pull).
var pull := Vector3.ZERO

var _rd: RenderingDevice
var _shader: RID
var _pipe: RID
var _copier: RID
var _copy_pipe: RID
var _linear: RID
var _nearest: RID
var _copy: RID
var _fall: RID
var _size := Vector2i.ZERO

func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	_rd = RenderingServer.get_rendering_device()
	if _rd:
		RenderingServer.call_on_render_thread(_make)

## Anything bends now.
func busy() -> bool:
	return not shells.is_empty() or term.x != 0.0 or term.y != 0.0 or term.w != 0.0 or pull != Vector3.ZERO

func _make() -> void:
	_shader = _rd.shader_create_from_spirv(SHADER.get_spirv())
	_pipe = _rd.compute_pipeline_create(_shader)
	_copier = _rd.shader_create_from_spirv(COPY.get_spirv())
	_copy_pipe = _rd.compute_pipeline_create(_copier)
	var s := RDSamplerState.new()
	s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	s.repeat_u = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	s.repeat_v = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	_linear = _rd.sampler_create(s)
	s.min_filter = RenderingDevice.SAMPLER_FILTER_NEAREST
	s.mag_filter = RenderingDevice.SAMPLER_FILTER_NEAREST
	_nearest = _rd.sampler_create(s)
	_fall = _rd.uniform_buffer_create(16)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd:
		for r in [_copy, _shader, _copier, _linear, _nearest, _fall]:
			if r.is_valid():
				_rd.free_rid(r)

func _render_callback(_type: int, data: RenderData) -> void:
	var now := shells
	var t := term
	var g := rings
	var drawn := pull
	if not _pipe.is_valid() or (now.is_empty() and t.x == 0.0 and t.y == 0.0 and t.w == 0.0 and drawn == Vector3.ZERO):
		return
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	var scene := data.get_render_scene_data() as RenderSceneDataRD
	if buffers == null or scene == null:
		return
	var proj := scene.get_cam_projection()
	var cam := scene.get_cam_transform()
	var to_view := cam.basis.inverse()
	var size := buffers.get_internal_size()
	var a := PackedFloat32Array()
	var b := PackedFloat32Array()
	for i in 3:
		if i == 2 and t.y != 0.0:
			var f := to_view * (feet - cam.origin)
			a.append_array([f.x, f.y, f.z, g[3]])
			b.append_array([g[0], g[1], g[2], g[4]])
			continue
		if i >= now.size():
			a.append_array([0.0, 0.0, 0.0, 0.0])
			b.append_array([0.0, 0.0, 0.0, 0.0])
			continue
		var s: Array = now[i]
		var plane: bool = s[5] > 2.0
		var v: Vector3 = to_view * (s[0] if plane else s[0] - cam.origin)
		a.append_array([v.x, v.y, v.z, s[1] - cam.origin.dot(s[0]) if plane else s[1]])
		b.append_array([s[2], s[3], s[4], s[5]])
	var pc := a + b
	pc.append_array([proj.x.x, proj.y.y, proj.z.z, proj.w.z, t.x, t.y, t.z, t.w])
	var hole := to_view * Fall4.dir(0)
	_rd.buffer_update(_fall, 0, 16, PackedFloat32Array([hole.x, hole.y, hole.z, drawn.dot(Fall4.dir(0))]).to_byte_array())
	var color := buffers.get_color_layer(0)
	if size != _size:
		if _copy.is_valid():
			_rd.free_rid(_copy)
		var f := RDTextureFormat.new()
		f.format = _rd.texture_get_format(color).format
		f.width = size.x
		f.height = size.y
		f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
		_copy = _rd.texture_create(f, RDTextureView.new())
		_size = size
	var out := RDUniform.new()
	out.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	out.binding = 0
	out.add_id(color)
	var was := RDUniform.new()
	was.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	was.binding = 1
	was.add_id(_linear)
	was.add_id(_copy)
	var deep := RDUniform.new()
	deep.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	deep.binding = 2
	deep.add_id(_nearest)
	deep.add_id(buffers.get_depth_layer(0))
	var sway := RDUniform.new()
	sway.uniform_type = RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER
	sway.binding = 3
	sway.add_id(_fall)
	var into := RDUniform.new()
	into.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	into.binding = 1
	into.add_id(_copy)
	var bytes := pc.to_byte_array()
	var edge := PackedFloat32Array([0.0, 0.0, size.x, size.y]).to_byte_array()
	var groups := Vector2i(ceili(size.x / 8.0), ceili(size.y / 8.0))
	var list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _copy_pipe)
	_rd.compute_list_bind_uniform_set(list, UniformSetCacheRD.get_cache(_copier, 0, [out, into]), 0)
	_rd.compute_list_set_push_constant(list, edge, edge.size())
	_rd.compute_list_dispatch(list, groups.x, groups.y, 1)
	_rd.compute_list_add_barrier(list)
	_rd.compute_list_bind_compute_pipeline(list, _pipe)
	_rd.compute_list_bind_uniform_set(list, UniformSetCacheRD.get_cache(_shader, 0, [out, was, deep, sway]), 0)
	_rd.compute_list_set_push_constant(list, bytes, bytes.size())
	_rd.compute_list_dispatch(list, groups.x, groups.y, 1)
	_rd.compute_list_end()
