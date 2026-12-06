class_name BearerView
extends Node3D
## The bearer in play (T2315): he hovers where the player's walker stands and moves as it moves, his events from its own (slide, blink, fall);
## two views: the eye (the player's camera, he is not drawn) and follow (a camera over his shoulder looking where the eye looks, pulled in
## before the stone of the slice drawn, swung up over him when the way back is short, the dressing in its way thinned off along w);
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
## The booms tried in turn while the way back is shorter than ENOUGH m: (share of SIDE, share of HIGH, radians swung up over him); over
## his shoulder, over his head, swung up, and last level from his eye (through a door, still looking as the eye does); how fast it moves
## while short and settles after (1/s).
const BOOMS: Array[Vector3] = [Vector3(1, 1, 0), Vector3(0, 1, 0), Vector3(1, 1, 0.3), Vector3(0, 1, 0.3), Vector3(1, 1, 0.6),
	Vector3(0, 1, 0.6), Vector3(1, 1, 0.9), Vector3(0, 1, 0.9), Vector3(0, 1, 1.2), Vector3(0, 0, -DOWN)]
const ENOUGH := 1.2
const RISE := 8.0
const SETTLE := 1.5
## m short of his eye the dressing is let be, m over his tread it must stand to be in the way (litter on the floor is not); seconds a piece
## takes to thin off along w and come back.
const SHORT := 0.4
const LOW := 0.3
## Frames between two looks for the dressing in the way.
const SCAN := 3
const FADE := 0.2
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
var _tick := 0
var _heading := Vector3.ZERO
## T2361: the room's dressing as the camera sees it ([global transform, box, w, reach, m about its middle, its middle]), the plan it came from, the drawn
## Dress4 and each piece's [multimesh, instance] in it; how far each thinned piece is off (0..1) by its index.
var thinned := {}
var _props: Array = []
var _plan: Dictionary = {}
var _dress: Node
var _slots := {}
var _near := {}
var _scan := 0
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
	camera.fov = _player.camera.fov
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
	# over his shoulder (or over his head) as far as the stone lets it; the way straight back first, then up over him, until it is long
	# enough (or the longest)
	var pick := _boom
	var best := -1.0
	var at_pick := Vector3.ZERO
	# the boom picked last holds while it is long enough; all are tried every SCAN frames and when it falls short
	_tick = (_tick + 1) % SCAN
	var tries: Array[Vector3] = BOOMS
	if _tick != 0 and delta != 0.0:
		tries = [_pick]
	while true:
		for bm in tries:
			var boom := ahead * Basis(Vector3.RIGHT, -bm.z)
			var p := _pivot(eye, up, side, bm, at_w)
			var room := _free(p, p + boom.z * BACK, at_w) * BACK
			if room >= ENOUGH:
				room = _stand(p, boom, room, chest, at_w)
			if room > best + STEP or room >= ENOUGH:
				best = room
				pick = bm
				at_pick = p
			if room >= ENOUGH:
				break
		if best >= ENOUGH or tries.size() > 1:
			break
		tries = BOOMS
		best = -1.0
	_pick = pick
	_boom = pick if delta == 0.0 else _boom.lerp(pick, 1.0 - exp(-(RISE if _reach < ENOUGH else SETTLE) * delta))
	var pivot := at_pick
	var boom := ahead * Basis(Vector3.RIGHT, -pick.z)
	var reach := best
	if not _boom.is_equal_approx(pick):
		var p := _pivot(eye, up, side, _boom, at_w)
		var b := ahead * Basis(Vector3.RIGHT, -_boom.z)
		var r := _stand(p, b, _free(p, p + b.z * BACK, at_w) * BACK, chest, at_w)
		# on its way to the boom picked, unless it is short there: then there at once
		if r >= best - STEP:
			pivot = p
			boom = b
			reach = r
		else:
			_boom = pick
	_reach = minf(reach, _reach + REGROW * delta)
	var at := pivot + boom.z * _reach
	# swung up it looks down on him with the boom; level, it keeps the eye's look
	camera.global_transform = Transform3D(ahead * Basis(Vector3.RIGHT, -maxf(0.0, _boom.z)), at)
	him.visible = at.distance_to(eye) > NEAR
	_thinning(eye, at_w, delta)
	# the hand lamp's light on his lantern: still while he stands
	_light.global_position = him.global_transform * (FLAME * Bearer.SIZE)
	if him.lit != _lit():
		him.lit = not him.lit

## m along boom from p, at most reach, where the camera stands: its girth across the boom free of stone and his chest seen from there.
func _stand(p: Vector3, boom: Basis, reach: float, chest: Vector3, at_w: float) -> float:
	var around := PackedVector3Array([boom.x * GIRTH, -boom.x * GIRTH, boom.y * GIRTH, -boom.y * GIRTH])
	while reach > 0.0:
		var c := p + boom.z * reach
		var ok := _free(c, chest, at_w) >= 1.0
		for o in around:
			ok = ok and not _solid(c + o, at_w)
		if ok:
			return reach
		reach -= STEP
	return 0.0

## Over his eye by boom's share of HIGH and to the side by its share of SIDE, short of stone.
func _pivot(eye: Vector3, up: Vector3, side: Vector3, boom: Vector3, at_w: float) -> Vector3:
	var p := eye + up * HIGH * boom.y + side * SIDE * boom.x
	return eye.lerp(p, _free(eye, p, at_w))

## The fraction of a to b free of stone at w (CLEAR short of it).
func _free(a: Vector3, b: Vector3, w: float) -> float:
	var span := a.distance_to(b)
	if span < 1e-4:
		return 1.0
	var steps := ceili(span / STEP)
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
	_read_dressing()
	if _props.is_empty():
		return
	_scan = (_scan + 1) % SCAN
	if _scan == 0 or delta == 0.0:
		_look_for(eye, at_w)
	var step := 1.0 if delta == 0.0 else delta / FADE
	for k in _near:
		thinned[k] = minf(1.0, thinned.get(k, 0.0) + step)
	for k in thinned.keys():
		if not _near.has(k):
			thinned[k] = maxf(0.0, thinned[k] - step - 1e-6)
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
	for k in _props.size():
		var pr: Array = _props[k]
		var t: Transform3D = pr[0]
		if absf(at_w - pr[2]) >= pr[3] or (cam * (pr[5] as Vector3)).length() > reach + pr[4]:
			continue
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
		_dress = null
		var stage: Node3D = get_parent().get("_stage")
		var to := stage.global_transform if stage else Transform3D(Pack4.TO_GODOT)
		for i in plan.props:
			var box: AABB = Props4.of(i.kind)[i.variant].mesh.get_aabb()
			var t: Transform3D = to * (i.at as Transform3D)
			_props.append([t, box, i.w, i.reach, (t.basis * box.size).length() * 0.5, t * box.get_center()])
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
