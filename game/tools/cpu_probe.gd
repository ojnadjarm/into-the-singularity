extends Node
## A hub room (SMOKE_ROOM; hall: the hall bench's) at rest: its frame's CPU (process, physics, render) and GPU ms, draw
## calls, objects and primitives (PROBE lines), then each script with a _process or _physics_process off by turns: its own ms.

const MAIN := preload("res://main.tscn")
const HALL := preload("res://tools/hall_bench.tscn")
const WARM := 3.0
const SPAN := 90
var main: Node
var t := 0.0
var n := 0
var rows := {}
var scripts: Array = []
var turn := -1
var was := {}

func _ready() -> void:
	main = HALL.instantiate() if OS.get_environment("SMOKE_ROOM") == "hall" else MAIN.instantiate()
	add_child(main)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)

func _process(delta: float) -> void:
	t += delta
	if t < WARM:
		return
	if scripts.is_empty() and turn < 0:
		var seen := {}
		for c in get_tree().root.find_children("*", "", true, false):
			var s: Script = c.get_script()
			if c == self:
				continue
			if s and (c.is_processing() or c.is_physics_processing()):
				seen[s] = seen.get(s, 0) + 1
				was[c] = [c.is_processing(), c.is_physics_processing()]
		scripts = seen.keys()
		_census()
		_ticks()
		_frames()
		if OS.has_environment("PROBE_ONCE"):
			get_tree().quit()
			return
		for s in scripts:
			print("PROBE script %s nodes=%d" % [_name(s), seen[s]])
	var vp := get_viewport().get_viewport_rid()
	var row := [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		RenderingServer.viewport_get_measured_render_time_cpu(vp), RenderingServer.viewport_get_measured_render_time_gpu(vp),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), delta * 1000.0]
	var key := "all" if turn < 0 else _name(scripts[turn])
	if not rows.has(key):
		rows[key] = []
	rows[key].append(row)
	n += 1
	if n < SPAN:
		return
	n = 0
	var m := _med(rows[key])
	print("PROBE room=%s %s process_ms=%.3f physics_ms=%.3f render_cpu_ms=%.2f gpu_ms=%.2f draws=%d objects=%d prims=%d frame_ms=%.2f" % [
		OS.get_environment("SMOKE_ROOM"), key, m[0], m[1], m[2], m[3], m[4], m[5], m[6], m[7]])
	if turn >= 0:
		_switch(scripts[turn], true)
	turn += 1
	if turn >= scripts.size():
		get_tree().quit()
		return
	_switch(scripts[turn], false)

func _switch(s: Script, on: bool) -> void:
	for c in was:
		if is_instance_valid(c) and c.get_script() == s:
			c.set_process(on and was[c][0])
			c.set_physics_process(on and was[c][1])

func _med(rs: Array) -> Array:
	var out := []
	for k in rs[0].size():
		var col: Array = rs.map(func(r: Array) -> float: return r[k])
		col.sort()
		out.append(col[col.size() / 2])
	return out

func _name(s: Script) -> String:
	var p := s.resource_path.get_file()
	return p if p != "" else "%s/%d" % [s.get_base_script().resource_path.get_file() if s.get_base_script() else "inner", s.get_instance_id()]

## The lofts in the tree, and those whose cut at the slice is empty (past their ends, a seam's reach left): count, triangles.
func _census() -> void:
	var c := [0, 0, 0, 0, 0, 0]
	for l in get_tree().root.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is Loft4):
		var tris: int = l.mesh.surface_get_array_index_len(0) / 3 if l.mesh and l.mesh.get_surface_count() else 0
		c[0] += 1
		c[1] += tris
		var s: Variant = l.get_instance_shader_parameter("shift")
		var w: float = Loft4.w - (s if s != null else 0.0)
		if w < l.ends.x - 0.29 or w > l.ends.y + 0.29:
			c[2] += 1
			c[3] += tris
		if l.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			c[4] += 1
			c[5] += tris
	var li := {}
	for l in get_tree().root.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is Light3D and x.is_visible_in_tree()):
		var k := "%s%s%s" % [l.get_class(), " shadow" if l.shadow_enabled else "", " dark" if l.light_energy < 1e-3 else ""]
		li[k] = li.get(k, 0) + 1
	print("PROBE lights %s" % [li])
	# the dressing: instances, shown at the slice (in reach along w, nearer than their far), groups with none shown
	var d := [0, 0, 0, 0, 0, 0]
	var cam := get_viewport().get_camera_3d()
	for mmi in get_tree().root.find_children("*", "MultiMeshInstance3D", true, false):
		if not mmi.get_parent() is Dress4:
			continue
		var mm: MultiMesh = mmi.multimesh
		var any := false
		var tri: int = mm.mesh.surface_get_array_index_len(0) / 3 if mm.mesh.get_surface_count() and mm.mesh.surface_get_array_index_len(0) > 0 else mm.mesh.surface_get_array_len(0) / 3
		d[0] += mm.instance_count
		d[4] += mm.instance_count * tri
		for k in mm.instance_count:
			var cu := mm.get_instance_custom_data(k)
			var at: Vector3 = mmi.global_transform * mm.get_instance_transform(k).origin
			if absf(Loft4.w - cu.r) < cu.g and cam.global_position.distance_to(at) < floorf(cu.b):
				d[1] += 1
				d[5] += tri
				any = true
		d[2] += 1
		d[3] += 0 if any else 1
	print("PROBE dress instances=%d shown=%d groups=%d groups_none=%d tris=%d shown_tris=%d" % d)
	var ranged := [0, 0, 0, 0, 0, 0]
	for l in get_tree().root.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is Loft4 and x.visibility_range_end > 0.0):
		var tris: int = l.mesh.surface_get_array_index_len(0) / 3 if l.mesh and l.mesh.get_surface_count() else 0
		var near: bool = (l.global_transform * l.get_aabb()).get_center().distance_to(cam.global_position) < l.visibility_range_end + l.visibility_range_end_margin
		var k := 3 if l is Fortress4.Piece else 0
		ranged[k] += 1
		ranged[k + 1] += tris
		ranged[k + 2] += int(near and l.is_visible_in_tree())
	print("PROBE ranged kit=%d kit_tris=%d kit_near=%d fortress=%d fortress_tris=%d fortress_near=%d" % ranged)
	print("PROBE census lofts=%d tris=%d gone=%d gone_tris=%d casters=%d caster_tris=%d" % c, " dress=%s" % [Dress4.last])

## One player tick at rest, and each mechanic's part of it, timed over many calls (us).
func _ticks() -> void:
	var pl: Player4 = main.get("player") if main.get("player") else null
	if pl == null:
		return
	var t := Time.get_ticks_usec()
	for k in 100:
		pl.step()
	var all := (Time.get_ticks_usec() - t) / 100.0
	var i := pl.read()
	t = Time.get_ticks_usec()
	for k in 100:
		pl.walker.tick(i)
	var walk := (Time.get_ticks_usec() - t) / 100.0
	var parts := []
	for m in pl.mechanics:
		t = Time.get_ticks_usec()
		for k in 100:
			m.before(pl.walker, i)
			m.step(pl.walker, i)
		parts.append("%s=%.0f" % [m.id, (Time.get_ticks_usec() - t) / 100.0])
	t = Time.get_ticks_usec()
	for k in 100:
		pl.shock.tick(pl.walker, i, pl.mechanics)
	var shock := (Time.get_ticks_usec() - t) / 100.0
	t = Time.get_ticks_usec()
	for k in 100:
		pl._place()
	var place := (Time.get_ticks_usec() - t) / 100.0
	print("PROBE tick_us all=%.0f walker=%.0f shock=%.0f place=%.0f %s" % [all, walk, shock, place, " ".join(parts)])

## Each script's _process at rest, timed over many calls on its nodes (us a frame).
func _frames() -> void:
	var by := {}
	for c in was:
		if not is_instance_valid(c) or not was[c][0] or c == main:
			continue
		var t := Time.get_ticks_usec()
		for k in 50:
			c._process(1.0 / 60.0)
		var key := _name(c.get_script())
		by[key] = by.get(key, 0.0) + (Time.get_ticks_usec() - t) / 50.0
	var keys := by.keys()
	keys.sort_custom(func(a, b) -> bool: return by[a] > by[b])
	print("PROBE frame_us %s" % " ".join(keys.map(func(k) -> String: return "%s=%.0f" % [k, by[k]])))
