extends GutTest
## T2633: the whole hall is a room the hub lists and plays: him on the chamber's stair, the hall about him.

const MAIN := preload("res://main.tscn")
const CHAMBER := preload("res://rooms/chamber.gd")

var main: Node

func before_each() -> void:
	main = MAIN.instantiate()
	add_child_autofree(main)

func _lofts() -> int:
	return main.get_child(0).get_children().filter(func(n: Node) -> bool: return n is Loft4).size()

func test_the_hub_lists_the_hall() -> void:
	var r := Hub.find("hall")
	assert_not_null(r, "Hub.find(\"hall\")")
	assert_eq(Hub.title(r), "the hall")
	assert_true(main.hub._buttons.has("the hall"), "a button for the hall")

func test_picking_the_hall_plays_the_whole_hall_with_him_on_the_stair() -> void:
	var chamber := _lofts()
	main._unhandled_input(_esc())
	main.hub._buttons["the hall"].pressed.emit()
	assert_eq(main.room.id, "hall")
	assert_false(main.hub.visible)
	assert_true(main.player.is_physics_processing(), "ready to move")
	assert_eq(main.player.walker.feet, CHAMBER.START, "on the chamber's stair")
	assert_gt(_lofts(), chamber * 4, "the hall's lofts beside the chamber's")
	await wait_physics_frames(2)
	var fort: Node = main.get_child(0).get_node_or_null("Fortress4")
	assert_not_null(fort, "the fortress about it")

func test_the_hall_draws_no_face_inside_the_chamber_s_bay_but_the_chamber_s() -> void:
	var r = Hub.find("hall")
	assert_not_null(r, "Hub.find(\"hall\")")
	if r == null:
		return
	var bay: AABB = r.BAY
	var own: Array[Pack4.Loft] = CHAMBER.new().drawn()
	for lo: Pack4.Loft in r.drawn():
		if lo in own or lo.name == "root":
			continue
		var k: PackedVector3Array = lo.keys[0]
		var n: int = k.size()
		var inside := 0
		for i in range(0, lo.tris.size(), 3):
			var all := true
			for j in 3:
				var v: int = lo.tris[i + j]
				var p: Vector3 = k[v if v < n else lo.pairs[2 * (v - n)]]
				all = all and bay.has_point(p)
			inside += int(all)
		assert_eq(inside, 0, "%s: faces inside the bay" % lo.name)
		if inside:
			return

static func _esc() -> InputEventAction:
	var e := InputEventAction.new()
	e.action = "ui_cancel"
	e.pressed = true
	return e
