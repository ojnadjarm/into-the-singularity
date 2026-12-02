extends Node
## T2237's clip for --write-movie: the free camera walking and turning under the painted sky, the hall then the raft,
## CLIP_FRAMES frames each; CLIP_DEPTH=1: T2240's one shot sliding along w past the sky's veils; CLIP_COSMOS=1: T2241's, walking
## and sliding under the great black hole; CLIP_STILL=f (T2245): the shot held still its first f of the frames (the sky
## moving of its own) before it walks and slides; CLIP_SHOT=a|b|c|up (T2246): a black hole close, or straight up the
## hall's shaft where its lit haze stood as a disc; then quit.

const MAIN := preload("res://main.tscn")
## A room's shot: its hub id, the eye's start (pack), m walked, yaw and pitch from and to.
const SHOTS := [["", Vector3(7.6, -8.5, -3.0), 2.5, 0.5, 1.7, 0.15, 0.55], ["raft", Vector3(28.5, 0.0, 1.6), 2.5, 1.7, 0.7, 0.65, -0.5]]
## The depth shot as a SHOTS one, then the slice's w from and to and the bearing walked.
const DEPTH := [["", Vector3(7.6, -8.5, -3.0), 2.0, 1.1, 1.25, 0.42, 0.42, 0.0, 2.0, -0.4]]
## The cosmos shot, as DEPTH.
const COSMOS := [["", Vector3(7.6, -8.5, -3.0), 4.5, 1.12, 1.5, 0.36, 0.6, 0.0, 2.6, -0.4]]
## T2246's shots, as DEPTH, then the camera's fov.
const HOLES := {
	"a": ["", Vector3(7.6, -8.5, -3.0), 0.0, 1.15, 1.15, 0.56, 0.56, 0.0, 1.3, -0.4, 62.0],
	"b": ["raft", Vector3(28.5, 0.0, 1.6), 0.0, -1.7, -1.7, 0.42, 0.42, 0.0, 1.3, 0.0, 36.0],
	"c": ["raft", Vector3(28.5, 0.0, 1.6), 0.0, 3.35, 3.35, 0.2, 0.2, 0.0, 1.3, 0.0, 32.0],
	"up": ["", Vector3(7.6, -8.5, -3.0), 0.0, 1.6, 1.6, 1.0, 1.0, 0.0, 0.8, 0.0, 75.0],
}
const WARM := 60

var main: Node
var free := Camera3D.new()
var frames := int(OS.get_environment("CLIP_FRAMES"))
var still := int(frames * float(OS.get_environment("CLIP_STILL"))) if OS.has_environment("CLIP_STILL") else 0

func _ready() -> void:
	main = MAIN.instantiate()
	add_child(main)
	add_child(free)
	var shot := OS.get_environment("CLIP_SHOT")
	for s: Array in [HOLES[shot]] if HOLES.has(shot) else (COSMOS if OS.has_environment("CLIP_COSMOS") else (DEPTH if OS.has_environment("CLIP_DEPTH") else SHOTS)):
		main.play(Hub.find(s[0]))
		main.player.set_physics_process(false)
		main.readout.visible = false
		main._card.visible = false
		main.player._place()
		# WARM frames still first (the room's exposure settles): sky_clip.sh cuts them
		for i in range(-WARM, frames):
			var t := smoothstep(0.0, 1.0, maxf(i - still, 0.0) / (frames - still))
			var yaw: float = lerpf(s[3], s[4], t)
			var pitch: float = lerpf(s[5], s[6], t)
			var way: float = s[9] if s.size() > 9 else 1.2
			var eye: Vector3 = s[1] + Vector3(cos(way), sin(way), 0.0) * s[2] * t
			if s.size() > 9:
				Loft4.slice_at(lerpf(s[7], s[8], t))
			free.look_at_from_position(Pack4.TO_GODOT * eye, Pack4.TO_GODOT * (eye + Vector3(cos(pitch) * cos(yaw), cos(pitch) * sin(yaw), sin(pitch))), Vector3.UP)
			if s.size() > 10:
				free.fov = s[10]
			free.make_current()
			await RenderingServer.frame_post_draw
	get_tree().quit()
