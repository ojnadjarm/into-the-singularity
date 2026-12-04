extends GutTest
## T2326: a breached room's colliders are what is drawn (pack/rooms/<id>.json `boxes`, film/hall/breach.py): no stop
## where a wall is sheared or a roof gone, every drawn stone solid, and no opened edge lets him walk out of the level.

## Probes a box side, within its faces.
const N := 5
const IN := 0.02

static func data(r: Room4) -> Dictionary:
	var path := "res://pack/rooms/%s.json" % r.id
	if not FileAccess.file_exists(path):
		return {}
	return JSON.parse_string(FileAccess.get_file_as_string(path))

static func inside(p: Vector4, b: Dictionary, pad: float) -> bool:
	for k in b.keys:
		var lo: Array = k[0]
		var hi: Array = k[1]
		if p.x > lo[0] - pad and p.x < hi[0] + pad and p.y > lo[1] - pad and p.y < hi[1] + pad and p.z > lo[2] - pad \
				and p.z < hi[2] + pad and p.w >= b.span[0] and p.w <= b.span[1]:
			return true
	return false

## Points through a one-key box (IN inside its faces) at the w of its span nearest 0.
static func probes(b: Dictionary) -> Array[Vector4]:
	var lo: Array = b.keys[0][0]
	var hi: Array = b.keys[0][1]
	var w := clampf(0.0, b.span[0] + 0.01, b.span[1] - 0.01)
	var out: Array[Vector4] = []
	for i in N:
		for j in N:
			for k in N:
				var t := Vector3(i, j, k) / (N - 1.0)
				out.append(Vector4(lerpf(lo[0] + IN, hi[0] - IN, t.x), lerpf(lo[1] + IN, hi[1] - IN, t.y), lerpf(lo[2] + IN, hi[2] - IN, t.z), w))
	return out

static func stone(boxes: Array) -> Array:
	return boxes.filter(func(b: Dictionary) -> bool: return b.material == "stone" and b.keys.size() == 1)

func test_what_the_breach_took_away_stops_nothing_and_what_it_drew_stops_him() -> void:
	var rooms := 0
	for r in Hub.rooms():
		var d := data(r)
		if not d.has("shell"):
			continue
		rooms += 1
		var s := r.space()
		var gone := 0
		for b in stone(d.shell):
			for p in probes(b):
				if not d.boxes.any(func(c: Dictionary) -> bool: return inside(p, c, 0.01)):
					gone += 1
					assert_false(s.solid(p), "%s: %s stops him at %s, drawn gone" % [r.id, b.name, p])
		for b in stone(d.boxes):
			for p in probes(b):
				assert_true(s.solid(p), "%s: %s drawn, stops nothing at %s" % [r.id, b.name, p])
		assert_gt(gone, 0, "%s: the breach took nothing away" % r.id)
	assert_gt(rooms, 0, "no breached room")

## The room's space with its stone whole: a fresh one (a space its script keeps is put back after).
static func whole_space(r: Room4) -> Space4:
	var sc: GDScript = r.get_script()
	var kept := {}
	var re := RegEx.create_from_string("(?m)^static var (\\w+): Space4")
	for m in re.search_all(sc.source_code):
		kept[m.get_string(1)] = sc.get(m.get_string(1))
		sc.set(m.get_string(1), null)
	Room4.whole = true
	var s := (sc.new() as Room4).space()
	Room4.whole = false
	for k in kept:
		sc.set(k, kept[k])
	return s

## From every 4th tick of the bot's walk he walks 3 s each of 8 ways: where the shell held him in, the cut holds him in.
func test_no_opened_edge_lets_him_walk_out_of_the_level() -> void:
	for r in Hub.rooms():
		var d := data(r)
		if not d.has("shell"):
			continue
		var lo := Vector2(INF, INF)
		var hi := -lo
		for b in d.shell:
			lo = lo.min(Vector2(b.keys[0][0][0], b.keys[0][0][1]))
			hi = hi.max(Vector2(b.keys[0][1][0], b.keys[0][1][1]))
		var cut := r.space()
		var whole := whole_space(r)
		assert_ne(whole, cut, r.id)
		for t in range(0, d.walk.size(), 4):
			var p: Array = d.walk[t]
			for k in 8:
				var outs := []
				for s in [cut, whole]:
					var w := Walker4.new(s, Vector4(p[0], p[1], p[2], p[3]), Vector3(p[4], p[5], p[6]))
					w.turns = r.turns()
					w.slice.yaw(k * PI / 4)
					var i := Intent.new()
					i.fwd = 1.0
					for n in 180:
						w.tick(i)
					var f := Vector2(w.feet.x, w.feet.y)
					outs.append(f.x < lo.x - 0.5 or f.y < lo.y - 0.5 or f.x > hi.x + 0.5 or f.y > hi.y + 0.5 or w.fell > 0)
				assert_false(outs[0] and not outs[1], "%s: out from walk tick %d heading %d" % [r.id, t, k])
