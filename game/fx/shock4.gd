class_name Shock4
extends Node
## T2314: the feedback layer. It watches his walker and the mechanics each tick and answers a move with what the move
## does along w, shown: a hit-stop, his camera thrown on springs (FOV, a push, a roll, a nod), and space bent by
## ShockPass. One language: his slice moving along w sends shells of bent space from his feet, outward ana, inward
## kata (a slide: a train of rings; a blink: one great one behind the cut, a plane of light crossing the room the
## seam's way; a refusal: one that meets stone and comes back, and his view shut between two slabs of that stone for the
## stop, T2367); a slice bent stands in rings, one each share of a unit of w it rises (a bowl's about its middle, a
## bend's from its stake to the crease at its reach). The Fall answers every beat (Fall4.beat) and draws his view (T2373).

## FOURD_SHOCK=off: none of it (a check's before).
static var on := OS.get_environment("FOURD_SHOCK") != "off"

## A blink's cut crosses the room this way at the ana end, back at the kata end (seam.gdshaderinc's SEAM_WAY, pack).
const WAY := Vector3(0.7, 0.42, 0.58)
## A beat: ticks stopped; impulses on his FOV (deg/s), push (m/s back), roll and nod (rad/s); its shell [from, to (m),
## s, m wide, bend, light, ease]: from his feet, by the end's sign (kata: run backward); back: it goes and comes back;
## lens: a kick on his view's bulge (under 0 a pinch); slam: how far his view shuts (1: to a slit).
const BEATS := {
	"blink": {"stop": 2, "fov": 260.0, "push": 1.6, "shell": [0.6, 15.0, 1.0, 1.1, 0.5, 0.8, 1.6]},
	"refused": {"stop": 5, "fov": -340.0, "push": -2.4, "roll": 3.4, "lens": -12.0, "slam": 1.0, "back": true, "shell": [0.4, 7.0, 0.55, 0.7, 2.6, 1.4, 0.6]},
	"walled": {"stop": 2, "fov": -140.0, "push": -1.0, "roll": 1.6, "lens": -6.0, "slam": 0.5, "back": true, "shell": [0.3, 3.2, 0.36, 0.45, 1.8, 1.0, 0.6]},
	"stake": {"stop": 2, "fov": 70.0, "nod": -1.4, "shell": [0.0, Twist4.R, 0.6, 0.45, 1.0, 0.55, 2.4]},
	"pull": {"stop": 1, "fov": -60.0, "nod": 0.9, "shell": [Twist4.R, 0.0, 0.35, 0.45, 0.8, 0.5, 0.6]},
	"leave": {"stop": 1, "nod": -0.7, "shell": [0.0, 4.0, 0.5, 0.4, 0.6, 0.5, 2.0]},
	"take": {"nod": 0.5, "shell": [4.0, 0.0, 0.35, 0.4, 0.6, 0.3, 0.6]},
	"turn": {"fov": 110.0, "shell": [0.2, 6.0, 0.7, 0.6, 0.35, 0.0, 1.6]},
	"fell": {"stop": 3, "fov": 320.0, "nod": 1.2, "shell": [0.2, 12.0, 0.9, 1.2, 0.8, 0.3, 1.6]},
	"wheel": {"roll": 0.7, "fov": 50.0},
	"planted": {"nod": -0.4, "shell": [0.0, 1.6, 0.4, 0.25, 0.6, 0.4, 2.0]},
	"uprooted": {"nod": 0.3, "shell": [1.6, 0.0, 0.3, 0.25, 0.6, 0.2, 0.6]},
	"wake": {"shell": [0.0, 3.5, 0.7, 0.35, 0.6, 1.2, 2.0]},
	"sleep": {"shell": [3.5, 0.0, 0.5, 0.35, 0.6, 0.3, 0.6]},
	"cast": {"fov": 80.0, "push": 0.9, "nod": 0.5},
	"impact": {"stop": 2, "fov": -150.0, "roll": 0.8, "lens": 5.0, "shell": [0.0, 7.0, 0.7, 0.6, 1.0, 1.0, 2.2]},
	"impact_far": {"shell": [0.0, 6.0, 0.8, 0.6, 0.7, 0.7, 2.2]},
}
## The cut: m it crosses (from behind him), s, m wide, bend, light.
const CUT := [-4.0, 14.0, 0.3, 0.07, 1.2, 1.0]
## A held blink draws his view in (the lens, deg of FOV) by its dial's share of the reach; a bowl tips it by its slope's.
const DRAW := Vector2(-0.3, -6.0)
const BOWL := 0.4
## The train under a slide at full speed: its height (m), crests a unit of w, deg of FOV; m between its crests, where
## it starts to end and ends, its light.
const TRAIN := Vector3(0.2, 1.5, 7.0)
const WAVE := 1.6
const TRAIN_FAR := Vector3(9.0, 18.0, 1.0)
## The rings of a bent slice: their height (m), rings a unit of w, the w at which they are whole; a bowl's end, light.
const RINGS := Vector3(0.09, 2.0, 0.25)
const BOWL_FAR := Vector3(9.0, 16.0, 1.0)
## The crease at a stake's reach at the steepest bend: m wide, bend, light.
const CREASE := Vector3(0.5, 1.6, 1.4)
## The share of a slam his view opens a tick, once the stop is over.
const OPEN := 0.2
## A seal farther than this along w from him wakes unseen.
const SEAL_W := 1.5

## A spring back to 0: its place and speed.
class Spring:
	var x := 0.0
	var v := 0.0
	var hz := 5.0
	var damp := 0.55

	func _init(hz_: float, damp_: float) -> void:
		hz = hz_
		damp = damp_

	func step(dt: float) -> void:
		var k := TAU * hz
		v += (-k * k * x - 2.0 * damp * k * v) * dt
		x += v * dt
		if absf(x) < 1e-5 and absf(v) < 1e-4:
			x = 0.0
			v = 0.0

## A shell on its way: a sphere about `at` (world) or a plane across `at`, its normal, from k (m).
class Shell:
	var at: Vector3
	var plane := false
	var k := 0.0
	var from := 0.0
	var to := 0.0
	var life := 1.0
	var wide := 0.5
	var bend := 0.5
	var light := 0.0
	var ease := 1.0
	var end := 0.0
	var back := false
	var t := 0.0

	func row() -> Array:
		var u := clampf(t / life, 0.0, 1.0)
		var r := lerpf(from, to, pow(sin(PI * u), ease) if back else 1.0 - pow(1.0 - u, ease))
		# it rises in two ticks and dies over its last third
		var g := minf(1.0, t * 30.0) * (1.0 - smoothstep(0.66, 1.0, u))
		return [at, k + r if plane else r, wide, bend * g, light * g, end + (4.0 if plane else 0.0)]

## A beat fired: its name, where (world), the end (1 ana, -1 kata, 0 none). For who else answers it (the bearer).
signal beat(kind: String, at: Vector3, end: float)

var camera: Camera3D
var effect := ShockPass.new()
var fov := Spring.new(3.2, 0.5)
var push := Spring.new(4.5, 0.6)
var roll := Spring.new(5.5, 0.35)
var nod := Spring.new(5.0, 0.45)
var kick := Spring.new(6.0, 0.4)
var shells: Array[Shell] = []
## Ticks his walker still waits.
var stop := 0
## The lens and the FOV his held moves ask, eased; the train's height (signed by the end) and phase.
var lens := 0.0
var lean := 0.0
var train := 0.0
## How far his view is shut (a refusal), signed by the end he tried.
var shut := 0.0
var phase := 0.0
var _crease: Array = []
## The rings now: their middle (world), ShockPass.rings, their height (m, signed by the end), their phase.
var _rings: Array = []
var _feet := Vector3.ZERO
var _seen := 0
var _w := NAN
var _dial := 0.0
var _walled := false
var _lit := {}
var _base: Transform3D
var _fov0 := 75.0
var _thrown := false
var _env: WorldEnvironment

func _init() -> void:
	beat.connect(Fall4.beat)

func _exit_tree() -> void:
	Fall4.still()
	if is_instance_valid(_env) and _env.compositor:
		_env.compositor.compositor_effects = _env.compositor.compositor_effects.filter(func(e: CompositorEffect) -> bool: return e != effect)

## A physics tick his walker waits out (the hit-stop): true while it holds.
func hold() -> bool:
	if stop <= 0:
		return false
	stop -= 1
	_advance()
	_throw()
	return true

## After his tick on intent i: what happened, answered.
func tick(w: Walker4, i: Intent, mechanics: Array) -> void:
	if not on:
		_seen = w.events.size()
		return
	var feet := Pack4.TO_GODOT * Vector3(w.feet.x, w.feet.y, w.feet.z)
	_feet = feet
	var blink: Blink4
	var twist: Twist4
	var spell: Spell4
	for m in mechanics:
		if m is Spell4:
			spell = m
		elif m is Blink4:
			blink = m
		elif m is Twist4:
			twist = m
	var seen_w := w.feet.w + (blink.dial if blink and blink.held else 0.0)
	var dw := 0.0 if is_nan(_w) else seen_w - _w
	var jumped := false
	for k in range(mini(_seen, w.events.size()), w.events.size()):
		var e := w.events[k]
		match e:
			"blink":
				fire(e, feet, signf(_dial))
				_cut(feet, signf(_dial))
				jumped = true
			"refused":
				fire(e, feet, signf(_dial))
				jumped = true
			"stake", "pull":
				fire(e, Pack4.TO_GODOT * Vector3(twist.stake.x, twist.stake.y, twist.stake.z), 0.0)
			"leave", "take":
				fire(e, Pack4.TO_GODOT * Vector3(twist.c.x, twist.c.y, twist.c.z), 0.0)
			"impact", "impact_far":
				fire(e, Pack4.TO_GODOT * Vector3(spell.hit.x, spell.hit.y, spell.hit.z), signf(spell.hit.w - w.feet.w))
			"blocked":
				pass
			_:
				fire(e, feet, 0.0)
	_seen = w.events.size()
	_w = seen_w
	_dial = blink.dial if blink and blink.held else 0.0
	# a slide (or a dial turned) asked and the slice still: the wall along w, said once
	var walled := i.slide != 0.0 and dw == 0.0 and not (blink and blink.held) and not (twist and (twist.staked or twist.stay))
	if walled and not _walled and train != 0.0:
		fire("walled", feet, signf(i.slide))
	_walled = walled
	var speed := 0.0 if jumped else clampf(dw / (Walker4.SLIDE * Walker4.DT), -1.0, 1.0)
	train = lerpf(train, speed, 0.18)
	if absf(train) < 0.01 and speed == 0.0:
		train = 0.0
	phase = fposmod(phase + (0.0 if jumped else dw) * TAU * TRAIN.y, TAU)
	var want_lens := 0.0
	var want_lean := 0.0 if blink and blink.held else TRAIN.z * absf(train)
	if blink and blink.held:
		var share := absf(blink.dial) / Blink4.DIAL_MAX
		want_lens += DRAW.x * share
		want_lean += DRAW.y * share
	if twist and not twist.staked:
		want_lens += BOWL * twist.k / Twist4.BOWL_MAX
	lens = lerpf(lens, want_lens, 0.22)
	lean = lerpf(lean, want_lean, 0.22)
	if absf(lens) < 1e-3 and want_lens == 0.0:
		lens = 0.0
	if absf(lean) < 1e-2 and want_lean == 0.0:
		lean = 0.0
	_crease = []
	_rings = [feet, [TAU / WAVE, 0.0, TRAIN_FAR.x, TRAIN_FAR.y, TRAIN_FAR.z * minf(absf(train) * 3.0, 1.0)], TRAIN.x * train, phase]
	if twist and twist.staked and twist.wb != twist.stake.w:
		var rise := twist.wb - twist.stake.w
		var share := sqrt(absf(rise) / (Twist4.R * Twist4.KMAX))
		var at := Pack4.TO_GODOT * Vector3(twist.stake.x, twist.stake.y, twist.stake.z)
		_crease = [at, Twist4.R, CREASE.x, CREASE.y * share, CREASE.z * share, signf(rise)]
		_rings = [at, [TAU * RINGS.y * absf(rise) / Twist4.R, 0.0, Twist4.R - CREASE.x, Twist4.R, minf(absf(rise) / RINGS.z, 1.0)], RINGS.x * signf(rise) * minf(absf(rise) / RINGS.z, 1.0), 0.0]
	elif twist and twist.k != 0.0:
		var c := twist.c if twist.stay else w.feet
		var whole := minf(absf(twist.k) * 2.0 / RINGS.z, 1.0)
		_rings = [Pack4.TO_GODOT * Vector3(c.x, c.y, c.z), [TAU * RINGS.y * absf(twist.k), Twist4.ROUND, BOWL_FAR.x, BOWL_FAR.y, BOWL_FAR.z * whole], RINGS.x * signf(twist.k) * whole, 0.0]
	_seals(w)
	_advance()

## A beat of BEATS at a place (world): the stop, the throws, its shell; kata runs the shell backward.
func fire(kind: String, at: Vector3, end: float) -> void:
	if not on or not BEATS.has(kind):
		return
	var b: Dictionary = BEATS[kind]
	stop = maxi(stop, b.get("stop", 0))
	fov.v += b.get("fov", 0.0)
	push.v += b.get("push", 0.0)
	roll.v += b.get("roll", 0.0) * (-1.0 if end < 0.0 else 1.0)
	nod.v += b.get("nod", 0.0)
	kick.v += b.get("lens", 0.0)
	if b.has("slam"):
		shut = maxf(absf(shut), b.slam) * (-1.0 if end < 0.0 else 1.0)
	if b.has("shell"):
		var s: Array = b.shell
		var sh := Shell.new()
		sh.at = at
		sh.from = s[1] if end < 0.0 else s[0]
		sh.to = s[0] if end < 0.0 else s[1]
		sh.life = s[2]
		sh.wide = s[3]
		sh.bend = s[4]
		sh.light = s[5]
		sh.ease = 1.0 / s[6] if end < 0.0 else s[6]
		sh.end = end
		sh.back = b.get("back", false)
		_add(sh)
	beat.emit(kind, at, end)

## The cut of a blink: a plane of light across the room, the seam's way at the ana end, back at the kata end.
func _cut(feet: Vector3, end: float) -> void:
	var sh := Shell.new()
	sh.plane = true
	sh.at = (Pack4.TO_GODOT * WAY).normalized() * (-1.0 if end < 0.0 else 1.0)
	sh.k = feet.dot(sh.at)
	sh.from = CUT[0]
	sh.to = CUT[1]
	sh.life = CUT[2]
	sh.wide = CUT[3]
	sh.bend = CUT[4]
	sh.light = CUT[5]
	sh.end = end
	_add(sh)

func _add(sh: Shell) -> void:
	shells.append(sh)
	if shells.size() > 3:
		shells.remove_at(0)

## Each seal near his w that woke or slept since his last tick.
func _seals(w: Walker4) -> void:
	var all: Array = w.space.seals.duplicate()
	for s in w.space.swarms:
		all.append_array(s.seals)
	for m in all:
		var was: bool = _lit.get(m, m.lit)
		_lit[m] = m.lit
		if was == m.lit:
			continue
		var at: Vector3 = Vector3(m.at.x, m.at.y, m.at.z)
		var mw: float = m.at.w if m.at is Vector4 else m.w
		if absf(mw - w.feet.w) <= SEAL_W:
			fire("wake" if m.lit else "sleep", Pack4.TO_GODOT * at, 0.0)

## A tick of the springs and the shells; what bends handed to the pass.
func _advance() -> void:
	var dt := Walker4.DT
	for s in [fov, push, roll, nod, kick]:
		s.step(dt)
	Fall4.step(dt)
	if stop <= 0 and shut != 0.0:
		shut = 0.0 if absf(shut) < 0.02 else shut * (1.0 - OPEN)
	for sh in shells:
		sh.t += dt
	shells = shells.filter(func(sh: Shell) -> bool: return sh.t < sh.life)
	var rows: Array = []
	if not _crease.is_empty():
		rows.append(_crease)
	for sh in shells:
		rows.append(sh.row())
	effect.feet = _rings[0] if _rings else _feet
	effect.rings = _rings[1] if _rings else effect.rings
	effect.term = Vector4(lens + kick.x, _rings[2] if _rings else 0.0, _rings[3] if _rings else 0.0, shut)
	effect.shells = rows.slice(maxi(0, rows.size() - 3))
	effect.pull = Fall4.pull()
	if effect.busy():
		_attach()

## The pass on the world's compositor, after the lens (on his camera's own when the world has none).
func _attach() -> void:
	if not is_inside_tree():
		return
	if not is_instance_valid(_env) or not _env.is_inside_tree():
		_env = null
		for n in get_tree().root.find_children("*", "WorldEnvironment", true, false):
			_env = n
	if _env == null:
		if camera and camera.compositor == null:
			camera.compositor = Compositor.new()
			camera.compositor.compositor_effects = [effect]
		return
	if _env.compositor == null:
		_env.compositor = Compositor.new()
	if not _env.compositor.compositor_effects.has(effect):
		_env.compositor.compositor_effects = _env.compositor.compositor_effects + [effect]

## His camera as his walker placed it: thrown from there.
func aim() -> void:
	_base = camera.transform
	if not _thrown:
		_fov0 = camera.fov
	_throw()

func _throw() -> void:
	if camera == null:
		return
	var still := fov.x == 0.0 and push.x == 0.0 and roll.x == 0.0 and nod.x == 0.0 and lean == 0.0
	if still and not _thrown:
		return
	_thrown = not still
	camera.transform = _base * Transform3D(Basis.from_euler(Vector3(nod.x * 0.02, 0.0, roll.x * 0.02)), Vector3(0, 0, push.x * 0.05))
	camera.fov = clampf(_fov0 + fov.x * 0.02 + lean, 30.0, 120.0)
