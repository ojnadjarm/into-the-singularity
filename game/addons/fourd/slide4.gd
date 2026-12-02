class_name Slide4
extends Mechanic4
## Slide along w (the walker's own move) and its floor cue: marks on the ground about him, each a chalk line as long as
## the slide room there, ticked at each unit of w.

## The w a bar shows at most, and its metres a unit of w.
const CAP := 2.0
const SCALE := 0.2
## Metres between marks, on his ground's two axes.
const SPREAD := 0.8
const ANA := Color(1.0, 0.62, 0.25)
const KATA := Color(0.35, 0.65, 1.0)
## The cue's chalk: ANA and KATA at half saturation, L 32 (under L 40 graded and sharpened); its half width and ticks
## (along, half across) in m; fully faded this far from him.
const CHALK_ANA := Color(0.35, 0.283, 0.219)
const CHALK_KATA := Color(0.246, 0.3, 0.364)
const CHALK := 0.01
const TICK := Vector2(0.008, 0.02)
const FADE := 3.0
const CUE := preload("res://addons/fourd/cue.gdshader")

## [place on the ground, Space4.slide_room there (kata, ana)]; the first under his feet.
var marks: Array = []
var _mesh: ImmediateMesh
var _mat: ShaderMaterial

func _init() -> void:
	id = "slide"
	name = "Slide"
	does = "Hold E or Q to slide ana or kata along w; the floor marks how far you can."
	verbs = PackedStringArray(["slide"])
	room = "res://rooms/slide.gd"

## A mark's two bar lengths (kata, ana) for a slide room.
static func bar(r: Vector2) -> Vector2:
	return Vector2(minf(r.x, CAP), minf(r.y, CAP)) * SCALE

func step(w: Walker4, _i: Intent) -> void:
	var was := marks
	marks = [[w.feet, w.space.slide_room(w.feet, w.up)]]
	var ax := w.up.abs().max_axis_index()
	for a in [-1, 0, 1]:
		for b in [-1, 0, 1]:
			if a == 0 and b == 0:
				continue
			var p := w.feet
			p[(ax + 1) % 3] += a * SPREAD
			p[(ax + 2) % 3] += b * SPREAD
			var g := w.space.ground(p, w.up)
			if g < w.height() - Space4.STEP:
				continue
			p[ax] = g * signf(w.up[ax])
			if w.space.is_free(p, w.up):
				marks.append([p, w.space.slide_room(p, w.up)])
	if _mesh and marks != was:
		_draw(w)

func view() -> Node3D:
	_mesh = ImmediateMesh.new()
	_mat = ShaderMaterial.new()
	_mat.shader = CUE
	var n := MeshInstance3D.new()
	n.mesh = _mesh
	n.transform = Transform3D(Pack4.TO_GODOT, Vector3.ZERO)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

## Each mark: the kata line to his left on the ground, the ana line to his right, a tick at each unit of w.
func _draw(w: Walker4) -> void:
	_mesh.clear_surfaces()
	var r := w.orient.x
	var f := w.orient.z
	var lift := w.up * 0.01
	var him := Vector3(w.feet.x, w.feet.y, w.feet.z)
	var strokes := []
	for mk in marks:
		var p: Vector4 = mk[0]
		var c := Vector3(p.x, p.y, p.z) + lift
		var l := bar(mk[1])
		var fade := clampf(1.0 - c.distance_to(him) / FADE, 0.0, 1.0)
		var seed := fposmod(c.x * 3.7 + c.y * 5.3 + c.z * 7.1, 64.0)
		for side in [[-1.0, l.x, CHALK_KATA], [1.0, l.y, CHALK_ANA]]:
			if side[1] <= 0.0:
				continue
			var way: Vector3 = r * side[0]
			var col: Color = side[2].srgb_to_linear()
			col.a = fade
			var a := c + way * 0.03
			strokes.append([a, a + way * side[1], f * CHALK, col, seed + side[0]])
			for k in range(1, int(side[1] / SCALE + 1e-4) + 1):
				var t := a + way * (k * SCALE)
				strokes.append([t - f * TICK.y, t + f * TICK.y, way * TICK.x, col, seed + k * 1.3])
	if strokes.is_empty():
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat)
	for s in strokes:
		_stroke(s[0], s[1], s[2], s[3], s[4])
	_mesh.surface_end()

## A chalk stroke from a to b, h half its width: UV x m along, y across; UV2 x its seed.
func _stroke(a: Vector3, b: Vector3, h: Vector3, col: Color, seed: float) -> void:
	var l := a.distance_to(b)
	_mesh.surface_set_color(col)
	for v in [[a - h, 0.0, -1.0], [b - h, l, -1.0], [b + h, l, 1.0], [a - h, 0.0, -1.0], [b + h, l, 1.0], [a + h, 0.0, 1.0]]:
		_mesh.surface_set_uv(Vector2(v[1], v[2]))
		_mesh.surface_set_uv2(Vector2(seed, 0.0))
		_mesh.surface_add_vertex(v[0])
