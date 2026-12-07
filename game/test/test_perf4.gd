extends GutTest
## T2480: perf round 4 keeps the look: the props' indexed meshes draw the very triangles they drew unindexed; his crook's shadow twin stays
## within Bearer.CAST of the crook and moves on few frames while he stands.

const BEARER := preload("res://characters/bearer/bearer.tscn")

func test_indexed_props_draw_the_same_triangles() -> void:
	var corners := 0
	var drawn := 0
	for kind in Props4.KINDS:
		for k in Props4.KINDS[kind].n:
			var clay: Clay = Callable(Props4, kind).call(hash(kind) % 9973 + 31 * k, k)
			var got := clay.mesh(Props4.KINDS[kind].site not in ["air", "face", "hang", "drift"]).surface_get_arrays(0)
			var flat := []
			flat.resize(Mesh.ARRAY_MAX)
			flat[Mesh.ARRAY_VERTEX] = clay.v
			flat[Mesh.ARRAY_NORMAL] = clay.n
			flat[Mesh.ARRAY_COLOR] = clay.c
			flat[Mesh.ARRAY_TEX_UV] = clay.uv
			var plain := ArrayMesh.new()
			plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, flat)
			var want := plain.surface_get_arrays(0)
			var index: PackedInt32Array = got[Mesh.ARRAY_INDEX]
			corners += got[Mesh.ARRAY_VERTEX].size()
			drawn += index.size()
			assert_eq(index.size(), want[Mesh.ARRAY_VERTEX].size(), "%s %d triangles" % [kind, k])
			var same := true
			for i in index.size():
				for a in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
					if got[a][index[i]] != want[a][i]:
						same = false
			assert_true(same, "%s %d corners as before" % [kind, k])
	assert_lt(corners, drawn * 0.6, "corners shared: %d for %d drawn" % [corners, drawn])

func test_the_crooks_shadow_twin_keeps_to_it_and_rests() -> void:
	var him: Bearer = BEARER.instantiate()
	add_child_autofree(him)
	him.set_process(false)
	var prop: MeshInstance3D = him.find_child("prop", true, false)
	var cast: MeshInstance3D = him.find_child("cast", true, false)
	assert_eq(prop.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "the crook seen casts none")
	assert_eq(cast.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "its twin casts it")
	assert_eq(cast.mesh, prop.mesh)
	var moves := 0
	var worst := 0.0
	for f in 240:
		var was := cast.transform
		him._process(1.0 / 60.0)
		if cast.transform != was:
			moves += 1
		for p in [BearerRig.GRIP, BearerRig.HOOK, BearerRig.TIP]:
			worst = maxf(worst, (prop.transform * p).distance_to(cast.transform * p) * Bearer.SIZE)
	assert_lte(worst, Bearer.CAST + 1e-6, "within CAST of the crook")
	assert_lt(moves, 120, "standing, it moves on under half the frames (%d of 240)" % moves)
