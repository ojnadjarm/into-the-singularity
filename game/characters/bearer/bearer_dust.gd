class_name BearerDust
extends MultiMeshInstance3D
## The bearer's dust (T2315, dust.gdshader moves it): a puff off the floor at each step he plants, grains of his stone shed now and then
## at rest and in a burst when the slices shake him (shed()); a ring of COUNT, the oldest taken first; world coordinates.

const COUNT := 96
const SHADER := preload("res://characters/bearer/dust.gdshader")
## Where his feet stand at a plant and where a grain leaves him (his model's metres, his frame: +z ahead).
const FOOT := Vector3(0.1, 0.02, 0.16)
const SHEDS: Array[Vector3] = [Vector3(0.36, 1.02, 0.05), Vector3(-0.34, 0.98, 0.0), Vector3(0.25, 0.8, 0.22), Vector3(-0.2, 1.3, -0.18), Vector3(0.05, 1.12, 0.3)]

var him: Bearer
## Motes given out so far.
var emitted := 0
var _next := 0
var _now := 0.0
var _turns := INF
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
	var turns := rig.gait / TAU
	# a foot is planted as its phase comes round: +x his turns', -x half a turn on
	if rig.walk > 0.25 and is_finite(_turns):
		for side in [1.0, -1.0]:
			var off := 0.0 if side > 0.0 else 0.5
			if floorf(turns + off) != floorf(_turns + off):
				_step(side, rig.walk)
	_turns = turns
	_rest -= delta * rig.rest.w
	if _rest < 0.0:
		_rest = _rng.randf_range(4.0, 9.0)
		shed(_rng.randi_range(3, 6), SHEDS[_rng.randi_range(0, SHEDS.size() - 1)])

## A puff off the floor where a foot lands, kicked out ahead and to its side by his pace.
func _step(side: float, pace: float) -> void:
	var b := him.global_basis.orthonormalized()
	var at := him.global_transform * (Vector3(FOOT.x * side, FOOT.y, FOOT.z) * Bearer.SIZE)
	for k in roundi(lerpf(4.0, 8.0, pace)):
		_emit(at + b * Vector3(_rng.randf_range(-0.06, 0.06), 0.0, _rng.randf_range(-0.05, 0.08)), 1.0, 0.0 if side > 0.0 else -0.5, _rng.randf_range(0.9, 1.5))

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
