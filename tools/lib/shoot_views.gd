extends SceneTree
## Photographs the benchmark's views (BenchRunner) at 1080p for
## tools/compare_shots.sh. Everything random is held still and particles are
## hidden, so two runs of the same version look the same.
##   --suite=, --only=, --graphics=   as in tools/bench.sh
##   --out=folder   --part=0 --parts=4   every fourth view, from the first

const SETTLE := 50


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
	seed(12345)
	root.add_child(bench)
	bench.set_process(false)
	# Small windows, side by side: macOS slows down one that is covered.
	DisplayServer.window_set_size(Vector2i(480, 270))
	for i in range(int(args["--part"]), bench._active.size(), int(args["--parts"])):
		bench._station_i = i - 1
		bench._view_key = ""  # A fresh map, so no view depends on the last.
		seed(12345)
		bench._next_station()
		_still(bench._sv)
		for f in SETTLE:
			await process_frame
			if bench._walking and bench._rook:
				bench._rook.input_override = Vector2(1, 0)
			bench._sync_cameras()
			_still(bench._sv)
		await RenderingServer.frame_post_draw
		bench._sv.get_texture().get_image().save_png("%s/%s.png" % [args["--out"], bench._active[i].name])
	bench._clear_view()
	quit(0)


func _still(n: Node) -> void:
	if n is GPUParticles3D or n is CPUParticles3D:
		n.visible = false
	elif n is FlickerLight:
		n.flicker = 0.0
		n.light_energy = n.base_energy
	for c in n.get_children():
		_still(c)
