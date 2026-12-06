class_name Mechanic4
extends RefCounted
## One mechanic (the pilot's demos pattern): its id, the Intent verbs it reads, a step after each of his ticks, what it shows.

## The registry, in order.
const LIST := ["res://addons/fourd/slide4.gd", "res://addons/fourd/up4.gd", "res://addons/fourd/hold4.gd",
	"res://addons/fourd/sow4.gd", "res://addons/fourd/wheel4.gd", "res://addons/fourd/blink4.gd", "res://addons/fourd/twist4.gd", "res://addons/fourd/growth4.gd", "res://addons/fourd/seal4.gd",
	"res://addons/fourd/moth4.gd", "res://addons/fourd/spell4.gd"]

var id := ""
var name := ""
## What he does, one line.
var does := ""
var verbs := PackedStringArray()
## Its test room, a Room4 script whose path ends out.
var room := ""

## Before his tick: it may take a verb of i for itself.
func before(_w: Walker4, _i: Intent) -> void:
	pass

## After his tick on intent i.
func step(_w: Walker4, _i: Intent) -> void:
	pass

## The w his slice is drawn at, given `at` from the mechanics before it.
func slice_w(_w: Walker4, at: float) -> float:
	return at

## The node it shows and keeps up to date in `step`, or null.
func view() -> Node3D:
	return null

static func all() -> Array[Mechanic4]:
	var out: Array[Mechanic4] = []
	for path in LIST:
		out.append(load(path).new())
	return out

## The mechanic of an id, or null.
static func find(id_: String) -> Mechanic4:
	for m in all():
		if m.id == id_:
			return m
	return null
