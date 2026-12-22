extends SceneTree
## Times the benchmark's views (BenchRunner) for tools/bench_ab.sh. Each is
## drawn ten times a frame, so the GPU stays at full speed.
##   --suite=, --only=, --graphics=   as in tools/bench.sh
##   --views=a,b                      exactly these
##   --list                           only print their names

const COPIES := 10
const SETTLE := 25
const TIMED := 50


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var bench = load("res://bench/bench_runner.gd").new()
	bench.suite = args.get("--suite", "all")
	bench.only_filter = args.get("--only", "")
	bench.graphics = args.get("--graphics", "high")
	bench.quit_when_done = false
	root.add_child(bench)
	bench.set_process(false)
	var names: Array = bench._active.map(func(s): return s.name)
	if args.has("--list"):
		print("VIEWS ", ",".join(names))
		quit(0)
		return
	for view in args["--views"].split(","):
		bench._station_i = names.find(view) - 1
		bench._set_copies(1)
		bench._next_station()
		bench._set_copies(COPIES)
		var gpu := []
		var cpu := []
		for i in SETTLE + TIMED:
			await process_frame
			bench._sync_cameras()
			if i >= SETTLE:
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(bench._vp))
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(bench._vp))
		print("VIEW %s %.4f %.4f" % [view, BenchStats.summarize(gpu).p50, BenchStats.summarize(cpu).p50])
	quit(0)
