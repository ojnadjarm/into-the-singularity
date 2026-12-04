class_name AirPass
extends CompositorEffect
## T2309, T2313: the air's light in one pass after the opaque and see-through draws (before the lens): every term held
## (add, drop) marched at a quarter of the frame's size (a half in tier high; air_pass.glsl) over the rect the terms
## cover, then added to the frame by a depth-aware upsample (air_up.glsl); nothing done while no term is held.

const MARCH := preload("res://atmos/air_pass.glsl")
const UP := preload("res://atmos/air_up.glsl")
## air_pass.glsl's layout: the header's vec4s, the most terms and boxes.
const HEAD := 8
const MAX_TERMS := 8
const MAX_BOXES := 64
## Per tier: the air's scale (1 / its size), steps along a ray, the most terms drawn.
const TIERS := {"low": [4, 6, 1], "medium": [4, 16, 2], "high": [2, 16, 4]}

## PASS_TIME: GPU timestamps "air<" and "air>" about the pass (a check reads them).
static var timed := OS.has_environment("PASS_TIME")
## The terms drawn, in the order added.
static var terms: Array[AirTerm] = []

var _rd: RenderingDevice
var _march: RID
var _march_pipe: RID
var _up: RID
var _up_pipe: RID
var _nearest: RID
var _buf: RID
var _lit: RID
var _size := Vector2i.ZERO

## t drawn from now on.
static func add(t: AirTerm) -> void:
	if not t in terms:
		terms.append(t)

## t no longer drawn.
static func drop(t: AirTerm) -> void:
	terms.erase(t)

## The tier's [scale, steps, terms] (LensPass.tier).
static func tier() -> Array:
	return TIERS.get(LensPass.tier, TIERS.medium)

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
	_buf = _rd.storage_buffer_create((HEAD + MAX_TERMS * AirTerm.VECS + 2 * MAX_BOXES) * 16)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd:
		for r in [_lit, _buf, _march, _up, _nearest]:
			if r.is_valid():
				_rd.free_rid(r)

func _render_callback(_type: int, data: RenderData) -> void:
	if not _march_pipe.is_valid() or terms.is_empty() or LensPass.tier == "off":
		return
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	var scene := data.get_render_scene_data() as RenderSceneDataRD
	if buffers == null or scene == null:
		return
	var t := tier()
	var scale: int = t[0]
	var size := buffers.get_internal_size()
	var small := Vector2i(ceili(size.x / float(scale)), ceili(size.y / float(scale)))
	var proj := scene.get_cam_projection()
	var cam := scene.get_cam_transform()
	var drawn := terms.slice(0, mini(terms.size(), mini(t[2], MAX_TERMS)))
	var rect := Rect2()
	for term: AirTerm in drawn:
		var r := _seen(term.bounds, cam, proj, Vector2(size))
		rect = r if rect.size == Vector2.ZERO else rect.merge(r)
	rect = rect.intersection(Rect2(Vector2.ZERO, Vector2(size)))
	if rect.size.x < 1.0 or rect.size.y < 1.0:
		return
	var lo := Vector2i(rect.position / scale)
	var hi := Vector2i((rect.end / scale).ceil()).min(small)
	# marched 2 texels wider than it is added: the upsample's kernel reads them (none stale from a frame before)
	var mlo := (lo - Vector2i(2, 2)).max(Vector2i.ZERO)
	var mhi := (hi + Vector2i(2, 2)).min(small)
	if small != _size or not _lit.is_valid():
		_resize(small)
	var head := PackedFloat32Array()
	var b := cam.basis
	head.append_array([b.x.x, b.x.y, b.x.z, 0.0, b.y.x, b.y.y, b.y.z, 0.0, b.z.x, b.z.y, b.z.z, 0.0,
		cam.origin.x, cam.origin.y, cam.origin.z, Loft4.w, proj.x.x, proj.y.y, proj.z.z, proj.w.z,
		size.x, size.y, small.x, small.y, drawn.size(), t[1], scale, Time.get_ticks_msec() / 1000.0,
		mlo.x, mlo.y, mhi.x, mhi.y])
	var boxes := PackedFloat32Array()
	for term: AirTerm in drawn:
		var v := term.vecs.duplicate()
		# its boxes' place in the list, and how many
		v[16] = boxes.size() / 8
		v[17] = mini(term.boxes.size() / 8, MAX_BOXES - boxes.size() / 8)
		boxes.append_array(term.boxes.slice(0, int(v[17]) * 8))
		head.append_array(v)
	head.resize((HEAD + MAX_TERMS * AirTerm.VECS) * 4)
	head.append_array(boxes)
	var bytes := head.to_byte_array()
	_rd.buffer_update(_buf, 0, bytes.size(), bytes)
	var deep := RDUniform.new()
	deep.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	deep.binding = 1
	deep.add_id(_nearest)
	deep.add_id(buffers.get_depth_layer(0))
	var lit := RDUniform.new()
	lit.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	lit.binding = 0
	lit.add_id(_lit)
	var buf := RDUniform.new()
	buf.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	buf.binding = 2
	buf.add_id(_buf)
	var color := RDUniform.new()
	color.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	color.binding = 0
	color.add_id(buffers.get_color_layer(0))
	var lit_in := RDUniform.new()
	lit_in.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	lit_in.binding = 2
	lit_in.add_id(_lit)
	var full_lo := lo * scale
	var full_hi := (hi * scale).min(size)
	var up := PackedFloat32Array([proj.x.x, proj.y.y, proj.z.z, proj.w.z, full_lo.x, full_lo.y, full_hi.x, full_hi.y,
		small.x, small.y, scale, float(OS.get_environment("AIR_DEBUG"))]).to_byte_array()
	if timed:
		_rd.capture_timestamp("air<")
	var list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _march_pipe)
	_rd.compute_list_bind_uniform_set(list, UniformSetCacheRD.get_cache(_march, 0, [lit, deep, buf]), 0)
	_rd.compute_list_dispatch(list, ceili((mhi.x - mlo.x) / 8.0), ceili((mhi.y - mlo.y) / 8.0), 1)
	_rd.compute_list_add_barrier(list)
	_rd.compute_list_bind_compute_pipeline(list, _up_pipe)
	_rd.compute_list_bind_uniform_set(list, UniformSetCacheRD.get_cache(_up, 0, [color, deep, lit_in]), 0)
	_rd.compute_list_set_push_constant(list, up, up.size())
	_rd.compute_list_dispatch(list, ceili((full_hi.x - full_lo.x) / 8.0), ceili((full_hi.y - full_lo.y) / 8.0), 1)
	_rd.compute_list_end()
	if timed:
		_rd.capture_timestamp("air>")

func _resize(small: Vector2i) -> void:
	if _lit.is_valid():
		_rd.free_rid(_lit)
	var f := RDTextureFormat.new()
	f.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	f.width = small.x
	f.height = small.y
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	_lit = _rd.texture_create(f, RDTextureView.new())
	_size = small

## The px rect a world box covers on the frame; the whole frame when it reaches behind the eye or is empty.
static func _seen(box: AABB, cam: Transform3D, proj: Projection, size: Vector2) -> Rect2:
	if box.size == Vector3.ZERO:
		return Rect2(Vector2.ZERO, size)
	var to_view := cam.affine_inverse()
	var out := Rect2()
	for k in 8:
		var q := to_view * box.get_endpoint(k)
		if q.z > -0.05:
			return Rect2(Vector2.ZERO, size)
		var at := (Vector2(proj.x.x * q.x, proj.y.y * q.y) / -q.z * 0.5 + Vector2(0.5, 0.5)) * size
		out = Rect2(at, Vector2.ZERO) if k == 0 else out.expand(at)
	return out
