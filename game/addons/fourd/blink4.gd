class_name Blink4
extends Mechanic4
## The blink along w (port of the pilot's frame, T1837): held, the slide turns a dial and he sees his place that far
## along w; let go, he is there if his body is free there, else he stays. His x y z never change.

## The dial's w a second at full slide, its reach each way, and a wheel notch.
const DIAL := 2.4
const DIAL_MAX := 3.0
const NOTCH := 0.25
## The rim about his view while held, an arm ahead, a ring (half-width, half-height, band width). Open: a whole ring of
## DUST motes in the colour of the side dialled (Slide4.ANA, KATA); shut: a stone-grey band with a GAP (rad) at the top.
const SHUT := Color(0.24, 0.25, 0.27)
const ARM := 1.0
const RIM := Vector3(1.15, 0.62, 0.008)
const DUST := 160
const GAP := 0.3
const SHADER := preload("res://addons/fourd/rim.gdshader")

var held := false
## How far along w from his the held blink lands.
var dial := 0.0
var _mesh: ImmediateMesh
var _mat: ShaderMaterial
var _drawn := false
## Seconds held (the dust drifts round).
var _t := 0.0

func _init() -> void:
	id = "blink"
	name = "Blink"
	does = "Hold Space (or A) and turn the dial with E/Q, the wheel or the triggers: you see your place that far along w; let go to be there, unless it is rock."
	verbs = PackedStringArray(["blink", "slide"])
	room = "res://rooms/blink.gd"

## His body stands free on w + d at his place.
static func open(w: Walker4, d: float) -> bool:
	return d != 0.0 and w.space.is_free(w.feet + Vector4(0, 0, 0, d), w.up)

func before(w: Walker4, i: Intent) -> void:
	if i.blink:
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
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	var n := MeshInstance3D.new()
	n.mesh = _mesh
	n.transform = Transform3D(Pack4.TO_GODOT, Vector3.ZERO)
	return n

## A ring about his view an arm ahead: whole dust where the held blink lands, a dark band with a gap where it does not.
func _draw(w: Walker4) -> void:
	_mesh.clear_surfaces()
	_drawn = held
	if not held:
		_t = 0.0
		return
	_t += Walker4.DT
	var b := w.basis()
	var r := Vector3(b[0].x, b[0].y, b[0].z)
	var u := Vector3(b[1].x, b[1].y, b[1].z)
	var e := w.eye()
	var c := Vector3(e.x, e.y, e.z) + Vector3(b[2].x, b[2].y, b[2].z) * ARM
	var at := func(a: float, out: float) -> Vector3: return c + r * cos(a) * (RIM.x + out) + u * sin(a) * (RIM.y + out)
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat)
	if open(w, dial):
		var col := (Slide4.ANA if dial > 0.0 else Slide4.KATA).srgb_to_linear()
		for k in DUST:
			var h := fposmod(sin(k * 12.9898) * 43758.5453, 1.0)
			var g := fposmod(h * 7.31, 1.0)
			var p: Vector3 = at.call(TAU * (k + h) / DUST + 0.15 * _t * (1.0 if k % 2 == 0 else -0.6), RIM.z * 2.0 * (g - 0.5))
			var s := RIM.z * (0.35 + 0.5 * h)
			col.a = 0.55 + 0.45 * sin(_t * (2.0 + 3.0 * g) + TAU * h)
			_mesh.surface_set_color(col)
			for q in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
				_mesh.surface_set_uv(Vector2(q[0] * 0.5 + 0.5, q[1] * 0.5 + 0.5))
				_mesh.surface_set_uv2(Vector2(1, 0))
				_mesh.surface_add_vertex(p + (r * q[0] + u * q[1]) * s)
	else:
		_mesh.surface_set_color(SHUT.srgb_to_linear())
		var n := 96
		for k in n:
			var a0 := PI / 2 + GAP + (TAU - 2.0 * GAP) * k / n
			var a1 := PI / 2 + GAP + (TAU - 2.0 * GAP) * (k + 1) / n
			var h := RIM.z * 0.5
			for v in [at.call(a0, -h), at.call(a1, -h), at.call(a1, h), at.call(a0, -h), at.call(a1, h), at.call(a0, h)]:
				_mesh.surface_set_uv(Vector2.ZERO)
				_mesh.surface_set_uv2(Vector2.ZERO)
				_mesh.surface_add_vertex(v)
	_mesh.surface_end()
