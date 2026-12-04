extends Node
## The detail layer's hook (T2319), the autoload "DressHook": each room's stage is given its Dress4 when the room's lights are hung (as Stirs gives its Stir4),
## so no room and no scene builds it by hand. FOURD_DRESS=off: none.

static var on := OS.get_environment("FOURD_DRESS") != "off"

func _ready() -> void:
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is RoomRig4 and on:
			_dress.call_deferred(n.get_instance_id()))

## The stage of a room's lights dressed, the dressing before it gone (the look changed). Its plan is made off the main thread on a twin of the room
## (FOURD_DRESS=sync, or a plan already made: at once), so a room opens without waiting for it.
func _dress(id: int) -> void:
	var rig := instance_from_id(id) as Node
	if not rig or not rig.is_inside_tree():
		return
	var stage := rig.get_parent()
	var room: Variant = stage.get_parent().get("room")
	if not room is Room4:
		return
	var old := stage.get_node_or_null("Dress4")
	if old:
		old.free()
	if not Look4.rendered:
		return
	if not Dress4.made(room) and OS.get_environment("FOURD_DRESS") != "sync":
		Props4.all()
		var twin: Room4 = room.get_script().new()
		var task := WorkerThreadPool.add_task(func() -> void: Dress4.of(twin))
		while not WorkerThreadPool.is_task_completed(task):
			await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(task)
		if not is_instance_valid(stage) or stage.get_node_or_null("Dress4"):
			return
	stage.add_child(Dress4.new(Dress4.of(room)))
