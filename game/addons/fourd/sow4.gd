class_name Sow4
extends Mechanic4
## Sow (M9): a seed planted in a soil bed is a tree along w, not along time: nothing kata of where he plants it, a sprout
## at his w, waist-high one ana, a trunk whose boughs are steps to 3 m at two, a roof at three. use (F / RB) on the bed
## plants the room's one seed at his w; use on the sprout takes it back.

## How far before his eye a bed is taken, and how much its box is grown for the look to find it.
const REACH := 2.0
const GRACE := 0.15
## How far ana of where it was planted it is still a sprout he can take back.
const SPROUT := 0.5
## As film/hall/tree.py: the w from where it was planted its boughs are whole from and it lasts to; his walk's y.
const WHOLE := 2.0
const LAST := 4.5
const WALK := -0.55
const PACK := "res://pack/tree.glb"
const BOXES := "res://pack/tree.json"

## A soil bed: its box (on every w), the tree that grows from it and the seed lying on it.
class Bed:
	var box: AABB
	var tree: Body4
	var seed: Body4
	## The tree's step boughs, bottom to top, before its shift.
	var boughs: Array[Space4.Box] = []
	var planted := false

	func _init(box_: AABB, tree_: Body4, seed_: Body4, boughs_: Array[Space4.Box]) -> void:
		box = box_
		tree = tree_
		seed = seed_
		boughs = boughs_
		tree.banded = false
		tree.shown = false

	## Where along w it was planted.
	func at() -> float:
		return tree.shift

	## The seed planted at w: the tree's colliders join the space.
	func plant(space: Space4, w: float) -> void:
		tree.shift = w
		tree.add_to(space)
		tree.shown = true
		seed.shown = false
		planted = true
		Light4.stir += 1

	## The seed taken back: the tree and its colliders gone.
	func uproot(space: Space4) -> void:
		tree.take_from(space)
		tree.shown = false
		seed.shown = true
		planted = false
		Light4.stir += 1

var _was := false
var _took := false

func _init() -> void:
	id = "sow"
	name = "Sow"
	does = "Look at the soil bed and press F (or RB): the seed is planted at your w. It grows along w, not in time: slide ana and it is older. F on the sprout takes it back."
	verbs = PackedStringArray(["use", "slide"])
	room = "res://rooms/bed.gd"

## A bed whose tree's base is at origin (pack), its box, the tree and seed from the pack moved there.
static func bed(origin: Vector3, box: AABB) -> Bed:
	var p := Pack4.read(PACK)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BOXES))
	var shapes: Array = []
	var boughs: Array[Space4.Box] = []
	for k in ["boughs", "trunk"]:
		for b in d[k]:
			var o := Vector4(origin.x, origin.y, origin.z, 0)
			var s := Space4.Box.new(Vector4(b[0], b[1], b[2], b[3]) + o, Vector4(b[4], b[5], b[6], b[7]) + o)
			shapes.append(s)
			if k == "boughs":
				boughs.append(s)
	var tree: Array[Pack4.Loft] = [_moved(p.loft("tree"), origin)]
	var seed: Array[Pack4.Loft] = [_moved(p.loft("seed"), origin)]
	return Bed.new(box, Body4.new(tree, shapes), Body4.new(seed, []), boughs)

## The loft with its key 0 moved by o (later keys are displacements).
static func _moved(lo: Pack4.Loft, o: Vector3) -> Pack4.Loft:
	var out := Pack4.Loft.new()
	for k in ["name", "material", "drawn", "ws", "span", "taper", "uv", "uv2", "part", "pairs", "tris"]:
		out.set(k, lo.get(k))
	var k0 := lo.keys[0].duplicate()
	for i in k0.size():
		k0[i] += o
	out.keys.append(k0)
	for i in range(1, lo.keys.size()):
		out.keys.append(lo.keys[i])
	return out

## The bed his look meets first within REACH; null for none.
static func focus(w: Walker4) -> Bed:
	var e := w.eye()
	var f: Vector4 = w.basis()[2]
	var best: Bed
	var near := INF
	for b in w.space.beds:
		var t := Body4._ray(b.box.grow(GRACE), Vector3(e.x, e.y, e.z), Vector3(f.x, f.y, f.z).normalized())
		if t <= REACH and t < near:
			near = t
			best = b
	return best

## A press on a bed plants its seed or, at the sprout, takes it back; the held use is then its own, not the blink's.
func before(w: Walker4, i: Intent) -> void:
	var press := i.use and not _was
	_was = i.use
	if not i.use:
		_took = false
	if press:
		var b := focus(w)
		if b and not b.planted:
			b.plant(w.space, w.feet.w)
			w.events.append("planted")
			_took = true
		elif b and w.feet.w - b.at() >= 0.0 and w.feet.w - b.at() <= SPROUT:
			b.uproot(w.space)
			w.events.append("uprooted")
			_took = true
	if _took:
		i.use = false

## Forgets the use held.
func reset() -> void:
	_was = false
	_took = false
