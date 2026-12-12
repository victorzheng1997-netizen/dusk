extends SceneTree
## Headless test runner.
## tools/test.sh [--only=substring]  (fast: --fixed-fps 60 + uncapped frames)

const DIRS := ["res://tests/unit", "res://tests/integration"]
const SAVE := "user://test_run_save.json"


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	# Physics tests wait on ticks; run them as fast as the CPU allows instead
	# of in real time (pairs with --fixed-fps 60 on the command line).
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	var catcher = load("res://tests/error_catcher.gd").new()
	OS.add_logger(catcher)
	# A test that forgets its own save path must not reach the player's save.
	root.get_node("Game").save_path = SAVE
	root.get_node("Game").options = Options.new()
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	var passed := 0
	var failed := 0
	for dir in DIRS:
		for file in _test_files(dir):
			var script: GDScript = load(dir + "/" + file)
			if script == null or not script.can_instantiate():
				T.failures.append("%s: failed to load (parse error?)" % file)
				failed += 1
				continue
			var methods := []
			for m in script.get_script_method_list():
				if m.name.begins_with("test_") and not methods.has(m.name):
					methods.append(m.name)
			for m in methods:
				var name := "%s.%s" % [file.get_basename(), m]
				if only != "" and not name.contains(only):
					continue
				var inst = script.new()
				if inst is Node:
					root.add_child(inst)
				T.current = name
				var before := T.failures.size()
				catcher.take()
				T.errors_allowed = false
				await inst.call(m)
				if inst is Node:
					inst.queue_free()
				for e in catcher.take():
					if not T.errors_allowed:
						T.failures.append("%s: engine error: %s" % [name, e])
				if T.failures.size() == before:
					passed += 1
				else:
					failed += 1
	# Fixed-fps tests can finish before the audio thread processes the last
	# stop requests. Let it drain while the main thread releases playbacks.
	for i in 10:
		OS.delay_msec(10)
		await process_frame
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	for f in T.failures:
		print("FAIL ", f)
	print("PASS %d / FAIL %d" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _test_files(dir: String) -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.begins_with("test_") and f.ends_with(".gd"):
			out.append(f)
	out.sort()
	return out
