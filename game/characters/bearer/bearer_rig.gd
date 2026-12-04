class_name BearerRig
extends RefCounted
## The bearer's pose (T2308): his moves (his own frame: +z ahead, y up) go through springs to the numbers rig.gdshaderinc bends him by; his crook's and lantern's places from them.

## m he walks in two steps; m/s his full pace; w a second his full slide.
const CYCLE := 1.7
const PACE := 2.4
const SLIDE := 1.2
## His crook at rest (his model's metres): the grip between his hands, its shoe on the ground; the hook the lantern hangs by, the lantern's length.
const GRIP := Vector3(0.169, 1.19, 0.353)
const TIP := Vector3(0.13, 0.0, 0.46)
const HOOK := Vector3(0.215, 1.975, 0.52)
const HANG := 0.27
## The crook's step: the share of a cycle it stands planted, m it reaches ahead, m it lifts.
const PLANT := 0.3
const REACH := 0.25
const LIFT := 0.07
const AXIS := Vector2(0.03, 0.0)
const NECK := Vector2(1.5, 0.02)

var gait := 0.0
var walk := 0.0
var lean := Vector2.ZERO
var twist := Vector2.ZERO
var sway := Vector3.ZERO
var hem := Vector3.ZERO
var slide := 0.0
var breath := 0.0
var stir := 0.0
var time := 0.0
## His lantern's swing: radians about his z and his x.
var swing := Vector2.ZERO
## At rest (T2315): his weight over one foot (-1..1, to his +x), his hood's look about (yaw, nod), how much he rests.
var rest := Vector4.ZERO
## The sky's light round his edge, its colour by its strength.
var rim := Color(0.03, 0.034, 0.042)
var _lean_v := Vector2.ZERO
var _twist_v := Vector2.ZERO
var _sway_v := Vector3.ZERO
var _hem_v := Vector3.ZERO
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
	# backward his legs run backward
	gait += pace * dt * TAU / CYCLE * (-1.0 if vel.z < -absf(vel.x) else 1.0)
	walk = move_toward(walk, clampf(pace / PACE, 0.0, 1.0), dt * (5.0 if pace > 0.05 else 3.0))
	var acc := ((flat - _vel) / dt).limit_length(14.0)
	_vel = flat
	var turn := clampf(yaw_rate, -4.0, 4.0)
	# he leans into his pace and rocks past upright as he stops
	var want := Vector2(0.11 * vel.z / PACE, -0.05 * vel.x / PACE - 0.02 * turn * walk)
	_lean_v += ((want - lean) * 55.0 - _lean_v * 7.5) * dt
	lean += _lean_v * dt
	_twist_v += ((Vector2(-0.11, 0.09) * turn - twist) * 60.0 - _twist_v * 9.0) * dt
	twist += _twist_v * dt
	# cloth: pushed back by his start, thrown on by his stop, out and behind in a turn
	var push := -acc * 0.011 + Vector3(-turn * 0.5, 0.0, 0.0) * 0.02 - flat * 0.012 - Vector3(signf(w_rate) * 0.5 * absf(slide), 0.0, 0.0)
	_sway_v += ((push - sway) * 85.0 - _sway_v * 5.0) * dt
	sway = (sway + _sway_v * dt).limit_length(0.09)
	_hem_v += ((push * 0.8 - hem) * 40.0 - _hem_v * 5.5) * dt
	hem = (hem + _hem_v * dt).limit_length(0.07)
	_slide_v += ((clampf(w_rate / SLIDE, -1.0, 1.0) - slide) * 60.0 - _slide_v * 11.0) * dt
	slide += _slide_v * dt
	breath += dt * TAU / lerpf(4.4, 2.6, walk)
	# at rest: his weight goes over one foot and stays a while, then the other; now and then he looks about
	var still := 1.0 - walk
	var over := sin(time * TAU / 7.5 + 0.6 * sin(time * 0.29))
	var look := Vector2(0.24 * sin(time * 0.19) * maxf(0.0, sin(time * 0.083 + 1.0)), 0.07 * sin(time * 0.27 + 2.0) - 0.03)
	rest = Vector4(clampf(over * 1.7, -1.0, 1.0) * still, look.x * still, look.y * still, still)
	stir = maxf(clampf(walk + 0.3 * absf(turn) + absf(slide) + 12.0 * _sway_v.length(), 0.0, 1.0), stir - dt * 0.6)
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
	return {"rig_gait": gait, "rig_walk": walk, "rig_lean": lean, "rig_twist": twist, "rig_sway": sway, "rig_hem": hem, "rig_slide": slide,
		"rig_breath": breath, "rig_stir": stir, "rig_time": time, "rig_rest": Vector4(rest.x, rest.y, rest.z, rest.w), "rig_rim": Vector3(rim.r, rim.g, rim.b)}

static func foot(t: float) -> Vector2:
	var u := fposmod(t, 1.0)
	if u < 0.6:
		return Vector2(1.0 - 2.0 * u / 0.6, 0.0)
	var s := (u - 0.6) / 0.4
	return Vector2(-1.0 + 2.0 * s * s * (3.0 - 2.0 * s), sin(PI * s))

## A point of his stone posed (his model's metres): rig.gdshaderinc's rig_point with no cloth.
func at(p: Vector3) -> Vector3:
	var y := p.y
	var hip := smoothstep(0.0, 0.9, y)
	var spine := smoothstep(0.85, 1.5, y)
	var head := smoothstep(1.42, 1.62, y)
	var low := 1.0 - smoothstep(0.05, 1.0, y)
	var robe := 1.0 - smoothstep(0.8, 1.05, y)
	var a := absf(slide)
	var q := p
	var turns := gait / TAU
	var left := smoothstep(-0.07, 0.13, p.x)
	var f := foot(turns + 0.5).lerp(foot(turns), left)
	var g := foot(turns + 0.38).lerp(foot(turns - 0.12), left)
	var knee := smoothstep(0.05, 0.45, y) * (1.0 - smoothstep(0.45, 0.95, y))
	var front := smoothstep(-0.2, 0.15, p.z)
	var shin := 1.0 - smoothstep(0.05, 0.4, y)
	var toe := smoothstep(0.22, 0.4, p.z)
	q.z += walk * robe * (0.22 * knee * f.x * lerpf(0.35, 1.0, front if f.x > 0.0 else 1.0 - front) + 0.16 * low * g.x + 0.05 * shin * toe * g.y)
	q.y += walk * robe * (0.014 * g.y * (1.0 - smoothstep(0.0, 0.3, y)) + 0.06 * g.y * shin * toe)
	q.x += walk * robe * 0.03 * low * (left * 2.0 - 1.0) * g.y
	q.x += rest.x * (0.034 * hip - 0.016 * spine)
	q.z += robe * 0.03 * knee * front * maxf(0.0, -(left * 2.0 - 1.0) * rest.x)
	q += Vector3(hem.x, 0.0, hem.z) * low * low
	var br := sin(breath)
	var chest := smoothstep(1.0, 1.25, y) * (1.0 - smoothstep(1.45, 1.62, y))
	var shoulder := smoothstep(1.15, 1.4, y) * (1.0 - smoothstep(1.48, 1.6, y))
	q.x += (p.x - AXIS.x) * 0.03 * br * chest
	q.z += (p.z - AXIS.y) * 0.03 * br * chest
	q.y += 0.004 * br * spine + 0.008 * br * shoulder
	var nod := (walk * 0.045 * sin(2.0 * gait + 0.6) + 0.24 * a + rest.z) * head
	var hn := Vector2(q.y, q.z) - NECK
	q.y = NECK.x + hn.x * cos(nod) - hn.y * sin(nod)
	q.z = NECK.y + hn.y * cos(nod) + hn.x * sin(nod)
	q.y *= 1.0 - 0.035 * a * hip
	var ang := twist.x * (1.0 - hip) + twist.y * head + walk * 0.13 * sin(gait) * (spine - 0.6 * (1.0 - hip)) + 0.16 * slide * spine \
		+ 0.012 * sin(time * 0.23 + 1.0) * spine * (1.0 - walk) + rest.y * (head + 0.3 * spine)
	var o := Vector2(q.x, q.z) - AXIS
	q.x = AXIS.x + o.x * cos(ang) + o.y * sin(ang)
	q.z = AXIS.y + o.y * cos(ang) - o.x * sin(ang)
	var pitch := lean.x * (0.35 * hip + 0.65 * spine)
	var roll := (lean.y + 0.1 * slide) * (0.4 * hip + 0.6 * spine) + walk * 0.025 * sin(gait) * spine - 0.012 * rest.x * spine
	var t := q
	q.z = t.z * cos(pitch) + t.y * sin(pitch)
	q.y = t.y * cos(pitch) - t.z * sin(pitch)
	t = q
	q.x = t.x * cos(roll) + t.y * sin(roll)
	q.y = t.y * cos(roll) - t.x * sin(roll)
	q.y += walk * 0.03 * -cos(2.0 * gait) * hip
	q.x += (walk * 0.035 * sin(gait) + 0.004 * sin(time * 0.37) * (1.0 - walk)) * hip
	return q

## Where the crook's shoe is (his model's metres): planted it stays on the ground as he goes past, then swings ahead; lifted and drawn in for a slide.
func tip() -> Vector3:
	var u := fposmod(gait / TAU + 0.1, 1.0)
	var along := 0.0
	var lift := 0.0
	if u < PLANT:
		along = REACH - CYCLE * u
	else:
		var s := (u - PLANT) / (1.0 - PLANT)
		var e := s * s * (3.0 - 2.0 * s)
		along = lerpf(REACH - CYCLE * PLANT, REACH, e)
		lift = LIFT * sin(PI * s)
	var a := absf(slide)
	return TIP + Vector3(-0.05 * a, lift * walk + 0.09 * a, along * walk - 0.1 * a)

## The crook's place: his hands carry its grip, its shoe at tip().
func crook() -> Transform3D:
	var grip := at(GRIP)
	var from := (TIP - GRIP).normalized()
	var to := (tip() - grip).normalized()
	var turn := Basis(Quaternion(from, to))
	return Transform3D(turn, tip() - turn * TIP)

## The lantern's place: plumb from the hook, swung.
func lamp() -> Transform3D:
	var turn := Basis(Vector3.BACK, swing.x) * Basis(Vector3.RIGHT, swing.y)
	return Transform3D(turn, crook() * HOOK - turn * HOOK)
