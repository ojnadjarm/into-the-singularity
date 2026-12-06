extends Node
## T2325 evidence: the light spell cast in a room through the game, the player and the input map. SPELL_ROOM the room;
## SPELL_PARTS the play, "keys:ticks,..." (letters held, _ the space bar); SPELL_YAW, SPELL_PITCH his look (rad);
## SPELL_SHOTS the ticks shot to SPELL_OUT/SPELL_NAME-<tick>.jpg; SPELL_LOOP "from,count": each tick from there shot
## to SPELL_OUT/loop-SPELL_NAME/%03d.jpg; SPELL_COST: GPU ms with no spell and with MAX alive, by turns in this process.

const MAIN := preload("res://main.tscn")
const Kit := preload("res://tools/still_kit.gd")

var main: Node
var out := OS.get_environment("SPELL_OUT")

func _ready() -> void:
	main = MAIN.instantiate()
	add_child(main)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var name := OS.get_environment("SPELL_NAME")
	var shots := Array(OS.get_environment("SPELL_SHOTS").split_floats(",", false)).map(func(x: float) -> int: return int(x))
	var loop := OS.get_environment("SPELL_LOOP").split_floats(",", false)
	main.play(Hub.find(OS.get_environment("SPELL_ROOM")))
	var p: Player4 = main.player
	p.set_physics_process(false)
	p.walker.slice.yaw(float(OS.get_environment("SPELL_YAW")))
	p.walker.slice.look(float(OS.get_environment("SPELL_PITCH")))
	var sp: Spell4 = p.mechanics[0]
	var t := 0
	var held := []
	for part in OS.get_environment("SPELL_PARTS").split(",", false):
		var keys := []
		for ch in part.get_slice(":", 0):
			keys.append(KEY_SPACE if ch == "_" else OS.find_keycode_from_string(ch))
		for k in held:
			if not k in keys:
				Kit.key(k, false)
		for k in keys:
			Kit.key(k, true)
		held = keys
		Input.flush_buffered_events()
		for i in int(part.get_slice(":", 1)):
			if not p.shock.hold():
				p.step()
			if t in shots:
				print("SPELL t %d w %.2f lean %.2f balls %s wicks %s" % [t, p.walker.feet.w, sp.lean, sp.balls.map(func(b: Spell4.Ball) -> String:
					return "%s%s" % ["landed " if b.landed else "", b.at]), p.walker.space.wicks.map(func(k: Spell4.Wick) -> String:
					return "%s door %.2f" % ["lit" if k.lit else "cold", k.door.shift])])
				await _save("%s/%s-%03d.jpg" % [out, name, t], 3)
			if loop.size() == 2 and t >= loop[0] and t < loop[0] + loop[1]:
				DirAccess.make_dir_recursive_absolute("%s/loop-%s" % [out, name])
				await _save("%s/loop-%s/%03d.jpg" % [out, name, t - int(loop[0])], 1)
			t += 1
	for k in held:
		Kit.key(k, false)
	Input.flush_buffered_events()
	print("SPELL %s events %s feet %s" % [name, p.walker.events, p.walker.feet])
	if OS.has_environment("SPELL_COST"):
		await _cost(p, sp)
	get_tree().quit()

func _save(path: String, frames: int) -> void:
	for i in frames:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(path, 0.93)

## GPU ms (median of 5 turns, by turns): at rest, MAX marks burning, MAX cast in a burst (the 60 frames they fly, land
## and flash in), casting every 10 ticks with Shock4 off, and the same with its answer to every landing.
func _cost(p: Player4, sp: Spell4) -> void:
	var ms := {"rest": [], "marks": [], "burst": [], "cast": [], "shock": []}
	var most := 0
	for turn in 5:
		for c in ms:
			sp.balls.clear()
			Shock4.on = c == "shock"
			var s := 0.0
			for f in 160:
				if c in ["cast", "shock"] or (c in ["marks", "burst"] and f < 40):
					Kit.key(KEY_C, f % 10 < 5)
					Input.flush_buffered_events()
				if not p.shock.hold():
					p.step()
				await RenderingServer.frame_post_draw
				if (f >= 10 and f < 70) if c == "burst" else f >= 70:
					s += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
					most = maxi(most, sp.balls.size())
			Kit.key(KEY_C, false)
			Input.flush_buffered_events()
			ms[c].append(s / (60.0 if c == "burst" else 90.0))
	for c in ms:
		ms[c].sort()
	print("SPELL cost gpu_ms rest %.2f marks +%.2f burst +%.2f cast +%.2f cast_and_shock +%.2f alive %d size %s turns %s" % [ms.rest[2], ms.marks[2] - ms.rest[2], ms.burst[2] - ms.rest[2], ms.cast[2] - ms.rest[2],
		ms.shock[2] - ms.rest[2], most, get_viewport().size, ms])
