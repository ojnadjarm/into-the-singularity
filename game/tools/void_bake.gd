extends Node3D
## Bakes the void (A16): pieces of the game's own hall (pack/hall.glb: stone, steps, iron, wood without its outer
## skin and roof, lit by its lamps' baked light and a dim glow from below) hung COPIES times about the eye, upright,
## sideways and upside down, each on some ws only: a corner's column of galleries, a level's ring, a bay of flights.
## Shot in Godot at w 0, 2 and 4 into six faces a w: pack/void/w<k>.png, a 3 x 2 atlas of faces TILE px (GUTTER px of
## their neighbours round each), rgb the stone's light through the haze and the haze's own (AIR: the far paler and
## bluer) times EXPOSURE (lamps as points at full code), a where stone is (0: none there). Read by materials/void4.gd.

const WS := [0.0, 2.0, 4.0]
const FACE := 1024
const GUTTER := 8
const TILE := FACE + 2 * GUTTER
const EXPOSURE := 4.0
## The haze's density a m: a copy 100 m off keeps 45 % of its light.
const HAZE := 0.008
## The haze's own light (linear): what a far copy fades to.
const AIR := Color(0.0004, 0.00036, 0.00056)
const DRAWN := ["stone", "step", "iron", "wood"]
## The hall's middle (pack), turned about and hung at each copy's place.
const COPIES := 84
## The hall inside its skin (m from its axis) and under its roof; its regions: a quadrant on each of LEVELS levels.
const SKIN := 15.75
const ROOF := 14.4
const FLOOR := -14.0
const LEVEL := 7.0
const LEVELS := 4
## The glow from below on the far stone: the haze's colour, its energy.
const GLOW := Color(1.0, 0.73, 0.39)
const GLOW_ENERGY := 0.1
## The cold light from above on it (treads, landings, copings).
const COLD := Color(0.74, 0.72, 0.84)
const COLD_ENERGY := 0.055
## The far stone's own colour (linear): old, warm and dark, against the cold night (T2241).
const STONE := {"stone": Color(0.135, 0.104, 0.078), "step": Color(0.18, 0.146, 0.112)}
## A lamp's radius on the picture, radians, and its code far in the haze at least.
const LAMP := 0.0026
const LAMP_FAR := 0.75
## A lamp's light on the stone about it: its energy, its reach (m).
const POOL := 4.0
const POOL_REACH := 9.0
## Faces: forward, up (Godot axes); right = up x back.
const FACES := [[Vector3.RIGHT, Vector3.UP], [Vector3.LEFT, Vector3.UP], [Vector3.UP, Vector3.BACK], [Vector3.DOWN, Vector3.FORWARD],
	[Vector3.BACK, Vector3.UP], [Vector3.FORWARD, Vector3.UP]]

var view: SubViewport
var cam: Camera3D
var env: Environment
var stage: Node3D
## Each region's meshes.
var halls := {}
var lamps: MultiMeshInstance3D
var flames: Array = []
var pools: Array[OmniLight3D] = []

static func region(p: Vector3) -> int:
	return (1 if p.x >= 0.0 else 0) + (2 if p.y >= 0.0 else 0) + 4 * clampi(floori((p.z - FLOOR) / LEVEL), 0, LEVELS - 1)

static func middle(r: int) -> Vector3:
	return Vector3(8.0 if r & 1 else -8.0, 8.0 if r & 2 else -8.0, FLOOR + (r / 4 + 0.5) * LEVEL)

## Each copy: its place (pack, m from the eye), its turn, the ws it is on (bits of WS), its regions (bits), their middle.
static func copies() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2188
	var tips := [Basis(), Basis(Vector3.RIGHT, PI / 2.0), Basis(Vector3.UP, PI / 2.0), Basis(Vector3.RIGHT, PI)]
	var out := []
	for i in COPIES:
		# half below, a third about the horizon, the rest above
		var el := rng.randf_range(-1.5, -0.3) if i < COPIES / 2 else (rng.randf_range(-0.3, 0.2) if i < 5 * COPIES / 6 else rng.randf_range(0.35, 1.4))
		var az := i * 2.399963 + rng.randf_range(-0.3, 0.3)
		# a level's ring and a half hall hang further off than a bay
		var far := (rng.randf_range(55.0, 110.0) if i % 3 == 0 else rng.randf_range(110.0, 330.0)) * (1.5 if i % 5 in [1, 4] else 1.0)
		var at := Vector3(cos(el) * cos(az), cos(el) * sin(az), sin(el)) * far
		var turn: Basis = Basis(Vector3(0, 0, 1), rng.randf() * TAU) * tips[i % 4]
		var q := rng.randi() % 4
		var lv := rng.randi() % LEVELS
		var mask := 0
		for r in 4 * LEVELS:
			var same_q := r % 4 == q
			var same_lv := r / 4 == lv
			match i % 5:
				0: mask |= int(same_q) << r
				1: mask |= int(same_lv) << r
				2: mask |= int((r & 1) == (q & 1) and absi(r / 4 - lv) <= 1 and r / 4 >= lv) << r
				3: mask |= int(same_q and same_lv) << r
				4: mask |= int((r & 1) == (q & 1)) << r
		var mid := Vector3.ZERO
		var n := 0
		for r in 4 * LEVELS:
			if mask & (1 << r):
				mid += middle(r)
				n += 1
		out.append([at, turn, [0b011, 0b110, 0b101][i % 3] if i % 5 else 0b111, mask, mid / n])
	return out

func _ready() -> void:
	view = SubViewport.new()
	view.size = Vector2i(TILE, TILE)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var we := Look4.dark()
	env = we.environment
	env.adjustment_enabled = false
	env.fog_enabled = true
	env.fog_light_color = Look4.shown(AIR)
	env.fog_density = HAZE
	env.fog_sky_affect = 0.0
	view.add_child(we)
	cam = Camera3D.new()
	cam.fov = rad_to_deg(2.0 * atan(float(TILE) / FACE))
	cam.near = 5.0
	cam.far = 800.0
	view.add_child(cam)
	stage = Node3D.new()
	stage.basis = Pack4.TO_GODOT
	view.add_child(stage)
	add_child(view)
	Look4.paint = 0.0
	Loft4.marks = false
	var glow := DirectionalLight3D.new()
	glow.light_color = GLOW
	glow.light_energy = GLOW_ENERGY
	glow.light_specular = 0.0
	view.add_child(glow)
	glow.look_at_from_position(Vector3.ZERO, Vector3.UP, Vector3.RIGHT)
	var cold := DirectionalLight3D.new()
	cold.light_color = Look4.shown(COLD)
	cold.light_energy = COLD_ENERGY
	cold.light_specular = 0.0
	view.add_child(cold)
	cold.look_at_from_position(Vector3.ZERO, Vector3(0.25, -1.0, 0.15), Vector3.RIGHT)
	for lo in Pack4.read("res://pack/hall.glb").lofts:
		if not (lo.drawn and lo.material in DRAWN and lo.pairs.is_empty()):
			continue
		var by := {}
		var ps := lo.keys[0]
		for t in lo.tris.size() / 3:
			var c := (ps[lo.tris[3 * t]] + ps[lo.tris[3 * t + 1]] + ps[lo.tris[3 * t + 2]]) / 3.0
			if maxf(absf(c.x), absf(c.y)) > SKIN or c.z > ROOF:
				continue
			var r := region(c)
			if not by.has(r):
				by[r] = PackedInt32Array()
			by[r].append_array([lo.tris[3 * t], lo.tris[3 * t + 1], lo.tris[3 * t + 2]])
		for r in by:
			var sub := Pack4.Loft.new()
			for f in ["name", "material", "drawn", "ws", "span", "taper", "keys", "uv", "uv2", "part", "light", "lamp"]:
				sub.set(f, lo.get(f))
			sub.tris = by[r]
			var body := Loft4.new()
			body.build(sub)
			Look4.dress(body, lo.material)
			if STONE.has(lo.material):
				body.mesh.surface_get_material(0).set_shader_parameter("albedo", Look4.shown(STONE[lo.material]))
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = body.mesh
			var n := MultiMeshInstance3D.new()
			n.multimesh = mm
			n.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
			n.set_meta("keep", body)
			stage.add_child(n)
			if not halls.has(r):
				halls[r] = []
			halls[r].append(n)
	flames = JSON.parse_string(FileAccess.get_file_as_string("res://pack/rig.json")).flames
	var quad := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://materials/void_lamp.gdshader")
	mat.set_shader_parameter("ang", LAMP)
	quad.material = mat
	lamps = MultiMeshInstance3D.new()
	lamps.multimesh = MultiMesh.new()
	lamps.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	lamps.multimesh.use_custom_data = true
	lamps.multimesh.mesh = quad
	lamps.extra_cull_margin = 1000.0
	stage.add_child(lamps)
	var matte := StandardMaterial3D.new()
	matte.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matte.albedo_color = Color.WHITE
	matte.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lin := PackedFloat32Array()
	for c in 256:
		lin.append(Color(c / 255.0, 0, 0).srgb_to_linear().r)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://pack/void"))
	for k in WS.size():
		_hang(k)
		Loft4.slice_at(WS[k])
		var atlas := Image.create(3 * TILE, 2 * TILE, false, Image.FORMAT_RGBA8)
		for f in FACES.size():
			var fwd: Vector3 = FACES[f][0]
			var up: Vector3 = FACES[f][1]
			cam.basis = Basis(up.cross(-fwd), up, -fwd)
			lamps.visible = true
			env.fog_enabled = true
			env.tonemap_exposure = EXPOSURE
			_matte(null)
			var lit := await _shot()
			lamps.visible = false
			env.fog_enabled = false
			env.tonemap_exposure = 1.0
			_matte(matte)
			var through := await _shot()
			var a := lit.get_data()
			var b := through.get_data()
			for i in TILE * TILE:
				a[4 * i + 3] = roundi(lin[b[4 * i]] * 255.0)
			print("VOID w=%.1f face=%d" % [WS[k], f])
			atlas.blit_rect(Image.create_from_data(TILE, TILE, false, Image.FORMAT_RGBA8, a), Rect2i(0, 0, TILE, TILE), Vector2i(f % 3, f / 3) * TILE)
		var path := "res://pack/void/w%d.png" % k
		atlas.save_png(ProjectSettings.globalize_path(path))
		var keep := FileAccess.open(path + ".import", FileAccess.WRITE)
		keep.store_string('[remap]\n\nimporter="keep"\n')
		keep.close()
		print("VOID w=%.1f copies=%d lamps=%d %s" % [WS[k], _on(k).size(), lamps.multimesh.instance_count, path])
	get_tree().quit()

## The copies on at WS[k].
func _on(k: int) -> Array:
	return copies().filter(func(c: Array) -> bool: return c[2] & (1 << k))

func _matte(m: Material) -> void:
	for r in halls:
		for n: MultiMeshInstance3D in halls[r]:
			n.material_override = m

## The regions and lamps of the copies on at WS[k].
func _hang(k: int) -> void:
	var on := _on(k)
	for r in halls:
		var ts: Array[Transform3D] = []
		for c in on:
			if c[3] & (1 << r):
				ts.append(Transform3D(c[1], c[0] - c[1] * c[4]))
		for n: MultiMeshInstance3D in halls[r]:
			n.multimesh.instance_count = ts.size()
			for i in ts.size():
				n.multimesh.set_instance_transform(i, ts[i])
	var at: Array[Vector3] = []
	for c in on:
		for f in flames:
			var p := Vector3(f[0], f[1], f[2])
			if c[3] & (1 << region(p)):
				at.append(Transform3D(c[1], c[0] - c[1] * c[4]) * p)
	lamps.multimesh.instance_count = at.size()
	# each lamp's pool on its own stone
	for i in maxi(at.size(), pools.size()):
		if i >= pools.size():
			var o := OmniLight3D.new()
			o.light_color = Look4.WARM
			o.light_energy = POOL
			o.omni_range = POOL_REACH
			o.light_specular = 0.0
			stage.add_child(o)
			pools.append(o)
		pools[i].visible = i < at.size()
		if i < at.size():
			pools[i].position = at[i]
	for i in at.size():
		var code := maxf(LAMP_FAR, exp(-HAZE * at[i].length()))
		lamps.multimesh.set_instance_transform(i, Transform3D(Basis(), at[i]))
		lamps.multimesh.set_instance_custom_data(i, Color(Look4.WARM.r, Look4.WARM.g, Look4.WARM.b) * (code / EXPOSURE))

func _shot() -> Image:
	for i in 2:
		await RenderingServer.frame_post_draw
	var img := view.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img
