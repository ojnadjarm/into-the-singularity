class_name Dress4
extends Node3D
## The detail layer (T2319), a room's stage's child (pack coordinates): what was left at its wall feet, in its corners, on its walls and ledges, on its floor and
## in its air, placed by rule (plan) on the sites its Space4 gives (Sites4) in its mood (Dressing), drawn instanced and by distance. No collider, no shadow, no script time.

const PROP := preload("res://dress/prop.gdshader")
const MARK := preload("res://dress/mark.gdshader")
const ROUTES := "res://dress/routes.json"
## Mark kinds (mark.gdshader) by name; the first is a prop's shade at its foot.
const MARKS := {"shade": 0, "crack": 1, "damp": 2, "soot": 3, "tally": 4, "scuff": 5, "lichen": 6}
## A group's cell, m: instances of a mesh are drawn together by it.
const CELL := 12.0
## The share of wall feet dressed at density 1 where things gather, and where they do not.
const THICK := 1.3
const THIN := 0.85
## The share of wall feet that take a skirt of dust.
const SKIRT := 1.0
## m across which things gather.
const GATHER := 3.2
## A thing's reach along w at most; things nearer than APART_W along w keep apart in space.
const REACH := 0.8
const APART_W := 0.75
## m off the walk from which a thing may stand free on the floor, and the kinds that do.
const SAME := 1.6
## The share of dressed wall feet that take a set; m between two of one set.
const SETS := 0.7
const SET_APART := 2.5
const OPEN := 0.7
const EDGE := 0.4
const STANDING := ["rubble", "blocks", "pots", "bones", "crate", "barrel", "bench", "stool", "sacks", "books", "candles", "bucket", "chains", "rags", "candelabra", "drum", "amphora"]
## The cut's things at density 1 (T2327), nearest his route first: on crowns and their edges, down their faces, under undersides, adrift.
const MOST := {"crown": 140, "face": 60, "hang": 70, "drift": 200}
## m from his route within which nothing hangs.
const HUNG_OFF := 4.2
## m between two things on a crown, down a face, under an underside.
const CUT_APART := {"crown": 1.5, "face": 1.8, "hang": 1.3}
## m from his route within which nothing is adrift.
const ADRIFT_OFF := 5.0

## What the last room built was given: sites, props, marks, triangles, ms to plan.
static var last := {}
static var _plans := {}
static var _routes: Variant = null

## A room's route as data ([x, y, z, w, ux, uy, uz] each; dress/route_tool.gd writes them), or its start alone.
static func route(room: Room4) -> Array:
	if _routes == null:
		_routes = JSON.parse_string(FileAccess.get_file_as_string(ROUTES)) if FileAccess.file_exists(ROUTES) else {}
	var id := "chamber" if room.id == "" else room.id
	if _routes.has(id):
		return _routes[id]
	return [[room.start.x, room.start.y, room.start.z, room.start.w, room.up.x, room.up.y, room.up.z]]

static func made(room: Room4) -> bool:
	return _plans.has("chamber" if room.id == "" else room.id)

## A room's plan, made once: {props: [{kind, variant, at: Transform3D, w, reach, far, spin}], marks: [{kind, wall, at, w, reach, far}], sites, cells}.
static func of(room: Room4) -> Dictionary:
	var id := "chamber" if room.id == "" else room.id
	if not _plans.has(id):
		var t := Time.get_ticks_usec()
		var s := room.space()
		var clear := Sites4.mechanics(s)
		for l in room.lights():
			clear.append(AABB(l.at, Vector3.ZERO).grow(0.7))
		var r := route(room)
		var sites := Sites4.find(s, r, clear)
		var p := plan(sites, Dressing.of(id), r, hash(id), Cuts4.find(Cuts4.of(room), s, r, clear, sites.sites))
		p.ms = (Time.get_ticks_usec() - t) / 1000.0
		_plans[id] = p
	return _plans[id]

static func _noise(p: Vector3, seed_: int) -> float:
	var q := p / GATHER
	var i := q.floor()
	var f := q - i
	f = f * f * (Vector3.ONE * 3.0 - 2.0 * f)
	var n := 0.0
	for k in 8:
		var c := Vector3(k & 1, (k >> 1) & 1, (k >> 2) & 1)
		var h := (hash([int(i.x + c.x), int(i.y + c.y), int(i.z + c.z), seed_]) % 10007) / 10007.0
		n += h * (f.x if c.x > 0 else 1.0 - f.x) * (f.y if c.y > 0 else 1.0 - f.y) * (f.z if c.z > 0 else 1.0 - f.z)
	return n

## One of the kinds by weight, drawn by rng.
static func _pick(weights: Dictionary, kinds: Array, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for k in kinds:
		total += weights.get(k, 0.0)
	var at := rng.randf() * total
	for k in kinds:
		at -= weights.get(k, 0.0)
		if at <= 0.0 and weights.get(k, 0.0) > 0.0:
			return k
	return ""

## The rule: which site takes what. Corners first (a fall banked up both walls), then wall feet (never into the walk, a doorway or each other): a set where things
## gather (Dressing.SETS: what was left together, laid out along the wall, its wall piece and its marks over it), single things between; wall faces, ledges, the open
## floor well off the walk (things left standing, more at a floor's edge; flat things anywhere), marks on stone, small things in the air.
## Things on w's well apart share a place: sliding, one thins as the other swells.
## The cut (cuts): its crowns' edges take what fell and what was left on them (a spill, the roof's timbers, a wall's teeth, growth, candles), their faces toward him
## cloth and roots hung down them, undersides chains and roots, the air over an edge pieces of the roof adrift on a w of their own.
static func plan(found: Sites4, mood: Dictionary, r: Array, seed_: int, cuts: Cuts4 = null) -> Dictionary:
	var props: Array = []
	var marks: Array = []
	var by_site := {"foot": [], "corner": [], "wall": [], "ledge": [], "floor": [], "air": [], "brink": [], "crown": [], "face": [], "hang": [], "drift": []}
	for k in Props4.KINDS:
		by_site[Props4.KINDS[k].site].append(k)
	var low: Array = []
	var high: Array = []
	var same := {}
	var rng := RandomNumberGenerator.new()
	var apart := func(taken: Array, at: Vector3, wide: float, w: float) -> bool:
		for t in taken:
			if absf(t[2] - w) < APART_W and (t[0] as Vector3).distance_to(at) < (t[1] + wide) * 0.5:
				return false
		return true
	# no kind (or set) twice within m on one w: a row of one thing reads as a pattern
	var fresh := func(kind: String, at: Vector3, w: float, m: float) -> bool:
		for t in same.get(kind, []):
			if absf(t[1] - w) < APART_W and (t[0] as Vector3).distance_to(at) < m:
				return false
		return true
	var note := func(kind: String, at: Vector3, w: float) -> void:
		if not same.has(kind):
			same[kind] = []
		same[kind].append([at, w])
	var put := func(kind: String, variant: int, s: Sites4.Site, b: Basis, scale: float) -> void:
		var m: Props4.Made = Props4.of(kind)[variant]
		note.call(kind, s.at, s.w)
		var size := maxf(m.wide, maxf(m.deep, m.tall)) * scale
		var reach := minf(s.reach, REACH)
		props.append({"kind": kind, "variant": variant, "at": Transform3D(b.scaled_local(Vector3.ONE * scale), s.at), "w": s.w, "reach": reach,
			"far": clampf(size * Props4.KINDS[kind].far, 12.0, 80.0), "spin": 0.0})
		if kind != "skirt" and Props4.KINDS[kind].site in ["foot", "corner"]:
			var wide := maxf(m.wide, 0.3) * scale * 1.3
			var deep := maxf(m.deep, 0.2) * scale * 2.4
			marks.append({"kind": MARKS.shade, "wall": false, "at": Transform3D(Basis(b.x.normalized() * wide, b.y.normalized() * deep, s.up), s.at + s.up * 0.006), "w": s.w, "reach": reach, "far": 26.0})
	# a kind at a wall's foot if it fits there: its width along the wall, or 0
	var stand := func(kind: String, s: Sites4.Site, near: float) -> float:
		var v := rng.randi() % Props4.of(kind).size()
		var m: Props4.Made = Props4.of(kind)[v]
		var scale := minf(rng.randf_range(1.0, 1.45), s.room / m.deep)
		var need: float = Props4.KINDS[kind].get("wall", 0.0)
		if scale < 0.5 or m.tall * scale > minf(s.head, Props4.TOP) or need * scale > s.wall + 0.25:
			return 0.0
		if not fresh.call(kind, s.at, s.w, near * mood.crowd) or not apart.call(low, s.at, m.wide * scale * mood.crowd, s.w) or not found.fits(s, m.wide * scale, m.deep * scale, need * scale):
			return 0.0
		var b := s.frame()
		if rng.randf() > 0.5:
			b.x = -b.x
		put.call(kind, v, s, b, scale)
		low.append([s.at, m.wide * scale * mood.crowd, s.w])
		if need > 0.0:
			high.append([s.at, m.wide * scale * mood.crowd, s.w])
		return m.wide * scale
	# a kind on a wall's face over its foot
	var hang := func(kind: String, s: Sites4.Site, near: float) -> bool:
		var v := rng.randi() % Props4.of(kind).size()
		var m: Props4.Made = Props4.of(kind)[v]
		var need: float = Props4.KINDS[kind].wall
		if need > s.wall + 0.25 or m.deep > s.room + 0.12 or not fresh.call(kind, s.at, s.w, near * mood.crowd) or not apart.call(high, s.at, (m.wide + 0.3) * mood.crowd, s.w) or not found.fits(s, m.wide, 0.2, need):
			return false
		put.call(kind, v, s, s.frame(), 1.0)
		high.append([s.at, (m.wide + 0.3) * mood.crowd, s.w])
		return true
	var mark := func(name: String, s: Sites4.Site) -> void:
		var wide := rng.randf_range(0.7, 1.6) * (0.6 if name == "tally" else 1.0)
		var tall := minf(rng.randf_range(0.8, 1.9), s.wall) * (0.4 if name == "tally" else 1.0)
		var foot := rng.randf_range(0.0, maxf(0.0, s.wall - tall)) if name != "tally" else rng.randf_range(0.9, 1.4)
		if s.wall >= 1.0 and found.fits(s, wide, 0.1, minf(s.wall, foot + tall)):
			marks.append({"kind": MARKS[name], "wall": true, "at": Transform3D(Basis(s.along * wide, s.out, s.up * tall), s.at + s.up * foot + s.out * 0.008),
				"w": s.w, "reach": minf(s.reach, REACH), "far": 22.0})
	var ordered := found.sites.duplicate()
	ordered.sort_custom(func(a: Sites4.Site, b: Sites4.Site) -> bool: return a.lot < b.lot)
	for s: Sites4.Site in ordered:
		rng.seed = s.lot
		var gather := smoothstep(0.35, 0.65, _noise(s.at, seed_))
		var reach := minf(s.reach, REACH)
		match s.kind:
			"corner":
				if s.room >= 0.55 and rng.randf() < 0.8 * mood.density and apart.call(low, s.at, 1.2, s.w):
					var v := rng.randi() % Props4.of("heap").size()
					var scale := clampf(s.room / 0.9, 0.6, 1.15)
					put.call("heap", v, s, s.frame(), scale)
					low.append([s.at, 1.6 * scale, s.w])
			"foot":
				if s.room > 0.08 and rng.randf() < SKIRT and found.fits(s, 0.3, 0.2):
					var v := rng.randi() % Props4.of("skirt").size()
					var b := s.frame()
					if rng.randf() > 0.5:
						b.x = -b.x
					put.call("skirt", v, s, b, minf(rng.randf_range(0.8, 1.3), s.room / Props4.of("skirt")[v].deep))
				var thick: float = mood.density * lerpf(THIN, THICK, gather) * (1.5 if s.head < 2.7 else 1.0)
				if s.room > 0.1 and rng.randf() < thick:
					var name := _pick(mood.sets, Dressing.SETS.keys(), rng)
					if rng.randf() < SETS and name != "" and fresh.call(name, s.at, s.w, SET_APART):
						var of_set: Dictionary = Dressing.SETS[name]
						var wide: float = stand.call(of_set.foot[0], s, 0.0)
						if wide > 0.0:
							note.call(name, s.at, s.w)
							# its others to both sides, each against the last
							var edge := [wide * 0.5, wide * 0.5]
							var others: Array = of_set.foot.slice(1)
							for k in rng.randi_range(3, 6):
								var kind: String = others[rng.randi() % others.size()]
								var side := k % 2
								var own: float = Props4.of(kind)[0].wide
								var at: Sites4.Site = found.beside(s, (edge[side] + own * 0.5 + rng.randf_range(0.0, 0.15)) * (1.0 if side else -1.0))
								var got: float = stand.call(kind, at, 0.0)
								if got > 0.0:
									edge[side] += got + 0.1
							if not of_set.wall.is_empty() and rng.randf() < 0.8 * mood.walls:
								hang.call(of_set.wall[rng.randi() % of_set.wall.size()], s, 0.0)
							for m in of_set.marks:
								if rng.randf() < 0.7 * mood.mark_k:
									mark.call(m, s)
					else:
						for attempt in 5:
							var kind := _pick(mood.kinds, by_site.foot, rng)
							if kind == "" or stand.call(kind, s, SAME) > 0.0:
								break
				if s.wall >= 1.6 and s.room > 0.12 and rng.randf() < mood.walls * mood.density * lerpf(0.7, 1.0, gather):
					for attempt in 4:
						var kind := _pick(mood.kinds, by_site.wall, rng)
						if kind == "" or hang.call(kind, s, SAME * 0.6):
							break
				for name in ["crack", "damp", "soot", "tally", "lichen"]:
					if rng.randf() < 0.12 * mood.mark_k * mood.marks[name]:
						mark.call(name, s)
			"ledge":
				if rng.randf() < 0.45 * mood.density:
					var kind := _pick(mood.kinds, by_site.ledge, rng)
					if kind != "" and apart.call(low, s.at, 0.5, s.w):
						put.call(kind, rng.randi() % Props4.of(kind).size(), s, s.frame(), rng.randf_range(0.85, 1.1))
						low.append([s.at, 0.5, s.w])
			"floor":
				var turn := Basis(s.up, rng.randf() * TAU) * s.frame()
				if s.room >= (EDGE if s.edge else OPEN) and rng.randf() < (0.9 if s.edge else 0.2) * mood.density * lerpf(0.4, 1.7, gather):
					# left standing on the open floor, well off the walk
					var kind := _pick(mood.kinds, STANDING, rng)
					if kind != "" and fresh.call(kind, s.at, s.w, SAME):
						var v := rng.randi() % Props4.of(kind).size()
						var m: Props4.Made = Props4.of(kind)[v]
						var scale := rng.randf_range(0.9, 1.3)
						var across := maxf(m.wide, m.deep * 2.0) * scale
						if across * 0.5 < s.room and apart.call(low, s.at, across + 0.5, s.w) and found.stands(s, across * 0.5):
							put.call(kind, v, s, turn, scale)
							low.append([s.at, across + 0.5, s.w])
							marks.append({"kind": MARKS.shade, "wall": false, "at": Transform3D(Basis(turn.x * across * 1.4, turn.y * across * 1.4, s.up), s.at + s.up * 0.006), "w": s.w, "reach": reach, "far": 26.0})
				if rng.randf() < 0.16 * mood.floor * lerpf(0.5, 1.5, gather):
					var kind := _pick(mood.kinds, by_site.floor, rng)
					var at := s.at + s.along * rng.randf_range(-0.2, 0.2) + s.out * rng.randf_range(-0.2, 0.2)
					if kind != "" and not found._barred(at + s.up * 0.2):
						var m: Props4.Made = Props4.of(kind)[0]
						props.append({"kind": kind, "variant": rng.randi() % Props4.of(kind).size(), "at": Transform3D(turn, at),
							"w": s.w, "reach": reach, "far": clampf(m.wide * Props4.KINDS[kind].far, 8.0, 30.0), "spin": 0.0})
				for name in ["crack", "scuff", "damp"]:
					if rng.randf() < 0.035 * mood.mark_k * mood.marks[name]:
						var size := rng.randf_range(0.8, 1.8)
						marks.append({"kind": MARKS[name], "wall": false, "at": Transform3D(Basis(turn.x * size, turn.y * size, s.up), s.at + s.up * 0.006),
							"w": s.w, "reach": reach, "far": 22.0})
	for s in found.air(r, mood.air, seed_):
		rng.seed = s.lot
		var size := rng.randf_range(0.03, 0.11) * (1.8 if rng.randf() > 0.9 else 1.0)
		var turn := Basis(Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5).normalized(), rng.randf() * TAU)
		props.append({"kind": "bit", "variant": rng.randi() % Props4.of("bit").size(), "at": Transform3D(turn.scaled_local(Vector3.ONE * size), s.at), "w": s.w, "reach": s.reach,
			"far": clampf(size * Props4.KINDS.bit.far, 8.0, 20.0), "spin": rng.randf_range(0.04, 0.2) * (1.0 if rng.randf() > 0.5 else -1.0)})
	if cuts:
		_cut(cuts, mood, r, props)
	var kinds := {}
	for s in found.sites:
		kinds[s.kind] = kinds.get(s.kind, 0) + 1
	return {"props": props, "marks": marks, "sites": found.sites.size(), "cells": found.cells, "kinds": kinds}

## The cut's sites dressed (plan), nearest first.
static func _cut(cuts: Cuts4, mood: Dictionary, r: Array, props: Array) -> void:
	var rng := RandomNumberGenerator.new()
	var by := {}
	for k in Props4.KINDS:
		var site: String = Props4.KINDS[k].site
		if not by.has(site):
			by[site] = []
		by[site].append(k)
	var ordered := cuts.sites.duplicate()
	ordered.sort_custom(func(a: Sites4.Site, b: Sites4.Site) -> bool: return a.room < b.room if a.room != b.room else a.lot < b.lot)
	var taken := {"crown": [], "face": [], "hang": []}
	var n := {"crown": 0, "face": 0, "hang": 0, "drift": 0}
	var free := func(what: String, at: Vector3) -> bool:
		for t: Vector3 in taken[what]:
			if t.distance_to(at) < CUT_APART[what]:
				return false
		return true
	var lay := func(kind: String, v: int, at: Transform3D, w: float, reach: float, spin := 0.0) -> void:
		var m: Props4.Made = Props4.of(kind)[v]
		var size := maxf(m.wide, maxf(m.deep, m.tall + m.long)) * at.basis.x.length()
		props.append({"kind": kind, "variant": v, "at": at, "w": w, "reach": reach, "far": clampf(size * Props4.KINDS[kind].far, 30.0, 150.0), "spin": spin})
	for s: Sites4.Site in ordered:
		rng.seed = s.lot
		var near := clampf(1.25 - s.room / 34.0, 0.3, 1.0)
		# his way from here, and its w
		var toward := Vector3.ZERO
		var w := 0.0
		var best := INF
		for q in r:
			var d := Vector3(q[0], q[1], q[2]) - s.at
			if d.length() < best:
				best = d.length()
				toward = d
				w = q[3]
		var facing := s.out.dot(Vector3(toward.x, toward.y, 0).normalized()) > -0.25
		# farther things larger: they are read from his walk
		var grow := 1.0 + clampf((s.room - 6.0) / 22.0, 0.0, 1.1)
		if s.kind == "hang":
			if s.room < HUNG_OFF or n.hang >= MOST.hang * mood.cut or rng.randf() > mood.hang * near or not free.call("hang", s.at):
				continue
			for attempt in 4:
				var kind := _pick(mood.kinds, by.hang, rng)
				if kind == "":
					break
				var v := rng.randi() % Props4.of(kind).size()
				var long: float = Props4.of(kind)[v].long
				if s.head < long * 0.55:
					continue
				var scale := clampf(s.head / long, 0.55, 1.2 * minf(grow, 1.35)) * rng.randf_range(0.8, 1.0)
				lay.call(kind, v, Transform3D((Basis(s.up, rng.randf() * TAU) * s.frame()).scaled_local(Vector3.ONE * scale), s.at), s.w, s.reach)
				taken.hang.append(s.at)
				n.hang += 1
				break
			continue
		if n.crown < MOST.crown * mood.cut and rng.randf() < (mood.spill * (1.0 if facing else 0.5) if s.edge else mood.crest) * near and free.call("crown", s.at):
			var kind := _pick(mood.kinds, by.brink + by.crown if s.edge else by.crown, rng)
			if kind != "":
				var b := s.frame() if s.edge else Basis(s.up, rng.randf_range(-0.5, 0.5)) * s.frame()
				if rng.randf() > 0.5:
					b.x = -b.x
				lay.call(kind, rng.randi() % Props4.of(kind).size(), Transform3D(b.scaled_local(Vector3.ONE * rng.randf_range(0.8, 1.2) * (1.0 if kind == "vigil" else grow)), s.at), s.w, s.reach)
				taken.crown.append(s.at)
				n.crown += 1
		if s.edge and facing and s.room >= HUNG_OFF and s.wall >= 1.5 and n.face < MOST.face * mood.cut and rng.randf() < mood.drape * near and free.call("face", s.at):
			for attempt in 3:
				var kind := _pick(mood.kinds, by.face, rng)
				if kind == "":
					break
				var v := rng.randi() % Props4.of(kind).size()
				var long: float = Props4.of(kind)[v].long
				if s.wall - 0.3 < long * 0.6:
					continue
				lay.call(kind, v, Transform3D(s.frame().scaled_local(Vector3.ONE * clampf((s.wall - 0.3) / long, 0.6, 1.25 * minf(grow, 1.3)) * rng.randf_range(0.8, 1.0)), s.at), s.w, s.reach)
				taken.face.append(s.at)
				n.face += 1
				break
		if s.edge and s.head >= Cuts4.OVER and n.drift < MOST.drift * mood.cut and rng.randf() < mood.adrift * near:
			# a trail of the roof's pieces up from where it broke, each on a w of its own beside his
			for k in rng.randi_range(2, 6):
				var size := rng.randf_range(0.12, 0.4) * (2.0 if rng.randf() > 0.9 else 1.0) * grow
				var at := s.at - s.out * rng.randf_range(-0.6, 0.9) + s.along * rng.randf_range(-1.2, 1.2) + s.up * (size + rng.randf_range(0.2, s.head) * rng.randf_range(0.4, 1.0))
				var turn := Basis(Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5).normalized(), rng.randf() * TAU)
				var reach := rng.randf_range(0.7, 1.6)
				var clear := true
				for q in r:
					clear = clear and Vector3(q[0], q[1], q[2]).distance_to(at) >= ADRIFT_OFF
				if not clear:
					continue
				lay.call("shard", rng.randi() % Props4.of("shard").size(), Transform3D(turn.scaled_local(Vector3.ONE * size), at), w + rng.randf_range(-0.75, 0.75) * reach, reach,
					rng.randf_range(0.03, 0.14) * (1.0 if rng.randf() > 0.5 else -1.0))
				n.drift += 1

## The props' material in the room now played: lit as its stone is.
static func stuff() -> ShaderMaterial:
	var stone := ShaderMaterial.new()
	stone.shader = PROP
	var mood := Look4.mood
	var tint: Color = Look4.RENDER_MATERIALS.stone.color
	stone.set_shader_parameter("tint", Look4.shown(tint * mood.stone if mood else tint))
	stone.set_shader_parameter("stone_albedo", Look4.STONE_MAPS.stone_albedo)
	stone.set_shader_parameter("to_pack", Pack4.TO_GODOT.inverse())
	stone.set_shader_parameter("fill_from", Pack4.TO_GODOT * Look4.FILL_FROM.normalized())
	stone.set_shader_parameter("fill_under", Look4.FILL_UNDER)
	stone.set_shader_parameter("soft_from", Pack4.TO_GODOT * ((mood.soft_from if mood else Look4.SOFT_FROM) as Vector3).normalized())
	stone.set_shader_parameter("soft", Look4.shown(mood.soft if mood else Look4.SOFT))
	stone.set_shader_parameter("soft_light", Look4.soft * (mood.soft_k if mood else 1.0))
	for k in Look4.LIT_STORY:
		if Look4.story.has(k):
			stone.set_shader_parameter(k, Look4.story[k])
	return stone

func _init(p: Dictionary = {}) -> void:
	name = "Dress4"
	if not Look4.rendered or p.is_empty():
		return
	var stone := stuff()
	var ink := ShaderMaterial.new()
	ink.shader = MARK
	ink.set_shader_parameter("to_pack", Pack4.TO_GODOT.inverse())
	if Look4.story.has("stain"):
		ink.set_shader_parameter("stain", Look4.story.stain)
	var groups := {}
	var tris := 0
	for i in p.props:
		var m: Props4.Made = Props4.of(i.kind)[i.variant]
		tris += m.tris
		_group(groups, [m.mesh, stone, 0], i)
	for i in p.marks:
		_group(groups, [_quad(i.wall), ink, 1], i)
	for key in groups:
		var items: Array = groups[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = key[0]
		mm.instance_count = items.size()
		var far := 0.0
		for k in items.size():
			var i: Dictionary = items[k]
			mm.set_instance_transform(k, i.at)
			var own := (absi(hash(i.at.origin)) % 9973) / 9973.0 * 0.98
			mm.set_instance_custom_data(k, Color(i.w, i.reach, floorf(i.far) + own, i.get("spin", 0.0) if key[2] == 0 else float(i.kind)))
			far = maxf(far, i.far)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = key[1]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 0.6
		node.visibility_range_end = far + CELL
		add_child(node)
	last = {"sites": p.sites, "cells": p.cells, "props": p.props.size(), "marks": p.marks.size(), "tris": tris + 2 * p.marks.size(), "draws": groups.size(), "ms": p.get("ms", 0.0)}

static func _group(groups: Dictionary, key: Array, i: Dictionary) -> void:
	var c := ((i.at as Transform3D).origin / CELL).floor()
	var k := [key[0], key[1], key[2], Vector3i(c)]
	if not groups.has(k):
		groups[k] = []
	groups[k].append(i)

static var _quads := {}

## A mark's quad: on a wall (x across, z up from its foot; UV.y 0 at its top) or on the floor (x, y about its middle).
static func _quad(wall: bool) -> ArrayMesh:
	if not _quads.has(wall):
		var a := Vector3(-0.5, 0, 0) if wall else Vector3(-0.5, -0.5, 0)
		var b := Vector3(0.5, 0, 0) if wall else Vector3(0.5, -0.5, 0)
		var c := Vector3(0.5, 0, 1) if wall else Vector3(0.5, 0.5, 0)
		var d := Vector3(-0.5, 0, 1) if wall else Vector3(-0.5, 0.5, 0)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([a, b, c, a, c, d])
		arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)])
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_quads[wall] = m
	return _quads[wall]
