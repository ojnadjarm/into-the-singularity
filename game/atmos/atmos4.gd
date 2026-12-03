class_name Atmos4
extends Node
## T2290: the resolver: zones added and dropped by owner, the mood at a 4D point, and each frame (tick) the mood at his
## eye handed to the sinks when it changed, Field4 kept. Knows no room.

var sinks: Array[AtmosSink] = []
var _zones := {}
var _now: Mood

## The zones of owner from now on (with the ones it had).
func add(zones: Array[Zone4], owner: Variant) -> void:
	var have: Array = _zones.get(owner, [])
	have.append_array(zones)
	_zones[owner] = have
	_now = null

## Owner's zones gone.
func drop(owner: Variant) -> void:
	_zones.erase(owner)
	_now = null

## Every zone's share at p, summing to 1 (all 0 where none reaches): a higher priority's taken first, the rest left to
## the lower ones.
func shares(p: Vector4) -> Dictionary:
	var by := {}
	for zs in _zones.values():
		for z: Zone4 in zs:
			var wt := z.weight(p)
			if wt > 0.0:
				by[z] = wt
	var out := {}
	var left := 1.0
	var ranks := by.keys().map(func(z: Zone4) -> int: return z.priority)
	ranks.sort()
	ranks.reverse()
	var done := {}
	for r in ranks:
		if done.has(r) or left <= 0.0:
			continue
		done[r] = true
		var g := 0.0
		for z: Zone4 in by:
			if z.priority == r:
				g += by[z]
		var take := minf(g, 1.0) * left
		for z: Zone4 in by:
			if z.priority == r:
				out[z] = by[z] / g * take
		left -= take
	var sum := 0.0
	for z in out:
		sum += out[z]
	for z in out:
		out[z] /= sum
	return out

## The mood at p; null where no zone reaches.
func at(p: Vector4) -> Mood:
	var s := shares(p)
	if s.is_empty():
		return null
	var moods: Array[Mood] = []
	var weights := PackedFloat32Array()
	for z: Zone4 in s:
		moods.append(z.mood)
		weights.append(s[z])
	return moods[0] if moods.size() == 1 else Mood.mix(moods, weights)

## A frame at eye: Field4 and the fall kept; the sinks given the mood there when it changed (none where no zone reaches: the last holds).
func tick(eye: Vector4, dt: float) -> void:
	Field4.tick(Loft4.w, dt)
	Fall4.tick(Loft4.w)
	var m := at(eye)
	if m == null or m.same(_now):
		return
	_now = m
	for s in sinks:
		s.apply(m, dt)
