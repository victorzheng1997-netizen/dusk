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
## Extra args:
##   --bench-suite=quick|world|stress|all  station set (default quick)
##   --bench-only=a,b                      substring filter on station names
##   --bench-baseline=<file.json>          compare GPU times with a saved run
##   --bench-save=<file.json>              merge this run into that baseline file
##   --bench-json=<file.json>              write structured JSON report
##   --bench-graphics=max|high|balanced|low    graphics preset (default high)
##
## Exit codes: 0 pass, 1 over the 60 fps budget or slower than the baseline,
## 2 the run is not usable (bad arguments, missing timings, failed write).

const TitleHarbour := preload("res://ui/title_harbour.gd")
const LowerWard := preload("res://world/lower_ward.gd")
const CostLoft := preload("res://world/cost_loft.gd")
const ChapterEight := preload("res://world/chapter_eight.gd")
const CostStage := preload("res://world/cost_stage.gd")
const GraphicsQuality := preload("res://world/graphics_quality.gd")

## Default 10-viewpoint quick suite. Group by map to keep scene changes out of
## timed samples.
const STATIONS := {
	"quay": ["harbour", Vector3(0, 0, 1)],
	"pier_end": ["harbour", Vector3(4, -0.05, 13.2)],
	"inn": ["harbour", Vector3(-9, 0, -2.6)],
	"boat": ["harbour", Vector3(14, 0, 0.5)],
	"stairs": ["harbour", Vector3(0, 2, -10.6)],
	"hilltop": ["harbour", Vector3(0, 4, -18.5)],
	"willow": ["marsh", Vector3(-0.9, 0, -4)],
	"gate": ["marsh", Vector3(13.6, 0, 2)],
	"works": ["cannery", Vector3(-3, 0, 1)],
	"office": ["office", Vector3(0, 0, 1)],
}

## Remaining Greyhallow maps for the world suite.
const EXTRA_WORLD_STATIONS := {
	"fire_city": ["fire_city", Vector3(0, 0, 1)],
	"fire_room": ["fire_room", Vector3(-0.47, 0, -2.02)],
	"fire_flat": ["fire_flat", Vector3(1, 0, 0.4)],
	"cottage": ["cottage", Vector3(0, 0, 2.4)],
	"bedroom": ["bedroom", Vector3(3.3, 0, 1.55)],
	"churchyard": ["churchyard", Vector3(-7, 0, 3.7)],
	"chapel": ["chapel", Vector3(0, 0, 4.4)],
	"tavern": ["inn", Vector3(0, 0, 3.32)],
	"inn_room": ["inn_room", Vector3(3.3, 0, 1.55)],
	"west_road": ["west_road", Vector3(2, 0, 1.5)],
	"practice": ["practice", Vector3(0, 0, 1.6)],
	"records": ["records", Vector3(0, 0, 2.6)],
	"kennels": ["kennels", Vector3(-1.5, 0, 1.0)],
	"marsh_road": ["marsh_road", Vector3(4.0, 0, 0.6)],
	"marsh_pen": ["marsh_pen", Vector3(0, 0, 1.0)],
	"feed_room": ["feed_room", Vector3(0, 0, 1.7)],
	"kit_home": ["kit_home", Vector3(0, 0, 2.1)],
	"barney_home": ["barney_home", Vector3(0, 0, 2.18)],
	"grace_home": ["grace_home", Vector3(0, 0, 2.18)],
	"vale_home": ["vale_home", Vector3(0, 0, 2.18)],
}

## Expanded prologue scenes (LongOpening.MAPS), added to the world suite when installed.
const PROLOGUE_STATIONS := {
	"laundry_row": ["laundry_row", Vector3(2.7, 0, 1.2)],
	"city_walk": ["city_walk", Vector3(0, 0, 0.6)],
	"city_flat": ["city_flat", Vector3(1, 0, 0.4)],
	"last_bus": ["last_bus", Vector3(-7, 0, 3.7)],
}

## Special rendering scenarios: rain particles and wet stone, active movement,
## late-game Beta 2 runtime sets (Lower Ward, Net Loft, Last Light),
## side-on 2v2 battle stages with active signature effects, and the live title.
const STRESS_SPECS := [
	{"name": "quay_rain", "kind": "map", "map": "harbour", "pos": Vector3(0, 0, 1), "rain": true},
	{"name": "pier_rain", "kind": "map", "map": "harbour", "pos": Vector3(4, -0.05, 13.2), "rain": true},
	{"name": "walk_quay", "kind": "walk", "map": "harbour", "pos": Vector3(-4, 0, 1), "rain": false},
	{"name": "last_light", "kind": "last_light", "map": "harbour"},
	{"name": "cost_loft", "kind": "cost_loft", "map": "harbour"},
	{"name": "battle_quay", "kind": "battle", "map": "harbour", "battle": "lad_quay",
			"friends": ["wick", "gull"], "foes": ["tinclaw", "roseshore"]},
	{"name": "battle_ring", "kind": "battle", "map": "cannery", "battle": "ring",
			"friends": ["wick", "gull"], "foes": ["drownbell", "briarhound"]},
	{"name": "lower_ward", "kind": "lower_ward", "map": "cannery"},
	{"name": "title", "kind": "title"},
]

const SUITES := ["quick", "world", "stress", "all"]

## Render sizes per mode. Vector2i.ZERO means this screen's native size.
const MODES := {
	"quick": [Vector2i(1920, 1080)],
	"pair": [Vector2i(1920, 1080), Vector2i(3840, 2160)],
	"full": [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160), Vector2i.ZERO],
}

var mode := "quick"
var suite := "quick"
var only_filter := ""
var graphics := "high"
var quit_when_done := true
var warmup_frames := 24  # per view, untimed: first frames compile pipelines
var settle_frames := 6  # after moving the camera
var resize_settle_frames := 12  # after a size change
var frames_per_station := 100
var baseline_path := ""
var save_path := ""
var json_path := ""

var done := false
var rows: Array = []
var report_path := ""

## Copies of the view drawn per frame, so each frame carries about
## TARGET_FRAME_MS of work without exceeding MAX_COPIES and thrashing VRAM.
## Drawn once, a view takes ~2 ms and the loop runs at 500 fps: the display
## then holds frames back to its refresh and the GPU idles between frames at
## a lower clock. Keeping frames solidly above 16.7 ms (~22 ms) keeps the
## GPU pinned at its full clock. Per-view cost = frame / copies.
const TARGET_FRAME_MS := 22.0
const MAX_COPIES := 12
var copies := 1
var _extra: Array[SubViewport] = []
var _cam: Camera3D
var _sv: SubViewport
var _scenes := {}
var _active: Array[Dictionary] = []
var _view_key := ""
var _map: Harbour
var _title: Node
var _rook: Walker
var _wick: Walker
var _rig: CameraRig
var _vp: RID
var _res_i := 0
var _station_i := -1
var _pass := "warmup"  # warmup, game, load
var _phase := "settle"  # settle, measure
var _resized := false
var _walking := false
var _walk_dir := 1.0
var _game := {}  # station -> game pass timings at this size
var _baseline := {}  # this adapter's saved GPU times
var _count := 0
var _wait := 0
var _gpu: Array = []
var _cpu: Array = []
var _frame: Array = []
var _draws: Array = []
var _prims: Array = []
var _objs: Array = []
var _last_us := 0


## Builds the ordered station list for a suite and optional substring filter.
static func build_station_list(suite_name: String, filter := "") -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	if suite_name in ["quick", "world", "all"]:
		for name in STATIONS:
			var v: Array = STATIONS[name]
			specs.append({"name": name, "kind": "map", "map": v[0], "pos": v[1], "rain": false})
	if suite_name in ["world", "all"]:
		for name in EXTRA_WORLD_STATIONS:
			var v: Array = EXTRA_WORLD_STATIONS[name]
			specs.append({"name": name, "kind": "map", "map": v[0], "pos": v[1], "rain": false})
		if LongOpening.installed:
			for name in PROLOGUE_STATIONS:
				var v: Array = PROLOGUE_STATIONS[name]
				specs.append({"name": name, "kind": "map", "map": v[0], "pos": v[1], "rain": false})
	if suite_name in ["stress", "all"]:
		for s in STRESS_SPECS:
			specs.append(s.duplicate())
	if filter.strip_edges() == "":
		return specs
	var needles := Array(filter.split(",", false)).map(func(x): return x.strip_edges().to_lower())
	var kept: Array[Dictionary] = []
	for s in specs:
		var lower := String(s.name).to_lower()
		for n in needles:
			if n != "" and lower.contains(n):
				kept.append(s)
				break
	return kept


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bench="):
			mode = a.trim_prefix("--bench=")
		elif a.begins_with("--bench-suite="):
			suite = a.trim_prefix("--bench-suite=")
		elif a.begins_with("--bench-only="):
			only_filter = a.trim_prefix("--bench-only=")
		elif a.begins_with("--bench-baseline="):
			baseline_path = a.trim_prefix("--bench-baseline=")
		elif a.begins_with("--bench-save="):
			save_path = a.trim_prefix("--bench-save=")
		elif a.begins_with("--bench-json="):
			json_path = a.trim_prefix("--bench-json=")
		elif a.begins_with("--bench-graphics="):
			graphics = a.trim_prefix("--bench-graphics=")
	var why := _check_args()
	if why != "":
		_abort(why)
		return
	_active = build_station_list(suite, only_filter)
	if _active.is_empty():
		_abort("no viewpoints matched suite '%s' filter '%s'" % [suite, only_filter])
		return
	for spec in _active:
		var id: String = spec.get("map", "")
		if id != "" and not _scenes.has(id):
			_scenes[id] = load(Game.map_path(id))
			if _scenes[id] == null:
				_abort("cannot load " + id)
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
	Game.options.performance = false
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
	if not SUITES.has(suite):
		return "unknown suite '%s'" % suite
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
	if _walking and _rook:
		if _rook.global_position.x >= 5.0:
			_walk_dir = -1.0
		elif _rook.global_position.x <= -5.0:
			_walk_dir = 1.0
		_rook.input_override = Vector2(_walk_dir, 0.0)
	_sync_cameras()
	if _phase == "measure":
		_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(_vp))
		_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(_vp))
		_frame.append((now - _last_us) / 1000.0 / copies)
		_draws.append(RenderingServer.viewport_get_render_info(
			_vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
			RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		_prims.append(RenderingServer.viewport_get_render_info(
			_vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
			RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
		_objs.append(RenderingServer.viewport_get_render_info(
			_vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
			RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME))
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
		_draws.clear()
		_prims.clear()
		_objs.clear()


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


func _clear_view() -> void:
	_walking = false
	if _title:
		_title.stop_audio()
		_title.free()
		_title = null
	if _map:
		_map.free()
		_map = null
	_rook = null
	_wick = null
	_rig = null
	_cam = null
	_view_key = ""


func _load_map_view(id: String, key: String) -> void:
	_clear_view()
	_map = _scenes[id].instantiate()
	_map.run_dialogue = false
	_sv.add_child(_map)
	_rook = _map.get_node("Rook")
	_rook.player_controlled = false
	_wick = _map.get_node("Wick")
	_rig = _map.get_node("CameraRig")
	_cam = _rig.get_node("Camera")
	_view_key = key
	_resized = true  # allow scene setup to settle before taking samples


func _load_battle_view(spec: Dictionary) -> void:
	var key := "battle:%s:%s" % [spec.map, spec.battle]
	_load_map_view(spec.map, key)
	var stage := _map.get_node("BattleStage") as BattleStage
	var arena: Dictionary = HarbourLayout.ARENAS[spec.battle]
	var centre: Vector3 = arena.centre
	var left := centre - Vector3.RIGHT * float(arena.spread)
	var right := centre + Vector3.RIGHT * float(arena.spread)
	for actor in [_rook, _wick]:
		actor.set_physics_process(false)
		actor.velocity = Vector3.ZERO
	_wick.hide()
	var fx := BattleEffects.new()
	stage.add_child(fx)
	var friend_list: Array = spec.get("friends", [spec.get("player", "wick")])
	var foe_list: Array = spec.get("foes", [spec.get("foe", "tinclaw")])
	var friends: Array[BattleFighter] = []
	for i in friend_list.size():
		var at: Vector3 = centre + (BattleStage.FRIENDS[i] if friend_list.size() > 1 else Vector3.RIGHT * -float(arena.spread))
		var f := stage._spawn("p%d" % i, friend_list[i], false, at)
		f.set_physics_process(true)
		friends.append(f)
	var foes: Array[BattleFighter] = []
	for i in foe_list.size():
		var at: Vector3 = centre + (BattleStage.FOES[i] if foe_list.size() > 1 else Vector3.RIGHT * float(arena.spread))
		var f := stage._spawn("e%d" % i, foe_list[i], true, at)
		f.set_physics_process(true)
		foes.append(f)
	var p0 := friends[0]
	var p1 := friends[1] if friends.size() > 1 else p0
	var e0 := foes[0]
	var e1 := foes[1] if foes.size() > 1 else e0
	if spec.name == "battle_quay":
		# Cycle fire, water and wind staging + Max water/wet-stone wakes.
		var volley := fx.create_tween().set_loops()
		volley.tween_callback(func():
			fx.staging.prepare(p0, e0, "ember_flick", 0.16)
			fx.gather(p0, "ember_flick", 0.16)
		)
		volley.tween_interval(0.16)
		volley.tween_callback(fx.launch.bind(p0, e0, "ember_flick", 0.30))
		volley.tween_interval(0.30)
		volley.tween_callback(fx.impact.bind(e0, "ember_flick", 0.75))
		volley.tween_interval(0.12)
		volley.tween_callback(fx.launch.bind(e1, p0, "brine_spray", 0.28))
		volley.tween_interval(0.28)
		volley.tween_callback(fx.impact.bind(p0, "brine_spray", 0.65))
		volley.tween_interval(0.10)
		volley.tween_callback(fx.gather.bind(p1, "squall", 0.18))
		volley.tween_interval(0.18)
		volley.tween_callback(fx.launch.bind(p1, e0, "squall", 0.36, foes))
		volley.tween_interval(0.36)
		volley.tween_callback(func():
			fx.impact(e0, "squall", 0.75)
			if e1 != e0:
				fx.impact(e1, "squall", 0.75)
		)
		volley.tween_interval(0.15)
	elif spec.name == "battle_ring":
		# Cycle Black Flame + Toll signature BoldMoves and eclipse screen grade.
		var volley := fx.create_tween().set_loops()
		volley.tween_callback(func():
			fx.eclipse(0.28, 0.48, 1.0)
			fx.staging.prepare(p0, e0, "black_flame", 0.28)
			fx.gather(p0, "black_flame", 0.28)
		)
		volley.tween_interval(0.28)
		volley.tween_callback(fx.launch.bind(p0, e0, "black_flame", 0.48, [e0]))
		volley.tween_interval(0.48)
		volley.tween_callback(fx.impact.bind(e0, "black_flame", 0.9))
		volley.tween_interval(0.22)
		volley.tween_callback(func():
			fx.eclipse(0.20, 0.46, 0.58)
			fx.launch(e0, p0, "toll", 0.46, friends)
		)
		volley.tween_interval(0.46)
		volley.tween_callback(func():
			fx.impact(p0, "toll", 0.75)
			if p1 != p0:
				fx.impact(p1, "toll", 0.75)
		)
		volley.tween_interval(0.20)
	var fill := _rook.get_node("Fill") as OmniLight3D
	fill.light_energy = 4.4
	fill.omni_range = 8.0
	fill.position.x = float(arena.spread) + float(arena.rook_back)
	_rook.global_position = left - Vector3.RIGHT * float(arena.rook_back)
	_rook.face_toward(left)
	_rook.reset_physics_interpolation()
	# Match CameraRig.frame_battle final pose without waiting on an 0.8 s tween.
	_rig._framing = true
	var aim := centre + Vector3.UP * 0.47
	var p := deg_to_rad(14.0)
	var radius := 16.0
	_rig.global_position = aim
	_cam.position = Vector3(0.0, sin(p), cos(p)) * radius
	_cam.rotation = Vector3(-p, 0.0, 0.0)
	_cam.fov = CameraRig.BATTLE_FOV
	var attrs := _cam.attributes as CameraAttributesPractical
	if attrs:
		attrs.dof_blur_far_distance = radius + 0.55
		attrs.dof_blur_far_transition = 3.0
		attrs.dof_blur_near_distance = radius * 0.6875
	_rig.reset_physics_interpolation()


func _load_last_light_view() -> void:
	_load_map_view("harbour", "last_light")
	var stage := CostStage._ensure_stage(_map)
	ChapterEight._unlit_west_lamp(_map, stage)
	var sun := DirectionalLight3D.new()
	sun.name = "LastLight"
	sun.rotation_degrees = Vector3(-22, -55, 0)
	sun.light_color = Color("ffb561")
	sun.light_energy = 2.55
	sun.set_meta("preset_shadow", true)
	sun.shadow_enabled = Game.options.graphics != "low"
	sun.directional_shadow_max_distance = 38.0
	stage.add_child(sun)
	CostStage._prop(stage, "Bench", "bench", ChapterEight.BENCH)
	var p: Vector3 = ChapterEight.BENCH + Vector3(0.7, 0.0, 0.45)
	for w in [_rook, _wick]:
		w.velocity = Vector3.ZERO
		w.global_position = p + (Vector3(1.1, 0, 0.15) if w == _wick else Vector3.ZERO)
		w.reset_physics_interpolation()
	(_wick as Follower)._trail.clear()
	_rig.global_position = _rig._goal()
	_rig.reset_physics_interpolation()
	GraphicsQuality.apply(_map, graphics)


func _load_cost_loft_view() -> void:
	_load_map_view("harbour", "cost_loft")
	var loft := CostLoft.new()
	loft.name = "CostLoft"
	_map.add_child(loft)
	loft.begin()
	loft._finish_move()
	_cam = loft.camera
	GraphicsQuality.apply(_map, graphics)


func _load_lower_ward_view() -> void:
	_load_map_view("cannery", "lower_ward")
	var ward := LowerWard.new()
	ward.name = "LowerWard"
	_map.add_child(ward)
	ward.begin(false)
	ward.cue("open")
	ward.cue("enter")
	if ward._move and ward._move.is_valid():
		ward._move.custom_step(60.0)
		ward._move.kill()
	ward.camera.reset_physics_interpolation()
	ward.cast.settle()
	ward.yard.stop_audio()
	_cam = ward.camera
	GraphicsQuality.apply(_map, graphics)


func _load_title_view() -> void:
	_clear_view()
	_title = TitleHarbour.new()
	_sv.add_child(_title)
	_title.stop_audio()
	_cam = _title.harbour.get_node("CameraRig/Camera")
	_view_key = "title"
	_resized = true


func _set_rain(on: bool) -> void:
	if not _map:
		return
	var w := _map.get_node_or_null("CameraRig/Weather") as Weather
	if w and w.raining != on:
		w.set_rain(on)


func _next_station() -> void:
	_station_i += 1
	if _station_i >= _active.size():
		_next_pass()
		return
	var spec: Dictionary = _active[_station_i]
	var kind: String = spec.kind
	_walking = false
	if _rook:
		_rook.input_override = null
		_rook.running = false
	if kind == "title":
		if _view_key != "title":
			_load_title_view()
	elif kind == "last_light":
		if _view_key != "last_light":
			_load_last_light_view()
	elif kind == "cost_loft":
		if _view_key != "cost_loft":
			_load_cost_loft_view()
	elif kind == "lower_ward":
		if _view_key != "lower_ward":
			_load_lower_ward_view()
	elif kind == "battle":
		var key := "battle:%s:%s" % [spec.map, spec.battle]
		if _view_key != key:
			_load_battle_view(spec)
	else:
		var map_id: String = spec.map
		if _view_key != "map:" + map_id:
			_load_map_view(map_id, "map:" + map_id)
		_set_rain(bool(spec.get("rain", false)))
		var p: Vector3 = spec.pos
		for w in [_rook, _wick]:
			w.velocity = Vector3.ZERO
			w.global_position = p + (Vector3(-1, 0, 0) if w == _wick else Vector3.ZERO)
			w.reset_physics_interpolation()
		(_wick as Follower)._trail.clear()
		_rig.global_position = _rig._goal()
		_rig.reset_physics_interpolation()
		if kind == "walk":
			_walking = true
			_walk_dir = 1.0
			_rook.running = true
			_rook.input_override = Vector2(_walk_dir, 0.0)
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
		v.positional_shadow_atlas_size = _sv.positional_shadow_atlas_size
		var c := Camera3D.new()
		v.add_child(c)
		add_child(v)
		_extra.append(v)
	while _extra.size() > n - 1:
		_extra.pop_back().free()
	_sync_cameras()


## Extra views share the world and copy the game camera exactly.
func _sync_cameras() -> void:
	if _cam == null:
		return
	for v in _extra:
		var c: Camera3D = v.get_child(0)
		c.global_transform = _cam.global_transform
		c.fov = _cam.fov
		c.attributes = _cam.attributes
		c.cull_mask = _cam.cull_mask
		c.current = true


func _record() -> void:
	var station: String = _active[_station_i].name
	var frame := BenchStats.summarize(_frame)
	var gpu := BenchStats.summarize(_gpu)
	if _pass == "game":
		# The clock can be held back to the screen's refresh; the GPU timer,
		# where there is one, is not. The smaller is nearer the true cost.
		_game[station] = {
			"frame": frame,
			"low_fps": BenchStats.low_fps(_frame),
			"missed": _frame.filter(func(ms): return ms > BenchStats.BUDGET_MS).size(),
			"cost": minf(frame.p50, gpu.p50) if gpu.p50 > 0.0 else frame.p50,
		}
		return
	var draws_p50 := int(roundf(BenchStats.summarize(_draws).p50))
	var prims_p50 := int(roundf(BenchStats.summarize(_prims).p50))
	var objs_p50 := int(roundf(BenchStats.summarize(_objs).p50))
	var vram_mb := float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)) / (1024.0 * 1024.0)
	rows.append({
		"res": "%dx%d" % [_sv.size.x, _sv.size.y],
		"station": station,
		"game": _game[station].frame,
		"low_fps": _game[station].low_fps,
		"missed": _game[station].missed,
		"frames": _frame.size(),
		"frame": frame,
		"cpu": BenchStats.summarize(_cpu),
		"gpu": gpu,
		"copies": copies,
		"draws": draws_p50,
		"prims": prims_p50,
		"objs": objs_p50,
		"vram_mb": vram_mb,
	})


func _finish() -> void:
	done = true
	_clear_view()
	_set_copies(1)
	_scenes.clear()
	var adapter := RenderingServer.get_video_adapter_name()
	var has_gpu := rows.any(func(r): return r.gpu.max > 0.0)
	var compare := has_gpu and graphics == "high" and not _baseline.is_empty()
	var slow: Array[String] = []
	var problems: Array[String] = []
	var notes: Array[String] = []
	var lines: Array[String] = []
	lines.append("BENCH %s, %s, Godot %s %s, %s, mode %s, suite %s, graphics %s" % [
		adapter, OS.get_name(), Engine.get_version_info().string,
		"debug" if OS.is_debug_build() else "release",
		RenderingServer.get_current_rendering_driver_name(), mode, suite, graphics])
	lines.append("BENCH All times in ms, vsync off; the 60 fps budget is %.1f." % BenchStats.BUDGET_MS)
	lines.append("BENCH game: whole frames, view drawn once (macOS may pace these). load: per copy, drawn x times a frame.")
	lines.append("BENCH %-10s %-12s | %8s %6s %6s %5s %7s | %8s %6s %6s %3s | %5s %7s | gpu vs baseline" % [
		"render", "view", "game p50", "p95", "max", ">16.7", "1% fps", "load p95", "cpu95", "gpu95", "x", "draws", "prims"])
	var worst := {}
	var save := {}
	var unmatched := 0
	var peak_vram := 0.0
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
		var prim_str := "%.1fk" % (float(r.prims) / 1000.0) if r.prims >= 1000 else str(r.prims)
		lines.append("BENCH %-10s %-12s | %8.2f %6.2f %6.1f %5d %7.1f | %8.2f %6.2f %6s %3d | %5d %7s | %s" % [
			r.res, r.station, r.game.p50, r.game.p95, r.game.max, r.missed, r.low_fps,
			r.frame.p95, r.cpu.p95, "%.2f" % gpu if has_gpu else "-", r.copies,
			r.draws, prim_str, vs])
		# CPU and GPU overlap, so the slower of the two sets the frame rate.
		var cost := maxf(gpu, r.cpu.p95) if has_gpu else float(r.frame.p95)
		worst[r.res] = maxf(cost, worst.get(r.res, 0.0))
		peak_vram = maxf(peak_vram, float(r.vram_mb))
		save[key] = gpu
	for res in worst:
		var h := BenchStats.headroom(worst[res])
		lines.append("BENCH %s: slowest view %.2f ms p95, %.1fx headroom for 60 fps -> %s" % [res, worst[res], h, "OK" if h >= 1.0 else "TOO SLOW"])
		if h < 1.0:
			slow.append(res + " over the 60 fps budget")
	if peak_vram > 0.0:
		lines.append("BENCH peak VRAM: %.1f MB" % peak_vram)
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
	if json_path != "":
		var jerr := _write_json_report(adapter, has_gpu, peak_vram, worst, result, code)
		if jerr != OK:
			lines.append("BENCH note: json not written: " + error_string(jerr))
	if f:
		f.store_string("\n".join(lines) + "\n")
		f.close()
		print("BENCH report: ", ProjectSettings.globalize_path(report_path))
	print("\n".join(lines))
	if quit_when_done:
		get_tree().quit(code)


func _write_json_report(adapter: String, has_gpu: bool, peak_vram: float, worst: Dictionary, result: String, code: int) -> Error:
	var summary := {}
	for res in worst:
		summary[res] = {
			"slowest_ms": worst[res],
			"headroom_60fps": BenchStats.headroom(worst[res]),
		}
	var payload := {
		"adapter": adapter,
		"os": OS.get_name(),
		"godot": Engine.get_version_info().string,
		"build": "debug" if OS.is_debug_build() else "release",
		"driver": RenderingServer.get_current_rendering_driver_name(),
		"mode": mode,
		"suite": suite,
		"graphics": graphics,
		"has_gpu_timers": has_gpu,
		"peak_vram_mb": peak_vram,
		"summary": summary,
		"rows": rows,
		"result": result,
		"exit_code": code,
	}
	var out := FileAccess.open(json_path, FileAccess.WRITE)
	if out == null:
		return FileAccess.get_open_error()
	var ok := out.store_string(JSON.stringify(payload, "\t") + "\n")
	out.close()
	return OK if ok else ERR_FILE_CANT_WRITE


func _abort(why: String) -> void:
	done = true
	_clear_view()
	_set_copies(1)
	_scenes.clear()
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
