extends Node
## The fortress's hook (T2318), the autoload "FortressHook": a stage whose lights are hung gets the fortress about its
## room (a room's RoomRig4; the hall's Rig4 on a stage with no room), the one before it gone.

const CHAMBER := preload("res://rooms/chamber.gd")

func _ready() -> void:
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is RoomRig4 or n is Rig4:
			_hang.call_deferred(n.get_instance_id()))

func _hang(id: int) -> void:
	var rig := instance_from_id(id) as Node
	if not rig or not rig.is_inside_tree():
		return
	var stage := rig.get_parent()
	var room: Variant = stage.get_parent().get("room") if stage.get_parent() else null
	if rig is Rig4 and room is Room4:
		return
	var old := stage.get_node_or_null("Fortress4")
	if old:
		old.free()
	stage.add_child(Fortress4.new(("chamber" if room is CHAMBER and room.id != "hall" else room.id) if room is Room4 else "hall"))
