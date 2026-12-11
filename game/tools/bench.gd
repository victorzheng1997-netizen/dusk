extends SceneTree
## Frame-time benchmark: loads the harbour, walks a fixed route with vsync
## off, and prints average fps and the 1% low (the 99th-percentile frame time).
## tools/bench.sh [native|WxH]

const ROUTE := "R120,D200,U200,L300,R180"
const WARMUP_S := 1.0

var _deltas: Array[float] = []
var _frames := 0
var _elapsed := 0.0
var _rook: Walker


var _vsync := false


func _initialize() -> void:
	_vsync = OS.get_cmdline_user_args().has("--vsync")
	if not _vsync:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	change_scene_to_file("res://maps/harbour.tscn")


func _process(delta: float) -> bool:
	_frames += 1
	if _rook == null:
		if current_scene and current_scene.has_node("Rook"):
			_rook = current_scene.get_node("Rook")
			_rook.set("_script_steps", Walker.parse_walk(ROUTE))
		return false
	_elapsed += delta
	if _elapsed > WARMUP_S:
		_deltas.append(delta)
	if (_rook.get("_script_steps") as Array).is_empty() and _deltas.size() > 0:
		_report()
		return true
	return false


func _report() -> void:
	var total := 0.0
	for d in _deltas:
		total += d
	var sorted := _deltas.duplicate()
	sorted.sort()
	var p99: float = sorted[int(sorted.size() * 0.99)]
	var missed := 0
	for d in _deltas:
		missed += int(d > 1.0 / 60.0 * 1.05)
	var size := DisplayServer.window_get_size()
	print("BENCH vsync=%s missed_60=%d (%.2f%%)" % [_vsync, missed, 100.0 * missed / _deltas.size()])
	print("BENCH avg_fps=%d low1_fps=%d worst_ms=%.1f frames=%d window=%dx%d" % [roundi(_deltas.size() / total), roundi(1.0 / p99), sorted[-1] * 1000.0, _deltas.size(), size.x, size.y])
