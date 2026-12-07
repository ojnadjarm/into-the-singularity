class_name BearerView
extends Node3D
## The bearer in play (T2315): he hovers where the player's walker stands and moves as it moves, his events from its own (slide, blink, fall);
## two views: the eye (the player's camera, he is not drawn) and follow (a camera over his shoulder looking where the eye looks, pulled in
## before the stone of the slice drawn, or the spot near it that frames him best, the dressing in its way thinned off along w);
## V or the pad's right stick toggles. His lantern carries the hand lamp's light; the first-person lantern hides.

const BEARER := preload("res://characters/bearer/bearer.tscn")
## The follow camera, his frame: m behind his eye, m to the side away from his lantern, m above his eye; m it keeps from stone.
const BACK := 2.5
const SIDE := 0.55
const HIGH := 0.5
## Radians it looks down past the eye's own look, so he stands in the lower third.
const DOWN := 0.2
const CLEAR := 0.3
## Below this m from his eye the camera is inside him: he is not drawn.
const NEAR := 1.0
## How fast his body turns to the view, and the camera's reach comes back after a wall (1/s).
const TURN := 16.0
const REGROW := 2.5
## T2361: m of the camera's own girth kept clear of stone; m it steps testing.
const GIRTH := 0.25
const STEP := 0.1
## T2366: the booms it may stand on: (share of SIDE, share of HIGH, radians swung up over him, radians swung round him), each with what
## it costs in m of reach: over his shoulder, over his head, at his eye's height, a little round him, a little up, level from his eye
## (through a door), last from before him (his back to stone). A spot scores its reach less its cost: a short pull-in beats a swing.
const BOOMS: Array[Vector4] = [Vector4(1, 1, 0, 0), Vector4(0, 1, 0, 0), Vector4(1, 0, 0, 0), Vector4(1, 1, 0, 0.5), Vector4(1, 1, 0, -0.5),
	Vector4(1, 1, 0.25, 0), Vector4(0, 1, 0.25, 0), Vector4(1, 0, 0, 1.1), Vector4(-1, 0, 0, -1.1), Vector4(-1, 0, 0, 1.1),
	Vector4(1, 0, 0, -1.1), Vector4(1, 1, 0.45, 0), Vector4(1, 0, 0, 1.6), Vector4(-1, 0, 0, -1.6), Vector4(-1, 0, 0, 1.6),
	Vector4(1, 0, 0, -1.6), Vector4(0, 0, -DOWN, 0), Vector4(-1, 0, 0, 2.4), Vector4(1, 0, 0, -2.4), Vector4(0, 0, 0, 0),
	Vector4(-1, 1, 0.25, -1.1), Vector4(1, 1, 0.25, 1.1)]
## T2370: a boom swung past his side (1.6 rad and more) costs a metre more: he is seen from the side or the front only when nothing behind
## shows him; last, straight behind his head at his eye's height (through a door the shoulder's would graze).
const COSTS: Array[float] = [0.0, 0.05, 0.15, 0.4, 0.4, 0.6, 0.65, 1.2, 1.2, 1.2, 1.2, 1.2, 2.3, 2.3, 2.3, 2.3, 1.4, 2.6, 2.6, 0.3, 1.25, 1.25]
## Below this m of reach a spot is taken only when no other stands; m a spot loses for each of his head, hips and knees hidden from it or
## out of its frame; m the spot held wins by.
const SHORTEST := 1.25
const HIDDEN := 0.3
const HOLD := 0.3
## A spot behind him scoring this many m keeps the camera looking where the eye looks: it swings up or round him only short of it.
const FAIR := 1.0
## T2370: the share of a half of its view stone short of him may fill freely, m a half filled whole loses (a wall beside a door it looks
## through); m from his lantern's flame it keeps, m a spot nearer loses.
const WALLED := 0.5
const WALL := 4.0
const LANTERN := 1.2
const GLARE := 1.0
## T2463: the share of the view's top band stone short of him may fill (a lintel over a door it looks through), m a band filled whole
## loses; the share of the view his box should cover where stone crowds it, the narrowest lens (degrees) that may take it there, eased at
## FOCUS (1/s).
const LID := 0.4
const LIDDED := 3.0
const SIZE := 0.1
const LENS := 55.0
const FOCUS := 2.0
## T2472: tight, where ENCLOSED of 8 level looks round his chest meet stone within OPEN m (OPENED or fewer to leave it): over his shoulder,
## from a spot of SPOTS (his look's frame: m to the side away from his lantern, up, back), looking from the way FAR m ahead of his eye toward
## him by the least of AIMS that frames him, PITCH (radians) down at most; eased in and out at MIX (1/s).
const ENCLOSED := 5
const OPENED := 3
const OPEN := 1.5
const SPOTS: Array[Vector3] = [Vector3(0.45, 0.3, 1.2), Vector3(-0.45, 0.3, 1.2), Vector3(0.45, 0.35, 0.9), Vector3(-0.45, 0.35, 0.9),
	Vector3(0.4, 0.7, 0.75), Vector3(-0.4, 0.7, 0.75), Vector3(0.9, 0.8, 0.3), Vector3(-0.9, 0.8, 0.3), Vector3(1.0, 0.6, 0.3),
	Vector3(-1.0, 0.6, 0.3), Vector3(0.8, 0.9, 0.3), Vector3(-0.8, 0.9, 0.3), Vector3(0.3, 1.1, 0.2), Vector3(-0.3, 1.1, 0.2), Vector3(0.7, 0.8, 0.0),
	Vector3(-0.7, 0.8, 0.0), Vector3(0.95, 0.5, 0.0), Vector3(-0.95, 0.5, 0.0), Vector3(0.3, 1.1, 0.0), Vector3(-0.3, 1.1, 0.0)]
const AIMS: Array[float] = [0.15, 0.25, 0.35, 0.45, 0.6]
const PITCH := 0.67
const FAR := 4.0
const MIX := 3.0
## The most it looks down past his level (radians), the eye's own look aside.
const STEEP := 0.6
## Frames the spot is held while it stays clear, between two looks for his sight from it; how fast the camera eases to a new one (1/s).
const PROBE := 30
const LINE := 4
const EASE := 6.0
## m short of his eye the dressing is let be, m over his tread it must stand to be in the way (litter on the floor is not); seconds a piece
## takes to thin off along w and come back.
const SHORT := 0.4
const LOW := 0.3
## Frames between two looks for the dressing in the way.
const SCAN := 4
const FADE := 0.2
## T2366: looks between two finds of the pieces near him, m about his eye they are found in.
const NEARBY := 4
const AROUND := 4.5
## The light's place on him (his model's metres): his lantern's flame, plumb from the hook, held still.
const FLAME := Vector3(0.215, 1.8, 0.52)

var him: Bearer
var dust: BearerDust
var camera := Camera3D.new()
var follows := false:
	set(v):
		follows = v
		_show()
var _player: Player4
var _light: Light3D
var _lantern: Node3D
var _reach := BACK
var _boom := BOOMS[0]
var _pick := BOOMS[0]
var _pick_reach := BACK
var _lift := 1.0
var _pick_lift := 1.0
var _base_wall := 0.0
var _fov := 75.0
var _lens_now := Vector3(75.0, 0.0, 0.0)
var _crowded := false
var _tight := false
var _eye_was := Vector3.ZERO
var _spot := -1
var _spot_age := 0
var _mix := 0.0
var _tight_now := Transform3D()
var _shown := Transform3D()
var _frame := 0
var _tick := 0
var _heading := Vector3.ZERO
## T2361: the room's dressing as the camera sees it ([global transform, box] and its middles, m about them, w and reach), the plan it came from, the drawn
## Dress4 and each piece's [multimesh, instance] in it; how far each thinned piece is off (0..1) by its index.
var thinned := {}
var _props: Array = []
var _mids: PackedVector3Array = []
var _radii: PackedFloat32Array = []
var _ws: PackedFloat32Array = []
var _reaches: PackedFloat32Array = []
var _plan: Dictionary = {}
var _dress: Node
var _slots := {}
var _near := {}
var _scan := 0
## T2366: the pieces near him the scan looks at, found again every NEARBY looks in the AROUND m cells their bounding spheres meet; the
## w their thinning was last drawn at.
var _nearby: PackedInt32Array = []
var _nearby_age := 0
var _cells := {}
var _drawn_w := INF
var _to_pack := Pack4.TO_GODOT.inverse()

## He plays the player's walker; light: the hand lamp's (carried on his lantern when he is seen), lantern: the first-person one.
func _init(player: Player4, light: Light3D, lantern: Node3D, view := "") -> void:
	name = "BearerView"
	_player = player
	_light = light
	_lantern = lantern
	him = BEARER.instantiate()
	dust = BearerDust.new(him)
	follows = view == "follow"

func _ready() -> void:
	add_child(him)
	add_child(dust)
	him.light.visible = false
	him.idle_flicker = true
	for part in ["glass", "flame", "lamp", "smear1", "smear-1"]:
		var n := him.find_child(part, true, false) as GeometryInstance3D
		if n:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fov = _player.camera.fov
	_lens_now = Vector3(_fov, 0.0, 0.0)
	camera.fov = _fov
	add_child(camera)
	_player.shock.beat.connect(_beat)
	_show()
	_physics_process(0.0)
	_process(0.0)

func _show() -> void:
	if not him or not is_inside_tree():
		return
	him.visible = follows
	him.set_process(follows)
	dust.visible = follows
	dust.set_process(follows)
	camera.current = follows
	if not follows:
		_player.camera.current = true
		for i in thinned.keys():
			thinned[i] = 0.0
		_thin(0.0)
		_near.clear()
	if _lantern:
		_lantern.visible = not follows

func _unhandled_input(e: InputEvent) -> void:
	if (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_V) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_RIGHT_STICK):
		follows = not follows
		get_viewport().set_input_as_handled()

## A beat of the feedback layer (Shock4.beat) his walker's events do not carry: his body phases to it.
func _beat(kind: String, _at: Vector3, end: float) -> void:
	if not follows:
		return
	match kind:
		"refused":
			him.phase(Bearer.Kind.STUTTER, 1.0, -1.0, Vector4(0, 0, 0, end))
			dust.shed(8)
		"walled":
			him.phase(Bearer.Kind.SHIVER)
		"stake", "pull":
			him.phase(Bearer.Kind.TEAR, 0.8)
		"leave", "take":
			him.phase(Bearer.Kind.SWEEP, 0.8)

## His moves at the walker's own rate: he goes where it went this tick; its events are his.
func _physics_process(delta: float) -> void:
	if not follows:
		return
	var w := _player.walker
	for ev in w.events:
		match ev:
			"blink":
				him.react(&"blink")
				dust.shed(12)
			"fell":
				him.react(&"hit", 0.7)
				dust.shed(10)
	var up := (Pack4.TO_GODOT * w.up).normalized()
	var b := w.basis()
	var ahead := Pack4.TO_GODOT * Vector3(b[2].x, b[2].y, b[2].z)
	ahead = (ahead - up * ahead.dot(up)).normalized()
	# his body comes round to the view a little late: weight, not a turret
	if _heading.is_zero_approx() or delta == 0.0:
		_heading = ahead
	else:
		_heading = (_heading - up * _heading.dot(up)).normalized()
		var a := _heading.signed_angle_to(ahead, up)
		_heading = _heading.rotated(up, a * (1.0 - exp(-TURN * delta)))
	var slid := him._w_rate
	him.follow(w, delta, _heading)
	# a slide's end shakes grit off him
	if absf(slid) > 0.1 and absf(him._w_rate) <= 0.1:
		dust.shed(8)

func _process(delta: float) -> void:
	if not follows:
		return
	var w := _player.walker
	var at_w := Loft4.w
	var eye := Pack4.TO_GODOT * Vector3(w.eye().x, w.eye().y, w.eye().z)
	var ahead := _player.camera.global_basis * Basis(Vector3.RIGHT, -DOWN)
	var up := him.global_basis.y
	var side := -him.global_basis.x * signf(FLAME.x)
	var chest := him.global_position + him.global_basis.y * 1.2
	# the spot held eases toward the one picked while it stays clear; a fresh pick every PROBE frames or as soon as it is not
	_tick += 1
	var blend := 1.0 - exp(-EASE * delta)
	var bm := _boom.lerp(_pick, blend)
	var lift := lerpf(_lift, _pick_lift, blend)
	var reach := minf(_pick_reach, _reach + REGROW * delta)
	# between picks his sight from it is looked at in fine steps every LINE frames; T2463: his chest in stone (a refused blink sweeps the
	# slice through it), no spot round him is clear: the spot is held
	var held := delta > 0.0 and _solid(chest, at_w)
	if not held and (delta == 0.0 or _tick >= PROBE or not _clear(_lifted(eye, up, side, bm, lift), _boom_basis(ahead, up, bm), reach, chest, at_w, _tick % LINE == 0)):
		_tick = 0
		_probe(eye, ahead, up, side, chest, at_w)
		if delta == 0.0 or not _clear(_lifted(eye, up, side, bm, lift), _boom_basis(ahead, up, bm), minf(reach, _pick_reach), chest, at_w):
			bm = _pick
			lift = _pick_lift
			reach = _pick_reach
		reach = minf(reach, _pick_reach)
	_boom = bm
	_lift = lift
	_reach = reach
	var boom := _boom_basis(ahead, up, _boom)
	var at := _lifted(eye, up, side, _boom, _lift) + boom.z * _reach
	# swung up it looks down on him with the boom; level, it keeps the eye's look
	var view := Basis(up, _boom.w) * ahead * Basis(Vector3.RIGHT, -maxf(0.0, _boom.z))
	var look := Transform3D(ahead, eye)
	_shown = look.affine_inverse() * Transform3D(view, at)
	# T2472: in a tight room the view over his shoulder, eased in and out; looked for at once where his eye leaps (a new room, a blink), cut
	var leapt := delta == 0.0 or _eye_was.distance_to(eye) > 1.0
	_eye_was = eye
	if leapt or (_frame + 1) % PROBE == 0:
		var shut := _enclosure(ahead, up, chest, at_w)
		_tight = shut >= ENCLOSED or (_tight and shut > OPENED)
	# held (his chest in stone), the spot as it was while clear of stone, else eased out
	var want := _tight_now
	var tight := _tight and _spot >= 0 and not _girth((look * want).origin, (look * want).basis, at_w)
	if _tight and not held:
		want = look.affine_inverse() * _over(eye, ahead, up, side, chest, at_w, (_frame + 1) % LINE == 0, leapt or (_frame + 1) % PROBE == 0 or _mix == 0.0)
		tight = _spot >= 0
		if tight:
			_tight_now = want if _mix == 0.0 or leapt else _eased(_tight_now, want, blend)
	_mix = (1.0 if tight else 0.0) if leapt else move_toward(_mix, 1.0 if tight else 0.0, MIX * delta)
	if _mix > 0.0:
		# stone on the way between the two (or at the spot eased to): one cut, to the spot over his shoulder or back
		var t := look * _eased(_shown, _tight_now, smoothstep(0.0, 1.0, _mix))
		if _girth(t.origin, t.basis, at_w):
			_mix = 1.0 if tight else 0.0
			if tight:
				_tight_now = want
			t = look * want if tight else Transform3D(view, at)
		at = t.origin
		view = t.basis
	# T2463: the lens as he stands in the view now, its crowding looked at every LINE frames while he is small in it
	var share := _box(at, view)
	_frame += 1
	if delta == 0.0 or _frame % LINE == 0:
		_crowded = share < SIZE and _mix < 0.5 and _crowd(at, view, chest)
	var lens := _lens(at, view, share)
	_lens_now = lens if delta == 0.0 else _lens_now.lerp(lens, 1.0 - exp(-FOCUS * delta))
	camera.fov = _lens_now.x
	camera.global_transform = Transform3D(view * Basis(Vector3.UP, -_lens_now.y) * Basis(Vector3.RIGHT, _lens_now.z), at)
	# T2370: walled in more since its first look after a pick (he walked on through a door), or much walled then and two LINEs on, a fresh
	# pick next frame
	if _tick % LINE == 2 and not held:
		var wall := _wall(_walled(look * _shown.origin, look.basis * _shown.basis, chest))
		if _tick == 2:
			_base_wall = wall
		elif wall > _base_wall + WALL * 0.05 or (_base_wall > WALL * 0.4 and _tick > 2 * LINE):
			_tick = PROBE
	him.visible = at.distance_to(eye) > NEAR
	_thinning(eye, at_w, delta)
	# the hand lamp's light on his lantern: still while he stands
	_light.global_position = him.global_transform * (FLAME * Bearer.SIZE)
	if him.lit != _lit():
		him.lit = not him.lit

## The boom that scores best now (its reach less its cost and what of him it hides, the one held winning by HOLD) to _pick and _pick_reach;
## booms are tried cheapest first until none left could win.
func _probe(eye: Vector3, ahead: Basis, up: Vector3, side: Vector3, chest: Vector3, at_w: float) -> void:
	# swung up no further than STEEP below his level, the eye's look counted
	var steep := STEEP - DOWN - maxf(0.0, asin(clampf((ahead * Basis(Vector3.RIGHT, DOWN)).z.dot(up), -1.0, 1.0)))
	var best := -INF
	var held := _pick
	for k in BOOMS.size():
		var bm := BOOMS[k]
		var cost := COSTS[k] - (HOLD if bm == held else 0.0)
		if BACK - cost <= best or ((bm.w != 0.0 or bm.z != 0.0) and best >= FAIR):
			continue
		if bm.z > maxf(0.0, steep):
			continue
		var lift := _free(eye, _lifted(eye, up, side, bm, 1.0), at_w)
		var p := _lifted(eye, up, side, bm, lift)
		var boom := _boom_basis(ahead, up, bm)
		var free := _free(p, p + boom.z * BACK, at_w) * BACK
		if free - cost <= best:
			continue
		var view := Basis(up, bm.w) * ahead * Basis(Vector3.RIGHT, -maxf(0.0, bm.z))
		var r := _stand(p, boom, free, chest, at_w)
		var walled := [0.0, 0.0]
		var score := _rate(p + boom.z * r, eye, view, chest, at_w, cost + (10.0 if r == 0.0 else 0.0), best, bm.w != 0.0, walled)
		# T2370: walled in (past a door it sees him through) or, swung round him, hidden in part (over a low wall), tried nearer where it
		# hides no more of him
		var hidden: float = walled[1]
		var near := r - 4.0 * STEP if walled[0] > 0.0 else 0.0
		while near >= NEAR:
			var d := (p + boom.z * near).distance_to(eye)
			if minf(d, 2.0 * BACK - d) - cost > maxf(best, score) and _clear(p, boom, near, chest, at_w, false):
				var nearer := _rate(p + boom.z * near, eye, view, chest, at_w, cost, maxf(best, score), bm.w != 0.0, walled)
				if nearer > score and walled[1] <= hidden:
					score = nearer
					r = near
			near -= 4.0 * STEP
		if score > best:
			best = score
			_pick = bm
			_pick_lift = lift
			_pick_reach = r

## T2472: of 8 level looks round his chest (from where his eye looks), how many meet stone within OPEN m.
func _enclosure(ahead: Basis, up: Vector3, chest: Vector3, at_w: float) -> int:
	var fwd := (-ahead.z - up * up.dot(-ahead.z)).normalized()
	var shut := 0
	for k in 8:
		if _free(chest, chest + fwd.rotated(up, k * PI / 4.0) * OPEN, at_w, 2.0 * STEP) < 1.0:
			shut += 1
	return shut

## T2472: the view over his shoulder in a tight room: the spot held (_spot) while it frames him (fine sight when look), else the nearest that
## does (the first of SPOTS at a scan two PROBEs on); none, the spot held while seen in coarse steps; -1 and an empty transform when none.
func _over(eye: Vector3, ahead: Basis, up: Vector3, side: Vector3, chest: Vector3, at_w: float, look: bool, scan: bool) -> Transform3D:
	var fwd := (-ahead.z - up * up.dot(-ahead.z)).normalized()
	var right := fwd.cross(up)
	var s := -1.0 if right.dot(side) < 0.0 else 1.0
	var far := eye + fwd * FAR - up * 0.4
	_spot_age += 1
	var held := _spot >= 0
	if held and (not scan or _spot_age < 2 * PROBE):
		var o := SPOTS[_spot]
		var t := _aimed(eye + right * o.x * s + up * o.y - fwd * o.z, far, up, chest, at_w, not look)
		if t != Transform3D():
			return t
	# lost, the nearest to the spot held
	var order := range(SPOTS.size())
	if held and (_spot_age < 2 * PROBE or not scan):
		var at := SPOTS[_spot]
		order.sort_custom(func(a: int, b: int) -> bool: return SPOTS[a].distance_to(at) < SPOTS[b].distance_to(at))
	for k in order:
		var o := SPOTS[k]
		var t := _aimed(eye + right * o.x * s + up * o.y - fwd * o.z, far, up, chest, at_w)
		if t != Transform3D():
			if k != _spot:
				_spot_age = 0
			_spot = k
			return t
	# none: the spot held while it sees him in coarse steps
	if held:
		var o := SPOTS[_spot]
		var t := _aimed(eye + right * o.x * s + up * o.y - fwd * o.z, far, up, chest, at_w, true)
		if t != Transform3D():
			return t
	_spot = -1
	return Transform3D()

## T2472: the camera at c looking from far toward his chest by the least of AIMS that frames his head and chest, LANTERN m off his flame,
## clear of stone and seeing his chest; empty when none (quick: coarse sight).
func _aimed(c: Vector3, far: Vector3, up: Vector3, chest: Vector3, at_w: float, quick := false) -> Transform3D:
	if c.distance_to(him.global_transform * (FLAME * Bearer.SIZE)) < LANTERN or _girth(c, Basis.looking_at(far - c, up), at_w) \
			or _free(c, chest, at_w, 3.0 * STEP if quick else STEP) < 1.0:
		return Transform3D()
	var head := him.global_position + up * 1.7
	for a in AIMS:
		var view := Basis.looking_at((far - c).normalized().slerp((chest - c).normalized(), a), up)
		var look := view.inverse()
		if view.z.dot(up) <= sin(PITCH) and _framed(look * (head - c), _fov - 4.0) and _framed(look * (chest - c), _fov - 4.0):
			return Transform3D(view, c)
	return Transform3D()

## T2463: stone short of his chest's depth crowds the view from c looking along view (2 of 12 rays meet it; crowded, till none does).
func _crowd(c: Vector3, view: Basis, chest: Vector3) -> bool:
	var deep := -(view.inverse() * (chest - c)).z - 0.3
	var half := tan(deg_to_rad(_fov) * 0.5)
	var wide := half * get_viewport().get_visible_rect().size.aspect()
	var hits := 0
	for k in 12 if deep > 0.0 else 0:
		if _free(c, c + view * Vector3((k % 4 * 2 - 3) / 4.0 * wide, (k / 4 - 1) * 0.6 * half, -1.0) * deep, Loft4.w, 3.0 * STEP) < 1.0:
			hits += 1
			if hits >= 2 or _crowded:
				return true
	return false

## T2463: the share of the view from c looking along view (the lens open) his box (0.7 x 1.8 x 0.6 m about his tread) covers; 1 when it
## is past the lens.
func _box(c: Vector3, view: Basis) -> float:
	var half := tan(deg_to_rad(_fov) * 0.5)
	var wide := half * get_viewport().get_visible_rect().size.aspect()
	var look := view.inverse()
	var box := Rect2()
	for k in 8:
		var q := look * (him.global_transform * Vector3(0.35 if k & 1 else -0.35, 1.8 if k & 2 else 0.0, 0.3 if k & 4 else -0.3) - c)
		if q.z > -0.1:
			return 1.0
		var at := (Vector2(q.x / wide, q.y / half) / -q.z).clamp(-Vector2.ONE, Vector2.ONE)
		box = Rect2(at, Vector2.ZERO) if k == 0 else box.expand(at)
	return box.get_area() / 4.0

## T2463: the lens from c looking along view, his box covering share of it (degrees, then radians turned right and up): crowded, narrowed
## till his box covers SIZE (at most to LENS) and turned so his middle keeps its place, never so narrow his head or knees leave it.
func _lens(c: Vector3, view: Basis, share: float) -> Vector3:
	if not _crowded or share >= SIZE or share <= 0.0:
		return Vector3(_fov, 0.0, 0.0)
	var half := tan(deg_to_rad(_fov) * 0.5)
	var look := view.inverse()
	var up := him.global_basis.y
	var mid := look * (him.global_position + up * 0.9 - c)
	var ends := [look * (him.global_position + up * 1.8 - c), look * (him.global_position + up * 0.45 - c)]
	var x := atan2(mid.x, -mid.z)
	var y := atan2(mid.y, -mid.z)
	var fov := maxf(LENS, rad_to_deg(2.0 * atan(half * sqrt(share / SIZE))))
	while fov < _fov:
		var s := tan(deg_to_rad(fov) * 0.5) / half
		var turn := Vector2(x - atan(tan(x) * s), y - atan(tan(y) * s))
		var aim := (Basis(Vector3.UP, -turn.x) * Basis(Vector3.RIGHT, turn.y)).inverse()
		if _framed(aim * ends[0], fov - 4.0) and _framed(aim * ends[1], fov - 4.0):
			return Vector3(fov, turn.x, turn.y)
		fov += 2.0
	return Vector3(_fov, 0.0, 0.0)

## A spot c looking along view scored: its m from his eye less cost, a short reach, his lantern at the lens, each of his head, hips and knees
## hidden or out of frame (fine: his chest and shins too, each half as much) and the stone short of him filling a half of its view; -INF once
## it cannot beat best. walled: m lost to that stone (fine: and to what hides him), m lost to what hides him.
func _rate(c: Vector3, eye: Vector3, view: Basis, chest: Vector3, at_w: float, cost: float, best: float, fine: bool, walled: Array) -> float:
	walled[0] = 0.0
	walled[1] = 0.0
	# scored by its m from his eye: a boom swung round him may come back by it
	var d := c.distance_to(eye)
	# T2370: past BACK it loses what it is over (a boom swung round him stands off his eye by its pivot too)
	d = minf(d, 2.0 * BACK - d)
	var score := d - cost - (2.0 if d < SHORTEST else 0.0) - (10.0 if d < NEAR else 0.0)
	if c.distance_to(him.global_transform * (FLAME * Bearer.SIZE)) < LANTERN:
		score -= GLARE
	if score <= best:
		return -INF
	var up := him.global_basis.y
	var tread := him.global_position
	var across := him.global_basis.x * 0.25
	var look := view.inverse()
	var parts := [tread + up * 1.7, tread + up * 0.4, tread + up * 0.9 + across, tread + up * 0.9 - across]
	if fine:
		parts.append_array([tread + up * 1.3 + across, tread + up * 1.3 - across, tread + up * 0.4 + across, tread + up * 0.4 - across])
	var hidden := 0.0
	for to in parts:
		if score - hidden > best and (not _framed(look * (to - c)) or _free(c, to, at_w, 2.0 * STEP) < 1.0):
			hidden += HIDDEN * 4.0 / parts.size()
	if score - hidden <= best:
		return -INF
	var wall := _wall(_walled(c, view, chest))
	walled[0] = wall + (hidden if fine else 0.0)
	walled[1] = hidden
	return score - hidden - wall

## m a view loses to the stone short of him filling its halves and its top band.
func _wall(fill: Vector3) -> float:
	return WALL * (maxf(0.0, fill.x - WALLED) + maxf(0.0, fill.y - WALLED)) + LIDDED * maxf(0.0, fill.z - LID)

## The share of each half of the view from c looking along look (left, right) whose sight meets stone short of his chest's depth (6 rays
## a half, 30 cm steps); a half known to be no more than WALLED filled is left at that; T2463: z, so of its top band's middle (3 rays,
## where a lintel spans and a wall beside does not reach; none when its middle is open).
func _walled(c: Vector3, look: Basis, chest: Vector3) -> Vector3:
	var deep := -(look.inverse() * (chest - c)).z - 0.3
	var half := tan(deg_to_rad(_fov) * 0.5)
	var wide := half * get_viewport().get_visible_rect().size.aspect()
	var out := Vector3.ZERO
	if deep <= 0.0:
		return out
	for k in 3:
		if _free(c, c + look * Vector3([0.0, -0.3, 0.3][k] * wide, 0.75 * half, -1.0) * deep, Loft4.w, 3.0 * STEP) < 1.0:
			out.z += 1.0 / 3.0
		elif k == 0:
			break
	for s in 2:
		var open := 0
		for k in 6:
			var d := look * Vector3((k % 3 * 2 + 1) / 6.0 * wide * (2 * s - 1), (-0.4 if k < 3 else 0.4) * half, -1.0)
			if _free(c, c + d * deep, Loft4.w, 3.0 * STEP) < 1.0:
				out[s] += 1.0 / 6.0
			else:
				open += 1
				if open >= 3:
					break
	return out

## A point in the camera's own frame within its view (at fov, the lens open).
func _framed(q: Vector3, fov := _fov) -> bool:
	var half := tan(deg_to_rad(fov) * 0.5)
	return q.z < 0.0 and absf(q.y) < -q.z * half and absf(q.x) < -q.z * half * get_viewport().get_visible_rect().size.aspect()

## The boom's basis: the eye's look swung up by bm.z and round him by bm.w.
func _boom_basis(ahead: Basis, up: Vector3, bm: Vector4) -> Basis:
	return Basis(up, bm.w) * ahead * Basis(Vector3.RIGHT, -bm.z)

## The camera reach along boom from p clear: its girth free of stone and his chest seen (sight: in fine steps).
func _clear(p: Vector3, boom: Basis, reach: float, chest: Vector3, at_w: float, sight := true) -> bool:
	var c := p + boom.z * reach
	if _girth(c, boom, at_w):
		return false
	return _free(c, chest, at_w, STEP if sight else 3.0 * STEP) >= 1.0

## T2472: a to b by t in the frame of his eye's look, round his eye (never nearer it than the nearer of the two).
func _eased(a: Transform3D, b: Transform3D, t: float) -> Transform3D:
	return Transform3D(a.basis.slerp(b.basis, t), a.origin.slerp(b.origin, t))

## Stone within the camera's girth at c (look: its frame).
func _girth(c: Vector3, look: Basis, at_w: float) -> bool:
	for o in [look.x, -look.x, look.y, -look.y, look.z, -look.z]:
		if _solid(c + o * GIRTH, at_w):
			return true
	return false

## m along boom from p, at most reach and no nearer than NEAR, where the camera stands clear; 0 if nowhere.
func _stand(p: Vector3, boom: Basis, reach: float, chest: Vector3, at_w: float) -> float:
	while reach >= NEAR:
		if _clear(p, boom, reach, chest, at_w, false) and _clear(p, boom, reach, chest, at_w):
			return reach
		reach -= 2.0 * STEP
	return 0.0

## Over his eye by boom's share of HIGH and to the side by its share of SIDE, by lift of the way (as far as stone lets it).
func _lifted(eye: Vector3, up: Vector3, side: Vector3, boom: Vector4, lift: float) -> Vector3:
	return eye + (up * HIGH * boom.y + side * SIDE * boom.x) * lift

## The fraction of a to b free of stone at w (CLEAR short of it), looked at every step m.
func _free(a: Vector3, b: Vector3, w: float, step := STEP) -> float:
	var span := a.distance_to(b)
	if span < 1e-4:
		return 1.0
	var steps := ceili(span / step)
	for k in range(1, steps + 1):
		if _solid(a.lerp(b, float(k) / steps), w):
			return maxf(0.0, span * float(k - 1) / steps - CLEAR) / span
	return 1.0

## Stone at a point of the slice at w.
func _solid(at: Vector3, w: float) -> bool:
	var p := _to_pack * at
	return _player.walker.space.solid(Vector4(p.x, p.y, p.z, w))

## The dressing between the camera and his eye (in its view, nearer than his eye less SHORT, standing LOW over his tread) thins off along w,
## the rest comes back.
func _thinning(eye: Vector3, at_w: float, delta: float) -> void:
	_scan = (_scan + 1) % SCAN
	if _scan == 0 or delta == 0.0:
		_read_dressing()
		if not _props.is_empty():
			_look_for(eye, at_w)
	if _props.is_empty():
		return
	var step := 1.0 if delta == 0.0 else delta / FADE
	var moved := at_w != _drawn_w
	for k in _near:
		moved = moved or thinned.get(k, 0.0) < 1.0
		thinned[k] = minf(1.0, thinned.get(k, 0.0) + step)
	for k in thinned.keys():
		if not _near.has(k):
			moved = true
			thinned[k] = maxf(0.0, thinned[k] - step - 1e-6)
	# drawn again only when a piece or the slice moved
	if moved:
		_drawn_w = at_w
		_thin(at_w)

## The dressing in the camera's way now.
func _look_for(eye: Vector3, at_w: float) -> void:
	var cam := camera.global_transform.affine_inverse()
	var deep := -(cam * eye).z - SHORT
	var half := tan(deg_to_rad(camera.fov) * 0.5)
	var wide := half * get_viewport().get_visible_rect().size.aspect()
	var tread := him.global_position
	var up := him.global_basis.y
	# m to the view's far corners at that depth
	var reach := deep * sqrt(1.0 + wide * wide + half * half)
	_near.clear()
	_nearby_age -= 1
	if _nearby_age <= 0:
		_nearby_age = NEARBY
		_nearby.clear()
		var seen := {}
		var at := Vector3i((eye / AROUND).floor())
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					for k in _cells.get(at + Vector3i(x, y, z), PackedInt32Array()):
						if not seen.has(k) and _mids[k].distance_to(eye) < AROUND + _radii[k]:
							seen[k] = true
							_nearby.append(k)
	for k in _nearby:
		var rad := _radii[k]
		var mid := _mids[k]
		if absf(at_w - _ws[k]) >= _reaches[k] or up.dot(mid - tread) + rad <= LOW:
			continue
		# its bounding sphere past the view's reach, behind the camera, past his eye or off the view's sides
		var m := cam * mid
		if m.length() > reach + rad or m.z > rad or -m.z - rad > deep or absf(m.x) > wide * maxf(0.0, rad - m.z) + rad \
				or absf(m.y) > half * maxf(0.0, rad - m.z) + rad:
			continue
		var pr: Array = _props[k]
		var t: Transform3D = pr[0]
		var lo := Vector3.INF
		var hi := -Vector3.INF
		var top := -INF
		for c in 8:
			var p := t * (pr[1] as AABB).get_endpoint(c)
			top = maxf(top, up.dot(p - tread))
			p = cam * p
			lo = lo.min(p)
			hi = hi.max(p)
		var z := minf(-lo.z, deep)
		if top > LOW and z > 0.05 and -hi.z < deep and lo.x < wide * z and hi.x > -wide * z and lo.y < half * z and hi.y > -half * z:
			_near[k] = true

## The room's dressing plan read once it is made, the drawn Dress4's instances found once it is hung.
func _read_dressing() -> void:
	var room: Variant = get_parent().get("room") if get_parent() else null
	if not room is Room4 or not Dress4.made(room):
		return
	var plan := Dress4.of(room)
	if not is_same(plan, _plan):
		_plan = plan
		_props.clear()
		thinned.clear()
		_near.clear()
		_slots.clear()
		_nearby.clear()
		_nearby_age = 0
		_cells.clear()
		_dress = null
		var stage: Node3D = get_parent().get("_stage")
		var to := stage.global_transform if stage else Transform3D(Pack4.TO_GODOT)
		_mids.resize(plan.props.size())
		_radii.resize(plan.props.size())
		_ws.resize(plan.props.size())
		_reaches.resize(plan.props.size())
		for k in plan.props.size():
			var i: Dictionary = plan.props[k]
			var box: AABB = Props4.of(i.kind)[i.variant].mesh.get_aabb()
			var t: Transform3D = to * (i.at as Transform3D)
			_props.append([t, box])
			_mids[k] = t * box.get_center()
			_radii[k] = (t.basis * box.size).length() * 0.5
			_ws[k] = i.w
			_reaches[k] = i.reach
			# in each cell its bounding sphere meets
			var lo := Vector3i(((_mids[k] - Vector3.ONE * _radii[k]) / AROUND).floor())
			var hi := Vector3i(((_mids[k] + Vector3.ONE * _radii[k]) / AROUND).floor())
			for x in range(lo.x, hi.x + 1):
				for y in range(lo.y, hi.y + 1):
					for z in range(lo.z, hi.z + 1):
						var c := Vector3i(x, y, z)
						if not _cells.has(c):
							_cells[c] = PackedInt32Array()
						_cells[c].append(k)
	var stage: Node = get_parent().get("_stage")
	var dress := stage.get_node_or_null("Dress4") if stage else null
	if dress != _dress:
		_dress = dress
		_slots.clear()
		if dress:
			var of := {}
			for k in _plan.props.size():
				of[(_plan.props[k].at as Transform3D).origin] = k
			for n in dress.get_children():
				if n is MultiMeshInstance3D and n.multimesh.use_custom_data:
					var mm: MultiMesh = n.multimesh
					for j in mm.instance_count:
						var k: Variant = of.get(mm.get_instance_transform(j).origin)
						if k != null:
							_slots[k] = [mm, j, mm.get_instance_custom_data(j)]

## Each thinned piece drawn off its w by its share of its reach (the prop shader thins it about its foot as a slice leaving it).
func _thin(at_w: float) -> void:
	for k in thinned.keys():
		var slot: Variant = _slots.get(k)
		if slot != null:
			var c: Color = slot[2]
			var d := at_w - c.r
			(slot[0] as MultiMesh).set_instance_custom_data(slot[1], Color(c.r - signf(d if d != 0.0 else -1.0) * thinned[k] * (c.g + absf(d)), c.g, c.b, c.a))
		if thinned[k] <= 0.0:
			thinned.erase(k)

## The hand lamp burns (not hooded).
func _lit() -> bool:
	for n in _light.get_children():
		if n is Lamp4:
			return n.on
	return _light.visible
