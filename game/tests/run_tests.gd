extends SceneTree
## Headless test runner.
## godot --headless --path game --script res://tests/run_tests.gd [-- --only=substring]

const DIRS := ["res://tests/unit", "res://tests/integration"]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var catcher = load("res://tests/error_catcher.gd").new()
	OS.add_logger(catcher)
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
