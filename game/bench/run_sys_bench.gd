extends SceneTree
## Headless runner for SysBench. Invoked by tools/bench_sys.sh.
## Args:
##   --only=maps,physics,battle,story,save_case
##   --iters=<scale>   1.0 default; lower for quick checks
##   --json=<path>     write structured JSON report
##   --baseline=<path> compare against saved CPU metrics
##   --save=<path>     save/merge CPU metrics baseline for this machine


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	var catcher = load("res://tests/error_catcher.gd").new()
	OS.add_logger(catcher)
	var game := root.get_node("Game")
	game.save_path = "user://sysbench_guard_save.json"
	game.options = Options.new()
	var sys_bench = load("res://bench/sys_bench.gd")
	var selected: Array[String] = []
	var json_path := ""
	var baseline_path := ""
	var save_path := ""
	var scale := 1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			for part in a.trim_prefix("--only=").split(",", false):
				var s := part.strip_edges()
				if not sys_bench.SUITES.has(s):
					print("SYSBENCH result: INVALID: unknown suite '%s'" % s)
					quit(2)
					return
				selected.append(s)
		elif a.begins_with("--json="):
			json_path = a.trim_prefix("--json=")
		elif a.begins_with("--baseline="):
			baseline_path = a.trim_prefix("--baseline=")
		elif a.begins_with("--save="):
			save_path = a.trim_prefix("--save=")
		elif a.begins_with("--scale="):
			scale = clampf(float(a.trim_prefix("--scale=")), 0.1, 10.0)
	var bench = sys_bench.new()
	if not is_equal_approx(scale, 1.0):
		bench.map_iters = maxi(1, int(roundf(bench.map_iters * scale)))
		bench.physics_ticks = maxi(20, int(roundf(bench.physics_ticks * scale)))
		bench.battle_runs = maxi(10, int(roundf(bench.battle_runs * scale)))
		bench.story_iters = maxi(5, int(roundf(bench.story_iters * scale)))
		bench.save_iters = maxi(10, int(roundf(bench.save_iters * scale)))
		bench.case_iters = maxi(10, int(roundf(bench.case_iters * scale)))
	var cpu := OS.get_processor_name()
	var baseline := {}
	if baseline_path != "" and FileAccess.file_exists(baseline_path):
		var all = _load_json(baseline_path)
		if all == null:
			print("SYSBENCH result: INVALID: unreadable baseline " + baseline_path)
			quit(2)
			return
		baseline = all.get(cpu, {})
	catcher.take()
	var data: Dictionary = await bench.run(self, selected)
	var errs: Array = catcher.take()
	var lines: PackedStringArray = sys_bench.format_report(data, baseline)
	var slow: Array[String] = sys_bench.check_regressions(data.metrics, baseline) if not baseline.is_empty() else ([] as Array[String])
	var problems: Array[String] = []
	for e in errs:
		problems.append("engine error: " + str(e))
	if save_path != "" and problems.is_empty():
		var serr := _save_baseline(save_path, cpu, data.metrics)
		if serr == OK:
			lines.append("SYSBENCH note: baseline saved: " + save_path)
		else:
			problems.append("baseline not saved: " + error_string(serr))
	var code := 0
	var result := "SYSBENCH result: PASS"
	if not problems.is_empty():
		code = 2
		result = "SYSBENCH result: INVALID: " + "; ".join(problems)
	elif not slow.is_empty() and save_path == "":
		code = 1
		result = "SYSBENCH result: SLOW: " + "; ".join(slow)
	lines.append(result)
	data["result"] = result
	data["exit_code"] = code
	if json_path != "":
		var f := FileAccess.open(json_path, FileAccess.WRITE)
		if f == null:
			lines.append("SYSBENCH note: json not written: " + error_string(FileAccess.get_open_error()))
		else:
			f.store_string(JSON.stringify(data, "\t") + "\n")
			f.close()
	print("\n".join(lines))
	for i in 5:
		OS.delay_msec(10)
		await process_frame
	if FileAccess.file_exists(game.save_path):
		DirAccess.remove_absolute(game.save_path)
	quit(code)


func _load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else null


func _save_baseline(path: String, cpu: String, metrics: Dictionary) -> Error:
	var all := {}
	if FileAccess.file_exists(path):
		var old = _load_json(path)
		if old == null:
			return ERR_PARSE_ERROR
		all = old
	var mine: Dictionary = all.get(cpu, {})
	mine.merge(metrics, true)
	all[cpu] = mine
	var tmp := path + ".tmp"
	var out := FileAccess.open(tmp, FileAccess.WRITE)
	if out == null:
		return FileAccess.get_open_error()
	var ok := out.store_string(JSON.stringify(all, "\t") + "\n")
	out.close()
	var err := DirAccess.rename_absolute(tmp, path) if ok else ERR_FILE_CANT_WRITE
	if err != OK:
		DirAccess.remove_absolute(tmp)
	return err
