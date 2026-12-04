class_name BearerDust
extends MultiMeshInstance3D
## The bearer's dust (T2315, dust.gdshader moves it): grains of his stone shed now and then at rest and in a burst when the slices shake him (shed());
## T2317: no steps, no puffs: as he glides his wisps' tips leave a faint wake hung in the air; a ring of COUNT, the oldest taken first; world coordinates.

const COUNT := 96
const SHADER := preload("res://characters/bearer/dust.gdshader")
## s between his wake's motes at full pace; where a grain leaves him (his model's metres, his frame: +z ahead).
const WAKE := 0.07
const SHEDS: Array[Vector3] = [Vector3(0.36, 1.02, 0.05), Vector3(-0.34, 0.98, 0.0), Vector3(0.25, 0.8, 0.22), Vector3(-0.2, 1.3, -0.18), Vector3(0.05, 1.12, 0.3)]

var him: Bearer
## Motes given out so far.
var emitted := 0
var _next := 0
var _now := 0.0
var _wake := 0.0
var _rest := 4.0
var _rng := RandomNumberGenerator.new()
var _mat := ShaderMaterial.new()

func _init(bearer: Bearer) -> void:
	name = "BearerDust"
	him = bearer
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat.shader = SHADER
	var quad := QuadMesh.new()
	quad.material = _mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = COUNT
	for k in COUNT:
		multimesh.set_instance_custom_data(k, Color(-100.0, 0.0, 0.0, 0.0))
	_rng.seed = 2315

func _process(delta: float) -> void:
	_now += delta
	global_transform = Transform3D.IDENTITY
	custom_aabb = AABB(him.global_position - Vector3.ONE * 2.5, Vector3.ONE * 5.0)
	_mat.set_shader_parameter("now", _now)
	_mat.set_shader_parameter("fill", Vector3(him.rig.rim.r, him.rig.rim.g, him.rig.rim.b))
	var rig := him.rig
	_wake -= delta * rig.glide
	if rig.glide > 0.25 and _wake < 0.0:
		_wake = WAKE
		_trail()
	_rest -= delta * rig.rest.w
	if _rest < 0.0:
		_rest = _rng.randf_range(4.0, 9.0)
		shed(_rng.randi_range(3, 6), SHEDS[_rng.randi_range(0, SHEDS.size() - 1)])

## A mote of his wake, left where one of his wisps' tips is.
func _trail() -> void:
	var rig := him.rig
	var round := _rng.randf() * TAU
	var tip := Vector3(0.03 + 0.14 * sin(round), rig.hover + _rng.randf_range(0.02, 0.2), 0.14 * cos(round) - 0.06) + rig.tail
	_emit(him.global_transform * (tip * Bearer.SIZE), 1.0, 2.0, _rng.randf_range(1.2, 2.2))

## n grains of his stone fall off him from a place on him (his model's metres), a little apart, each landing in a puff.
func shed(n: int, from := Vector3.INF) -> void:
	for k in n:
		var p := from if from.is_finite() else SHEDS[_rng.randi_range(0, SHEDS.size() - 1)]
		var q := him.rig.at(p + Vector3(_rng.randf_range(-0.05, 0.05), _rng.randf_range(-0.04, 0.04), _rng.randf_range(-0.05, 0.05)))
		var at := him.global_transform * (q * Bearer.SIZE)
		_emit(at, maxf(0.05, q.y * Bearer.SIZE), 1.0, sqrt(q.y * Bearer.SIZE / 4.9) + 1.0, k * _rng.randf_range(0.04, 0.09))

## One mote at at (world): drop m it falls (a grain), kind as dust.gdshader's, s it lasts, s before it starts.
func _emit(at: Vector3, drop: float, kind: float, life: float, late := 0.0) -> void:
	multimesh.set_instance_transform(_next, Transform3D(him.global_basis.orthonormalized().scaled_local(Vector3.ONE * drop), at))
	multimesh.set_instance_custom_data(_next, Color(_now + late, kind, _rng.randf(), life))
	_next = (_next + 1) % COUNT
	emitted += 1
