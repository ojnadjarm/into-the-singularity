class_name AirTerm
extends RefCounted
## T2309: one thing AirPass draws in the air, as its shader include reads it: a kind (air_pass.glsl's switch), VECS
## vec4s of values (world) and the boxes that shade it (min.xyz + w from, max.xyz + w to); its rect on the frame comes
## from bounds (a world box; empty: the whole frame).

const VECS := 6
## Kinds: a cut 4D cone (cone.glslinc).
const CONE := 1

var kind := CONE
var vecs := PackedFloat32Array()
var boxes := PackedFloat32Array()
var bounds := AABB()

func _init() -> void:
	vecs.resize(VECS * 4)
