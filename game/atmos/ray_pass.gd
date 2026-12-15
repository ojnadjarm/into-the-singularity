class_name RayPass
extends CompositorEffect
## T2630: the great hole's light streaming past the ruins that stand before it (ray.glsl at a part of the frame's
## size, added by ray_up.glsl) after the lens; nothing done while the hole is far off the view.

const MARCH := preload("res://atmos/ray.glsl")
const UP := preload("res://atmos/ray_up.glsl")
## The stream's scale (1 / its size), steps along a ray, the share of the way to the hole a ray reaches, a step's decay,
## the sky's light under which it streams nothing (linear).
const SCALE := 3
const STEPS := 40
const REACH := 0.75
const DECAY := 0.975
const FROM := 0.05
## How far about the hole the sky shines into the stream (rad), its colour by its strength (linear), rad off the view's
## edge past which the hole streams nothing in it.
const AROUND := 0.35
const LIGHT := Color(1.0, 0.66, 0.36) * 8.0
const OFF_VIEW := 0.6

var _rd: RenderingDevice
var _march: RID
var _march_pipe: RID
var _up: RID
var _up_pipe: RID
var _linear: RID
var _nearest: RID
var _rays: RID
var _size := Vector2i.ZERO

func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	_rd = RenderingServer.get_rendering_device()
	if _rd:
		RenderingServer.call_on_render_thread(_make)

func _make() -> void:
	_march = _rd.shader_create_from_spirv(MARCH.get_spirv())
	_march_pipe = _rd.compute_pipeline_create(_march)
	_up = _rd.shader_create_from_spirv(UP.get_spirv())
	_up_pipe = _rd.compute_pipeline_create(_up)
	var s := RDSamplerState.new()
	s.repeat_u = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	s.repeat_v = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	_nearest = _rd.sampler_create(s)
	s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	_linear = _rd.sampler_create(s)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd:
		for r in [_rays, _march, _up, _linear, _nearest]:
			if r.is_valid():
				_rd.free_rid(r)

func _render_callback(_type: int, data: RenderData) -> void:
	if not _march_pipe.is_valid() or Fall4.now.is_empty() or LensPass.tier == "off":
		return
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	var scene := data.get_render_scene_data() as RenderSceneDataRD
	if buffers == null or scene == null:
		return
	var proj := scene.get_cam_projection()
	var h := Fall4.now[0]
	var d := scene.get_cam_transform().basis.inverse() * Vector3(h.x, h.y, h.z)
	var p00 := proj.x.x
	var p11 := proj.y.y
	var diag := atan(sqrt(1.0 / (p00 * p00) + 1.0 / (p11 * p11)))
	if d.z > -0.05 or acos(clampf(-d.z, -1.0, 1.0)) > diag + OFF_VIEW:
		return
	var at := Vector2(p00 * d.x, p11 * d.y) / -d.z * 0.5 + Vector2(0.5, 0.5)
	var size := buffers.get_internal_size()
	var small := Vector2i(ceili(size.x / float(SCALE)), ceili(size.y / float(SCALE)))
	if small != _size or not _rays.is_valid():
		_resize(small)
	var color := buffers.get_color_layer(0)
	var out := RDUniform.new()
	out.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	out.binding = 0
	out.add_id(_rays)
	var frame := RDUniform.new()
	frame.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	frame.binding = 1
	frame.add_id(_linear)
	frame.add_id(color)
	var deep := RDUniform.new()
	deep.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	deep.binding = 2
	deep.add_id(_nearest)
	deep.add_id(buffers.get_depth_layer(0))
	var march := PackedFloat32Array([d.x, d.y, d.z, AROUND, p00, p11, at.x, at.y, small.x, small.y, STEPS, REACH,
		DECAY, FROM, 0.0, 0.0]).to_byte_array()
	var into := RDUniform.new()
	into.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	into.binding = 0
	into.add_id(color)
	var rays := RDUniform.new()
	rays.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	rays.binding = 1
	rays.add_id(_linear)
	rays.add_id(_rays)
	var up := PackedFloat32Array([LIGHT.r, LIGHT.g, LIGHT.b, size.x, size.y, 0.0, 0.0, 0.0]).to_byte_array()
	var list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _march_pipe)
	_rd.compute_list_bind_uniform_set(list, UniformSetCacheRD.get_cache(_march, 0, [out, frame, deep]), 0)
	_rd.compute_list_set_push_constant(list, march, march.size())
	_rd.compute_list_dispatch(list, ceili(small.x / 8.0), ceili(small.y / 8.0), 1)
	_rd.compute_list_add_barrier(list)
	_rd.compute_list_bind_compute_pipeline(list, _up_pipe)
	_rd.compute_list_bind_uniform_set(list, UniformSetCacheRD.get_cache(_up, 0, [into, rays]), 0)
	_rd.compute_list_set_push_constant(list, up, up.size())
	_rd.compute_list_dispatch(list, ceili(size.x / 8.0), ceili(size.y / 8.0), 1)
	_rd.compute_list_end()

func _resize(small: Vector2i) -> void:
	if _rays.is_valid():
		_rd.free_rid(_rays)
	var f := RDTextureFormat.new()
	f.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	f.width = small.x
	f.height = small.y
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	_rays = _rd.texture_create(f, RDTextureView.new())
	_size = small
