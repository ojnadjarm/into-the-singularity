extends RefCounted
## CPU cost in quiet-laptop microseconds: the least of a few rounds, each scaled by a yardstick loop timed beside it.

## The yardstick's wall time on the quiet laptop (load under 1, P-core), us.
const QUIET := 320.0

## Wall time of a fixed GDScript loop (vector math, array reads), us: it slows as the code under test does (E-core, clock).
static func yardstick() -> int:
	var t := Time.get_ticks_usec()
	var v := Vector4(1, 2, 3, 4)
	var a := []
	var s := 0.0
	for k in 4000:
		v = v * 0.999 + Vector4(0.1, 0.0, 0.2, 0.0)
		a.append(v.x)
		s += v.dot(Vector4(a[k], 1.0, 0.5, 2.0))
	return Time.get_ticks_usec() - t

## The least over rounds of f's us (f returns its own measure), scaled down by QUIET over the faster yardstick beside it.
static func least(f: Callable, rounds := 5) -> float:
	var best := INF
	for r in rounds:
		var q0 := yardstick()
		var us: float = f.call()
		var q := mini(q0, yardstick())
		best = minf(best, us * minf(1.0, QUIET / q))
	return best
