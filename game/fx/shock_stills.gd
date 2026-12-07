extends Node
## T2314 evidence: a mechanic fired in its room through the game, the player and the input map, twice: Shock4 off, then
## on. SHOCK_SEQ names the play (SEQS); SHOCK_SHOTS the ticks shot to SHOCK_OUT/<seq>-<off|on>-<tick>.jpg; SHOCK_LOOP
## "from,count": each tick from there shot to SHOCK_OUT/loop-<seq>-<off|on>/%03d.jpg; SHOCK_COST: GPU ms of the pass with
## three shells, the lens and the train against none, by turns in this one process. SHOCK_YAW, SHOCK_PITCH: where he
## looks (rad, the play's own pitch else); SHOCK_FALL=off: the Fall holds still at a beat (T2367's before); SHOCK_BEAT
## "kind,tick": that beat fired at his feet by the tool (a room whose play has no great beat in a hole's sight); SHOCK_BARE: no card, no readout.

const MAIN := preload("res://main.tscn")
const Kit := preload("res://tools/still_kit.gd")
## A play: its room, how far he looks down (rad), then [keys held, ticks] parts.
const SEQS := {
	"blink": ["blink", -0.3, [[[KEY_SPACE, KEY_E], 50], [[], 70]]],
	"blink-kata": ["blink", 0.0, [[[KEY_SPACE, KEY_Q], 50], [[], 70]]],
	"refused": ["blink", 0.0, [[[KEY_SPACE, KEY_E], 20], [[], 60]]],
	"slide": ["slide", -0.35, [[[], 10], [[KEY_E], 70], [[], 40]]],
	"twist": ["twist", -0.45, [[[KEY_W], 12], [[], 34], [[KEY_G], 6], [[], 40], [[KEY_E], 150], [[], 20], [[KEY_G], 6], [[], 40]]],
	"bowl": ["twist", -0.5, [[[KEY_W], 20], [[KEY_R, KEY_E], 60], [[KEY_R], 30], [[], 60]]],
	"seal": ["seal", -0.2, [[[], 30]]],
	"pit": ["bowl", -0.2, [[[KEY_R, KEY_Q], 60], [[KEY_R], 60]]],
	"walled": ["blink", 0.0, [[[], 10], [[KEY_E], 60], [[], 30]]],
	"fall": ["raft", 0.4, [[[], 120]]],
	"moths": ["moths", -0.1, [[[KEY_H], 4], [[], 400], [[KEY_SPACE, KEY_E], 20], [[], 40]]],
}

var main: Node
var out := OS.get_environment("SHOCK_OUT")

func _ready() -> void:
	main = MAIN.instantiate()
	add_child(main)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var name := OS.get_environment("SHOCK_SEQ")
	var seq: Array = SEQS[name]
	var shots := Array(OS.get_environment("SHOCK_SHOTS").split_floats(",", false)).map(func(x: float) -> int: return int(x))
	var loop := OS.get_environment("SHOCK_LOOP").split_floats(",", false)
	var beat := OS.get_environment("SHOCK_BEAT").split(",", false)
	for mode in ["off", "on"]:
		Shock4.on = mode == "on"
		main.play(Hub.find(seq[0]))
		var p: Player4 = main.player
		p.set_physics_process(false)
		if OS.has_environment("SHOCK_BARE"):
			main._card.visible = false
			main.readout.visible = false
		p.walker.slice.look(float(OS.get_environment("SHOCK_PITCH")) if OS.has_environment("SHOCK_PITCH") else seq[1])
		if OS.has_environment("SHOCK_YAW"):
			p.walker.slice.yaw(float(OS.get_environment("SHOCK_YAW")))
		if OS.get_environment("SHOCK_FALL") == "off":
			p.shock.beat.disconnect(Fall4.beat)
		if OS.has_environment("SHOCK_DEBUG"):
			p._place()
			print("SHOCK aim %s holes %s" % [-p.camera.global_basis.z, Fall4.now])
		var t := 0
		var held := []
		for part in seq[2]:
			for k in held:
				if not k in part[0]:
					Kit.key(k, false)
			for k in part[0]:
				Kit.key(k, true)
			held = part[0]
			Input.flush_buffered_events()
			for i in part[1]:
				if not p.shock.hold():
					p.step()
				if beat.size() == 2 and t == int(beat[1]):
					p.shock.fire(beat[0], p.camera.global_position - Vector3(0, 1.6, 0), 1.0)
				if t in shots:
					if OS.has_environment("SHOCK_DEBUG"):
						print("SHOCK t %d shells %s term %s stop %d cam %s gulp %.3f" % [t, p.shock.effect.shells, p.shock.effect.term, p.shock.stop, p.camera.global_position, Fall4.gulp])
					await _save("%s/%s-%s-%03d.jpg" % [out, name, mode, t], 3)
				if loop.size() == 2 and t >= loop[0] and t < loop[0] + loop[1]:
					DirAccess.make_dir_recursive_absolute("%s/loop-%s-%s" % [out, name, mode])
					await _save("%s/loop-%s-%s/%03d.jpg" % [out, name, mode, t - int(loop[0])], 1)
				t += 1
		for k in held:
			Kit.key(k, false)
		Input.flush_buffered_events()
		print("SHOCK %s %s events %s feet %s" % [name, mode, p.walker.events, p.walker.feet])
	if OS.has_environment("SHOCK_COST"):
		await _cost()
	get_tree().quit()

func _save(path: String, frames: int) -> void:
	for i in frames:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(path, 0.93)

## The pass by what bends (shells, rings, the lens, all three, the slam, the Fall's pull) against rest, three turns each, by turns.
func _cost() -> void:
	var p: Player4 = main.player
	var feet := Pack4.TO_GODOT * Vector3(p.walker.feet.x, p.walker.feet.y, p.walker.feet.z)
	var shells := [[feet, 3.0, 1.0, 0.5, 1.0, 1.0], [feet, 6.0, 1.0, 0.5, 1.0, -1.0], [Vector3(0.6, 0.6, 0.5).normalized(), 2.0, 0.2, 0.9, 3.0, 5.0]]
	var cases := {"shells": [shells, Vector4.ZERO], "rings": [[], Vector4(0.0, 0.2, 1.0, 0.0)], "lens": [[], Vector4(0.2, 0.0, 0.0, 0.0)], "all": [shells, Vector4(0.2, 0.2, 1.0, 0.0)], "slam": [[], Vector4(0.0, 0.0, 0.0, 1.0)], "pull": [[], Vector4.ZERO, Fall4.dir(0) * Fall4.GULP.x * Fall4.SWAY]}
	var ms := {"rest": 0.0}
	p.shock.effect.feet = feet
	p.shock.effect.rings = [TAU / Shock4.WAVE, 0.0, 9.0, 18.0, 1.0]
	for turn in 3:
		for c in cases:
			p.shock.effect.shells = cases[c][0]
			p.shock.effect.term = cases[c][1]
			p.shock.effect.pull = cases[c][2] if cases[c].size() > 2 else Vector3.ZERO
			p.shock._attach()
			for i in 10:
				await RenderingServer.frame_post_draw
			ms[c] = ms.get(c, 0.0) + await Kit.gpu(get_viewport()) / 3.0
		p.shock.effect.term = Vector4.ZERO
		p.shock.effect.pull = Vector3.ZERO
		p.shock.effect.shells = []
		for i in 10:
			await RenderingServer.frame_post_draw
		ms.rest += await Kit.gpu(get_viewport()) / 3.0
	var line := "SHOCK cost gpu_ms rest %.2f" % ms.rest
	for c in cases:
		line += " %s +%.2f" % [c, ms[c] - ms.rest]
	print(line, " size ", get_viewport().size)
