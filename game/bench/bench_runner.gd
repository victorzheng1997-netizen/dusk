class_name BenchRunner
extends Node
## In-game benchmark. Run any build with:  Dusk -- --bench  (or --bench=full)
## Developers: tools/bench.sh, which also runs the exported app in isolation.
## It puts Rook at fixed viewpoints, visits each once to compile pipelines,
## then makes two timed passes with vsync off:
##   game: the view drawn once a frame, as the game runs. Timed from the
##     clock, so macOS pacing the window shows up here too.
##   load: the view drawn many times a frame and timed per copy, which keeps
##     the screen's refresh out. CPU and GPU render times come from this one.
## Writes a report to user://bench/ and prints lines starting BENCH, ending in
## "BENCH result: PASS", "SLOW" or "INVALID".
##
## Extra args: --bench-baseline=<file.json> compares GPU times with a saved
## run; --bench-save=<file.json> merges this run into that file;
## --bench-graphics=high|balanced|low picks the preset (default high, never
## the player's own option).
##
## Exit codes: 0 pass, 1 over the 60 fps budget or slower than the baseline,
## 2 the run is not usable (bad arguments, missing timings, failed write).

## Group by map to keep scene changes out of the timed samples.
const STATIONS := {
	"quay": ["harbour", Vector3(0, 0, 1)],
	"pier_end": ["harbour", Vector3(4, -0.05, 13.2)],
	"inn": ["harbour", Vector3(-9, 0, -2.6)],
	"boat": ["harbour", Vector3(14, 0, 0.5)],
	"stairs": ["harbour", Vector3(0, 2, -10.6)],
	"hilltop": ["harbour", Vector3(0, 4, -18.5)],
	"willow": ["marsh", Vector3(-0.9, 0, -4)],
	"gate": ["marsh", Vector3(13.6, 0, 2)],
	"works": ["cannery", Vector3(-3,0,1)],
	"office": ["office", Vector3(0,0,1)],
}
## Render sizes per mode. Vector2i.ZERO means this screen's native size.
const MODES := {
	"quick": [Vector2i(1920, 1080)],
	"full": [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i.ZERO],
}

var mode := "quick"
var graphics := "high"
var quit_when_done := true
var warmup_frames := 60  # per view, untimed: first frames compile pipelines
var settle_frames := 8  # after moving the camera
var resize_settle_frames := 20  # after a size change
var frames_per_station := 180
var baseline_path := ""
var save_path := ""

var done := false
var rows: Array = []
var report_path := ""

## Copies of the view drawn per frame, so each frame carries about
## TARGET_FRAME_MS of work. Drawn once, a view takes ~2 ms and the loop
## runs at 500 fps: the display then holds frames back to its refresh and
## the GPU idles between frames at a lower clock, and both showed up as
## noise. With ~25 ms of work a frame neither happens. Per-view cost =
## frame / copies.
const TARGET_FRAME_MS := 25.0
const MAX_COPIES := 32
var copies := 1
var _extra: Array[SubViewport] = []
var _cam: Camera3D
var _sv: SubViewport
var _scenes := {}
var _map: Harbour
var _rook: Walker
var _wick: Walker
var _rig: CameraRig
var _vp: RID
var _res_i := 0
var _station_i := -1
var _pass := "warmup"  # warmup, game, load
var _phase := "settle"  # settle, measure
var _resized := false
var _game := {}  # station -> game pass timings at this size
var _baseline := {}  # this adapter's saved GPU times
var _count := 0
var _wait := 0
var _gpu: Array = []
var _cpu: Array = []
var _frame: Array = []
var _last_us := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bench="):
			mode = a.trim_prefix("--bench=")
		elif a.begins_with("--bench-baseline="):
			baseline_path = a.trim_prefix("--bench-baseline=")
		elif a.begins_with("--bench-save="):
			save_path = a.trim_prefix("--bench-save=")
		elif a.begins_with("--bench-graphics="):
			graphics = a.trim_prefix("--bench-graphics=")
	for station in STATIONS.values():
		var id: String = station[0]
		if not _scenes.has(id):
			_scenes[id] = load(Game.map_path(id))
			if _scenes[id] == null:
				_abort("cannot load " + id)
				return
	var why := _check_args()
	if why != "":
		_abort(why)
		return
	if DisplayServer.get_name() != "headless":
		# Same small window whatever the player's window option says.
		get_window().mode = Window.MODE_WINDOWED
		get_window().size = Vector2i(960, 540)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	# The scene renders off-screen at the size under test. The window only
	# shows a small preview, so the compositor and the screen's size stay
	# out of the numbers and any resolution can be tested on any Mac.
	_sv = SubViewport.new()
	_sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_sv)
	_vp = _sv.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	Game.options.graphics = graphics  # in memory only, never saved
	var layer := CanvasLayer.new()
	add_child(layer)
	var preview := TextureRect.new()
	preview.texture = _sv.get_texture()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(preview)
	_apply_resolution(MODES[mode][0])
	_begin_pass("warmup")


## Loads this Mac's baseline. Returns what is wrong, or "".
func _check_args() -> String:
	if not MODES.has(mode):
		return "unknown mode '%s'" % mode
	if not Options.GRAPHICS.has(graphics):
		return "unknown graphics preset '%s'" % graphics
	if save_path != "" and graphics != "high":
		return "baselines are for the high preset only"
	if save_path != "" and FileAccess.file_exists(save_path) and _load_json(save_path) == null:
		return "won't overwrite unreadable baseline " + save_path
	# A first save has no baseline to compare with yet.
	if baseline_path != "" and (save_path == "" or FileAccess.file_exists(baseline_path)):
		var all = _load_json(baseline_path)
		if all == null:
			return "can't read baseline " + baseline_path
		_baseline = all.get(RenderingServer.get_video_adapter_name(), {})
	return ""


func _process(_delta: float) -> void:
	if done:
		return
	var now := Time.get_ticks_usec()
	_sync_cameras()
	if _phase == "measure":
		_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(_vp))
		_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(_vp))
		_frame.append((now - _last_us) / 1000.0 / copies)
	_last_us = now
	_count += 1
	if _count < _wait:
		return
	_count = 0
	if _phase == "measure":
		_record()
		_next_station()
	elif _pass == "warmup":
		_next_station()
	else:
		_phase = "measure"
		_wait = frames_per_station
		_gpu.clear()
		_cpu.clear()
		_frame.clear()


func _begin_pass(p: String) -> void:
	_pass = p
	_station_i = -1
	_next_station()


func _next_pass() -> void:
	match _pass:
		"warmup":
			_begin_pass("game")
		"game":
			# Copies from the costliest view, so no frame runs far past target.
			var per_view := 0.0
			for g in _game.values():
				per_view = maxf(per_view, g.cost)
			_set_copies(clampi(ceili(TARGET_FRAME_MS / maxf(per_view, 0.01)), 1, MAX_COPIES))
			_begin_pass("load")
		"load":
			_res_i += 1
			if _res_i >= MODES[mode].size():
				_finish()
				return
			_game.clear()
			_apply_resolution(MODES[mode][_res_i])
			_resized = true
			_begin_pass("game")


func _load_view(id: String) -> void:
	if _map:
		_map.free()
	_map = _scenes[id].instantiate()
	_map.run_dialogue = false
	_sv.add_child(_map)
	_rook = _map.get_node("Rook")
	_rook.player_controlled = false
	_wick = _map.get_node("Wick")
	_rig = _map.get_node("CameraRig")
	_cam = _rig.get_node("Camera")
	_resized = true  # allow scene setup to settle before taking samples


func _next_station() -> void:
	_station_i += 1
	if _station_i >= STATIONS.size():
		_next_pass()
		return
	var view: Array = STATIONS.values()[_station_i]
	if not _map or _map.map_id != view[0]:
		_load_view(view[0])
	var p: Vector3 = view[1]
	for w in [_rook, _wick]:
		w.velocity = Vector3.ZERO
		w.global_position = p + (Vector3(-1, 0, 0) if w == _wick else Vector3.ZERO)
		w.reset_physics_interpolation()
	(_wick as Follower)._trail.clear()
	_rig.global_position = _rig._goal()
	_rig.reset_physics_interpolation()
	_phase = "settle"
	_wait = settle_frames
	if _pass == "warmup":
		_wait = warmup_frames
	elif _resized:
		_wait = resize_settle_frames
	_resized = false


func _apply_resolution(r: Vector2i) -> void:
	if r == Vector2i.ZERO:
		r = DisplayServer.screen_get_size()
	_sv.size = r
	for v in _extra:
		v.size = r
	_set_copies(1)


func _set_copies(n: int) -> void:
	copies = n
	while _extra.size() < n - 1:
		var v := SubViewport.new()
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		v.size = _sv.size
		var c := Camera3D.new()
		v.add_child(c)
		add_child(v)
		_extra.append(v)
	while _extra.size() > n - 1:
		_extra.pop_back().free()
	_sync_cameras()


## Extra views share the world and copy the game camera exactly.
func _sync_cameras() -> void:
	for v in _extra:
		var c: Camera3D = v.get_child(0)
		c.global_transform = _cam.global_transform
		c.fov = _cam.fov
		c.attributes = _cam.attributes
		c.current = true


func _record() -> void:
	var station: String = STATIONS.keys()[_station_i]
	var frame := BenchStats.summarize(_frame)
	var gpu := BenchStats.summarize(_gpu)
	if _pass == "game":
		# The clock can be held back to the screen's refresh; the GPU timer,
		# where there is one, is not. The smaller is nearer the true cost.
		_game[station] = {
			"frame": frame,
			"missed": _frame.filter(func(ms): return ms > BenchStats.BUDGET_MS).size(),
			"cost": minf(frame.p50, gpu.p50) if gpu.p50 > 0.0 else frame.p50,
		}
		return
	rows.append({
		"res": "%dx%d" % [_sv.size.x, _sv.size.y],
		"station": station,
		"game": _game[station].frame,
		"missed": _game[station].missed,
		"frames": _frame.size(),
		"frame": frame,
		"cpu": BenchStats.summarize(_cpu),
		"gpu": gpu,
		"copies": copies,
	})


func _finish() -> void:
	done = true
	var adapter := RenderingServer.get_video_adapter_name()
	var has_gpu := rows.any(func(r): return r.gpu.max > 0.0)
	var compare := has_gpu and graphics == "high" and not _baseline.is_empty()
	var slow: Array[String] = []
	var problems: Array[String] = []
	var notes: Array[String] = []
	var lines: Array[String] = []
	lines.append("BENCH %s, %s, Godot %s %s, %s, mode %s, graphics %s" % [
		adapter, OS.get_name(), Engine.get_version_info().string,
		"debug" if OS.is_debug_build() else "release",
		RenderingServer.get_current_rendering_driver_name(), mode, graphics])
	lines.append("BENCH All times in ms, vsync off; the 60 fps budget is %.1f." % BenchStats.BUDGET_MS)
	lines.append("BENCH game: whole frames, view drawn once (macOS may pace these). load: per copy, drawn x times a frame.")
	lines.append("BENCH %-10s %-9s | %8s %6s %6s %5s | %8s %6s %6s %3s | gpu vs baseline" % ["render", "view", "game p50", "p95", "max", ">16.7", "load p95", "cpu95", "gpu95", "x"])
	var worst := {}
	var save := {}
	var unmatched := 0
	for r in rows:
		var key := "%s/%s" % [r.res, r.station]
		var gpu: float = r.gpu.p95
		if r.frame.p50 <= 0.0 or (has_gpu and r.gpu.p50 <= 0.0):
			problems.append("no usable timings for " + key)
		var vs := "-"
		if compare:
			var b := float(_baseline.get(key, 0.0))
			if b > 0.0:
				vs = "%+.0f%%" % ((gpu - b) / b * 100.0)
				if BenchStats.regressed(gpu, b):
					vs += " SLOWER"
					# A run being saved is the new baseline, so only show it.
					if save_path == "":
						slow.append(key + " slower than baseline")
			else:
				unmatched += 1
		lines.append("BENCH %-10s %-9s | %8.2f %6.2f %6.1f %5d | %8.2f %6.2f %6s %3d | %s" % [
			r.res, r.station, r.game.p50, r.game.p95, r.game.max, r.missed,
			r.frame.p95, r.cpu.p95, "%.2f" % gpu if has_gpu else "-", r.copies, vs])
		# CPU and GPU overlap, so the slower of the two sets the frame rate.
		var cost := maxf(gpu, r.cpu.p95) if has_gpu else float(r.frame.p95)
		worst[r.res] = maxf(cost, worst.get(r.res, 0.0))
		save[key] = gpu
	for res in worst:
		var h := BenchStats.headroom(worst[res])
		lines.append("BENCH %s: slowest view %.2f ms p95, %.1fx headroom for 60 fps -> %s" % [res, worst[res], h, "OK" if h >= 1.0 else "TOO SLOW"])
		if h < 1.0:
			slow.append(res + " over the 60 fps budget")
	if not has_gpu:
		notes.append("no GPU timers on this driver, so headroom uses the frame clock (run with --rendering-driver vulkan)")
		if baseline_path != "" or save_path != "":
			problems.append("baselines need GPU timers")
	elif graphics != "high":
		notes.append("baseline not checked: it is for the high preset")
	elif baseline_path != "" and _baseline.is_empty():
		notes.append("no baseline for %s, so slowdowns were not checked" % adapter)
	if unmatched > 0:
		notes.append("%d view(s) have no baseline, so slowdowns there were not checked" % unmatched)
	if DisplayServer.get_name() != "headless" and DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED:
		notes.append("vsync could not be turned off; game times follow the screen")
	if save_path != "" and problems.is_empty():
		var err := _save_baseline(adapter, save)
		if err == OK:
			notes.append("baseline saved: " + save_path)
		else:
			problems.append("baseline not saved: " + error_string(err))
	for n in notes:
		lines.append("BENCH note: " + n)
	report_path = "user://bench/bench-%s.txt" % Time.get_datetime_string_from_system().replace(":", "-")
	DirAccess.make_dir_recursive_absolute("user://bench")
	var f := FileAccess.open(report_path, FileAccess.WRITE)
	if f == null:
		problems.append("report not written: " + error_string(FileAccess.get_open_error()))
	var code := 0
	var result := "BENCH result: PASS"
	if not problems.is_empty():
		code = 2
		result = "BENCH result: INVALID: " + "; ".join(problems + slow)
	elif not slow.is_empty():
		code = 1
		result = "BENCH result: SLOW: " + "; ".join(slow)
	lines.append(result)
	if f:
		f.store_string("\n".join(lines) + "\n")
		f.close()
		print("BENCH report: ", ProjectSettings.globalize_path(report_path))
	print("\n".join(lines))
	if quit_when_done:
		get_tree().quit(code)


func _abort(why: String) -> void:
	done = true
	print("BENCH result: INVALID: " + why)
	if quit_when_done:
		get_tree().quit(2)


## Merges into the file, keeping other Macs and other modes. Written beside it
## and renamed, so a failed write can't lose the old baseline.
func _save_baseline(adapter: String, timings: Dictionary) -> Error:
	var all := {}
	if FileAccess.file_exists(save_path):
		var old = _load_json(save_path)
		if old == null:
			return ERR_PARSE_ERROR
		all = old
	var mine: Dictionary = all.get(adapter, {})
	mine.merge(timings, true)
	all[adapter] = mine
	var tmp := save_path + ".tmp"
	var out := FileAccess.open(tmp, FileAccess.WRITE)
	if out == null:
		return FileAccess.get_open_error()
	var stored := out.store_string(JSON.stringify(all, "\t") + "\n")
	out.close()
	var err := DirAccess.rename_absolute(tmp, save_path) if stored else ERR_FILE_CANT_WRITE
	if err != OK:
		DirAccess.remove_absolute(tmp)
	return err


## The file's dictionary, or null if it is missing or isn't one.
func _load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else null
