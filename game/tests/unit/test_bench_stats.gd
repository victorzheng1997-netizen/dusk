extends RefCounted


func test_percentiles():
	var s := BenchStats.summarize([4.0, 1.0, 3.0, 2.0, 10.0])
	T.eq(s.p50, 3.0)
	T.eq(s.max, 10.0)
	T.ok(is_equal_approx(s.mean, 4.0), "mean %.2f" % s.mean)
	T.ok(s.p95 >= 4.0 and s.p95 <= 10.0, "p95 %.1f" % s.p95)
	T.ok(s.p99 >= s.p95 and s.p99 <= 10.0, "p99 %.1f" % s.p99)


func test_empty_is_zero():
	var s := BenchStats.summarize([])
	T.eq(s.p50, 0.0)
	T.eq(s.p95, 0.0)
	T.eq(s.p99, 0.0)
	T.eq(s.mean, 0.0)
	T.eq(s.max, 0.0)


func test_regression_needs_ten_percent_and_a_fifth_of_a_ms():
	T.ok(BenchStats.regressed(2.5, 2.0), "25% and 0.5 ms worse")
	T.ok(not BenchStats.regressed(2.15, 2.0), "within 10%")
	T.ok(not BenchStats.regressed(0.6, 0.5), "20% but only 0.1 ms")
	T.ok(not BenchStats.regressed(1.0, 0.0), "no baseline")


func test_headroom_against_60fps():
	T.ok(is_equal_approx(BenchStats.headroom(1000.0 / 60.0 / 2.0), 2.0))


func test_sys_bench_regression_threshold():
	var slow := SysBench.check_regressions(
		{"fast": 1.0, "noisy_tiny": 0.15, "slower": 3.0},
		{"fast": 0.9, "noisy_tiny": 0.10, "slower": 2.0})
	T.eq(slow.size(), 1)
	T.ok(slow[0].begins_with("slower"), slow[0])


func test_low_fps_uses_slowest_frames():
	var frames := []
	frames.resize(198)
	frames.fill(4.0)
	frames.append_array([30.0, 10.0])
	T.eq(BenchStats.low_fps(frames), 50.0)
	T.eq(BenchStats.low_fps([]), 0.0)
