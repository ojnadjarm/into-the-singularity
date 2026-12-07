class_name Spell4
extends Mechanic4
## The light spell (M4): held, a ball of light gathers in his hand and the slide leans its aim along w; let go, it flies
## a 4D line (his view, leaned) and stops on the first rock. In his cut it is a sphere of radius sqrt(R² - dw²), a
## point as it leaves; its light carries REACH along w and finds the dust beside the cut (Lamp4.found); where it lands
## it flashes and leaves a mark that burns MARK s. Its cost: he holds MAX lights; a cast takes one, and it comes back to
## him when its mark has burned out (or it flew out far); with none left a cast is dry. A wick (Wick) a light lands by
## catches: its fire shows from the slices beside as a flame of its side's colour in a rim of embers, and once it is up
## its door steps aside along w, its outline left where it stood.

## Its radius in 4D, m a second, how far it flies.
const R := 0.35
const SPEED := 11.0
const FAR := 60.0
const MAX := 4
## Radians a second the held slide leans the aim along w, and the most.
const LEAN := 0.5
const LEAN_MAX := 0.9
## How far along w its light carries (under Shade4.THICK), and finds dust.
const REACH := 1.4
const DUST := 1.2
## Its light on dust, beside its light on stone: the dust is the news.
const DUST_LIGHT := 5.0
## A mark's radius in 4D, the seconds it burns, the flash's fall (s).
const MARK_R := 0.9
const MARK := 9.0
const FLASH := 0.09
## Seconds the newest mark lights the stone about it.
const GLOW := 4.0
## Watts: flying, the flash, a mark.
const WATTS := Vector3(40.0, 90.0, 9.0)
const HOT := Color(0.9, 0.95, 1.0)
const EMBER := Color(1.0, 0.45, 0.14)
## His hand from his eye (right, up, forward), and how far ahead its line meets his view's.
const HAND := Vector3(0.22, -0.2, 0.45)
const MEET := 12.0
## The pieces a flight is asked of the space by.
const STEP := 0.04
## An impact nearer than this stops him a beat (Shock4).
const NEAR := 10.0
## Seconds after a landing from which its light is an ember's: no shadow, no dust found, a short range.
const EMBER_AT := 0.5
## m in 4D from a wick within which a landing lights it; seconds its fire takes to rise, then its door to step aside.
const CATCH := 1.5
const GO := 0.8
const DOOR := 1.4
## Seconds a door's outline stays after it has gone.
const LINGER := 1.6
const CORE := preload("res://addons/fourd/spell_core.gdshader")
const CARD := preload("res://addons/fourd/spell.gdshader")
const GHOST := preload("res://addons/fourd/wick.gdshader")

## A spell on its line, or landed: where, its face's normal, the seconds since.
class Ball:
	var at: Vector4
	var dir: Vector4
	var flown := 0.0
	var landed := false
	var t := 0.0
	var normal := Vector3.ZERO
	var burst := false

	func alive() -> bool:
		return not landed or t < MARK

	func watts() -> float:
		if not landed:
			return WATTS.x
		return WATTS.y * exp(-t / FLASH) + WATTS.z * pow(maxf(0.0, 1.0 - t / GLOW), 1.5)

## A wick in a space (Space4.wicks): where it stands in 4D, the door it holds shut until a light lands by it.
class Wick:
	var at: Vector4
	var door: Body4
	## The door's shift when open: off his w.
	var open := 1.2
	var lit := false
	## Seconds since it caught, and since its door was open; its door has started.
	var t := 0.0
	var gone := 0.0
	var going := false

	func _init(at_: Vector4, door_: Body4 = null) -> void:
		at = at_
		door = door_

## A wick's fire as lit: a light at its place and w, thick enough along w to carry to the slices beside; it rises as
## the wick catches. From a slice its light reaches it shows through stone that stands on that slice alone (ghost).
class Fire extends OmniLight3D:
	## The ghost's half size (m), and how far over the wick its middle stands.
	const SIZE := 1.3
	const OVER := 0.3

	var wick: Wick
	var ghost := MeshInstance3D.new()
	var _light: Light4
	var _full: float
	var _reach: float

	func _init(wick_: Wick, watts: float, reach: float) -> void:
		wick = wick_
		position = Vector3(wick.at.x, wick.at.y, wick.at.z)
		light_color = EMBER.lerp(Color.WHITE, 0.35)
		omni_range = 14.0
		# no shadow: from its own w its light comes round a wall that stands on his w alone
		light_volumetric_fog_energy = Look4.LAMP_AIR
		_full = Light4.energy_of(watts) * (Look4.HAND if Look4.rendered else 1.0)
		_light = Light4.new(wick.at.w, 0.0, reach)
		add_child(_light)
		_reach = reach
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * 2.0 * SIZE
		var mat := ShaderMaterial.new()
		mat.shader = GHOST
		ghost.mesh = quad
		ghost.material_override = mat
		ghost.position = Vector3(0, 0, OVER)
		ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.extra_cull_margin = SIZE
		add_child(ghost)

	## How strong its ghost shows from the slice at w: its fire's share by the light that reaches there.
	func shows(w: float) -> float:
		return _light.energy / _full * Light4.gain(wick.at.w - w, _reach)

	func _process(delta: float) -> void:
		var to := _full if wick.lit else 0.0
		if _light.energy != to:
			_light.energy = move_toward(_light.energy, to, _full * delta / GO)
			_light.show_at(Loft4.w)
		visible = _light.energy > 0.0
		if visible:
			var mat: ShaderMaterial = ghost.material_override
			mat.set_shader_parameter("side", Slide4.ANA if wick.at.w > Loft4.w else Slide4.KATA)
			mat.set_shader_parameter("lit", shows(Loft4.w))
			mat.set_shader_parameter("t", wick.t)

var balls: Array[Ball] = []
## Seconds the cast has been held, and its lean (rad, ana over 0).
var held := 0.0
var lean := 0.0
## Where the last one landed.
var hit := Vector4.ZERO
## What a wick did this tick, for his view to answer: [Shock4 beat, where].
var beats: Array = []
var _view: View

func _init() -> void:
	id = "spell"
	name = "Light spell"
	does = "Hold the mouse button (or C) and a light gathers; E/Q lean its aim along w. Let go: it flies its line, through the rooms beside yours too, and burns where it lands."
	verbs = PackedStringArray(["cast", "slide"])
	room = "res://rooms/spell.gd"

## The lights he holds: MAX but those alive.
func left() -> int:
	return MAX - balls.size()

## A ball of radius r as a slice dw from its middle cuts it.
static func radius(dw: float, r := R) -> float:
	return sqrt(maxf(0.0, r * r - dw * dw))

## The 4D line of a view along fwd leaned along w.
static func aim(fwd: Vector3, lean_: float) -> Vector4:
	var f := fwd.normalized() * cos(lean_)
	return Vector4(f.x, f.y, f.z, sin(lean_))

## How far from `from` along dir the air ends at the first rock, a collider or stone only drawn, or far.
static func first_rock(space: Space4, from: Vector4, dir: Vector4, far: float) -> float:
	var t := _first_solid(space, from, dir, far)
	return space.drawn.first(from, dir, t) if space.drawn else t

static func _first_solid(space: Space4, from: Vector4, dir: Vector4, far: float) -> float:
	var t := 0.0
	while t < far:
		var u := minf(t + STEP, far)
		if space.solid(from + dir * u):
			for k in 8:
				var m := (t + u) / 2.0
				if space.solid(from + dir * m):
					u = m
				else:
					t = m
			return t
		t = u
	return far

## The face the air at p lies before: away from the rock beside it, back along dir when there is none.
static func face(space: Space4, p: Vector4, dir: Vector4) -> Vector3:
	if space.drawn and space.drawn.at.distance_to(Vector3(p.x, p.y, p.z)) < 0.02:
		return space.drawn.normal
	var n := Vector3.ZERO
	for a in 3:
		for s in [-1.0, 1.0]:
			var d := Vector4.ZERO
			d[a] = s * 0.08
			if space.solid(p + d):
				n[a] -= s
	return n.normalized() if n != Vector3.ZERO else -Vector3(dir.x, dir.y, dir.z).normalized()

## The colour of light dw off the slice, of a ball of radius r: ochre ana, blue kata.
static func tint(dw: float, r := R) -> Color:
	return HOT.lerp(Slide4.ANA if dw > 0.0 else Slide4.KATA, clampf(absf(dw) / r, 0.0, 1.0))

## His hand, where a spell starts: his eye when the hand is in rock.
func hand(w: Walker4) -> Vector4:
	var b := w.basis()
	var eye := w.eye()
	var h := eye + b[0] * HAND.x + b[1] * HAND.y + b[2] * HAND.z
	h.w = eye.w
	return eye if w.space.solid(h) else h

## The line a spell let go now would fly: from his hand to where his view's leaned line is MEET ahead.
func line(w: Walker4) -> Vector4:
	var f := w.basis()[2]
	return (w.eye() + aim(Vector3(f.x, f.y, f.z), lean) * MEET - hand(w)).normalized()

func before(w: Walker4, i: Intent) -> void:
	if i.cast:
		if held == 0.0 and w.space.drawn:
			w.space.drawn.warm()
		held += Walker4.DT
		lean = clampf(lean + i.slide * LEAN * Walker4.DT, -LEAN_MAX, LEAN_MAX)
		i.slide = 0.0
		return
	if held > 0.0:
		w.events.append("cast" if cast(hand(w), line(w)) else "dry")
		held = 0.0
		lean = 0.0

## A spell from a place along a 4D line, or null with no light left.
func cast(from: Vector4, dir: Vector4) -> Ball:
	if left() == 0:
		return null
	var b := Ball.new()
	b.at = from
	b.dir = dir.normalized()
	balls.append(b)
	return b

func step(w: Walker4, _i: Intent) -> void:
	for b in balls:
		_fly(w, b)
	balls = balls.filter(func(b: Ball) -> bool: return b.alive())
	var found := []
	for b in balls:
		if b.landed and b.t >= EMBER_AT:
			continue
		var c := tint(b.at.w - w.feet.w).srgb_to_linear() * Light4.energy_of(b.watts()) * DUST_LIGHT
		found.append([Pack4.TO_GODOT * Vector3(b.at.x, b.at.y, b.at.z), b.at.w, DUST, Vector3(c.r, c.g, c.b)])
	Lamp4.found = found
	_wicks(w)
	if _view:
		_view.draw(self, w)

## A wick catches from a light landed within CATCH of it in 4D; once its fire is up its door moves toward open, never
## onto him.
func _wicks(w: Walker4) -> void:
	beats.clear()
	for wk: Wick in w.space.wicks:
		if not wk.lit:
			for b in balls:
				if not wk.lit and b.landed and b.t < MARK and b.at.distance_to(wk.at) < CATCH:
					wk.lit = true
					wk.t = 0.0
					wk.gone = 0.0
					wk.going = false
					w.events.append("wick")
					beats.append(["wake", wk.at])
			continue
		wk.t += Walker4.DT
		if wk.door == null or wk.t < GO:
			continue
		if wk.door.shift == wk.open:
			wk.gone += Walker4.DT
			continue
		var was := wk.door.shift
		wk.door.shift = move_toward(was, wk.open, absf(wk.open) / DOOR * Walker4.DT)
		if not w.space.is_free(w.feet, w.up):
			wk.door.shift = was
			continue
		Light4.stir += 1
		if not wk.going:
			wk.going = true
			w.events.append("door")
			var mid: Vector3 = wk.door.parts[0].aabb().get_center()
			beats.append(["impact_far", Vector4(mid.x, mid.y, mid.z, w.feet.w + signf(wk.open))])
		if wk.door.shift == wk.open:
			w.events.append("open")

## A tick of a spell's flight: it lands on the first rock of its line, and goes out FAR along it.
func _fly(w: Walker4, b: Ball) -> void:
	if b.landed:
		b.t += Walker4.DT
		return
	var d := SPEED * Walker4.DT
	var t := first_rock(w.space, b.at, b.dir, d)
	b.at += b.dir * t
	b.flown += t
	if t < d:
		b.landed = true
		b.normal = face(w.space, b.at, b.dir)
		hit = b.at
		# a landing he can see: his view answers it
		if absf(b.at.w - w.feet.w) < REACH:
			var near := Vector3(b.at.x - w.feet.x, b.at.y - w.feet.y, b.at.z - w.feet.z).length() < NEAR
			w.events.append("impact" if near else "impact_far")
	elif b.flown >= FAR:
		b.landed = true
		b.t = MARK

## The share of the spells' light on p: by its w's distance from each, none through rock in p's own slice.
func lit(space: Space4, p: Vector4) -> float:
	var out := 0.0
	for b in balls:
		var g := Light4.gain(b.at.w - p.w, REACH)
		if g > out and not space.shaded(Vector3(b.at.x, b.at.y, b.at.z), Vector3(p.x, p.y, p.z), p.w, 0.0):
			out = g
	return out

func view() -> Node3D:
	_view = View.new()
	return _view

## A speck of its light in the air, a place in 4D: a spark thrown by a landing, a mote left where it flew.
class Mote:
	var at: Vector4
	var v: Vector4
	var age := 0.0
	var life := 1.0
	var size := 0.03
	var kind := 2.0
	var seed := 0.0
	var fall := 0.0

## The spells drawn (pack coordinates): each ball's cut, glow, tail and light; a landing's sparks, mark and light; the
## light gathering in his hand and the motes along its line.
class View extends Node3D:
	const CAP := 360
	## The tail's length (m); sparks a landing throws; motes along a held aim and m between them.
	const TAIL := 2.4
	const SPARKS := 30
	const AIM := 22
	const AIM_GAP := 0.5
	## Seconds a held light takes to gather.
	const GATHER := 0.4
	## m a ball flies before it sheds motes.
	const SHED := 2.0
	## Its light's range flying, and an ember's (m).
	const RANGE := Vector2(9.0, 5.0)
	## Seconds a landing's light runs out along its stone's cracks.
	const RING := 0.45
	## Sparks a tick a door sheds as it leaves, and the share of its way on which it does.
	const SHED_DOOR := 2
	const LEAVES := 0.6

	var cores: Array[MeshInstance3D] = []
	var mats: Array[ShaderMaterial] = []
	var lights: Array[OmniLight3D] = []
	var motes: Array[Mote] = []
	var _cards := MultiMesh.new()
	var _buf := PackedFloat32Array()
	var _n := 0
	var _rng := RandomNumberGenerator.new()
	var _pips := Pips.new()

	func _init() -> void:
		transform = Transform3D(Pack4.TO_GODOT, Vector3.ZERO)
		_rng.seed = 4
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 64
		ball.rings = 32
		# one more than MAX: the light in his hand
		for i in MAX + 1:
			var mat := ShaderMaterial.new()
			mat.shader = CORE
			mat.set_shader_parameter("ana", Slide4.ANA)
			mat.set_shader_parameter("kata", Slide4.KATA)
			var core := MeshInstance3D.new()
			core.mesh = ball
			core.material_override = mat
			core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			core.visible = false
			add_child(core)
			cores.append(core)
			mats.append(mat)
			var l := OmniLight3D.new()
			l.omni_range = RANGE.x
			l.omni_attenuation = 2.0
			l.omni_shadow_mode = OmniLight3D.SHADOW_CUBE
			l.shadow_normal_bias = 3.0
			l.shadow_blur = 2.0
			l.light_volumetric_fog_energy = Look4.LAMP_AIR
			l.visible = false
			l.add_child(Light4.new(0.0, 0.0, REACH))
			add_child(l)
			lights.append(l)
		var quad := QuadMesh.new()
		quad.size = Vector2(2, 2)
		_cards.transform_format = MultiMesh.TRANSFORM_3D
		_cards.use_colors = true
		_cards.use_custom_data = true
		_cards.mesh = quad
		_cards.instance_count = CAP
		_cards.visible_instance_count = 0
		_buf.resize(CAP * 20)
		var mat := ShaderMaterial.new()
		mat.shader = CARD
		var n := MultiMeshInstance3D.new()
		n.multimesh = _cards
		n.material_override = mat
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3.ONE * -1e4, Vector3.ONE * 2e4)
		add_child(n)
		var hud := CanvasLayer.new()
		hud.layer = 5
		hud.add_child(_pips)
		add_child(hud)

	func _exit_tree() -> void:
		Lamp4.found = []

	## p's w off the slice there (a bent slice: its own w over p).
	static func _dw(p: Vector4, field: Callable) -> float:
		return p.w - (field.call(Vector3(p.x, p.y, p.z)) if field.is_valid() else Loft4.w)

	func draw(sp: Spell4, w: Walker4) -> void:
		_pips.show_of(sp)
		var p4 := get_parent() as Player4
		for b in sp.beats:
			if p4:
				p4.shock.fire(b[0], Pack4.TO_GODOT * Vector3(b[1].x, b[1].y, b[1].z), signf(b[1].w - w.feet.w))
		var doors: Array = w.space.wicks.filter(func(k: Wick) -> bool: return k.going and k.gone < LINGER)
		if sp.balls.is_empty() and motes.is_empty() and sp.held == 0.0 and _n == 0 and not lights[MAX].visible and doors.is_empty():
			return
		_n = 0
		var field := w.space.field
		for k: Wick in doors:
			_door(k, w)
		# one shadow among them, the newest's until its flash is over: each one more costs a cube a frame
		var newest: Ball = sp.balls.back() if not sp.balls.is_empty() else null
		for i in MAX:
			if i >= sp.balls.size():
				cores[i].visible = false
				lights[i].visible = false
				continue
			var b := sp.balls[i]
			var p := Vector3(b.at.x, b.at.y, b.at.z)
			var dw := _dw(b.at, field)
			if b.landed:
				cores[i].visible = false
				if not b.burst:
					b.burst = true
					_burst(b)
				var f := exp(-b.t / FLASH)
				var u := b.t / MARK
				var share := Spell4.radius(dw, MARK_R) / MARK_R
				var c := Spell4.tint(dw, MARK_R)
				_card(p + b.normal * 0.15, R * (1.6 + 3.4 * f) * share, c, 0.0, 0.5, 0.8 * f + 0.1 * (1.0 - u) * (1.0 - u), f)
				# its light runs out along the stone's cracks from where it met it
				if b.t < RING:
					var g := b.t / RING
					_card(p + b.normal * 0.02, R * (1.0 + 7.0 * sqrt(g)) * share, c, 7.0, float(i) * 0.23, 2.2, g * g, _facing(b.normal))
				var side := Slide4.ANA if dw > 0.0 else Slide4.KATA
				_card(p + b.normal * 0.012, 0.6 * share, EMBER.lerp(side, 1.0 - share), 3.0, float(i) * 0.31 + 0.1, 1.8, u, _facing(b.normal))
				# an older mark is its embers alone: each light alive costs a frame near 1 ms
				_light(i, p + b.normal * (0.45 + 0.25 * f), c, b, b == newest and b.t < EMBER_AT, b.t < GLOW and (b == newest or b.t < EMBER_AT))
			else:
				var r := Spell4.radius(dw)
				var c := Spell4.tint(dw)
				cores[i].visible = r > 0.0
				cores[i].position = p
				cores[i].scale = Vector3.ONE * maxf(r, 1e-3)
				var lc := c.srgb_to_linear()
				mats[i].set_shader_parameter("tint", Vector3(lc.r, lc.g, lc.b))
				mats[i].set_shader_parameter("dw", clampf(dw / R, -1.0, 1.0))
				_card(p, r * 3.0, c, 4.0, float(i) * 0.37, 1.5, 0.0)
				# the whole ball about its cut: the more of it lies beside his slice, the more its outline shows, and
				# flies on there until its light no longer reaches
				var off := absf(dw)
				var beside := smoothstep(0.0, R, off) * (1.0 - smoothstep(R, REACH, off))
				_card(p, R / 0.9, Slide4.ANA if dw > 0.0 else Slide4.KATA, 5.0, float(i) * 0.19, 1.3 * beside, 0.0)
				# its tail, each end as wide as the slice cuts a ball there
				var long := minf(TAIL, b.flown)
				var q := b.at - b.dir * long
				var rq := Spell4.radius(_dw(q, field))
				var wide := maxf(r, rq)
				if long > 0.05 and wide > 0.0:
					var mid := (b.at + q) / 2.0
					var half := Vector3(b.dir.x, b.dir.y, b.dir.z) * long / 2.0
					_card(Vector3(mid.x, mid.y, mid.z), 1.0, Spell4.tint(_dw(mid, field)), 6.0, float(i) * 0.41, 1.1, r / wide,
						Basis(half, Vector3(wide, 0, 0), Vector3(0, 0, 1)), rq / wide)
				# none by his eye, where a mote is a disc
				if b.flown > SHED:
					var m := Mote.new()
					m.at = b.at + Vector4(_rng.randfn(), _rng.randfn(), _rng.randfn(), _rng.randfn()) * R * 0.3
					m.v = Vector4(_rng.randfn(), _rng.randfn(), _rng.randfn(), 0.0) * 0.12
					m.life = _rng.randf_range(1.0, 2.2)
					m.size = _rng.randf_range(0.012, 0.028)
					m.seed = _rng.randf()
					motes.append(m)
				_light(i, p, c, b, b == newest)
		_motes(w, field)
		_hand(sp, w, field)
		_cards.buffer = _buf
		_cards.visible_instance_count = _n

	## A door stepping aside: its outline stands where it stood, on his side of it, brighter as its wood leaves his
	## slice and fading once it is gone; its edge sheds sparks that leave along w the way it went.
	func _door(k: Wick, w: Walker4) -> void:
		var box: AABB = k.door.parts[0].aabb()
		var mid := box.get_center()
		var n := box.size.min_axis_index()
		var v := 2 if n != 2 else 1
		var u := 3 - n - v
		var bx := Vector3.ZERO
		var by := Vector3.ZERO
		var bz := Vector3.ZERO
		bx[u] = box.size[u] / 2.0
		by[v] = box.size[v] / 2.0
		bz[n] = 1.0
		var b := Basis(bx, by, bz)
		var side := signf(w.eye()[n] - mid[n])
		var s := k.door.shift / k.open
		var fade := 1.0 - k.gone / LINGER
		var face := mid + b.z * (box.size[n] / 2.0 + 0.012) * side
		_card(face, 1.0, Slide4.ANA if k.open > 0.0 else Slide4.KATA, 8.0, 0.0, 1.5 * smoothstep(0.0, 0.42, s) * fade * fade, s, b)
		if s >= LEAVES:
			return
		for i in SHED_DOOR:
			var at := face + b.x * _rng.randf_range(-1.0, 1.0) + b.y * _rng.randf_range(-1.0, 1.0)
			var e := _rng.randi() % 4
			at[u if e < 2 else v] = mid[u if e < 2 else v] + (box.size[u if e < 2 else v] / 2.0) * (1.0 if e % 2 else -1.0)
			var m := Mote.new()
			m.at = Vector4(at.x, at.y, at.z, w.feet.w)
			var d := Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()) * 0.35 + b.z * side * 0.6
			m.v = Vector4(d.x, d.y, d.z, signf(k.open) * _rng.randf_range(0.2, 0.9))
			m.life = _rng.randf_range(0.4, 1.0)
			m.size = _rng.randf_range(0.007, 0.018)
			m.kind = 1.0
			m.seed = _rng.randf()
			m.fall = 2.5
			motes.append(m)

	## A landing's sparks: thrown off its face, each with its own way along w, so some leave the slice.
	func _burst(b: Ball) -> void:
		for k in SPARKS:
			var d := Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()).normalized()
			if d.dot(b.normal) < 0.0:
				d = d.bounce(b.normal)
			var v := d * _rng.randf_range(1.0, 4.5) + b.normal * _rng.randf_range(0.5, 2.5)
			var m := Mote.new()
			m.at = b.at + Vector4(b.normal.x, b.normal.y, b.normal.z, 0.0) * 0.05
			m.v = Vector4(v.x, v.y, v.z, _rng.randf_range(-1.0, 1.0))
			m.life = _rng.randf_range(0.35, 1.1)
			m.size = _rng.randf_range(0.012, 0.03)
			m.kind = 1.0
			m.seed = _rng.randf()
			m.fall = 7.0
			motes.append(m)

	func _motes(w: Walker4, field: Callable) -> void:
		var dt := Walker4.DT
		var down := Vector4(w.up.x, w.up.y, w.up.z, 0.0) * -dt
		var live: Array[Mote] = []
		for m in motes:
			m.age += dt
			if m.age >= m.life:
				continue
			m.v += down * m.fall
			m.at += m.v * dt
			live.append(m)
			var dw := _dw(m.at, field)
			_card(Vector3(m.at.x, m.at.y, m.at.z), m.size * Spell4.radius(dw) / R, Spell4.tint(dw), m.kind, m.seed, 3.0 if m.kind == 1.0 else 1.6, m.age / m.life)
		motes = live

	## The light gathering in his hand while held, in the colour of its lean; motes along its line, each as the slice
	## cuts a ball there, so a leaned line thins to nothing where it leaves his slice.
	func _hand(sp: Spell4, w: Walker4, field: Callable) -> void:
		var orb := cores[MAX]
		orb.visible = sp.held > 0.0 and sp.left() > 0
		lights[MAX].visible = orb.visible
		if not orb.visible:
			return
		var g := minf(sp.held / GATHER, 1.0)
		var from := sp.hand(w)
		var dir := sp.line(w)
		var c := Spell4.tint(sp.lean / LEAN_MAX * R)
		var p := Vector3(from.x, from.y, from.z)
		orb.position = p
		orb.scale = Vector3.ONE * (0.008 + 0.02 * g) * (1.0 + 0.08 * sin(sp.held * 40.0))
		var lc := c.srgb_to_linear()
		mats[MAX].set_shader_parameter("tint", Vector3(lc.r, lc.g, lc.b))
		_card(p, 0.16 * g, c, 0.0, 0.2, 0.6 * g, 0.0)
		# the lights he still holds turn about the one gathering
		var b := w.basis()
		for k in sp.left() - 1:
			var a := sp.held * 3.0 + TAU * k / maxi(sp.left() - 1, 1)
			var o := (b[0] * cos(a) + b[1] * sin(a)) * 0.05
			_card(p + Vector3(o.x, o.y, o.z), 0.006, HOT, 1.0, 0.0, 2.0 * g, 0.3)
		var l := lights[MAX]
		l.position = p
		l.light_color = c
		l.light_energy = Light4.energy_of(6.0) * g
		if sp.held < 0.15:
			return
		for k in range(1, AIM):
			var q := from + dir * (0.4 + k * AIM_GAP)
			if w.space.solid(q):
				break
			var dq := _dw(q, field)
			_card(Vector3(q.x, q.y, q.z), 0.02 * Spell4.radius(dq) / R, Spell4.tint(dq), 2.0, k * 0.13, 1.4 * g, 0.0)

	## Ball b's light at `at` (pack), by its w off the slice.
	func _light(i: int, at: Vector3, c: Color, b: Ball, shadow: bool, on := true) -> void:
		var l := lights[i]
		l.visible = on
		if l.position != at:
			l.position = at
		l.light_color = c
		l.omni_range = RANGE.y if b.landed and b.t >= EMBER_AT else RANGE.x
		if l.shadow_enabled != shadow:
			l.shadow_enabled = shadow
		var l4: Light4 = l.get_child(0)
		l4.w = b.at.w
		l4.energy = Light4.energy_of(b.watts()) * (Look4.HAND if Look4.rendered else 1.0)
		l.light_energy = l4.energy * Light4.gain(b.at.w - Loft4.w, REACH)

	## A frame lying on a face of normal n.
	static func _facing(n: Vector3) -> Basis:
		var x := n.cross(Vector3(0, 0, 1) if absf(n.z) < 0.9 else Vector3(1, 0, 0)).normalized()
		return Basis(x, n.cross(x), n)

	## One card: a place, its half size, its colour, kind, seed, light and age's share (spell.gdshader); a tail's basis is
	## its half length along its line and its half width, end its end's share of that width.
	func _card(at: Vector3, size: float, c: Color, kind: float, seed_: float, light: float, age: float, b := Basis.IDENTITY, end := 1.0) -> void:
		if _n >= CAP or size <= 0.0 or light <= 0.0:
			return
		var o := _n * 20
		_n += 1
		for r in 3:
			_buf[o + 4 * r] = b.x[r] * size
			_buf[o + 4 * r + 1] = b.y[r] * size
			_buf[o + 4 * r + 2] = b.z[r] * size
			_buf[o + 4 * r + 3] = at[r]
		var lc := c.srgb_to_linear()
		_buf[o + 12] = lc.r
		_buf[o + 13] = lc.g
		_buf[o + 14] = lc.b
		_buf[o + 15] = end
		_buf[o + 16] = kind
		_buf[o + 17] = seed_
		_buf[o + 18] = light
		_buf[o + 19] = age

## The lights he holds, low on the screen: a pip each, pale while held; one out in the world is hollow and fills as its
## mark burns down; they shake when a cast is dry and fade when all are back.
class Pips extends Control:
	const GAP := 26.0
	const SIZE := 7.0
	## Seconds they stay after all are back.
	const STAY := 2.0

	var fill := PackedFloat32Array()
	var dry := 0.0
	var _full := INF

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		fill.resize(MAX)
		fill.fill(1.0)

	## Each pip's share back in his hand: those he holds, then the lights out in the world, the oldest first.
	func show_of(sp: Spell4) -> void:
		var was := fill.duplicate()
		for i in MAX:
			var k := i - sp.left()
			fill[i] = 1.0 if k < 0 else (sp.balls[k].t / MARK if sp.balls[k].landed else 0.0)
		var none := sp.held > 0.0 and sp.left() == 0
		dry = dry + Walker4.DT if none else 0.0
		_full = _full + Walker4.DT if sp.left() == MAX and sp.held == 0.0 else 0.0
		if fill != was or none or _full < STAY + 1.0:
			queue_redraw()

	func _draw() -> void:
		var a := clampf(STAY + 1.0 - _full, 0.0, 1.0)
		if a == 0.0:
			return
		var mid := Vector2(size.x / 2.0, size.y - 54.0)
		for i in MAX:
			var c := mid + Vector2((i - (MAX - 1) / 2.0) * GAP + (sin(dry * 50.0 + i) * 2.5 if dry > 0.0 else 0.0), 0.0)
			var pts := PackedVector2Array([c + Vector2(0, -SIZE), c + Vector2(SIZE, 0), c + Vector2(0, SIZE), c + Vector2(-SIZE, 0)])
			draw_colored_polygon(pts, Color(0.02, 0.03, 0.04, 0.6 * a))
			if fill[i] >= 1.0:
				draw_colored_polygon(pts, Color(HOT, a))
			else:
				var f := SIZE * sqrt(fill[i])
				if f > 0.5:
					draw_colored_polygon(PackedVector2Array([c + Vector2(0, -f), c + Vector2(f, 0), c + Vector2(0, f), c + Vector2(-f, 0)]),
						Color(EMBER, 0.8 * a))
				pts.append(pts[0])
				draw_polyline(pts, Color(HOT, 0.55 * a) if dry == 0.0 else Color(EMBER, a), 1.5, true)
