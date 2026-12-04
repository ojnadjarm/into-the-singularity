extends Node
## T2329's playthrough for --write-movie (T2210's bot): the main scene played by keys and mouse through the input map, a tick
## at a time, segment after segment (the hall, then rooms, each with its view: him followed or his eye), each opened by a
## title card in the key card's style; DEMO lines give each segment's start; then quit. DEMO_ONLY: segment keys to play.

const MAIN := preload("res://main.tscn")
## Verbs of a path as keys (slide: E ana, Q kata).
const KEYS := {"fwd": KEY_W, "use": KEY_F, "blink": KEY_SPACE, "turn": KEY_R, "alt": KEY_G, "lamp": KEY_H, "cast": KEY_C}
## Ticks a card is held, and fades in and out.
const CARD := 150
const FADE := 20
const REST := 60
## Ticks he stays still after a turn.
const STILL := 20
## Turned about at the end, to see what he did from where it got him.
const BACK := [[{}, 30], [{"yaw": PI}, 1], [{}, 40]]
## A plain cast: held while the light gathers, let go, watched to its mark.
const CAST := [[{"cast": true}, 36], [{}, 120]]
## Radians of a look down past which the follow view gives way to his eye until he looks up again (it frames his back, not his hands).
const STEEP := 0.6
## [key, room id, title, line, view (follow or eye), path parts ("path": the room's own)]; {"view": ...} switches mid-way.
const SEGMENTS := [
	["hall", "", "The hall", "A stair lies on its side across a fourth direction, w. He is a ghost: no legs, he glides.",
		"follow", [[{}, 50], [{"yaw": -0.8}, 1], [{"yaw": 1.6}, 1], [{"yaw": -0.8}, 1], [{"fwd": 1.0}, 70], [{"pitch": -0.15}, 1]] +
		CAST + [[{"pitch": 0.15}, 1], [{}, 30]]],
	["slide", "slide", "Slide", "E slides ana (ochre), Q kata (blue): the stair's halves are on other ws. Climb by sliding.",
		"follow", [[{}, 30], "path", [{}, 40]]],
	["blink", "blink", "Blink", "Hold Space and dial along w: let go to be there. Into rock it is refused.",
		"follow", [[{}, 40], [{"blink": true, "slide": 1.0}, 20], [{}, 70], "path", [{}, 40]]],
	["spell", "bar", "The light", "C casts a light. At w 0.5 the doorway is wall: Q leans the aim kata, the light flies past the stone.",
		"eye", [[{}, 30], [{"fwd": 1.0}, 25], [{"slide": 1.0}, 25], [{}, 40], [{"cast": true}, 12],
		[{"cast": true, "slide": -1.0}, 26], [{"cast": true}, 10], [{}, 90], [{"slide": -1.0}, 25], [{}, 150]]],
	["twist", "twist", "The stake", "G drives a stake along w: the room bends about it. Slid through the bend, he walks out.",
		"eye", [[{}, 30], "path"] + BACK],
	["bowl", "bowl", "The bowl", "Hold R to bend the room: tipped along w the floor curves into a bowl; left so, he walks up it.",
		"follow", [[{}, 30], "path", [{}, 40]]],
	["raft", "raft", "Raft", "Rooms broken open to the void. Held and slid, the slab carries him across w.",
		"follow", [[{}, 30], [{"yaw": 0.6}, 1], [{"yaw": -0.6}, 1], "path"] + BACK],
	["seal", "seal", "Seal", "No lamp. A cast light finds the dark; the seal wakes when held across w.",
		"follow", [[{}, 30]] + CAST + ["path"] + BACK],
]

var main: Node
var held := {}
var _card := CanvasLayer.new()

func _ready() -> void:
	process_physics_priority = -100
	main = MAIN.instantiate()
	add_child(main)
	_card.layer = 20
	add_child(_card)
	var frame := 0
	var only := OS.get_environment("DEMO_ONLY").split(",", false)
	for s in SEGMENTS:
		if not only.is_empty() and not s[0] in only:
			continue
		if s[1] != "":
			main.play(Hub.find(s[1]))
		main.bearer.follows = s[4] == "follow"
		print("DEMO %s at %.1f s" % [s[2], frame / 60.0])
		await _title(s[2], s[3])
		var parts := []
		for p in s[5]:
			for q in main.room.path if p is String else [p]:
				var pitch: float = q[0].get("pitch", 0.0) if q[0] is Dictionary else 0.0
				if s[4] == "follow" and pitch < -STEEP:
					parts.append([{"view": "eye"}, 1])
				parts.append(q)
				if s[4] == "follow" and pitch > STEEP:
					parts.append([{"view": "follow"}, 1])
		var ticks := _ticks(parts)
		var seen := []
		frame += CARD + ticks.size()
		for t in ticks:
			if t[0].has("view"):
				main.bearer.follows = t[0]["view"] == "follow"
				continue
			_press(t[0], t[1])
			await get_tree().physics_frame
			for ev in main.player.walker.events:
				if ev != "blocked" and not ev in seen:
					print("DEMO   event %s w %.2f" % [ev, main.player.walker.feet.w])
			seen = main.player.walker.events.duplicate()
		_press({}, Vector2.ZERO)
		var sp: Spell4 = main.player.mechanics[0]
		print("DEMO %s end feet %s out %s marks %s" % [s[2], main.player.walker.feet, main.room.out(main.player.walker),
			sp.balls.map(func(b: Spell4.Ball) -> String: return "%s" % b.at)])
	get_tree().quit()

## A path's parts as one [intent, look] a tick; a one-tick turn spread over a fraction of a second, eased and held; a rest (all
## keys up) held at least REST ticks, so what he just did can be seen.
func _ticks(path: Array) -> Array:
	var out := []
	for part in path:
		var d: Dictionary = part[0]
		if d.has("view"):
			out.append([d, Vector2.ZERO])
			continue
		var turn := Vector2(d.get("yaw", 0.0), d.get("pitch", 0.0))
		var keys := d.duplicate()
		keys.erase("yaw")
		keys.erase("pitch")
		if turn != Vector2.ZERO and part[1] == 1 and keys.is_empty():
			var n := clampi(int(turn.length() * 45.0), 18, 110)
			for k in n:
				out.append([{}, turn * (smoothstep(0.0, 1.0, (k + 1.0) / n) - smoothstep(0.0, 1.0, float(k) / n))])
			for k in STILL:
				out.append([{}, Vector2.ZERO])
			continue
		for k in maxi(part[1], REST) if d.is_empty() else part[1]:
			out.append([keys, turn])
	return out

## Keys down for this tick's intent, the rest up, and the look as mouse motion.
func _press(d: Dictionary, look: Vector2) -> void:
	var want := {KEY_E: d.get("slide", 0.0) > 0.0, KEY_Q: d.get("slide", 0.0) < 0.0}
	for v in KEYS:
		var x = d.get(v, false)
		want[KEYS[v]] = x if x is bool else x > 0.0
	for k in want:
		if held.get(k, false) != want[k]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			e.pressed = want[k]
			Input.parse_input_event(e)
			held[k] = want[k]
	if look != Vector2.ZERO:
		var m := InputEventMouseMotion.new()
		m.relative = -look / Player4.MOUSE
		Input.parse_input_event(m)
	Input.flush_buffered_events()

## The title card over the room as he comes in, in the key card's look; held, faded.
func _title(title: String, line: String) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.025, 0.035, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.add_child(shade)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Hub._box(Color(Hub.INK, 0.86), Hub.DIM, 1, 10, 28))
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(Hub._label(title.to_upper(), 52, Hub.OCHRE))
	var l := Hub._label(line, 30, Hub.STONE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 900
	v.add_child(l)
	for k in CARD:
		var a := clampf(minf(k + 1.0, CARD - k) / FADE, 0.0, 1.0)
		shade.modulate.a = a
		p.modulate.a = a
		await get_tree().physics_frame
	shade.free()
	c.free()
