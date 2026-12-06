class_name Spell4
extends Mechanic4
## The light spell (M4): held, a ball of light gathers in his hand and the slide leans its aim along w; let go, it flies
## a 4D line (his view, leaned) and stops on the first rock. In his cut it is a sphere of radius sqrt(R² - dw²), a
## point as it leaves; its light carries REACH along w and finds the dust beside the cut (Lamp4.found); where it lands
## it flashes and leaves a mark that burns MARK s. At most MAX alive: one more and the oldest goes out.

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
const WATTS := Vector3(40.0, 500.0, 9.0)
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
const CORE := preload("res://addons/fourd/spell_core.gdshader")
const CARD := preload("res://addons/fourd/spell.gdshader")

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

var balls: Array[Ball] = []
## Seconds the cast has been held, and its lean (rad, ana over 0).
var held := 0.0
var lean := 0.0
## Where the last one landed.
var hit := Vector4.ZERO
var _view: View

func _init() -> void:
	id = "spell"
	name = "Light spell"
	does = "Hold the mouse button (or C) and a light gathers; E/Q lean its aim along w. Let go: it flies its line, through the rooms beside yours too, and burns where it lands."
	verbs = PackedStringArray(["cast", "slide"])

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
		cast(hand(w), line(w))
		w.events.append("cast")
		held = 0.0
		lean = 0.0

## A spell from a place along a 4D line; the oldest goes out past MAX.
func cast(from: Vector4, dir: Vector4) -> Ball:
	var b := Ball.new()
	b.at = from
	b.dir = dir.normalized()
	balls.append(b)
	while balls.size() > MAX:
		balls.pop_front()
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
	if _view:
		_view.draw(self, w)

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
	## The tail's cards and m between them; sparks a landing throws; motes along a held aim and m between them.
	const TAIL := 18
	const GAP := 0.12
	const SPARKS := 30
	const AIM := 22
	const AIM_GAP := 0.5
	## Seconds a held light takes to gather.
	const GATHER := 0.4
	## m a ball flies before it sheds motes.
	const SHED := 2.0
	## Its light's range flying, and an ember's (m).
	const RANGE := Vector2(9.0, 5.0)

	var cores: Array[MeshInstance3D] = []
	var mats: Array[ShaderMaterial] = []
	var lights: Array[OmniLight3D] = []
	var motes: Array[Mote] = []
	var _cards := MultiMesh.new()
	var _buf := PackedFloat32Array()
	var _n := 0
	var _rng := RandomNumberGenerator.new()

	func _init() -> void:
		transform = Transform3D(Pack4.TO_GODOT, Vector3.ZERO)
		_rng.seed = 4
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 32
		ball.rings = 16
		# one more than MAX: the light in his hand
		for i in MAX + 1:
			var mat := ShaderMaterial.new()
			mat.shader = CORE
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

	func _exit_tree() -> void:
		Lamp4.found = []

	## p's w off the slice there (a bent slice: its own w over p).
	static func _dw(p: Vector4, field: Callable) -> float:
		return p.w - (field.call(Vector3(p.x, p.y, p.z)) if field.is_valid() else Loft4.w)

	func draw(sp: Spell4, w: Walker4) -> void:
		if sp.balls.is_empty() and motes.is_empty() and sp.held == 0.0 and _n == 0 and not lights[MAX].visible:
			return
		_n = 0
		var field := w.space.field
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
				_card(p + b.normal * 0.15, R * (1.6 + 5.0 * f) * share, c, 0.0, 0.5, 2.5 * f + 0.22 * (1.0 - u) * (1.0 - u), f)
				var side := Slide4.ANA if dw > 0.0 else Slide4.KATA
				_card(p + b.normal * 0.012, 0.6 * share, EMBER.lerp(side, 1.0 - share), 3.0, float(i) * 0.31 + 0.1, 1.8, u, _facing(b.normal))
				# an older mark is its embers alone: each light alive costs a frame near 1 ms
				_light(i, p + b.normal * 0.3, c, b, b == newest and b.t < EMBER_AT, b.t < GLOW and (b == newest or b.t < EMBER_AT))
			else:
				var r := Spell4.radius(dw)
				var c := Spell4.tint(dw)
				cores[i].visible = r > 0.0
				cores[i].position = p
				cores[i].scale = Vector3.ONE * maxf(r, 1e-3)
				var lc := c.srgb_to_linear()
				mats[i].set_shader_parameter("tint", Vector3(lc.r, lc.g, lc.b))
				_card(p, r * 3.4, c, 0.0, float(i) * 0.37, 2.0, 0.0)
				for k in range(1, TAIL):
					var s := k * GAP
					if s > b.flown:
						break
					var q := b.at - b.dir * s
					var dq := _dw(q, field)
					var u := float(k) / TAIL
					_card(Vector3(q.x, q.y, q.z), Spell4.radius(dq) * (1.0 - u) * 1.2, Spell4.tint(dq), 0.0, 0.0, 0.9 * (1.0 - u), 1.0)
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
		orb.visible = sp.held > 0.0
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

	## One card: a place, its half size, its colour, kind, seed, light and age's share (spell.gdshader).
	func _card(at: Vector3, size: float, c: Color, kind: float, seed_: float, light: float, age: float, b := Basis.IDENTITY) -> void:
		if _n >= CAP or size <= 0.0:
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
		_buf[o + 15] = 1.0
		_buf[o + 16] = kind
		_buf[o + 17] = seed_
		_buf[o + 18] = light
		_buf[o + 19] = age
