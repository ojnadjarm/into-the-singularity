class_name Bearer
extends Node3D
## The bearer, static (T2280): a carved stone pilgrim under a hood and torn mantle, the crook and its lantern a prop; his 4D side is his phasing (T2283, T2285, T2288): whole at rest, an event throws him across w.

## How his 4D side shows: SLABS sawn slabs out of step (T2280); ECHOES his chunks adrift into the slices beside ours, torn off in a slide, slammed home in a snap (T2285);
## SHARDS his body in thin bands thrown out across w, thinning as they go, falling back; POCKETS balls of the next slice passing through him.
## EVENTS (T2288): whole stone at rest; phase() plays one event's animation on his solid chunks, then he is whole again.
enum Phasing { SLABS, ECHOES, SHARDS, POCKETS, EVENTS }
## An event's animation, each along the event's aim (T2289): TEAR his halves slip past each other along a fault and knock home; SCATTER a blow knocks his chunks loose, the struck side first, home last;
## STUTTER all of him skipping about, each skip nearer home; DRIFT one part of him (hood, lantern side or robe's foot) left behind as he leans in, caught up; BURST drawn in to where the blow lands, half his chunks blown out of our slice, growing back;
## FOLD he winds in to a thread about his own axis, out of our slice, and pops back; SWEEP a gap passing through him; SHIVER a ripple through him from one spot (the idle flicker).
enum Kind { NONE, TEAR, SCATTER, STUTTER, DRIFT, BURST, FOLD, SWEEP, SHIVER }
## How long each lasts in s.
const LASTS: Array[float] = [0.0, 1.1, 1.5, 0.6, 2.0, 1.4, 0.75, 1.1, 0.55]
## The game's events and the animations each may play.
const REACTS := {&"slide_start": [Kind.TEAR, Kind.DRIFT], &"slide_end": [Kind.SWEEP, Kind.STUTTER], &"blink": [Kind.FOLD, Kind.STUTTER], &"hit": [Kind.BURST, Kind.SCATTER], &"idle": [Kind.SHIVER]}

const MODEL := preload("res://characters/bearer/bearer.glb")
const ECHO := preload("res://characters/bearer/echo.gdshader")
const STONE := preload("res://characters/bearer/stone.gdshader")
const CLOTH := preload("res://characters/bearer/cloth.gdshader")
const EMBER := preload("res://characters/bearer/ember.gdshader")
const ECHOES := preload("res://characters/bearer/echoes.gdshader")
const CHIPS := preload("res://characters/bearer/chips.gdshader")
const GHOST := preload("res://characters/bearer/ghost.gdshader")
const SMEAR := preload("res://characters/bearer/smear.gdshader")
const WAKE := preload("res://characters/bearer/wake.gdshader")
const MOTES := preload("res://characters/bearer/motes.gdshader")
## His chips of grit between slices.
const GRIT := 320
## The model's metres to his (his hood's top at 1.72).
const SIZE := 0.925
const EMBERS := Color(1.0, 0.7, 0.42)
const WARM := Color(1.0, 0.56, 0.2)
## His cuts' glow, under a room's key; his one light's reach in m.
const GLOW := 0.22
const REACH := 3.5
## His under light's strength.
const UNDER := 0.8
## T2630: his hollow's light under his hem, a spectre's pale cold.
const SPECTRE := Color(0.55, 0.72, 1.0)
## His echo from him (his own frame): where he stands one slice over.
const ASIDE := Vector3(0.3, 0.0, -0.14)
## The model's metres below which his staff is drawn up (under his lower hand's cord).
const SHORT := 0.98
## His middle (the model's metres): an event's blows and folds turn about it.
const HEART := Vector3(0.03, 0.95, 0.0)
## T2480: m (his) a point of his crook goes before its shadow's twin follows: each move of a caster draws again every shadow it stands in,
## and his idle bob moved it every frame (2.5-3.6 ms a frame in the follow view at rest).
const CAST := 0.003

@export var phasing := Phasing.EVENTS:
	set(v):
		phasing = v
		_look()
## How unsteady he is in w standing still (0 whole, 1 at rest: a chunk now and then slips a slice over).
@export_range(0.0, 1.0) var unrest := 1.0
## His slide through w, signed (-1..1, the game's from his w speed): his chunks trail into the slices behind him.
@export_range(-1.0, 1.0) var slide := 0.0
## The snap back (1 falling to 0, snap() starts it): his chunks slam home, his edge flares.
@export_range(0.0, 1.0) var burst := 0.0
## His phasing's time in s; an event every 3 s.
var clock := 0.0
## EVENTS: a rare SHIVER on its own, standing still.
@export var idle_flicker := false
## The event playing, its seconds so far, its strength and its own number (0..1: no two alike).
var kind := Kind.NONE
var since := 0.0
var power := 1.0
var seed := 0.0
## The way the event goes, his frame (T2289): xyz a unit way, w the side of w (1 or -1).
var aim := Vector4(0.906, 0.0, -0.423, 1.0)
var _rng := RandomNumberGenerator.new()
var _idle := 12.0
## He carries the crook and its lantern.
var lantern := true:
	set(v):
		lantern = v
		_dress()
## The lantern burns: his one light is its flame, not his cuts.
var lit := false:
	set(v):
		lit = v
		_dress()
var light := OmniLight3D.new()
## T2321: his hollow's light under his hem: a pool on the floor beneath him that shows his hover, his wisps lit from within.
var under := OmniLight3D.new()
var _model: Node3D
## His lantern's parts: they swing from the hook.
var _hung: Array[Node3D] = []
var _flame := StandardMaterial3D.new()
var _horn := _plain(Color(0.16, 0.1, 0.05, 0.75), 0.35)
var _phased: Array[ShaderMaterial] = []
var _energy := 0.55
## His pose (T2308): drive() or follow() give his moves, his shaders and his crook take the rig's numbers each frame.
var rig := BearerRig.new()
var _vel := Vector3.ZERO
var _yaw_rate := 0.0
var _w_rate := 0.0
var _carried := Vector3.ZERO
var _fold := 1.0
var _feet := Vector4.INF
var _heading := Vector3.ZERO
var _echoes: Array[Node] = []
## T2480: the crook as its shadow sees it.
var _cast: MeshInstance3D

func _ready() -> void:
	_model = MODEL.instantiate()
	_model.scale = Vector3.ONE * SIZE
	add_child(_model)
	_horn.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_horn.cull_mode = BaseMaterial3D.CULL_DISABLED
	for slot in [-1.0, 2.0, -2.0]:
		var e: MeshInstance3D = _model.find_child("echo").duplicate()
		e.name = "echo%d" % slot
		_model.add_child(e)
	var flame: MeshInstance3D = _model.find_child("flame")
	for side in [1.0, -1.0]:
		var f := MeshInstance3D.new()
		f.name = "smear%d" % side
		f.mesh = QuadMesh.new()
		f.material_override = _shader(SMEAR, {"side": side})
		f.position = flame.get_aabb().get_center()
		flame.add_child(f)
	_echoes = _model.find_children("echo*", "", true, false)
	_model.add_child(_grit())
	var motes := _grit()
	motes.name = "motes"
	motes.material_override = _shader(MOTES, {})
	_model.add_child(motes)
	_split()
	_hem()
	(_model.find_child("chunks") as MeshInstance3D).extra_cull_margin = 2.0
	_look()
	light.omni_range = REACH
	light.omni_attenuation = 2.0
	add_child(light)
	under.light_color = SPECTRE
	under.omni_range = 1.8
	under.omni_attenuation = 2.2
	under.light_specular = 0.15
	under.light_volumetric_fog_energy = 0.6
	add_child(under)
	_dress()

## His materials and parts for his phasing.
func _look() -> void:
	if not _model:
		return
	var how: String = ["", "#define PHASE\n#define ECHOES\n", "#define PHASE\n#define SHARDS\n", "#define PHASE\n#define POCKETS\n", ""][phasing]
	# EVENTS: his whole stone drawn both sides: his light inside shows between his wisps (T2317)
	var stone := _shader(STONE, {"glow": EMBERS, "strength": GLOW}, how if phasing != Phasing.EVENTS else "#define PHASE\n")
	var looks := {"bstone": stone, "cut": stone, "ember": _shader(EMBER, {"glow": EMBERS, "strength": GLOW * 1.3}), "soot": _shader(CLOTH, {}, how),
		"void": _plain(Color.BLACK, 1.0), "wood": _plain(Color(0.085, 0.055, 0.034), 0.75), "cord": _plain(Color(0.2, 0.17, 0.12), 0.9),
		"iron": _plain(Color(0.055, 0.05, 0.048), 0.42, 0.9), "glass": _horn, "flame": _flame, "echo": _shader(ECHO, {"strength": 0.3, "tint": Color(0.86, 0.74, 0.6)} if phasing == Phasing.POCKETS else {})}
	# the dark in his hood bends with him (T2315: plain, it stayed behind as he leaned)
	looks.void = _shader(CLOTH, {"tint": Color.BLACK}, how)
	for name in ["wood", "cord", "iron"]:
		looks[name].vertex_color_use_as_albedo = true
	if phasing == Phasing.EVENTS:
		var cut := "#define PHASE\n#define EVENT\n"
		looks.chunks = {"bstone": _shader(STONE, {"glow": EMBERS, "strength": GLOW}, cut), "soot": _shader(CLOTH, {}, cut), "void": _shader(CLOTH, {"tint": Color.BLACK}, cut)}
		looks.chunks.cut = looks.chunks.bstone
	_phased.clear()
	for n in _model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n
		if m.name == &"chunks":
			for i in (m.mesh.get_surface_count() if phasing == Phasing.EVENTS else 0):
				m.set_surface_override_material(i, looks.chunks[m.mesh.surface_get_material(i).resource_name])
				_phased.append(looks.chunks[m.mesh.surface_get_material(i).resource_name])
			continue
		for i in (0 if m.material_override else m.mesh.get_surface_count()):
			var look: Material = looks[m.mesh.surface_get_material(i).resource_name]
			var slot := 1.0 if m.name == &"echo" or not m.name.begins_with("echo") else float(String(m.name).trim_prefix("echo"))
			if m.name.begins_with("echo") and phasing == Phasing.EVENTS:
				look = _shader(WAKE, {"slot": slot})
			if m.name.begins_with("echo") and phasing == Phasing.ECHOES:
				look = _shader(ECHOES, {"slot": slot})
				look.next_pass = _shader(GHOST, {"slot": slot})
			m.set_surface_override_material(i, look)
			for p in [look, look.next_pass]:
				if p is ShaderMaterial:
					_phased.append(p)
		if m.name.begins_with("echo"):
			m.visible = phasing == Phasing.ECHOES or (phasing != Phasing.SHARDS and phasing != Phasing.EVENTS and m.name == &"echo")
			m.position = ASIDE / SIZE if phasing == Phasing.SLABS else Vector3.ZERO
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n in _model.find_children("*", "GeometryInstance3D", true, false):
		if n.material_override:
			_phased.append(n.material_override)
	(_model.find_child("grit", true, false) as Node3D).visible = phasing == Phasing.ECHOES
	for part in ["stone", "ember"]:
		(_model.find_child(part) as Node3D).visible = phasing == Phasing.SLABS
	(_model.find_child("body") as Node3D).visible = phasing != Phasing.SLABS and phasing != Phasing.EVENTS
	kind = Kind.NONE
	_settle()
	(_model.find_child("ember") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dress()

func _process(delta: float) -> void:
	clock += delta
	burst *= exp(-delta * 5.0)
	rig.step(delta, _vel, _yaw_rate, _w_rate)
	var pose := rig.uniforms()
	for m in _phased:
		for k in pose:
			m.set_shader_parameter(k, pose[k])
		m.set_shader_parameter("clock", clock)
		m.set_shader_parameter("unrest", unrest)
		m.set_shader_parameter("slide", slide)
		m.set_shader_parameter("burst", burst)
	if phasing == Phasing.ECHOES:
		light.light_energy = _energy * (1.0 + 0.6 * absf(slide) + 3.0 * burst)
	if phasing != Phasing.EVENTS or kind == Kind.NONE:
		_pose()
	if phasing != Phasing.EVENTS:
		return
	# his wake: an event's, and in a slide his wisps' echoes beside him
	var wakes := absf(rig.slide) > 0.03 or kind in [Kind.TEAR, Kind.STUTTER, Kind.BURST, Kind.FOLD]
	for n in (_echoes if wakes != _echoes[0].visible else []):
		n.visible = wakes
	if kind == Kind.NONE:
		_idle -= delta
		if idle_flicker and _idle < 0.0:
			_idle = _rng.randf_range(8.0, 20.0)
			phase(Kind.SHIVER, 0.7)
		return
	since += delta
	if since >= LASTS[kind]:
		kind = Kind.NONE
		_settle()
		return
	for m in _phased:
		m.set_shader_parameter("since", since)
	_carry()

## His moves this frame, his own frame (+z ahead): m/s, his turn in radians a second, his slide in w a second.
func drive(vel: Vector3, yaw_rate := 0.0, w_rate := 0.0) -> void:
	_vel = vel
	_yaw_rate = yaw_rate
	_w_rate = w_rate

## He stands where the walker stands and moves as it moved over dt s, facing heading (none: the walker's way); a slide's start and end are his events.
func follow(w: Walker4, dt: float, heading := Vector3.ZERO) -> void:
	var up := (Pack4.TO_GODOT * w.up).normalized()
	var b := w.basis()
	var ahead := heading if heading else Pack4.TO_GODOT * Vector3(b[2].x, b[2].y, b[2].z)
	ahead = (ahead - up * ahead.dot(up)).normalized()
	var was := global_basis.orthonormalized().inverse()
	global_transform = Transform3D(Basis.looking_at(-ahead, up), Pack4.TO_GODOT * Vector3(w.feet.x, w.feet.y, w.feet.z))
	if _feet.is_finite() and dt > 0.0:
		var moved := w.feet - _feet
		var slid := moved.w / dt
		if absf(slid) > 0.1 and absf(_w_rate) <= 0.1:
			react(&"slide_start", 1.0, Vector4(0, 0, 0, signf(slid)))
		elif absf(slid) <= 0.1 and absf(_w_rate) > 0.1:
			react(&"slide_end", 1.0, Vector4(0, 0, 0, signf(_w_rate)))
		drive(was * (Pack4.TO_GODOT * Vector3(moved.x, moved.y, moved.z)) / dt, _heading.signed_angle_to(ahead, up) / dt, slid)
	_feet = w.feet
	_heading = ahead

## He snaps back into our slice.
func snap() -> void:
	burst = 1.0

## An event: he plays its animation once (strength 0..1 and over), then is whole again; seeded: its own number, else a new one each time.
## dir: the way its cause goes (xyz the world's: a blow's way, his step's; w the side of w he is pulled to); none: a way of the event's own, plain to the camera, w his slide's.
func phase(k: Kind, strength := 1.0, seeded := -1.0, dir := Vector4.ZERO) -> void:
	if phasing != Phasing.EVENTS or k == Kind.NONE:
		return
	kind = k
	since = 0.0
	power = strength
	seed = seeded if seeded >= 0.0 else _rng.randf()
	aim = _aim(dir)
	var fault := _fault()
	for m in _phased:
		m.set_shader_parameter("aim", aim)
		m.set_shader_parameter("fault", fault)
		m.set_shader_parameter("kind", int(kind))
		m.set_shader_parameter("since", 0.0)
		m.set_shader_parameter("power", power)
		m.set_shader_parameter("seed", seed)
	_settle()

## A game event (slide_start, slide_end, blink, hit, idle): one of its animations, picked anew.
func react(event: StringName, strength := 1.0, dir := Vector4.ZERO) -> void:
	var kinds: Array = REACTS[event]
	phase(kinds[_rng.randi_range(0, kinds.size() - 1)], strength, -1.0, dir)

## The tear's fault, its normal in his frame: it holds his aim, edge on to the camera within a tilt by his seed.
func _fault() -> Vector3:
	var way := Vector3(aim.x, aim.y, aim.z)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var eye := global_basis.orthonormalized().inverse() * cam.global_basis.z if cam else Vector3.BACK
	var flat := way.cross(eye)
	flat = (flat if flat.length() > 0.1 else way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT)).normalized()
	var tilt := (_hash(seed * 5.0) - 0.5) * 1.2
	return flat * cos(tilt) + way.cross(flat) * sin(tilt)

## An event's aim in his frame from its cause's way; none: any way round him by his seed, at most half into the camera's depth.
func _aim(dir: Vector4) -> Vector4:
	var way := Vector3(dir.x, dir.y, dir.z)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if way.is_zero_approx():
		var turn := _hash(seed * 23.0) * TAU
		var deep := _hash(seed * 41.0) - 0.5
		var eye := cam.global_basis if cam else global_basis
		way = (eye.x * cos(turn) + eye.y * sin(turn)) * sqrt(1.0 - deep * deep) + eye.z * deep
	way = (global_basis.orthonormalized().inverse() * way).normalized()
	var side := signf(dir.w) if dir.w else (signf(slide) if slide else (1.0 if _hash(seed * 17.0) > 0.5 else -1.0))
	return Vector4(way.x, way.y, way.z, side)

## EVENTS: his parts for the event playing, or whole.
func _settle() -> void:
	var live := kind != Kind.NONE
	var events := phasing == Phasing.EVENTS
	(_model.find_child("chunks") as Node3D).visible = events and live
	(_model.find_child("whole") as Node3D).visible = events and not live
	(_model.find_child("cloth") as Node3D).visible = not (events and live)
	(_model.find_child("motes", true, false) as Node3D).visible = events and kind in [Kind.TEAR, Kind.SCATTER, Kind.BURST]
	for n in (_model.find_children("echo*", "", true, false) if events else []):
		n.visible = kind in [Kind.TEAR, Kind.STUTTER, Kind.BURST, Kind.FOLD]
	_carry()

## EVENTS: what no chunk shader moves: crook and lantern, his light, his width in a fold.
func _carry() -> void:
	var way := Vector3(aim.x, aim.y, aim.z)
	var carried := Vector3.ZERO
	var width := 1.0
	var flare := 0.0
	match kind:
		Kind.TEAR:
			flare = 0.6 * smoothstep(0.0, 0.3, since) * (1.0 - smoothstep(0.74, 1.0, since))
		Kind.SCATTER:
			carried = way * 0.03 * _out(since / 0.06) * (1.0 - smoothstep(0.9, 1.4, since))
			flare = 1.2 * _out(since / 0.2) * (1.0 - smoothstep(0.7, 1.3, since))
		Kind.STUTTER:
			var q := floorf(since * 16.0)
			var hops := PackedVector3Array([_hop(q), _hop(q - 1.0), _hop(q - 2.0)])
			for m in _phased:
				m.set_shader_parameter("hops", hops)
			carried = hops[0] * power
			flare = 2.5 * carried.length()
		Kind.DRIFT:
			# his lantern side: crook and lantern go with it
			var x := clampf(since / 1.9 * 1.15, 0.0, 1.0)
			var out := smoothstep(0.0, 0.45, x) * (1.0 - smoothstep(0.7, 0.88, x)) - 0.15 * sin(PI * clampf((x - 0.86) / 0.14, 0.0, 1.0))
			carried = (Vector3.UP * 0.06 * sin(PI * clampf(out, 0.0, 1.0)) - way * 0.36 * out) * power if floorf(seed * 3.0) == 1.0 else Vector3.ZERO
			flare = 0.4 * absf(out)
		Kind.BURST:
			flare = 3.0 * exp(-since * 3.5)
		Kind.FOLD:
			var thin := lerpf(1.0, 0.035, smoothstep(0.06, 0.26, since) ** 2) + 0.06 * sin(PI * clampf(since / 0.1, 0.0, 1.0))
			width = lerpf(thin, 1.0, clampf((since - 0.42) / 0.07, 0.0, 1.0))
			if since > 0.42:
				width += 0.16 * sin(clampf((since - 0.42) / 0.3, 0.0, 1.0) * TAU) * exp(-(since - 0.42) * 9.0)
			flare = 2.5 * exp(-(since - 0.42) * 7.0) if since > 0.42 else -0.7 * (1.0 - width)
		Kind.SWEEP:
			flare = 0.9 * sin(PI * clampf(since / 1.05, 0.0, 1.0))
		Kind.SHIVER:
			flare = 0.9 * sin(PI * clampf(since / 0.55, 0.0, 1.0))
	_carried = carried
	_fold = width
	_pose()
	light.light_energy = _energy * (1.0 + flare * power)

## What no shader moves: his crook in his hands, its shoe hung with him; his lantern plumb from its hook; his light; all drawn in to his axis in a fold.
func _pose() -> void:
	var fold := Transform3D(Basis.from_scale(Vector3(_fold, 1.0, _fold)), Vector3(HEART.x, 0.0, HEART.z) * (1.0 - _fold))
	var event := Transform3D(Basis(), _carried)
	var crook := fold * event * rig.crook()
	(_model.find_child("prop") as Node3D).transform = crook
	var went := 0.0
	for p in [BearerRig.GRIP, BearerRig.HOOK, BearerRig.TIP]:
		went = maxf(went, (crook * p).distance_to(_cast.transform * p))
	if went * SIZE > CAST:
		_cast.transform = crook
	for n in _hung:
		n.transform = fold * event * rig.lamp()
	_place()

## The shaders' hash (phase.gdshaderinc), for what the script moves with them.
static func _hash(n: float) -> float:
	return fposmod(sin(n * 127.1) * 43758.5453, 1.0)

## The stutter: where all of him stands at step q (16 a second, his metres): the first skip along his aim, the next any way, each nearer home, home from step 8.
func _hop(q: float) -> Vector3:
	if q < 0.0 or q > 7.5:
		return Vector3.ZERO
	var way := Vector3(aim.x, aim.y, aim.z)
	var far := 2.0 if _hash(q * 7.3 + seed * 91.0) > 0.6 else 1.0
	var turn := _hash(q * 3.7 + seed * 53.0) * TAU
	var along := lerpf(1.0, _hash(q * 5.9 + seed * 29.0) * 2.0 - 1.0, minf(1.0, q))
	var square := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	return (way * along + (square * cos(turn) + way.cross(square) * sin(turn)) * sqrt(1.0 - along * along)) * 0.1 * far * (1.0 - 0.09 * q)

static func _out(x: float) -> float:
	return 1.0 - (1.0 - clampf(x, 0.0, 1.0)) ** 3

## His grit: chips on his skin, the chips shader's to move.
func _grit() -> MultiMeshInstance3D:
	var chip := PrismMesh.new()
	chip.size = Vector3(0.016, 0.024, 0.007)
	var faces := (_model.find_child("echo") as MeshInstance3D).mesh.get_faces()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = chip
	mm.instance_count = GRIT
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in GRIT:
		var at := faces[rng.randi_range(0, faces.size() / 3 - 1) * 3]
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		mm.set_instance_custom_data(i, Color(at.x, at.y, at.z, rng.randf()))
	var g := MultiMeshInstance3D.new()
	g.name = "grit"
	g.multimesh = mm
	g.material_override = _shader(CHIPS, {})
	g.custom_aabb = AABB(Vector3(-1.2, -0.2, -1.0), Vector3(2.4, 2.8, 2.0))
	return g

## His mantle's free edge drawn smooth (T2315): the cloth's grid left it in stair steps; each edge point eased toward its neighbours
## along the edge, the row inside it half as much; the same moves on his chunks' cloth. Worked out once a run.
func _hem() -> void:
	if _hems.is_empty():
		_hems = _eased((_model.find_child("cloth") as MeshInstance3D).mesh)
	for part in ["cloth", "chunks"]:
		var m: MeshInstance3D = _model.find_child(part)
		var key: String = part + str(m.mesh.get_rid())
		if not _hems.has(key):
			_hems[key] = _moved(m.mesh, _hems["moves"])
		m.mesh = _hems[key]

static var _hems := {}
const HEM_TOP := 1.25

static func _eased(mesh: Mesh) -> Dictionary:
	var at := {}
	var pos: Array[Vector3] = []
	var tris := PackedInt32Array()
	for i in mesh.get_surface_count():
		if mesh.surface_get_material(i).resource_name != "soot":
			continue
		var a := mesh.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ids := PackedInt32Array()
		for p in v:
			var k := Vector3i((p * 1e4).round())
			if not at.has(k):
				at[k] = pos.size()
				pos.append(p)
			ids.append(at[k])
		for t in a[Mesh.ARRAY_INDEX]:
			tris.append(ids[t])
	var edges := {}
	for t in range(0, tris.size(), 3):
		for e in 3:
			var x := tris[t + e]
			var y := tris[t + (e + 1) % 3]
			var k := Vector2i(mini(x, y), maxi(x, y))
			edges[k] = edges.get(k, 0) + 1
	var near := {}
	var inner := {}
	for k: Vector2i in edges:
		if edges[k] == 1 and pos[k.x].y < HEM_TOP and pos[k.y].y < HEM_TOP:
			near.get_or_add(k.x, []).append(k.y)
			near.get_or_add(k.y, []).append(k.x)
	for k: Vector2i in edges:
		if edges[k] > 1:
			for pair in [[k.x, k.y], [k.y, k.x]]:
				if near.has(pair[0]) and not near.has(pair[1]):
					inner.get_or_add(pair[1], []).append(pair[0])
	var now := {}
	for i in near:
		now[i] = pos[i]
	for pass_ in 24:
		var next := {}
		for i in near:
			var ns: Array = near[i]
			if ns.size() != 2:
				next[i] = now[i]
				continue
			next[i] = now[i].lerp((now[ns[0]] + now[ns[1]]) * 0.5, 0.5)
		now = next
	var moves := {}
	for i in near:
		moves[Vector3i((pos[i] * 1e4).round())] = now[i] - pos[i]
	for i in inner:
		var d := Vector3.ZERO
		for j in inner[i]:
			d += now[j] - pos[j]
		moves[Vector3i((pos[i] * 1e4).round())] = d / (inner[i] as Array).size() * 0.5
	return {"moves": moves}

## A mesh with its soot's points moved by moves (keyed by where they stood).
static func _moved(mesh: Mesh, moves: Dictionary) -> ArrayMesh:
	var out := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		if mesh.surface_get_material(i).resource_name == "soot":
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for j in v.size():
				v[j] += moves.get(Vector3i((v[j] * 1e4).round()), Vector3.ZERO)
			a[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(i, mesh.surface_get_material(i))
	return out

## The lantern's iron, chain and candle out of the prop's mesh into a part of their own: it swings, the crook does not.
func _split() -> void:
	var prop: MeshInstance3D = _model.find_child("prop")
	var crook := ArrayMesh.new()
	var hung := ArrayMesh.new()
	for i in prop.mesh.get_surface_count():
		var arrays := prop.mesh.surface_get_arrays(i)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		# T2321: the shaft below his hands drawn up, the iron shoe whole, so it hangs over his wisps' tips
		for k in v.size():
			if v[k].y < SHORT:
				v[k] += (BearerRig.TIP - BearerRig.SHOE) * clampf((SHORT - v[k].y) / (SHORT - 0.11), 0.0, 1.0)
		arrays[Mesh.ARRAY_VERTEX] = v
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var stays := PackedInt32Array()
		var goes := PackedInt32Array()
		var name: String = prop.mesh.surface_get_material(i).resource_name
		for t in range(0, index.size(), 3):
			var c := (v[index[t]] + v[index[t + 1]] + v[index[t + 2]]) / 3.0
			var lamp := name != "wood" and c.y > 1.66 and c.y < 1.973 and Vector2(c.x - BearerRig.HOOK.x, c.z - BearerRig.HOOK.z).length() < 0.1
			(goes if lamp else stays).append_array(index.slice(t, t + 3))
		for part in [[crook, stays], [hung, goes]]:
			if part[1].size():
				arrays[Mesh.ARRAY_INDEX] = part[1]
				part[0].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
				part[0].surface_set_material(part[0].get_surface_count() - 1, prop.mesh.surface_get_material(i))
	prop.mesh = crook
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cast = MeshInstance3D.new()
	_cast.name = "cast"
	_cast.mesh = crook
	_cast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	prop.add_sibling(_cast)
	var lamp := MeshInstance3D.new()
	lamp.name = "lamp"
	lamp.mesh = hung
	_model.add_child(lamp)
	_hung = [lamp, _model.find_child("glass"), _model.find_child("flame")]

## The prop shown or not, his one light at the flame or in his chest.
func _dress() -> void:
	if not _model:
		return
	for part in ["prop", "cast", "glass", "flame", "lamp"]:
		(_model.find_child(part, true, false) as Node3D).visible = lantern
	for n in _model.find_children("smear*", "", true, false):
		n.visible = lantern and lit and phasing == Phasing.ECHOES
	var burns := lantern and lit
	_flame.albedo_color = WARM if burns else Color(0.02, 0.02, 0.02)
	_flame.emission_enabled = burns
	_flame.emission = WARM
	_flame.emission_energy_multiplier = 8.0
	_horn.emission_enabled = burns
	_horn.emission = WARM
	_horn.emission_energy_multiplier = 1.2
	light.light_color = WARM if burns else EMBERS
	_energy = 1.6 if burns else 0.55
	light.light_energy = _energy
	_place()

## His one light at the flame or in his chest.
func _place() -> void:
	var burns := lantern and lit
	# whole (never sawn), his chest's light stands clear of his hands
	light.position = _model.transform * (_hung[0].transform * Vector3(0.215, 1.83, 0.52)) if burns else rig.at(Vector3(0.0, 1.05, 0.42 if phasing == Phasing.SLABS else 0.68)) * SIZE
	under.position = rig.at(Vector3(0.03, 0.4, -0.05)) * SIZE
	under.light_energy = UNDER * (1.0 + 0.4 * rig.glide + 0.15 * sin(rig.breath))

static func _plain(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

## A material of one of his shaders, the rooms' rock maps on it.
static func _shader(s: Shader, params: Dictionary, defines := "") -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = s
	if defines:
		m.shader = Shader.new()
		m.shader.code = s.code.replace("shader_type spatial;", "shader_type spatial;\n" + defines)
	for k in Look4.STONE_MAPS:
		m.set_shader_parameter(k, Look4.STONE_MAPS[k])
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m
