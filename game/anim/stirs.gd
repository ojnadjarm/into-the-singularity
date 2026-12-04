class_name Stirs
extends Node
## World motion's rooms (T2308) and its hook: the rooms that opted in, by id (Stir4.scatter's want); as the autoload "StirHook" it gives each room's stage its Stir4
## when the room's lights are hung, so no room and no scene builds it by hand.

const ROOMS := {
	"chamber": {"seed": 7, "span": 12.0, "chains": 4, "grit": 5, "floats": 40},
	"raft": {"seed": 5, "span": 9.0, "chains": 4, "grit": 5, "floats": 46},
	"seal": {"seed": 2, "span": 5.0, "chains": 2, "grit": 2},
	"blink": {"seed": 3, "span": 3.0, "chains": 2, "grit": 3},
	"bed": {"seed": 4, "span": 9.0, "chains": 3, "grit": 4, "floats": 30},
}

func _ready() -> void:
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is RoomRig4:
			_stir.call_deferred(n.get_instance_id()))

## The stage of a room's lights given its motion, the one before it gone (the look changed).
func _stir(id: int) -> void:
	var rig := instance_from_id(id) as Node
	if not rig or not rig.is_inside_tree():
		return
	var stage := rig.get_parent()
	var room: Variant = stage.get_parent().get("room")
	if not room is Room4:
		return
	var old := stage.get_node_or_null("Stir4")
	if old:
		old.free()
	stage.add_child(Stir4.new(Stir4.of(room)))
