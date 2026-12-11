class_name BenchRunner
extends Node
## In-game benchmark. Run any build with:  Dusk --bench  (or --bench=full)
## Developers: tools/bench.sh. It puts Rook at fixed viewpoints and times
## every frame with vsync off, straight from the clock (Godot's delta is
## smoothed). Each view reports its median and 95th-percentile frame time,
## so a one-off macOS compositor stall can't drag the result the way an fps
## average does, and the slow view is named. A run takes seconds. GPU time
## is shown too where the driver has timers (Metal has none). Writes a report
## to user://bench/ and prints lines starting BENCH.
##
## Extra args: --bench-baseline=<file.json> compares against a saved run and
## exits 1 on a regression; --bench-save=<file.json> saves this run.

const HARBOUR := "res://maps/harbour.tscn"
## Rook's feet at each viewpoint; the camera follows him there.
const STATIONS := {
	"quay": Vector3(0, 0, 1),
	"pier_end": Vector3(4, -0.05, 13.2),
	"inn": Vector3(-9, 0, -2.6),
	"boat": Vector3(14, 0, 0.5),
	"stairs": Vector3(0, 2, -10.6),
	"hilltop": Vector3(0, 4, -18.5),
}
## Render sizes per mode. Vector2i.ZERO means this screen's native size.
const MODES := {
	"quick": [Vector2i(1920, 1080)],
	"full": [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i.ZERO],
}

var mode := "quick"
var quit_when_done := true
var warmup_frames := 30  # first frames compile pipelines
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
var _calibrating := false
var _sv: SubViewport
var _map: Node3D
var _rook: Walker
var _wick: Walker
var _rig: CameraRig
var _vp: RID
var _res_i := 0
var _station_i := -1
var _phase := "warmup"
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
	if not MODES.has(mode):
		mode = "quick"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	# The scene renders off-screen at the size under test. The window only
	# shows a small preview, so the compositor and the screen's size stay
	# out of the numbers and any resolution can be tested on any Mac.
	_sv = SubViewport.new()
	_sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_sv)
	_vp = _sv.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	_map = load(HARBOUR).instantiate()
	_map.run_dialogue = false  # no intro, no autosave over the player's save
	_sv.add_child(_map)
	var layer := CanvasLayer.new()
	add_child(layer)
	var preview := TextureRect.new()
	preview.texture = _sv.get_texture()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(preview)
	_rook = _map.get_node("Rook")
	_rook.player_controlled = false
	_wick = _map.get_node("Wick")
	_rig = _map.get_node("CameraRig")
	_cam = _rig.get_node("Camera")
	_apply_resolution(MODES[mode][0])
	_wait = warmup_frames


func _process(_delta: float) -> void:
	if done:
		return
	var now := Time.get_ticks_usec()
	_sync_cameras()
	if _phase == "measure":
		_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(_vp))
		_frame.append((now - _last_us) / 1000.0 / copies)
	_last_us = now
	_count += 1
	if _count < _wait:
		return
	_count = 0
	if _phase == "measure":
		if _calibrating:
			# First view at a new size: pick copies from its median, then
			# measure it again with them.
			_calibrating = false
			var per_view: float = BenchStats.summarize(_frame).p50
			_set_copies(clampi(ceili(TARGET_FRAME_MS / maxf(per_view, 0.01)), 1, MAX_COPIES))
			_phase = "settle"
			_wait = settle_frames
			return
		_record()
		_next_station()
	elif _phase == "settle":
		_phase = "measure"
		_wait = frames_per_station
		_gpu.clear()
		_cpu.clear()
		_frame.clear()
	else:
		_next_station()


func _next_station() -> void:
	_station_i += 1
	var resized := false
	if _station_i >= STATIONS.size():
		_station_i = 0
		_res_i += 1
		if _res_i >= MODES[mode].size():
			_finish()
			return
		_apply_resolution(MODES[mode][_res_i])
		resized = true
	var p: Vector3 = STATIONS.values()[_station_i]
	for w in [_rook, _wick]:
		w.velocity = Vector3.ZERO
		w.global_position = p + (Vector3(-1, 0, 0) if w == _wick else Vector3.ZERO)
		w.reset_physics_interpolation()
	(_wick as Follower)._trail.clear()
	_rig.global_position = _rig._goal()
	_rig.reset_physics_interpolation()
	_phase = "settle"
	_wait = resize_settle_frames if resized else settle_frames


func _apply_resolution(r: Vector2i) -> void:
	if r == Vector2i.ZERO:
		r = DisplayServer.screen_get_size()
	_sv.size = r
	for v in _extra:
		v.size = r
	_set_copies(1)
	_calibrating = true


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
	var size := _sv.size
	rows.append({
		"res": "%dx%d" % [size.x, size.y],
		"station": STATIONS.keys()[_station_i],
		"gpu": BenchStats.summarize(_gpu),
		"frame": BenchStats.summarize(_frame),
		"missed": _frame.filter(func(ms): return ms > BenchStats.BUDGET_MS).size(),
		"frames": _frame.size(),
		"copies": copies,
	})


func _finish() -> void:
	done = true
	var adapter := RenderingServer.get_video_adapter_name()
	var base := _load_json(baseline_path)
	var base_rows: Dictionary = base.get(adapter, {})
	var regressions := 0
	var lines: Array[String] = []
	lines.append("BENCH %s, %s, Godot %s, mode %s" % [adapter, OS.get_name(), Engine.get_version_info().string, mode])
	var has_gpu := rows.any(func(r): return r.gpu.max > 0.0)
	lines.append("BENCH frame budget %.1f ms (60 fps). Frame times in ms, vsync off; p95 must stay under budget." % BenchStats.BUDGET_MS)
	lines.append("BENCH Each view is drawn several times a frame (x copies) and timed per copy, so the screen's refresh stays out of it.")
	lines.append("BENCH %-10s %-9s %7s %6s %6s %5s %7s %3s%s%s" % ["render", "view", "ms p50", "p95", "max", ">16.7", "fps@50", "x", " | gpu95" if has_gpu else "", " | vs baseline" if not base_rows.is_empty() else ""])
	var worst := {}
	var save := {}
	for r in rows:
		var key := "%s/%s" % [r.res, r.station]
		var fr: Dictionary = r.frame
		# GPU timers, where the driver has them, are the number to trust;
		# the frame clock can still be paced by macOS.
		var cost: float = r.gpu.p95 if has_gpu else fr.p95
		var vs := ""
		if base_rows.has(key):
			var b: float = base_rows[key]
			vs = " %+.0f%%" % ((cost - b) / b * 100.0) if b > 0.0 else ""
			if BenchStats.regressed(cost, b):
				vs += " SLOWER"
				regressions += 1
		var gpu := " | %5.2f" % r.gpu.p95 if has_gpu else ""
		lines.append("BENCH %-10s %-9s %7.2f %6.2f %6.1f %5d %7d %3d%s%s" % [r.res, r.station, fr.p50, fr.p95, fr.max, r.missed, roundi(1000.0 / fr.p50) if fr.p50 > 0.0 else 0, r.copies, gpu, " |" + vs if vs != "" else ""])
		if cost > worst.get(r.res, -1.0):
			worst[r.res] = cost
		save[key] = cost
	for res in worst:
		var h := BenchStats.headroom(worst[res])
		lines.append("BENCH %s: slowest view p95 %.2f ms, %.1fx headroom for 60 fps -> %s" % [res, worst[res], h, "OK" if h >= 1.0 else "TOO SLOW"])
	if regressions > 0:
		lines.append("BENCH %d view(s) slower than baseline" % regressions)
	var text := "\n".join(lines)
	print(text)
	DirAccess.make_dir_recursive_absolute("user://bench")
	report_path = "user://bench/bench-%s.txt" % Time.get_datetime_string_from_system().replace(":", "-")
	var f := FileAccess.open(report_path, FileAccess.WRITE)
	if f:
		f.store_string(text + "\n")
		f.close()
	print("BENCH report: ", ProjectSettings.globalize_path(report_path))
	if save_path != "":
		base[adapter] = save
		var out := FileAccess.open(save_path, FileAccess.WRITE)
		if out:
			out.store_string(JSON.stringify(base, "\t") + "\n")
			out.close()
			print("BENCH baseline saved: ", save_path)
	if quit_when_done:
		get_tree().quit(1 if regressions > 0 else 0)


func _load_json(path: String) -> Dictionary:
	if path == "" or not FileAccess.file_exists(path):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}
