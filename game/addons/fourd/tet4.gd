class_name Tet4
extends MultiMeshInstance3D
## A body of tetrahedra cut on the GPU by any slice (tet_cut.gdshader); CutRef.cut is its CPU twin.

const SHADER := preload("res://addons/fourd/tet_cut.gdshader")
const LIT := preload("res://addons/fourd/tet_lit.gdshader")
const RENDER := preload("res://addons/fourd/tet_render.gdshader")
const GROUP := &"tet4"

## The slice every Tet4 is cut by.
static var slice := CutRef.Slice.make()

## Slice coordinates to the world; the node's own transform stays identity.
var place := Transform3D.IDENTITY
## Each corner turned about turn_o by the rotation turn before the cut (Wheel4).
var turn_o := Vector4.ZERO
var turn := Projection.IDENTITY
var _centre := Vector4.ZERO
var _radius := 0.0

## Every Tet4 is cut by sl from now on.
static func slice_at(sl: CutRef.Slice) -> void:
	slice = sl
	var tree := Engine.get_main_loop() as SceneTree
	if tree:
		tree.call_group(GROUP, "_cut")

## Each tet's four corners as one instance: corners 0-2 the rows of its transform, corner 3 its custom data.
static func instances(P: PackedVector4Array, T: PackedInt32Array) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(T.size() * 4)
	for k in T.size():
		var p := P[T[k]]
		buf[4 * k] = p.x
		buf[4 * k + 1] = p.y
		buf[4 * k + 2] = p.z
		buf[4 * k + 3] = p.w
	return buf

## The multimesh for points P and tets T (four indices a tet), drawn in tint.
func build(P: PackedVector4Array, T: PackedInt32Array, tint := Color(0.6, 0.6, 0.6)) -> void:
	var quad := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = T.size() / 4
	mm.buffer = instances(P, T)
	var lo := P[0]
	var hi := P[0]
	for p in P:
		lo = lo.min(p)
		hi = hi.max(p)
	_centre = (lo + hi) / 2.0
	_radius = (hi - lo).length() / 2.0
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("tint", tint)
	material_override = mat
	multimesh = mm
	add_to_group(GROUP)
	_cut()

## Turned about o by the rotation r from now on.
func turn_to(o: Vector4, r: Projection) -> void:
	turn_o = o
	turn = r
	_cut()

## Drawn lit as the look's material of that name (Look4.MATERIALS), on its render layers.
func dress(material: String) -> void:
	var m: Dictionary = Look4.MATERIALS.get(material, Look4.MATERIALS.stone)
	layers = 1 | Look4.LAYER.get(material, 0)
	var mat := material_override as ShaderMaterial
	if Look4.rendered and Look4.RENDER_MATERIALS.has(material):
		_render(mat, material)
		_cut()
		return
	mat.shader = LIT
	mat.set_shader_parameter("albedo", Look4.shown(m.color))
	mat.set_shader_parameter("rough", m.get("rough", 0.8))
	mat.set_shader_parameter("metal", m.get("metal", 0.0))
	mat.set_shader_parameter("emission", m.get("emission", 0.0))
	var ls: Array = m.get("layers", [])
	for i in ls.size():
		var l: Array = ls[i]
		var s := "ab"[i]
		mat.set_shader_parameter("layer_" + s, Look4.shown(l[0]))
		mat.set_shader_parameter("scale_" + s, l[1])
		mat.set_shader_parameter("band_" + s, Vector3(l[2], l[3], l[4]))
	_cut()

## The rendered look's stone on it, lit as the room's (Look4.dress).
func _render(mat: ShaderMaterial, material: String) -> void:
	var r: Dictionary = Look4.RENDER_MATERIALS[material]
	var mood := Look4.mood
	mat.shader = RENDER
	mat.set_shader_parameter("albedo", Look4.shown(r.color * mood.stone if material in ["stone", "step"] and mood else r.color))
	mat.set_shader_parameter("grain_k", r.grain)
	for k in ["rough", "tile", "relief", "damp"]:
		mat.set_shader_parameter(k, r[k])
	mat.set_shader_parameter("metal", r.get("metal", 0.0))
	mat.set_shader_parameter("hue", r.get("hue", Look4.HUE))
	mat.set_shader_parameter("fill_from", Pack4.TO_GODOT * Look4.FILL_FROM.normalized())
	mat.set_shader_parameter("fill_under", Look4.FILL_UNDER)
	mat.set_shader_parameter("soft_from", Pack4.TO_GODOT * ((mood.soft_from if mood else Look4.SOFT_FROM) as Vector3).normalized())
	mat.set_shader_parameter("soft", Look4.shown(mood.soft if mood else Look4.SOFT))
	mat.set_shader_parameter("soft_light", Look4.soft * (mood.soft_k if mood else 1.0))
	for k in Look4.LIT_STORY:
		if Look4.story.has(k):
			mat.set_shader_parameter(k, Look4.story[k])
	for k in Look4.STONE_MAPS:
		mat.set_shader_parameter(k, Look4.STONE_MAPS[k])

## The material's slice and a box that holds any cut (a cut point lies within the 4D bounds' sphere).
func _cut() -> void:
	var mat := material_override as ShaderMaterial
	mat.set_shader_parameter("slice_o", slice.o)
	mat.set_shader_parameter("slice_n", slice.n)
	mat.set_shader_parameter("slice_e0", slice.E[0])
	mat.set_shader_parameter("slice_e1", slice.E[1])
	mat.set_shader_parameter("slice_e2", slice.E[2])
	mat.set_shader_parameter("slice_pivot", slice.pivot)
	mat.set_shader_parameter("place", Projection(place))
	mat.set_shader_parameter("turn_o", turn_o)
	mat.set_shader_parameter("turn", turn)
	var c := turn_o + turn * (_centre - turn_o)
	multimesh.custom_aabb = place * AABB(slice.to3(c) - Vector3.ONE * _radius, Vector3.ONE * 2.0 * _radius)
