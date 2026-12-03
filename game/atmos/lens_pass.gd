class_name LensPass
extends CompositorEffect
## T2290: the frame read again along light bent by the holes (lens.glsl) after the opaque and see-through draws, before
## the glow and the grade; nothing done when no hole's bending is in view. Low tier: one hole, open rooms only.

const SHADER := preload("res://atmos/lens.glsl")
const COPY := preload("res://atmos/lens_copy.glsl")
## How strongly light bends (1: the point lens), how many rings out it reaches, m from the eye where it starts and is whole.
const BEND := 1.0
const REACH := 3.0
const NEAR := Vector2(6.0, 9.0)
## m from the eye inside which nothing is read: his hand, his lantern.
const HAND := Vector2(1.2, 2.5)
## m from the eye past which stone may open onto the sky the bent way (from, whole).
const OPEN := Vector2(25.0, 40.0)
## Reaches past which a hole bends nothing: under a pixel there (lens.glsl's CUT).
const CUT := 2.0

## The tier: "low", "medium" or "high" (FOURD_TIER; "off": no lens, for a check). LENS_DEBUG: the frame as the
## lens sees it (1: the sky red, the near field black, the rest white; 2: white where it writes).
static var tier := OS.get_environment("FOURD_TIER").to_lower() if OS.has_environment("FOURD_TIER") else "medium"

var holes := 3
var _rd: RenderingDevice
var _shader: RID
var _pipe: RID
var _copier: RID
var _copy_pipe: RID
var _linear: RID
var _nearest: RID
var _copy: RID
var _size := Vector2i.ZERO

func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	_rd = RenderingServer.get_rendering_device()
	if _rd:
		RenderingServer.call_on_render_thread(_make)

## Whether the lens runs in a room open to the sky or shut, at the tier now; how many holes it bends by.
static func wanted(open: bool) -> bool:
	return tier != "off" and (open or tier != "low")

func setup(open: bool) -> void:
	enabled = wanted(open)
	holes = 1 if tier == "low" else 3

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

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd:
		for r in [_copy, _shader, _copier, _linear, _nearest]:
			if r.is_valid():
				_rd.free_rid(r)

func _render_callback(_type: int, data: RenderData) -> void:
	if not _pipe.is_valid() or Fall4.now.is_empty():
		return
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	var scene := data.get_render_scene_data() as RenderSceneDataRD
	if buffers == null or scene == null:
		return
	var proj := scene.get_cam_projection()
	var to_view := scene.get_cam_transform().basis.inverse()
	var p00 := proj.x.x
	var p11 := proj.y.y
	# the half diagonal of the view (rad): a hole farther off it than its reach bends nothing in the frame
	var diag := atan(sqrt(1.0 / (p00 * p00) + 1.0 / (p11 * p11)))
	var size := buffers.get_internal_size()
	var pc := PackedFloat32Array()
	var rect := Rect2()
	for i in 3:
		var h := Fall4.now[i] if i < mini(holes, Fall4.now.size()) else Vector4.ZERO
		var d := to_view * Vector3(h.x, h.y, h.z)
		var off := acos(clampf(-d.z, -1.0, 1.0))
		var on := h.w > 0.0 and off < diag + REACH * CUT * h.w
		if on:
			var r := _reach(d, REACH * CUT * h.w, p00, p11, Vector2(size))
			rect = r if rect.size == Vector2.ZERO else rect.merge(r)
		pc.append_array([d.x, d.y, d.z, h.w if on else 0.0])
	rect = rect.intersection(Rect2(Vector2.ZERO, Vector2(size)))
	if OS.has_environment("LENS_DEBUG"):
		# the check's masks cover the whole frame
		rect = Rect2(Vector2.ZERO, Vector2(size))
	if rect.size.x < 1.0 or rect.size.y < 1.0:
		return
	var box := Rect2i(Vector2i(rect.position.floor()), Vector2i(rect.end.ceil()) - Vector2i(rect.position.floor()))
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
	pc.append_array([p00, p11, proj.z.z, proj.w.z, BEND, REACH, NEAR.x, NEAR.y,
		size.x, size.y, float(OS.get_environment("LENS_DEBUG")), 0.0, HAND.x, HAND.y, OPEN.x, OPEN.y,
		box.position.x, box.position.y, box.end.x, box.end.y])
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
	var set := UniformSetCacheRD.get_cache(_shader, 0, [out, was, deep])
	var from := RDUniform.new()
	from.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	from.binding = 0
	from.add_id(color)
	var into := RDUniform.new()
	into.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	into.binding = 1
	into.add_id(_copy)
	var bytes := pc.to_byte_array()
	var edge := PackedFloat32Array([box.position.x, box.position.y, box.end.x, box.end.y]).to_byte_array()
	var groups := Vector2i(ceili(box.size.x / 8.0), ceili(box.size.y / 8.0))
	var list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _copy_pipe)
	_rd.compute_list_bind_uniform_set(list, UniformSetCacheRD.get_cache(_copier, 0, [from, into]), 0)
	_rd.compute_list_set_push_constant(list, edge, edge.size())
	_rd.compute_list_dispatch(list, groups.x, groups.y, 1)
	_rd.compute_list_add_barrier(list)
	_rd.compute_list_bind_compute_pipeline(list, _pipe)
	_rd.compute_list_bind_uniform_set(list, set, 0)
	_rd.compute_list_set_push_constant(list, bytes, bytes.size())
	_rd.compute_list_dispatch(list, groups.x, groups.y, 1)
	_rd.compute_list_end()

## The px rect a hole bends in: its cone of half angle a about d (view) as projected; the whole frame when the cone
## reaches behind the eye.
static func _reach(d: Vector3, a: float, p00: float, p11: float, size: Vector2) -> Rect2:
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	var out := Rect2()
	for k in 17:
		var q := d if k == 16 else cos(a) * d + sin(a) * (cos(TAU * k / 16.0) * u + sin(TAU * k / 16.0) * v)
		if q.z > -0.05:
			return Rect2(Vector2.ZERO, size)
		var at := (Vector2(p00 * q.x, p11 * q.y) / -q.z * 0.5 + Vector2(0.5, 0.5)) * size
		out = Rect2(at, Vector2.ZERO) if k == 0 else out.expand(at)
	return out
