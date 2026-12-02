extends GutTest
## The lamps' light baked into still stone (T2180): the loft carries it to the shader and leaves the rig lamps' layer.

func test_a_baked_loft_carries_its_light_and_the_lamps_pass_it_by() -> void:
	var lo := Room4.box_loft("wall", "stone", Vector4(0, 0, 0, -1), Vector4(1, 1, 1, 1))
	lo.light.resize(8)
	lo.light.fill(Vector4(0.5, 0.0, 0.0, 2.0))
	lo.lamp = Color(1.0, 0.56, 0.2)
	var body := Loft4.new()
	body.build(lo)
	Look4.dress(body, "stone")
	var plain := Loft4.new()
	plain.build(Room4.box_loft("bar", "stone", Vector4(0, 0, 0, -1), Vector4(1, 1, 1, 1)))
	Look4.dress(plain, "stone")
	add_child_autofree(body)
	add_child_autofree(plain)
	var custom: PackedFloat32Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_CUSTOM2]
	# the box's 8 corners and the copies the joints give their triangles (Loft4._edges), each with its light
	var corners := PackedVector3Array(body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	assert_gte(corners.size(), 8)
	assert_eq(custom.size(), 4 * corners.size())
	for v in corners.size():
		assert_eq(Vector4(custom[4 * v], custom[4 * v + 1], custom[4 * v + 2], custom[4 * v + 3]), Vector4(0.5, 0.0, 0.0, 2.0))
	var mat: ShaderMaterial = body.mesh.surface_get_material(0)
	assert_true(mat.get_shader_parameter("baked"))
	assert_eq(mat.get_shader_parameter("lamp"), Vector3(1.0, 0.56, 0.2))
	var rig := Rig4.new()
	add_child_autofree(rig)
	var omni: OmniLight3D = rig.get_children().filter(func(l: Node) -> bool: return l is OmniLight3D)[0]
	assert_eq(body.layers & omni.light_cull_mask, 0, "the lamps pass the baked loft by")
	assert_ne(plain.layers & omni.light_cull_mask, 0, "and light what is not baked")
	assert_ne(body.layers & Look4.LAYER.stone, 0, "the stone's own lights still find it")
