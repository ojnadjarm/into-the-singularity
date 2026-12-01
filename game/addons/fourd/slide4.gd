class_name Slide4
extends Mechanic4
## Slide along w (the walker's own move) and its floor cue: marks on the ground about him, each bar as long as the slide room there.

## The w a bar shows at most, and its metres a unit of w.
const CAP := 2.0
const SCALE := 0.2
## Metres between marks, on his ground's two axes.
const SPREAD := 0.8
const ANA := Color(1.0, 0.62, 0.25)
const KATA := Color(0.35, 0.65, 1.0)

## [place on the ground, Space4.slide_room there (kata, ana)]; the first under his feet.
var marks: Array = []
var _mesh: ImmediateMesh
var _mat: StandardMaterial3D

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
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.vertex_color_use_as_albedo = true
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var n := MeshInstance3D.new()
	n.mesh = _mesh
	n.transform = Transform3D(Pack4.TO_GODOT, Vector3.ZERO)
	return n

## Each mark: a dot, the kata bar to his left on the ground, the ana bar to his right.
func _draw(w: Walker4) -> void:
	_mesh.clear_surfaces()
	var r := w.orient.x
	var f := w.orient.z
	var lift := w.up * 0.01
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat)
	for mk in marks:
		var p: Vector4 = mk[0]
		var c := Vector3(p.x, p.y, p.z) + lift
		var l := bar(mk[1])
		_quad(c - r * 0.03, c + r * 0.03, f * 0.03, Color(0.85, 0.85, 0.8))
		if l.x > 0.0:
			_quad(c - r * (0.03 + l.x), c - r * 0.03, f * 0.015, KATA)
		if l.y > 0.0:
			_quad(c + r * 0.03, c + r * (0.03 + l.y), f * 0.015, ANA)
	_mesh.surface_end()

func _quad(a: Vector3, b: Vector3, h: Vector3, col: Color) -> void:
	_mesh.surface_set_color(col)
	for v in [a - h, b - h, b + h, a - h, b + h, a + h]:
		_mesh.surface_add_vertex(v)
