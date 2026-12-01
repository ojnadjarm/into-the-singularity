class_name Blink4
extends Mechanic4
## The blink along w (port of the pilot's frame, T1837): held, the slide turns a dial and he sees his place that far
## along w; let go, he is there if his body is free there, else he stays. His x y z never change.

## The dial's w a second at full slide, its reach each way, and a wheel notch.
const DIAL := 2.4
const DIAL_MAX := 3.0
const NOTCH := 0.25
## The rim about his view while held, an arm ahead (half-width, half-height, thickness): open, shut.
const OPEN := Color(0.55, 1.0, 0.75)
const SHUT := Color(1.0, 0.3, 0.25)
const ARM := 1.0
const RIM := Vector3(1.15, 0.62, 0.03)

var held := false
## How far along w from his the held blink lands.
var dial := 0.0
var _mesh: ImmediateMesh
var _mat: StandardMaterial3D
var _drawn := false

func _init() -> void:
	id = "blink"
	name = "Blink"
	does = "Hold F (or RB) and turn the dial with E/Q, the wheel or the triggers: you see your place that far along w; let go to be there, unless it is rock."
	verbs = PackedStringArray(["use", "slide"])
	room = "res://rooms/blink.gd"

## His body stands free on w + d at his place.
static func open(w: Walker4, d: float) -> bool:
	return d != 0.0 and w.space.is_free(w.feet + Vector4(0, 0, 0, d), w.up)

func before(w: Walker4, i: Intent) -> void:
	if i.use:
		held = true
		dial = clampf(dial + i.slide * DIAL * Walker4.DT, -DIAL_MAX, DIAL_MAX)
		i.slide = 0.0
		return
	if not held:
		return
	held = false
	if open(w, dial):
		w.feet.w += dial
		w.events.append("blink")
	elif dial != 0.0:
		w.events.append("refused")
	dial = 0.0

func slice_w(w: Walker4, at: float) -> float:
	return w.feet.w + dial if held else at

func step(w: Walker4, _i: Intent) -> void:
	if _mesh and (held or _drawn):
		_draw(w)

func view() -> Node3D:
	_mesh = ImmediateMesh.new()
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.vertex_color_use_as_albedo = true
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.no_depth_test = true
	var n := MeshInstance3D.new()
	n.mesh = _mesh
	n.transform = Transform3D(Pack4.TO_GODOT, Vector3.ZERO)
	return n

## A thin rim about his view an arm ahead, coloured by whether the held blink lands.
func _draw(w: Walker4) -> void:
	_mesh.clear_surfaces()
	_drawn = held
	if not held:
		return
	var b := w.basis()
	var r := Vector3(b[0].x, b[0].y, b[0].z)
	var u := Vector3(b[1].x, b[1].y, b[1].z)
	var e := w.eye()
	var c := Vector3(e.x, e.y, e.z) + Vector3(b[2].x, b[2].y, b[2].z) * ARM
	var x := r * RIM.x
	var y := u * RIM.y
	var t := RIM.z
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat)
	_mesh.surface_set_color(OPEN if open(w, dial) else SHUT)
	for q in [[c - x - y, c + x - y, u * t], [c - x + y - u * t, c + x + y - u * t, u * t], [c - x - y, c - x + y, -r * t],
			[c + x - y, c + x + y, r * t]]:
		var a: Vector3 = q[0]
		var d: Vector3 = q[1]
		var h: Vector3 = q[2]
		for v in [a, d, d + h, a, d + h, a + h]:
			_mesh.surface_add_vertex(v)
	_mesh.surface_end()
