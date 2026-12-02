extends Node
## T2210's playthrough for --write-movie: the main scene played by keys and mouse through the input map, a tick at a
## time, room after room (the hall, then each room's own path with a look about before and after), each opened by a
## title card in the key card's style; DEMO lines give each room's start; then quit. DEMO_ONLY: ids to play (hall: the hall).

const MAIN := preload("res://main.tscn")
## Verbs of a room's path as keys (slide: E ana, Q kata).
const KEYS := {"fwd": KEY_W, "use": KEY_F, "blink": KEY_SPACE, "turn": KEY_R, "alt": KEY_G, "lamp": KEY_H}
## Ticks a card is held, and fades in and out.
const CARD := 150
const FADE := 20
const REST := 60
## Ticks he stays still after a turn.
const STILL := 20
## Turned about at the end, to see what he did from where it got him.
const BACK := [[{}, 30], [{"yaw": PI}, 1], [{}, 40]]
## [room id, title, line, before its path, after it]; the hall's own walk is all look.
const ROOMS := [
	["", "The hall", "A stair lies on its side across a fourth direction, w. Night, stone, one lamp.",
		[[{}, 40], [{"yaw": -0.9}, 1], [{"pitch": 0.6}, 1], [{"yaw": 1.8}, 1], [{"pitch": -0.6}, 1], [{"yaw": -0.9}, 1],
		[{"pitch": -0.3}, 1], [{"pitch": 0.3}, 1], [{"yaw": PI}, 1], [{"pitch": 0.4}, 1], [{"pitch": -0.4}, 1], [{"yaw": -PI}, 1]], []],
	["slide", "Slide", "E slides ana (ochre), Q kata (blue): the stair's halves are on other ws. Climb by sliding.",
		[[{}, 30]], BACK],
	["bar", "Hold fast", "The bar exists only at his w. F holds it; slid with him, it leaves the doorway open.",
		[[{}, 30], [{"yaw": 0.5}, 1], [{"yaw": -0.5}, 1]], BACK],
	["unfold", "Overturn", "A gap, a stub of stone. The wheel turns its length along w out into the room: a bridge.",
		[[{}, 30], [{"pitch": -0.35}, 1], [{"pitch": 0.35}, 1]], BACK],
	["bed", "Sow", "A seed planted at one w is older at the next: slid ana, the tree has grown. Its boughs are steps.",
		[[{}, 30], [{"pitch": 0.6}, 1], [{"pitch": -0.6}, 1]], BACK],
	["moths", "Moths", "Dark. H unhoods the lamp: moths pour from a flue on another w and follow the light to the door.",
		[[{}, 30]], BACK],
	["raft", "Raft", "No floor on any w but a slab. Held and slid, the slab carries him across w, over the void.",
		[[{}, 30], [{"pitch": -0.5}, 1], [{"pitch": 0.5}, 1]], BACK],
	["bowl", "The bowl", "Hold R to bend the room: tipped along w the floor curves into a bowl; left so, he walks up it.",
		[[{}, 30], [{"yaw": 0.5}, 1], [{"yaw": -0.5}, 1]], BACK],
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
	for r in ROOMS:
		if not only.is_empty() and not (r[0] if r[0] != "" else "hall") in only:
			continue
		if r[0] != "":
			main.play(Hub.find(r[0]))
		print("DEMO %s at %.1f s" % [r[1], frame / 60.0])
		await _title(r[1], r[2])
		var ticks := _ticks(r[3] + main.room.path + r[4] if r[0] != "" else r[3])
		frame += CARD + ticks.size()
		for t in ticks:
			_press(t[0], t[1])
			await get_tree().physics_frame
		_press({}, Vector2.ZERO)
		print("DEMO %s end feet %s out %s" % [r[1], main.player.walker.feet, main.room.out(main.player.walker)])
	get_tree().quit()

## A path's parts as one [intent, look] a tick; a one-tick turn spread over a fraction of a second, eased and held; a rest (all
## keys up) held at least REST ticks, so what he just did can be seen.
func _ticks(path: Array) -> Array:
	var out := []
	for part in path:
		var d: Dictionary = part[0]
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
