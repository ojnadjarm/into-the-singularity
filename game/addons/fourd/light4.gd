class_name Light4
extends Node
## A light's place along w: under a Light3D, it dims that light as the slice leaves its w and has its shadow drawn
## again when the slice moves (the bodies in it change with w, their transforms do not).

## Godot energy a watt of the film's point and spot lights (Blender: W / 4 pi per steradian, lambert's pi;
## test_rig_gpu.gd holds it).
const PER_WATT := 1.0 / (4.0 * PI * PI)

var w := 0.0
## How far along w its light carries.
var reach := 0.3
## Its energy seen from its own w.
var energy := 1.0
## While the slice moves it is shown again on one frame in every, at its turn: a rig's shadows share a slide's cost.
var every := 1
var turn := 0
## Bumped on a tick a body moved along w with no slide (M7's roots): every shadow is drawn again, at its turn.
static var stir := 0
var _seen := NAN
var _stir := 0

func _init(w_ := 0.0, energy_ := 1.0, reach_ := 0.3) -> void:
	w = w_
	energy = energy_
	reach = reach_

static func energy_of(watts: float) -> float:
	return watts * PER_WATT

## The share of its light that reaches a slice dw away: whole at its own w, none past the reach.
static func gain(dw: float, reach_: float) -> float:
	var x := dw / reach_
	return maxf(1.0 - x * x, 0.0)

func _ready() -> void:
	show_at(Loft4.w)
	var light := get_parent() as Light3D
	if Shade4.thick(self):
		Shade4.need(self)
	elif light:
		# the far shadows' twins are for thick lights only; out of its cull mask a twin shown, hidden or moved does not
		# draw its shadow again
		light.shadow_caster_mask &= ~Shade4.LAYER
		light.light_cull_mask &= ~Shade4.LAYER

func _process(_delta: float) -> void:
	if Loft4.w == _seen and stir == _stir:
		return
	if Engine.get_frames_drawn() % every == turn:
		show_at(Loft4.w)
	elif get_parent() is Light3D:
		# its light follows the slice each frame, its shadow waits for its turn
		get_parent().light_energy = energy * gain(w - Loft4.w, reach)

## The shadowed lights in ls take one turn each, one redraw a frame on a slide.
static func take_turns(ls: Array[Light4]) -> void:
	for i in ls.size():
		ls[i].every = ls.size()
		ls[i].turn = i

## The light as the slice at slice_w sees it; its shadow drawn again only when a caster in its range has a new cut.
func show_at(slice_w: float) -> void:
	var light: Light3D = get_parent()
	var redraw := light.shadow_enabled and (stir != _stir or is_nan(_seen) or _moved(light, minf(_seen, slice_w), maxf(_seen, slice_w)))
	_seen = slice_w
	_stir = stir
	light.light_energy = energy * gain(w - slice_w, reach)
	if redraw:
		# off and on: Godot draws a shadow again only when a body's transform changes, and a cut changes without one
		light.shadow_enabled = false
		light.shadow_enabled = true

## A shadow caster in the light's range is cut otherwise somewhere between slices a and b (any, on a bent slice).
static func _moved(light: Light3D, a: float, b: float) -> bool:
	if Twist4.bent:
		return true
	for l in Loft4.changing:
		if l.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and l.is_visible_in_tree() and l.changes(a, b) \
				and Shade4.in_beam(light, l.global_transform * l.get_aabb()):
			return true
	return false
