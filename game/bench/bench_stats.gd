class_name BenchStats
extends RefCounted
## Numbers for the benchmark: percentiles, regressions, headroom.

const BUDGET_MS := 1000.0 / 60.0


static func summarize(values: Array) -> Dictionary:
	if values.is_empty():
		return {"p50": 0.0, "p95": 0.0, "p99": 0.0, "mean": 0.0, "max": 0.0}
	var s := values.duplicate()
	s.sort()
	var total := 0.0
	for v in s:
		total += float(v)
	return {
		"p50": _pct(s, 0.5),
		"p95": _pct(s, 0.95),
		"p99": _pct(s, 0.99),
		"mean": total / float(s.size()),
		"max": float(s[-1]),
	}


static func _pct(sorted: Array, p: float) -> float:
	var i := mini(int(floor(p * (sorted.size() - 1) + 0.5)), sorted.size() - 1)
	return float(sorted[i])


## Worse than the baseline by more than 10% and by more than 0.2 ms; the
## floor keeps tiny timings from flagging on noise.
static func regressed(now_ms: float, base_ms: float) -> bool:
	return base_ms > 0.0 and now_ms > base_ms * 1.1 and now_ms - base_ms > 0.2


## How many times over the 60 fps frame budget fits.
static func headroom(ms: float) -> float:
	return BUDGET_MS / ms if ms > 0.0 else INF
