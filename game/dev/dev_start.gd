class_name DevStart
extends Node
## The --dev-* launch flags: start somewhere else in the story, play one
## scene or battle, or press keys on a schedule. Debug builds only.

## Any --dev- flag was given, so the story shouldn't open by itself.
var active := false
var _label := ""
var _battle := ""
var _case := false
var _shot := ""
## Scripted presses for captures: [[physics tick, action], ...].
var _keys: Array = []
var _tick := 0
var _held := ""
var _held_frame := 0


func _init() -> void:
	name = "DevStart"
	# Presses and releases land before anyone reads the input.
	process_priority = -1
	process_physics_priority = -1


## Sets the story flags from --dev-flags before the map places anyone.
static func set_flags(room: Harbour) -> void:
	if not OS.is_debug_build():
		return
	for a in (room.dev_args if not room.dev_args.is_empty() else OS.get_cmdline_user_args()):
		if a.begins_with("--dev-flags="):
			for f in a.trim_prefix("--dev-flags=").split(",", false):
				Game.state.set_flag(f)


## Reads the flags and puts the map in the state they ask for.
func apply(room: Harbour) -> void:
	if not OS.is_debug_build():
		return
	var args := room.dev_args if not room.dev_args.is_empty() else OS.get_cmdline_user_args()
	var has_position := false
	for a in args:
		if not a.begins_with("--dev-"):
			continue
		active = true
		var value := a.substr(a.get_slice("=", 0).length() + 1)
		match a.get_slice("=", 0):
			"--dev-label":
				_label = value
			"--dev-battle":
				if HarbourLayout.ARENAS.has(value) and not GameData.battle(value).is_empty():
					_battle = value
				else:
					push_warning("Unknown harbour battle: " + value)
			"--dev-clues":
				for c in value.split(",", false):
					Game.state.case_file.add_clue(c)
			"--dev-case":
				_case = true
			"--dev-flags":
				for f in value.split(",", false):
					Game.state.set_flag(f)
			"--dev-keys":
				_keys = parse_keys(value)
			"--dev-weather":
				var weather := room.get_node_or_null("CameraRig/Weather") as Weather
				if weather and value == "rain":
					weather.set_rain(true)
			"--dev-shot":
				_shot = value
			"--dev-pos":
				var p := value.split(",")
				if p.size() == 2:
					has_position = true
					room.rook.global_position = Vector3(float(p[0]), 0.05, float(p[1]))
					room.wick.global_position = room.rook.global_position + Vector3(-1, 0, 0)
	if _battle != "" and not has_position and _label == "" and not _case:
		room.encounters.place_after_loss(_battle)


## Opens the scene, menu or battle that was asked for. False if none was.
func play(room: Harbour) -> bool:
	if _label != "":
		room.play_scene.call_deferred(_label)
	elif _case:
		room.case_ui.open.call_deferred()
	elif _battle != "":
		Game.busy = true
		room.encounters.fight.call_deferred(_battle)
	else:
		return false
	return true


func record(room: Harbour) -> void:
	if _shot != "":
		ShotDirector.attach(room, _shot)


## "120:confirm,180:case_file" -> [[120, "confirm"], [180, "case_file"]];
## [] if any part is malformed.
static func parse_keys(spec: String) -> Array:
	var out := []
	for part in spec.split(",", false):
		var kv := part.strip_edges().split(":")
		if kv.size() != 2 or not kv[0].is_valid_int() or kv[1] == "":
			return []
		out.append([int(kv[0]), kv[1]])
	return out


## Presses each scripted action on its physics tick. It's released on the
## next process frame, so every _process sees exactly one "just pressed"
## even when several physics ticks run between frames.
func _physics_process(_delta: float) -> void:
	if _keys.is_empty():
		return
	_tick += 1
	if _held == "" and _tick >= _keys[0][0]:
		_held = _keys.pop_front()[1]
		_held_frame = Engine.get_process_frames()
		Input.action_press(_held)


func _process(_delta: float) -> void:
	if _held != "" and Engine.get_process_frames() > _held_frame:
		Input.action_release(_held)
		_held = ""
