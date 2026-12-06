class_name Lantern4
extends Node3D
## A light's fitting in iron by code, standing up its local y about the flame at its origin: a cage lantern on a chain or
## a bail, or a wall sconce, its painted flame inside; its iron casts its bars' shadows.

const FLAME := preload("res://materials/flame.gdshader")
const IRON := preload("res://materials/lantern.gdshader")
const DUST := preload("res://materials/dust.gdshader")
## The cage: m to its bars, its floor and eave from the flame, its uprights (every third a post), their thickness.
const R := 0.075
const LOW := -0.1
const HIGH := 0.13
const BARS := 18
const POST := 0.008
const BAR := 0.004
const HOOP := 0.02
const EAVE := 0.095
const CUP := 0.03
## The sconce: its bowl's rim (m out, m under the flame), its prongs, where they end.
const RIM := Vector2(0.03, -0.085)
const PRONGS := 8
const PRONG := 0.006
const TIP := Vector2(0.06, 0.1)
## Its plate on the wall behind the flame: half across, m under and over the flame.
const PLATE := Vector3(0.11, -0.17, 0.16)
## A flame: m high, its foot under the light; its glow's card, flames across.
const CARD := 0.15
const GLOW := 3.0
const FOOT := -0.055
## m a wall may be from a flame for a sconce's arm to reach it.
const ARM := 0.6
## The longest chain, and a lantern's with no ceiling found.
const CHAIN := 6.0
const LOOSE := 0.6

var hooded := false
## A sconce's wall from its flame (its own frame).
var wall := Vector3.ZERO
var _flame: MeshInstance3D
var _iron: MeshInstance3D
var _shutter: MeshInstance3D

## Iron being built: triangles with flat normals.
class Iron:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	## A bar's face: across it (-1..1) and m along it; a plate's: 0.
	var uv := PackedVector2Array()

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, along := 0.0) -> void:
		# the side Godot calls its front
		var f := (d - a).cross(b - a).normalized()
		var bar := 1.0 if along > 0.0 else 0.0
		var at := {a: Vector2(-bar, 0), b: Vector2(bar, 0), c: Vector2(bar, along), d: Vector2(-bar, along)}
		for p in [a, b, c, a, c, d]:
			v.append(p)
			n.append(f)
			uv.append(at[p])

	## A bar from a to b, t by t2 across.
	func rod(a: Vector3, b: Vector3, t: float, t2 := 0.0) -> void:
		var d := (b - a).normalized()
		var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var s := d.cross(u) * (t if t2 == 0.0 else t2) / 2.0
		u *= t / 2.0
		var k := [u + s, u - s, -u - s, -u + s]
		for i in 4:
			quad(a + k[i], a + k[(i + 1) % 4], b + k[(i + 1) % 4], b + k[i], a.distance_to(b))
		quad(a + k[0], a + k[3], a + k[2], a + k[1])
		quad(b + k[0], b + k[1], b + k[2], b + k[3])

	## A hoop of n bars at height y.
	func hoop(y: float, r: float, t: float, n_: int) -> void:
		for i in n_:
			rod(Lantern4.round_at(r, y, TAU * i / n_), Lantern4.round_at(r, y, TAU * (i + 1) / n_), t)

	## A cone's side from r0 at y0 to r1 at y1, n flats.
	func cone(y0: float, r0: float, y1: float, r1: float, n_: int) -> void:
		for i in n_:
			var a := TAU * i / n_
			var b := TAU * (i + 1) / n_
			quad(Lantern4.round_at(r0, y0, a), Lantern4.round_at(r0, y0, b), Lantern4.round_at(r1, y1, b), Lantern4.round_at(r1, y1, a))

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_TEX_UV] = uv
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mat := ShaderMaterial.new()
		mat.shader = Lantern4.IRON
		mat.set_shader_parameter("painted", 0.0 if Look4.rendered else 1.0)
		var iron: Dictionary = Look4.MATERIALS.iron
		mat.set_shader_parameter("albedo", Look4.shown(iron.color))
		mat.set_shader_parameter("warm", Look4.shown(Look4.WARM))
		mat.set_shader_parameter("fill_from", Pack4.TO_GODOT * Look4.FILL_FROM.normalized())
		mat.set_shader_parameter("rim", Look4.shown(Look4.RIM))
		m.surface_set_material(0, mat)
		return m

static func round_at(r: float, y: float, a: float) -> Vector3:
	return Vector3(r * cos(a), y, r * sin(a))

## A cage lantern hung on chain m of chain, or (bail) carried by its handle.
static func cage(chain := LOOSE, bail := false) -> Lantern4:
	var out := Lantern4.new()
	out._build(cage_mesh(chain, bail))
	var s := Iron.new()
	s.cone(LOW, R - 0.006, HIGH, R - 0.006, BARS)
	out._shutter = _part(s.mesh())
	out._shutter.set_instance_shader_parameter("lit", 0.0)
	out._shutter.visible = false
	out.add_child(out._shutter)
	return out

## A sconce on the wall at to_wall from its flame.
static func sconce(to_wall: Vector3) -> Lantern4:
	var out := Lantern4.new()
	out._build(sconce_mesh(to_wall), RIM.y + 0.01)
	out.wall = to_wall
	return out

## The fitting of a flame hung at at (pack) on w: a sconce on a wall within ARM of it, else a cage on a chain up to the
## ceiling; with no space, a cage on a loose chain.
static func hung(at: Vector3, w: float, space: Space4 = null) -> Lantern4:
	if space == null:
		return cage()
	for d in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0)]:
		for k in range(2, int(ARM / 0.02) + 1):
			var p: Vector3 = at + d * 0.02 * k
			if space.solid(Vector4(p.x, p.y, p.z, w)):
				# its own frame stands along y: pack up is z
				return sconce(Vector3(d.x, 0, -d.y) * 0.02 * k)
	var up := 0.3
	while up < CHAIN and not space.solid(Vector4(at.x, at.y, at.z + up, w)):
		up += 0.05
	return cage(up - 0.26)

## Hooded: the shutter shut about a dark flame.
func hood(on: bool) -> void:
	hooded = on
	_flame.visible = not on
	_iron.set_instance_shader_parameter("lit", 0.0 if on else 1.0)
	if _shutter:
		_shutter.visible = on

## A cage, not a sconce.
func caged() -> bool:
	return _shutter != null

## Its iron in the look now.
func relook() -> void:
	_iron.mesh.surface_get_material(0).set_shader_parameter("painted", 0.0 if Look4.rendered else 1.0)

## Its flame's glow, across m.
func glow(across: float) -> void:
	add_child(_part(halo_mesh(across)))

func _build(iron: ArrayMesh, foot := FOOT) -> void:
	_iron = _part(iron)
	# its bars' shadows from its own flame: the iron in the light's shadow map (plates one-sided)
	_iron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(_iron)
	_flame = _part(flame_mesh())
	_flame.set_instance_shader_parameter("seed", randf())
	_flame.position.y = foot
	add_child(_flame)

static func _part(mesh: Mesh) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

## A flame's two cards, its foot at their origin: the flame, and before it its glow (flame.gdshader).
static func flame_mesh() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	# flame heights: left, foot, right, top
	for card in [Rect2(-0.6, -0.05, 1.2, 1.2), Rect2(-GLOW / 2.0, 0.5 - GLOW / 2.0, GLOW, GLOW)]:
		var a: Vector2 = card.position
		var b: Vector2 = card.end
		for p in [a, Vector2(b.x, a.y), b, a, b, Vector2(a.x, b.y)]:
			v.append(Vector3(p.x, p.y, 0) * CARD)
			uv.append(p)
			uv2.append(Vector2(float(card.size.x == GLOW), 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = FLAME
	mat.set_shader_parameter("tall", CARD)
	mat.set_shader_parameter("card", GLOW)
	mesh.surface_set_material(0, mat)
	return mesh

## A flame's glow: a soft disc facing the eye.
static func halo_mesh(across: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(across, across)
	var mat := ShaderMaterial.new()
	mat.shader = DUST
	mat.set_shader_parameter("tint", Look4.shown(Look4.WARM))
	mat.set_shader_parameter("gain", 0.22)
	mat.set_shader_parameter("drift", 0.0)
	mat.set_shader_parameter("soft", 3.0)
	q.material = mat
	return q

static func cage_mesh(chain := LOOSE, bail := false) -> ArrayMesh:
	var s := Iron.new()
	for k in BARS:
		s.rod(round_at(R, LOW, TAU * k / BARS), round_at(R, HIGH, TAU * k / BARS), POST if k % 3 == 0 else BAR)
	s.hoop(LOW, R, 0.01, BARS)
	s.hoop(HOOP, R, BAR, BARS)
	s.hoop(HIGH, R, 0.01, BARS)
	for k in 3:
		s.rod(round_at(R, LOW, TAU * k / 3.0), round_at(CUP, LOW, TAU * k / 3.0), 0.006)
	s.cone(LOW, CUP, FOOT, 0.022, 8)
	s.cone(FOOT, 0.022, FOOT, 0.0, 8)
	s.cone(HIGH, EAVE, 0.2, 0.025, 6)
	s.cone(0.2, 0.025, 0.225, 0.012, 6)
	s.rod(Vector3(0, 0.225, 0), Vector3(0, 0.26, 0), 0.008)
	if bail:
		var arc := [Vector3(-0.085, HIGH, 0), Vector3(-0.1, 0.2, 0), Vector3(-0.07, 0.27, 0), Vector3(0, 0.3, 0), Vector3(0.07, 0.27, 0),
			Vector3(0.1, 0.2, 0), Vector3(0.085, HIGH, 0)]
		for i in arc.size() - 1:
			s.rod(arc[i], arc[i + 1], 0.005)
	else:
		# links: flat bars turned a quarter by turns
		var links := ceili(chain / 0.04)
		for i in links:
			var a := Vector3(0, 0.26 + chain * i / links, 0)
			var b := Vector3(0, 0.26 + chain * (i + 1) / links, 0)
			if i % 2 == 0:
				s.rod(a, b, 0.009, 0.003)
			else:
				s.rod(a, b, 0.003, 0.009)
	return s.mesh()

## A sconce: a bowl in a crown of prongs on an arm to its plate on the wall at to_wall (its own frame).
static func sconce_mesh(to_wall: Vector3) -> ArrayMesh:
	var s := Iron.new()
	s.cone(RIM.y - 0.035, 0.012, RIM.y, RIM.x, 8)
	s.cone(RIM.y - 0.008, RIM.x * 0.8, RIM.y - 0.008, 0.0, 8)
	s.hoop(RIM.y, RIM.x, 0.008, PRONGS)
	for k in PRONGS:
		var a := TAU * k / PRONGS
		s.rod(round_at(RIM.x, RIM.y, a), round_at(0.075, 0.0, a), PRONG)
		s.rod(round_at(0.075, 0.0, a), round_at(TIP.x, TIP.y, a), PRONG)
	s.rod(Vector3(0, RIM.y - 0.035, 0), Vector3(0, -0.15, 0), 0.012)
	var d := to_wall.normalized()
	var side := d.cross(Vector3.UP)
	var at := to_wall - d * 0.008
	var arm := [Vector3(0, -0.15, 0), to_wall * 0.4 + Vector3(0, -0.19, 0), to_wall * 0.85 + Vector3(0, -0.15, 0), at + Vector3(0, -0.08, 0)]
	for i in arm.size() - 1:
		s.rod(arm[i], arm[i + 1], 0.012)
	# the plate: a shield, its point down
	var w := side * PLATE.x
	var rim := [at + Vector3(0, PLATE.y - 0.07, 0), at + w + Vector3(0, PLATE.y, 0), at + w + Vector3(0, PLATE.z - 0.04, 0),
		at + w * 0.6 + Vector3(0, PLATE.z, 0), at - w * 0.6 + Vector3(0, PLATE.z, 0), at - w + Vector3(0, PLATE.z - 0.04, 0),
		at - w + Vector3(0, PLATE.y, 0)]
	for i in rim.size():
		s.quad(at, rim[i], rim[(i + 1) % rim.size()], at)
		s.rod(rim[i], rim[(i + 1) % rim.size()], 0.01)
	return s.mesh()
