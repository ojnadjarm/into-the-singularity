class_name BearerRig
extends RefCounted
## The bearer's pose (T2308; T2317 a ghost: he hovers and glides, no steps): his moves (his own frame: +z ahead, y up) go through springs to the numbers rig.gdshaderinc bends him by; his crook's and lantern's places from them.

## m/s his full pace; w a second his full slide.
const PACE := 2.4
const SLIDE := 1.2
## His crook at rest (his model's metres): the grip between his hands, its shoe (T2321: the staff cut short below his hands, the shoe tucked up over his wisps' tips; SHOE the model's own); the hook the lantern hangs by, the lantern's length.
const GRIP := Vector3(0.169, 1.19, 0.353)
const TIP := Vector3(0.1439, 0.42, 0.4224)
const SHOE := Vector3(0.13, 0.0, 0.46)
const HOOK := Vector3(0.215, 1.975, 0.52)
const HANG := 0.27
## m he hovers over the ground at rest, m his bob goes each way.
const HOVER := 0.17
const BOB := 0.03
## T2321: m he rises at full pace; radians he rolls from side to side as he glides.
const LIFT := 0.04
const WEAVE := 0.06
const AXIS := Vector2(0.03, 0.0)
const NECK := Vector2(1.5, 0.02)

var glide := 0.0
var hover := HOVER
var lean := Vector2.ZERO
var twist := Vector2.ZERO
var sway := Vector3.ZERO
var hem := Vector3.ZERO
## His wisps' tips left behind, and wound round him behind a turn.
var tail := Vector3.ZERO
var wind := 0.0
var slide := 0.0
var breath := 0.0
var stir := 0.0
var time := 0.0
## His lantern's swing: radians about his z and his x.
var swing := Vector2.ZERO
## At rest (T2315): his slow sway (-1..1, to his +x), his hood's look about (yaw, nod), how much he rests.
var rest := Vector4.ZERO
## The sky's light round his edge, its colour by its strength (T2630: a spectre's pale cold edge).
var rim := Color(0.11, 0.15, 0.22)
var _lean_v := Vector2.ZERO
var _twist_v := Vector2.ZERO
var _sway_v := Vector3.ZERO
var _hem_v := Vector3.ZERO
var _tail_v := Vector3.ZERO
var _wind_v := 0.0
var _hover_v := 0.0
var _slide_v := 0.0
var _swing_v := Vector2.ZERO
var _vel := Vector3.ZERO
var _hook := Vector3.INF
var _hook_v := Vector3.ZERO

## A step of dt s: his velocity in his own frame (m/s), his turn (radians a second, to his left), his slide (w a second).
func step(dt: float, vel: Vector3, yaw_rate: float, w_rate: float) -> void:
	if dt <= 0.0:
		return
	time += dt
	var flat := Vector3(vel.x, 0.0, vel.z)
	var pace := flat.length()
	glide = move_toward(glide, clampf(pace / PACE, 0.0, 1.0), dt * (5.0 if pace > 0.05 else 3.0))
	var acc := ((flat - _vel) / dt).limit_length(14.0)
	_vel = flat
	var turn := clampf(yaw_rate, -4.0, 4.0)
	# he leans into his pace and banks into a turn; loose springs: he rocks past upright as he stops
	var want := Vector2(0.3 * vel.z / PACE, -0.14 * vel.x / PACE - 0.06 * turn * glide + WEAVE * glide * sin(time * TAU / 2.2))
	_lean_v += ((want - lean) * 30.0 - _lean_v * 4.5) * dt
	lean += _lean_v * dt
	_twist_v += ((Vector2(-0.11, 0.09) * turn - twist) * 60.0 - _twist_v * 9.0) * dt
	twist += _twist_v * dt
	# cloth: pushed back by his start, thrown on by his stop, out and behind in a turn
	var push := -acc * 0.011 + Vector3(-turn * 0.5, 0.0, 0.0) * 0.02 - flat * 0.02 - Vector3(signf(w_rate) * 0.5 * absf(slide), 0.0, 0.0)
	_sway_v += ((push - sway) * 85.0 - _sway_v * 5.0) * dt
	sway = (sway + _sway_v * dt).limit_length(0.11)
	_hem_v += ((push * 0.8 - hem) * 40.0 - _hem_v * 5.5) * dt
	hem = (hem + _hem_v * dt).limit_length(0.09)
	# his wisps' tips: far behind his pace, slow to come, swung on past him by a stop
	_tail_v += ((-flat * 0.15 - acc * 0.012 - tail) * 22.0 - _tail_v * 3.2) * dt
	tail = (tail + _tail_v * dt).limit_length(0.42)
	_wind_v += ((-0.45 * turn - wind) * 18.0 - _wind_v * 3.0) * dt
	wind = clampf(wind + _wind_v * dt, -1.2, 1.2)
	# he hovers: a slow bob at rest, higher and swelling at pace (T2321: so it reads from behind), late after a tread that rises or falls
	var bob := BOB * (sin(time * TAU / 3.4) + 0.3 * sin(time * TAU / 1.9 + 1.0)) * (1.0 + 0.3 * glide)
	_hover_v += ((HOVER + bob + LIFT * glide - clampf(vel.y * 0.05, -0.08, 0.08) - hover) * 40.0 - _hover_v * 6.0) * dt
	hover += _hover_v * dt
	_slide_v += ((clampf(w_rate / SLIDE, -1.0, 1.0) - slide) * 60.0 - _slide_v * 11.0) * dt
	slide += _slide_v * dt
	breath += dt * TAU / lerpf(4.4, 3.4, glide)
	# at rest: he sways from side to side, slow; now and then he looks about
	var still := 1.0 - glide
	var over := sin(time * TAU / 7.5 + 0.6 * sin(time * 0.29))
	var look := Vector2(0.24 * sin(time * 0.19) * maxf(0.0, sin(time * 0.083 + 1.0)), 0.07 * sin(time * 0.27 + 2.0) - 0.03)
	rest = Vector4(over * still, look.x * still, look.y * still, still)
	stir = maxf(clampf(glide + 0.3 * absf(turn) + absf(slide) + 12.0 * _sway_v.length(), 0.0, 1.0), stir - dt * 0.6)
	# the lantern: a pendulum on its hook, pushed by the hook's own moves, never quite still
	var hook := crook() * HOOK
	var hook_v := (hook - _hook) / dt if _hook.is_finite() else Vector3.ZERO
	var hook_a := ((hook_v - _hook_v) / dt + acc + Vector3(-turn * pace, 0.0, 0.0)).limit_length(10.0)
	_hook = hook
	_hook_v = hook_v
	var idle := Vector2(sin(time * 1.31), sin(time * 0.87 + 2.0)) * (0.1 + 0.06 * sin(time * 0.41))
	_swing_v += (-(swing * 9.81 / HANG) - _swing_v * 0.9 + (Vector2(-hook_a.x, hook_a.z) + idle) / HANG * 0.35) * dt
	swing = (swing + _swing_v * dt).limit_length(0.6)

## The numbers his shaders take.
func uniforms() -> Dictionary:
	return {"rig_glide": glide, "rig_hover": hover, "rig_lean": lean, "rig_twist": twist, "rig_sway": sway, "rig_hem": hem, "rig_tail": tail, "rig_wind": wind, "rig_slide": slide,
		"rig_breath": breath, "rig_stir": stir, "rig_time": time, "rig_rest": Vector4(rest.x, rest.y, rest.z, rest.w), "rig_rim": Vector3(rim.r, rim.g, rim.b)}

## A point of his stone posed (his model's metres): rig.gdshaderinc's rig_point with no cloth and no wisps (they bend in the shader alone).
func at(p: Vector3) -> Vector3:
	var y := p.y
	var hip := smoothstep(0.0, 0.9, y)
	var spine := smoothstep(0.85, 1.5, y)
	var head := smoothstep(1.42, 1.62, y)
	var a := absf(slide)
	var q := p
	q.x += rest.x * (0.03 * hip - 0.012 * spine)
	var br := sin(breath)
	var chest := smoothstep(1.0, 1.25, y) * (1.0 - smoothstep(1.45, 1.62, y))
	var shoulder := smoothstep(1.15, 1.4, y) * (1.0 - smoothstep(1.48, 1.6, y))
	q.x += (p.x - AXIS.x) * 0.03 * br * chest
	q.z += (p.z - AXIS.y) * 0.03 * br * chest
	q.y += 0.004 * br * spine + 0.008 * br * shoulder
	var nod := (0.24 * a + rest.z) * head
	var hn := Vector2(q.y, q.z) - NECK
	q.y = NECK.x + hn.x * cos(nod) - hn.y * sin(nod)
	q.z = NECK.y + hn.y * cos(nod) + hn.x * sin(nod)
	var ang := twist.x * (1.0 - hip) + twist.y * head + 0.16 * slide * spine + 0.012 * sin(time * 0.23 + 1.0) * spine * (1.0 - glide) + rest.y * (head + 0.3 * spine)
	var o := Vector2(q.x, q.z) - AXIS
	q.x = AXIS.x + o.x * cos(ang) + o.y * sin(ang)
	q.z = AXIS.y + o.y * cos(ang) - o.x * sin(ang)
	var pitch := lean.x * (0.35 * hip + 0.65 * spine)
	var roll := (lean.y + 0.1 * slide) * (0.4 * hip + 0.6 * spine) - 0.012 * rest.x * spine
	var t := q
	q.z = t.z * cos(pitch) + t.y * sin(pitch)
	q.y = t.y * cos(pitch) - t.z * sin(pitch)
	t = q
	q.x = t.x * cos(roll) + t.y * sin(roll)
	q.y = t.y * cos(roll) - t.x * sin(roll)
	q.y += hover - 0.05 * a
	return q

## Where the crook's shoe hangs (his model's metres): off the ground with him, trailing a share of his wisps' lag, drawn in for a slide.
func tip() -> Vector3:
	var a := absf(slide)
	return at(TIP) + Vector3(tail.x, 0.0, tail.z) * 0.35 + Vector3(-0.05 * a, 0.04 * a, -0.1 * a)

## The crook's place: his hands carry its grip, its shoe at tip().
func crook() -> Transform3D:
	var grip := at(GRIP)
	var from := (TIP - GRIP).normalized()
	var to := (tip() - grip).normalized()
	var turn := Basis(Quaternion(from, to))
	return Transform3D(turn, grip - turn * GRIP)

## The lantern's place: plumb from the hook, swung.
func lamp() -> Transform3D:
	var turn := Basis(Vector3.BACK, swing.x) * Basis(Vector3.RIGHT, swing.y)
	return Transform3D(turn, crook() * HOOK - turn * HOOK)
