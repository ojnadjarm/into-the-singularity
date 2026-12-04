extends GutTest
## T2178: a dressed room draws its pack (film/hall/dress.py), made from the boxes it has now; the lamp's dust still
## finds its pieces that are not whole at every w.

const MAIN := preload("res://main.tscn")
const ROOM_BOXES := preload("res://tools/room_boxes.gd")

func test_a_dressed_room_draws_its_pack() -> void:
	var main := MAIN.instantiate()
	add_child_autofree(main)
	var bar := Hub.find("bar")
	main.play(bar)
	var pack := Pack4.read(Dressed4.path(bar))
	assert_not_null(pack)
	var drawn := 0
	for lo in Dressed4.lofts(bar):
		drawn += lo.tris.size() / 3
		assert_not_null(main._stage.get_node_or_null(NodePath(lo.name)), "%s on the stage" % lo.name)
	assert_gt(drawn, 12 * bar.lofts().size() * 10, "stones, not boxes")
	var dust := 0
	for lo in pack.lofts:
		if lo.span.x > -Lamp4.ALL or lo.span.y < Lamp4.ALL:
			assert_not_null(main._stage.get_node_or_null(NodePath(lo.name + "_dust")), "%s has its dust" % lo.name)
			dust += 1
	assert_gt(dust, 0, "the doorway's fill is not whole at every w")

func test_every_pack_is_made_from_the_boxes_its_room_has_now() -> void:
	for r in Hub.rooms():
		if not FileAccess.file_exists(Dressed4.path(r)):
			continue
		var f := FileAccess.open("res://pack/rooms/%s.json" % r.id, FileAccess.READ)
		assert_not_null(f, "%s: its boxes beside its pack" % r.id)
		var made: Dictionary = JSON.parse_string(f.get_as_text())
		var now = JSON.parse_string(JSON.stringify(ROOM_BOXES.room(r)))
		assert_eq(now.boxes, made.get("shell", made.boxes), "%s: run tools/room_boxes.tscn and film/hall/dress.py again" % r.id)
