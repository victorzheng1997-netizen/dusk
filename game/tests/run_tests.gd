extends SceneTree
## Headless test runner.
## tools/test.sh runs several of these at once, each on its own share
## (--shard=i/n, dealt out by the times in --dealt).

const DIRS := ["res://tests/unit", "res://tests/integration"]
## Long bot playthroughs, only with --playthrough (tools/playthrough.sh).
const PLAYTHROUGH := "res://tests/playthrough"

var dirs: Array = DIRS.duplicate()
## What was there before the first test.
var _nodes: Array
var _files: Array
var _was := {}
var _story: Dictionary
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
	root.get_node("Game").read.path = "user://test_run_read.dat"
	var only := ""
	var shard := PackedStringArray(["0", "1"])
	var times := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
		elif a.begins_with("--shard="):
			shard = a.substr(8).split("/")
		elif a == "--playthrough":
			dirs = [PLAYTHROUGH]
		elif a.begins_with("--dealt=") and FileAccess.file_exists(a.substr(8)):
			times = JSON.parse_string(FileAccess.get_file_as_string(a.substr(8)))
	var mine := _share(only, times, int(shard[0]), int(shard[1]))
	# Menus ignore input on the frame they open, and frame 0 looks like one.
	for i in 3:
		await process_frame
	_nodes = root.get_children()
	_files = _saves()
	for key in ["save_path", "slots", "recap_due"]:
		_was[key] = root.get_node("Game").get(key)
	_story = root.get_node("Game").story.duplicate()
	var passed := 0
	var failed := 0
	for dir in dirs:
		for file in _test_files(dir):
			if not mine.has(file):
				continue
			var script: GDScript = load(dir + "/" + file)
			if script == null or not script.can_instantiate():
				T.failures.append("%s: failed to load (parse error?)" % file)
				failed += mine[file].size()
				continue
			for m in mine[file]:
				var name := "%s.%s" % [file.get_basename(), m]
				_start_fresh()
				var inst = script.new()
				if inst is Node:
					root.add_child(inst)
				T.current = name
				var before := T.failures.size()
				catcher.take()
				T.errors_allowed = false
				T.checks = 0
				print("START ", name)
				var began := Time.get_ticks_msec()
				await inst.call(m)
				print("TIME %d %s" % [Time.get_ticks_msec() - began, name])
				if T.checks == 0:
					T.failures.append("%s: checks nothing" % name)
				# Let calls that were still running finish before closing anything.
				await process_frame
				_clear_away()
				# Scenes close on the next frame, and can fail as they do. A key
				# pressed now also counts as just pressed until the frame is over.
				await process_frame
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
	quit(0 if T.failures.is_empty() else 1)


## Each run deals the tests out differently, so what one leaves behind would
## trip a different test each time: a menu still "open", an option, a held key.
func _start_fresh() -> void:
	paused = false
	Engine.time_scale = 1.0
	var game := root.get_node("Game")
	game.busy = false
	game.options = Options.new()
	var controls := root.get_node("Controls")
	controls.listener = Callable()
	controls.device = controls.KEYS
	controls.use_buttons()


## Closes whatever the test opened, deletes its saves and puts Game back, so no
## test has to do that itself.
func _clear_away() -> void:
	if current_scene:
		current_scene.free()
	for node in root.get_children():
		if node not in _nodes:
			node.free()
	var game := root.get_node("Game")
	for key in _was:
		game.set(key, _was[key])
	# A copy, because some tests swap one scene of it for their own.
	game.story = _story.duplicate()
	game.new_game()
	for path in _saves():
		if path not in _files:
			DirAccess.remove_absolute(path)


func _saves() -> Array:
	var out := []
	for dir in Array(DirAccess.get_directories_at("user://")).filter(func(d): return d.ends_with("_chapters")) + [""]:
		for file in DirAccess.get_files_at("user://" + dir):
			out.append("user://".path_join(dir).path_join(file))
	return out


## This copy's tests, by file. Every copy works out the same deal: longest
## first, each to whoever has the least to do. A script that won't load counts
## as one test, so it can't go missing.
func _share(only: String, times: Dictionary, me: int, copies: int) -> Dictionary:
	var all := []
	for dir in dirs:
		for file in _test_files(dir):
			var names := []
			for line in FileAccess.get_file_as_string(dir + "/" + file).split("\n"):
				if line.begins_with("func test_"):
					names.append(line.trim_prefix("func ").get_slice("(", 0))
			for m in names:
				var name := "%s.%s" % [file.get_basename(), m]
				if only == "" or name.contains(only):
					all.append([float(times.get(name, 50.0)), file, m])
	print("FOUND %d" % all.size())
	var order := range(all.size())
	order.sort_custom(func(a, b): return all[a][0] > all[b][0] if all[a][0] != all[b][0] else a < b)
	var load_so_far := []
	load_so_far.resize(copies)
	load_so_far.fill(0.0)
	var dealt := []
	for i in order:
		var least: int = load_so_far.find(load_so_far.min())
		load_so_far[least] += all[i][0] + 2.0
		if least == me:
			dealt.append(i)
	# Back in file order, as they were written to run.
	dealt.sort()
	var mine := {}
	for i in dealt:
		mine.get_or_add(all[i][1], []).append(all[i][2])
	return mine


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
