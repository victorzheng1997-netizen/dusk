class_name ShotDirector
extends Node
## Event-driven shot director for deterministic captures and tests.
## Added to Harbour in debug builds when --dev-shot=<path> is passed.
## Drives Rook, dialogue, menus, flags, stills and multi-shot batches on
## fixed physics ticks (deterministic under --fixed-fps 60), writes a JSON
## report on completion, and quits the game when running standalone.

signal finished(report: Dictionary)

const DEFAULT_BEAT := 1.2
const DEFAULT_WALK_TIMEOUT := 15.0
const DEFAULT_STUCK_TIMEOUT := 0.5
const DEFAULT_WAIT_TIMEOUT := 2.0
const DEFAULT_STOP_DIST := 0.2
const DEFAULT_ACTOR_STOP_DIST := 1.0
const STUCK_EPS := 0.03
const FIXED_FPS := 60.0
const HARBOUR_SCENE := "res://maps/harbour.tscn"

## Active batch coordinator across scene reloads; cleared on finish or exit.
static var _active: ShotDirector = null

var shot_path := ""
var report_path := ""
var stills_dir := ""
var quit_on_finish := true
## Optional in-memory shot dictionary (used by tests without a JSON file).
var shot_data: Dictionary = {}

var _harbour: Harbour
var _shots: Array = []
var _is_batch := false
var _started := false
var _shot_index := 0
var _shot_reports: Array = []
var _all_stills := {}
var _all_timed_out: Array = []
var _all_stuck: Array = []
var _pending_reload := false


## Attaches a ShotDirector to Harbour, or rebinds an active multi-shot director
## after a scene reload between shots. Debug builds only.
static func attach(harbour: Harbour, path: String) -> ShotDirector:
	if not OS.is_debug_build():
		return null
	if _active != null and is_instance_valid(_active) and _active._pending_reload:
		_active._pending_reload = false
		_active._harbour = harbour
		_active._run_current_shot.call_deferred()
		return _active
	var d := ShotDirector.new()
	d.name = "ShotDirector"
	d.shot_path = path
	var args := harbour.dev_args if not harbour.dev_args.is_empty() else OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--dev-shot-report="):
			d.report_path = a.substr(18)
		elif a.begins_with("--dev-shot-stills="):
			d.stills_dir = a.substr(18)
	# Tests pass dev_args directly and should not quit the test runner.
	if not harbour.dev_args.is_empty():
		d.quit_on_finish = false
	harbour.add_child(d)
	return d


## Parses a raw JSON value (Dictionary or Array) into a normalized descriptor:
## {ok, error, is_batch, report, shots: [{name, beat, timeout, steps}]}.
static func parse_shot_value(raw, fallback_name := "shot") -> Dictionary:
	if raw is Array:
		return {
			"ok": true,
			"error": "",
			"is_batch": false,
			"report": "",
			"shots": [_normalize_shot({"name": fallback_name, "steps": raw}, fallback_name)],
		}
	if not (raw is Dictionary):
		return {"ok": false, "error": "shot JSON must be an object or step array", "is_batch": false, "report": "", "shots": []}
	var d: Dictionary = raw
	if d.has("shots"):
		if not (d.shots is Array) or d.shots.is_empty():
			return {"ok": false, "error": "'shots' must be a non-empty array", "is_batch": false, "report": "", "shots": []}
		var list: Array = []
		for i in d.shots.size():
			var item = d.shots[i]
			if not (item is Dictionary):
				return {"ok": false, "error": "shot %d must be an object" % i, "is_batch": true, "report": "", "shots": []}
			list.append(_normalize_shot(item, "%s_%d" % [fallback_name, i]))
		return {
			"ok": true,
			"error": "",
			"is_batch": true,
			"report": str(d.get("report", "")),
			"shots": list,
		}
	if not d.has("steps") or not (d.steps is Array):
		return {"ok": false, "error": "shot object requires a 'steps' array", "is_batch": false, "report": "", "shots": []}
	return {
		"ok": true,
		"error": "",
		"is_batch": false,
		"report": str(d.get("report", "")),
		"shots": [_normalize_shot(d, fallback_name)],
	}


static func _normalize_shot(d: Dictionary, fallback_name: String) -> Dictionary:
	return {
		"name": str(d.get("name", fallback_name)),
		"beat": float(d.get("beat", DEFAULT_BEAT)),
		"timeout": float(d.get("timeout", DEFAULT_WALK_TIMEOUT)),
		"steps": d.get("steps", []),
	}


static func load_shot_file(path: String) -> Dictionary:
	var resolved := _resolve_read_path(path)
	if resolved == "" or not FileAccess.file_exists(resolved):
		return {"ok": false, "error": "shot file not found: %s" % path, "is_batch": false, "report": "", "shots": []}
	var text := FileAccess.get_file_as_string(resolved)
	var parsed = JSON.parse_string(text)
	if parsed == null:
		return {"ok": false, "error": "invalid JSON in %s" % path, "is_batch": false, "report": "", "shots": []}
	var base := resolved.get_file().get_basename()
	return parse_shot_value(parsed, base if base != "" else "shot")


static func _resolve_read_path(p: String) -> String:
	if p == "":
		return ""
	if p.begins_with("res://") or p.begins_with("user://") or p.is_absolute_path():
		return p
	if FileAccess.file_exists(p):
		return p
	var repo_rel := ProjectSettings.globalize_path("res://").path_join("..").path_join(p).simplify_path()
	if FileAccess.file_exists(repo_rel):
		return repo_rel
	return p


func _ready() -> void:
	if _started:
		return
	_started = true
	_harbour = get_parent() as Harbour
	_active = self
	_begin.call_deferred()


func _exit_tree() -> void:
	if _active == self and not _pending_reload:
		_active = null


func _begin() -> void:
	var loaded: Dictionary
	if not shot_data.is_empty():
		loaded = parse_shot_value(shot_data, str(shot_data.get("name", "shot")))
	else:
		loaded = load_shot_file(shot_path)
	if not loaded.ok:
		push_error("ShotDirector: %s" % loaded.error)
		_finish_all({"error": loaded.error, "total_frames": Engine.get_process_frames(), "stills": {}, "timed_out": [], "stuck": []})
		return
	_shots = loaded.shots
	_is_batch = loaded.is_batch
	if report_path == "" and loaded.report != "":
		report_path = loaded.report
	_shot_index = 0
	_run_current_shot()


func _run_current_shot() -> void:
	if _harbour == null or not is_instance_valid(_harbour):
		_finish_all({"error": "Harbour node missing", "total_frames": Engine.get_process_frames(), "stills": _all_stills, "timed_out": _all_timed_out, "stuck": _all_stuck})
		return
	# Wait one process frame so Harbour and all UI layers finish their first frame.
	await get_tree().process_frame
	var shot: Dictionary = _shots[_shot_index]
	var shot_name: String = shot.name
	var default_beat: float = shot.beat
	var default_timeout: float = shot.timeout
	var steps: Array = shot.steps
	var start_frame := Engine.get_process_frames()
	var stills := {}
	var timed_out: Array = []
	var stuck: Array = []

	for i in steps.size():
		var step = steps[i]
		if not (step is Dictionary):
			continue
		var res := await _run_step(step, i, shot_name, default_beat, default_timeout, stills)
		if res.get("timed_out", false):
			timed_out.append({"step": i, "action": res.action, "detail": res.get("detail", "")})
		if res.get("stuck", false):
			stuck.append({"step": i, "action": res.action, "detail": res.get("detail", "")})

	# Ensure the final visual state is drawn before closing the shot.
	await get_tree().process_frame
	var end_frame := Engine.get_process_frames()

	var srep := {
		"name": shot_name,
		"start_frame": start_frame,
		"end_frame": end_frame,
		"stills": stills,
		"timed_out": timed_out,
		"stuck": stuck,
	}
	_shot_reports.append(srep)
	for k in stills:
		var key: String = "%s/%s" % [shot_name, k] if _is_batch else str(k)
		_all_stills[key] = stills[k]
	for t in timed_out:
		var entry: Dictionary = t.duplicate()
		if _is_batch:
			entry["shot"] = shot_name
		_all_timed_out.append(entry)
	for st in stuck:
		var entry: Dictionary = st.duplicate()
		if _is_batch:
			entry["shot"] = shot_name
		_all_stuck.append(entry)

	_shot_index += 1
	if _shot_index < _shots.size():
		_reload_for_next_shot()
		return

	var final_report: Dictionary
	if _is_batch:
		final_report = {
			"total_frames": end_frame,
			"shots": _shot_reports,
			"stills": _all_stills,
			"timed_out": _all_timed_out,
			"stuck": _all_stuck,
		}
	else:
		final_report = {
			"name": shot_name,
			"start_frame": start_frame,
			"end_frame": end_frame,
			"total_frames": end_frame,
			"stills": stills,
			"timed_out": timed_out,
			"stuck": stuck,
		}
	_finish_all(final_report)


func _reload_for_next_shot() -> void:
	_pending_reload = true
	var tree := get_tree()
	if get_parent() != tree.root:
		reparent(tree.root)
	Game.new_game()
	Game.busy = false
	tree.change_scene_to_file.call_deferred(HARBOUR_SCENE)


func _finish_all(report: Dictionary) -> void:
	if _active == self:
		_active = null
	_pending_reload = false
	var out_path := report_path
	if out_path == "" and quit_on_finish:
		out_path = "user://shot_report.json"
	if out_path != "":
		_write_report(out_path, report)
	var should_quit := quit_on_finish
	finished.emit(report)
	if should_quit and is_instance_valid(self) and is_inside_tree():
		print("SHOT_REPORT %s" % out_path)
		# The report already ends at the last shot frame. Give Godot's mixer
		# time to release the looping stream before the movie driver shuts down.
		var sound := _harbour.get_node_or_null("HarbourSound") if is_instance_valid(_harbour) else null
		if sound:
			sound.queue_free()
		for i in 6:
			await get_tree().process_frame
		get_tree().quit(0)


func _write_report(path: String, report: Dictionary) -> void:
	var dir_path := path.get_base_dir()
	if dir_path != "":
		DirAccess.make_dir_recursive_absolute(dir_path)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("ShotDirector: cannot write report to %s" % path)
		return
	f.store_string(JSON.stringify(report, "\t") + "\n")
	f.close()


func _run_step(step: Dictionary, _idx: int, shot_name: String, default_beat: float, default_timeout: float, stills: Dictionary) -> Dictionary:
	if step.has("door"):
		# Cross a real door with confirm. Keep this director and the movie
		# clock alive while the outgoing room is freed.
		if get_parent() != get_tree().root:
			reparent(get_tree().root)
			_active = self
		await _step_press({"press":"confirm"})
		for i in 300:
			await get_tree().process_frame
			var next := get_tree().current_scene as Harbour
			if next and next.map_id == str(step.door) and not get_tree().root.has_node("MapPassage"):
				_harbour = next
				return {"action": "door"}
		return {"action": "door", "timed_out": true, "detail": str(step.door)}
	if step.has("walk_to"):
		return await _step_walk_to(step, default_timeout)
	if step.has("face"):
		return await _step_face(step)
	if step.has("press"):
		return await _step_press(step)
	if step.has("talk"):
		return await _step_talk(step, shot_name, default_beat, stills)
	if step.has("rehearse"):
		return await _step_rehearse(step, shot_name, stills)
	if step.has("battle"):
		return await _step_battle(step, shot_name, stills)
	if step.has("choose"):
		return await _step_choose(step)
	if step.has("wait"):
		return await _step_wait(step)
	if step.has("still"):
		return await _step_still(str(step.still), shot_name, stills)
	if step.has("open"):
		return await _step_open(str(step.open), float(step.get("timeout", DEFAULT_WAIT_TIMEOUT)))
	if step.has("close"):
		return await _step_close(str(step.close))
	if step.has("party"):
		# {"party": ["wick", "gull"], "resting": ["tinclaw"]}, all at level 12.
		# "xp" is how far past level 12 they are. "ask": true opens the page as if
		# the last one resting had just joined.
		for list in ["party", "resting"]:
			Game.state.set(list, step.get(list, []).map(func(id): return Creature.create(id, 12)))
			for c: Creature in Game.state.get(list):
				c.gain_xp(int(step.get("xp", 0)))
		if step.get("ask", false):
			_harbour.pause_menu.open_newcomer()
		return {"action": "party"}
	if step.has("controls"):
		# Recordings show the keys unless a list asks for "playstation" or "gamepad".
		Controls.use({"playstation": Controls.PLAYSTATION, "gamepad": Controls.GAMEPAD}.get(str(step.controls), Controls.KEYS))
		return {"action": "controls"}
	if step.has("options"):
		# {"options": {"battle_speed": "fast"}} for this recording only. Not saved.
		for key in step.options:
			Game.options.set(key, step.options[key])
		if step.options.has("graphics"):
			Game.options.apply_graphics(_harbour)
		return {"action": "options"}
	if step.has("recap"):
		# The note on loading, as if this were a save just opened.
		Game.recap_due = true
		_harbour._recap()
		return {"action": "recap"}
	if step.has("read"):
		# {"read": ["kit"]} marks those scenes as read before, so Run skips them.
		for label: String in step.read:
			for c: Dictionary in Game.story.get(label, []):
				Game.read.mark(Game.read.key(label, c.get("speaker", ""), c.get("text", "")))
		return {"action": "read"}
	if step.has("hold"):
		# {"hold": "run"} keeps an action down until {"release": "run"}.
		Input.action_press(str(step.hold))
		return {"action": "hold"}
	if step.has("release"):
		Input.action_release(str(step.release))
		return {"action": "release"}
	if step.has("weather"):
		var w := _harbour.get_node_or_null("CameraRig/Weather") as Weather
		if w:
			w.set_rain(str(step.weather) == "rain")
		return {"action": "weather", "weather": str(step.weather)}
	if step.has("set_flags"):
		return await _step_set_flags(step.set_flags)
	if step.has("clear_flags"):
		return await _step_clear_flags(step.clear_flags)
	if step.has("add_clues"):
		return await _step_add_clues(step.add_clues)
	if step.has("teleport"):
		return await _step_teleport(step)
	if step.has("dialogue"):
		return await _step_dialogue(str(step.dialogue))
	push_warning("ShotDirector: unknown step keys %s" % str(step.keys()))
	return {"action": "unknown"}


func _step_walk_to(step: Dictionary, default_timeout: float) -> Dictionary:
	var target_info := _resolve_point(step.walk_to)
	if not target_info.ok:
		return {"action": "walk_to", "timed_out": true, "detail": "unknown target %s" % str(step.walk_to)}
	var goal: Vector2 = target_info.xz
	var fallback_stop := DEFAULT_ACTOR_STOP_DIST if target_info.is_named else DEFAULT_STOP_DIST
	var stop_dist := float(step.get("stop_distance", fallback_stop))
	var run_mode := bool(step.get("run", false))
	var timeout := float(step.get("timeout", default_timeout))
	var stuck_timeout := float(step.get("stuck_timeout", DEFAULT_STUCK_TIMEOUT))
	var stop_on_busy := bool(step.get("stop_on_busy", true))
	var max_ticks := maxi(1, roundi(timeout * FIXED_FPS))
	var stuck_limit := maxi(1, roundi(stuck_timeout * FIXED_FPS))

	var rook := _harbour.rook
	var anchor := Vector2(rook.global_position.x, rook.global_position.z)
	var stuck_ticks := 0
	var elapsed := 0
	var result := {"action": "walk_to"}

	while true:
		if stop_on_busy and Game.busy:
			break
		var pos := Vector2(rook.global_position.x, rook.global_position.z)
		var diff := goal - pos
		var dist := diff.length()
		if dist <= stop_dist:
			break
		if pos.distance_to(anchor) >= STUCK_EPS:
			anchor = pos
			stuck_ticks = 0
		else:
			stuck_ticks += 1
			if stuck_ticks >= stuck_limit:
				result["stuck"] = true
				result["detail"] = "stopped %.2fm from target" % dist
				break
		if elapsed >= max_ticks:
			result["timed_out"] = true
			result["detail"] = "timeout %.2fm from target" % dist
			break
		rook.running = run_mode
		var scale := clampf((dist - stop_dist) / 0.25, 0.35, 1.0)
		rook.input_override = (diff / dist) * scale
		await get_tree().physics_frame
		elapsed += 1

	rook.input_override = null
	rook.running = false
	# Let Rook decelerate to rest so the idle sprite settles cleanly.
	for _i in 12:
		if Vector2(rook.velocity.x, rook.velocity.z).length() < 0.08:
			break
		await get_tree().physics_frame
	await get_tree().process_frame
	return result


func _step_face(step: Dictionary) -> Dictionary:
	var target = step.face
	var rook := _harbour.rook
	if target is String and Walker.DIRS.has(target):
		var d: Vector2 = Walker.DIRS[target]
		rook.face_toward(rook.global_position + Vector3(d.x, 0.0, d.y))
	else:
		var pt := _resolve_point(target)
		if pt.ok:
			rook.face_toward(Vector3(pt.xz.x, rook.global_position.y, pt.xz.y))
	await get_tree().physics_frame
	await get_tree().process_frame
	return {"action": "face"}


func _step_press(step: Dictionary) -> Dictionary:
	var action := str(step.press)
	var repeat := maxi(1, int(step.get("repeat", 1)))
	var gap := float(step.get("gap", 0.12))
	for i in repeat:
		await _press_action(action)
		if i + 1 < repeat and gap > 0.0:
			await _wait_seconds(gap)
	return {"action": "press"}


func _step_talk(step: Dictionary, shot_name: String, default_beat: float, stills: Dictionary) -> Dictionary:
	var cfg: Dictionary = step.talk if step.talk is Dictionary else {}
	var beat := float(cfg.get("beat", step.get("beat", default_beat)))
	var max_lines := int(cfg.get("lines", step.get("lines", 0)))
	var line_stills: Dictionary = cfg.get("stills", step.get("stills", {}))
	var open_timeout := float(cfg.get("timeout", step.get("timeout", DEFAULT_WAIT_TIMEOUT)))
	if not is_instance_valid(_harbour):
		return {"action": "talk"}  # Skipped to the end, and on to another map.
	var dlg := _harbour.dialogue
	if dlg == null:
		return {"action": "talk", "timed_out": true, "detail": "no DialogueBox"}

	if not dlg.is_open():
		await _press_action("confirm")
		var open_ticks := maxi(1, roundi(open_timeout * FIXED_FPS))
		var waited := 0
		while not dlg.is_open() and waited < open_ticks:
			await get_tree().physics_frame
			await get_tree().process_frame
			waited += 1
		if not dlg.is_open():
			return {"action": "talk", "timed_out": true, "detail": "dialogue did not open"}

	var line_num := 1
	var guard := 0
	while dlg.is_open() and not dlg.waiting_for_battle() and guard < 200:
		guard += 1
		if dlg.choice_pending():
			break
		var type_guard := 0
		while dlg.is_open() and not dlg.choice_pending() and not dlg.waiting_for_battle() and (dlg.in_beat() or dlg.call("_typing")) and type_guard < 1800:
			await get_tree().process_frame
			type_guard += 1
		if not dlg.is_open() or dlg.choice_pending() or dlg.waiting_for_battle():
			break

		# Capture any named still scheduled for this 1-based line number.
		for sname in line_stills:
			if int(line_stills[sname]) == line_num:
				await _capture_still(str(sname), shot_name, stills)

		# If caller asked to stop after N lines, pause here with line N fully typed.
		if max_lines > 0 and line_num >= max_lines:
			break

		if beat > 0.0:
			await _wait_seconds(beat)
		if not dlg.is_open() or dlg.choice_pending():
			break
		await _press_action("confirm")
		line_num += 1

	return {"action": "talk"}


## Run a move reel without changing the party, resolving turns or awarding XP.
## Moves on their own, with nothing at stake. `rehearse` leads against a
## Tinclaw, or "friends" and "foes" name everyone. A move is "flare", played by
## whoever knows it, or "e0 dive p0". "at" is the battle whose ground to use.
func _step_rehearse(step: Dictionary, shot_name: String, stills: Dictionary) -> Dictionary:
	var friends: Array = step.get("friends", [step.rehearse])
	var foes: Array = step.get("foes", ["tinclaw"])
	var moves: Array = step.get("moves", [])
	var cast := {}
	for i in friends.size():
		cast["p%d" % i] = str(friends[i])
	for i in foes.size():
		cast["e%d" % i] = str(foes[i])
	if Game.busy or moves.is_empty() or cast.values().any(func(id): return GameData.species(id).is_empty()):
		return {"action": "rehearse", "timed_out": true, "detail": "invalid rehearsal"}
	var plan := []
	for line: String in moves:
		var part := line.split(" ")
		var id: String = part[0] if part.size() == 1 else part[1]
		var who: String = part[0]
		if part.size() == 1:
			var knows := func(c): return id in Creature.create(cast[c], 12).moves
			var able: Array = cast.keys().filter(knows)
			who = able[0] if able else ""
		if not cast.has(who) or GameData.move(id).is_empty():
			return {"action": "rehearse", "timed_out": true, "detail": "unknown move " + line}
		plan.append([who, id, part[2] if part.size() > 2 else ("e0" if who[0] == "p" else "p0")])
	Game.busy = true
	var stage := _harbour.stage
	var ours := {}
	var theirs := {}
	for id: String in cast:
		(ours if id[0] == "p" else theirs)[id] = cast[id]
	await stage.enter(str(step.get("at", "lad_quay")), ours, theirs)
	for id in step.get("conditions", {}):
		stage.set_condition(id, 100, 100, step.conditions[id])
	await _wait_seconds(0.55)
	for turn: Array in plan:
		var who: String = turn[0]
		var id: String = turn[1]
		var about := GameData.move(id)
		var hit: bool = about.power > 0
		var mark := ("player_attack" if who[0] == "p" else "foe_attack") if id in BattleStage.STRIKES else id + "_cast"
		var capture := func(pose: String):
			if pose == mark:
				_capture_still(id, shot_name, stills)
		stage.pose_reached.connect(capture)
		await stage.use(who, id, turn[2], hit)
		stage.pose_reached.disconnect(capture)
		if hit:
			var at: Array = cast.keys().filter(func(c): return c[0] != who[0]) if about.get("all", false) else [turn[2]]
			for i in range(1, at.size()):
				stage.hurt(at[i], id)
			if step.get("impacts", false):
				var impact := func(pose: String):
					if pose.ends_with("_hurt"):
						_capture_still(id + "_impact", shot_name, stills)
				stage.pose_reached.connect(impact, CONNECT_ONE_SHOT)
			await stage.hurt(at[0], id)
		await _wait_seconds(0.56)
	await stage.exit()
	Game.busy = false
	return {"action": "rehearse"}


## Makes each listed choice, then plays well until the dialogue resumes.
## "then" can be "lose", or "befriend" to settle a wild fight that way. A choice is "p0 lunge e0", "end", "leave", or
## just "p2" to send someone in.
func _step_battle(step: Dictionary, shot_name: String, stills: Dictionary) -> Dictionary:
	var battle := _harbour.battle
	var dlg := _harbour.dialogue
	var choices: Array = step.battle
	if not dlg.waiting_for_battle():
		return {"action": "battle", "timed_out": true, "detail": "no encounter"}
	var labels: Dictionary = step.get("stills", {}).duplicate()
	var capture := func(pose: String):
		if labels.has(pose):
			var label := str(labels[pose])
			labels.erase(pose)
			_capture_still(label, shot_name, stills)
	_harbour.stage.pose_reached.connect(capture)
	var old_seed := battle.battle_seed
	var old_time := battle.text_time
	battle.battle_seed = int(step.get("seed", 7))
	battle.text_time = float(step.get("text_time", old_time))
	var beat := float(step.get("beat", 0.45))
	var turn := 0
	var remaining := roundi(float(step.get("timeout", 120.0)) * FIXED_FPS)
	var detail := ""
	while dlg.waiting_for_battle() and remaining > 0:
		if battle.replacing():
			capture.call("replace")
			await _wait_seconds(beat)
			var id: String = str(choices[turn]) if turn < choices.size() else battle.rules.reserves()[0].id
			turn += 1
			if not battle.send_in(id):
				detail = "can't send in %s" % id
				break
		elif battle.pending():
			var c := _battle_choice(battle, choices, turn, str(step.get("then", "win")))
			capture.call("menu")
			await _wait_seconds(beat)
			var accepted := false
			if c[0] == "end":
				accepted = battle.end_turn()
			elif c[0] == "leave":
				accepted = battle.leave()
			elif c.size() == 3 and c[2] in battle.rules.targets(c[0], c[1]):
				battle.hud.show_choice(c[0], c[1], c[2])
				capture.call("aim")
				capture.call(c[1])
				await _wait_seconds(beat)
				accepted = battle.choose(c[0], c[1], c[2])
			if not accepted:
				detail = "rejected %s on choice %d" % [" ".join(c), turn]
				break
			turn += 1
		await get_tree().process_frame
		remaining -= 1
	_harbour.stage.pose_reached.disconnect(capture)
	battle.battle_seed = old_seed
	battle.text_time = old_time
	if remaining <= 0:
		detail = "battle timed out"
	elif detail == "" and not labels.is_empty():
		detail = "missing poses " + str(labels.keys())
	return {"action": "battle", "timed_out": detail != "", "detail": detail}


func _battle_choice(battle: BattleScene, choices: Array, turn: int, then: String) -> PackedStringArray:
	if turn < choices.size():
		return str(choices[turn]).split(" ", false)
	var r := battle.rules
	var foe: BattleRules.Unit = r.units.e0
	if then == "befriend" and (foe.hp * 2 <= foe.top or foe.open > 0):
		var kind := ["rook", "befriend", r.friend_action]
		return PackedStringArray(kind if "rook" in r.left_to_act() else ["end"])
	var planned := BattlePilot.plan(r) if then != "lose" else []
	return PackedStringArray(planned[0] if not planned.is_empty() else ["end"])


func _step_choose(step: Dictionary) -> Dictionary:
	var idx := int(step.choose)
	var timeout := float(step.get("timeout", DEFAULT_WAIT_TIMEOUT))
	var beat := float(step.get("beat", 0.25))
	var dlg := _harbour.dialogue
	if dlg == null:
		return {"action": "choose", "timed_out": true, "detail": "no DialogueBox"}

	var max_ticks := maxi(1, roundi(timeout * FIXED_FPS))
	var waited := 0
	while not dlg.choice_pending() and waited < max_ticks:
		await get_tree().physics_frame
		await get_tree().process_frame
		waited += 1
	if not dlg.choice_pending():
		return {"action": "choose", "timed_out": true, "detail": "no choice menu pending"}

	if beat > 0.0:
		await _wait_seconds(beat)
	# Visibly move the highlight cursor before committing deterministically.
	for _i in idx:
		await _press_action("move_down")
		if beat > 0.0:
			await _wait_seconds(minf(beat, 0.15))
	if beat > 0.0:
		await _wait_seconds(minf(beat, 0.2))
	dlg.choose(idx)
	await get_tree().process_frame
	return {"action": "choose"}


func _step_wait(step: Dictionary) -> Dictionary:
	await _wait_seconds(float(step.wait))
	return {"action": "wait"}


func _step_still(still_name: String, shot_name: String, stills: Dictionary) -> Dictionary:
	await _capture_still(still_name, shot_name, stills)
	return {"action": "still"}


func _step_open(kind: String, timeout: float) -> Dictionary:
	var max_ticks := maxi(1, roundi(timeout * FIXED_FPS))
	var waited := 0
	match kind:
		"case_file":
			if _harbour.case_ui != null and not _harbour.case_ui.is_open():
				await _press_action("case_file")
				while not _harbour.case_ui.is_open() and waited < max_ticks:
					await get_tree().physics_frame
					await get_tree().process_frame
					waited += 1
			if _harbour.case_ui == null or not _harbour.case_ui.is_open():
				return {"action": "open", "timed_out": true, "detail": "case_file did not open"}
		"pause":
			if _harbour.pause_menu != null and not _harbour.pause_menu.is_open():
				await _press_action("pause")
				while not _harbour.pause_menu.is_open() and waited < max_ticks:
					await get_tree().physics_frame
					await get_tree().process_frame
					waited += 1
			if _harbour.pause_menu == null or not _harbour.pause_menu.is_open():
				return {"action": "open", "timed_out": true, "detail": "pause did not open"}
		_:
			return {"action": "open", "timed_out": true, "detail": "unknown ui '%s'" % kind}
	return {"action": "open"}


func _step_close(kind: String) -> Dictionary:
	if (kind == "case_file" or kind == "any" or kind == "true") and _harbour.case_ui != null and _harbour.case_ui.is_open():
		_harbour.case_ui.close()
	if (kind == "pause" or kind == "any" or kind == "true") and _harbour.pause_menu != null and _harbour.pause_menu.is_open():
		_harbour.pause_menu.close()
	await get_tree().process_frame
	return {"action": "close"}


func _step_set_flags(flags) -> Dictionary:
	if flags is Array:
		for f in flags:
			Game.state.set_flag(str(f))
	elif flags is String:
		Game.state.set_flag(flags)
	_harbour.refresh()
	await get_tree().process_frame
	return {"action": "set_flags"}


func _step_clear_flags(flags) -> Dictionary:
	if flags is Array:
		for f in flags:
			Game.state.set_flag(str(f), false)
	elif flags is String:
		Game.state.set_flag(flags, false)
	_harbour.refresh()
	await get_tree().process_frame
	return {"action": "clear_flags"}


func _step_add_clues(clues) -> Dictionary:
	if clues is Array:
		for c in clues:
			Game.state.case_file.add_clue(str(c))
	elif clues is String:
		Game.state.case_file.add_clue(clues)
	await get_tree().process_frame
	return {"action": "add_clues"}


func _step_teleport(step: Dictionary) -> Dictionary:
	var coords = step.teleport
	if not (coords is Array) or coords.size() < 2:
		return {"action": "teleport", "timed_out": true, "detail": "teleport requires [x, z] or [x, y, z]"}
	var x := float(coords[0])
	var y := 0.05 if coords.size() == 2 else float(coords[1])
	var z := float(coords[1]) if coords.size() == 2 else float(coords[2])
	var rook := _harbour.rook
	var wick := _harbour.wick
	rook.velocity = Vector3.ZERO
	rook.global_position = Vector3(x, y, z)
	rook.reset_physics_interpolation()
	if wick != null:
		wick.velocity = Vector3.ZERO
		wick.global_position = rook.global_position + Vector3(-1.0, 0.0, 0.0)
		if wick is Follower:
			(wick as Follower)._trail.clear()
		wick.reset_physics_interpolation()
	if bool(step.get("snap_camera", true)):
		var rig := _harbour.get_node_or_null("CameraRig") as CameraRig
		if rig != null:
			rig.global_position = rig._goal()
			rig.reset_physics_interpolation()
	await get_tree().physics_frame
	await get_tree().process_frame
	return {"action": "teleport"}


func _step_dialogue(label: String) -> Dictionary:
	_harbour.dialogue_requested.emit(label)
	await get_tree().process_frame
	return {"action": "dialogue"}


func _capture_still(still_name: String, shot_name: String, stills: Dictionary) -> void:
	await get_tree().process_frame
	var frame := Engine.get_process_frames()
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		frame = Engine.get_process_frames()
		if stills_dir != "":
			var dir := stills_dir.path_join(shot_name) if _is_batch else stills_dir
			DirAccess.make_dir_recursive_absolute(dir)
			var img := get_viewport().get_texture().get_image()
			if img != null:
				img.save_png(dir.path_join(still_name + ".png"))
	stills[still_name] = frame


func _press_action(action: String) -> void:
	# Align to the start of a process frame (before _process runs) so every
	# node sees is_action_just_pressed(action) exactly once.
	await get_tree().process_frame
	Input.action_press(action)
	await get_tree().process_frame
	Input.action_release(action)
	await get_tree().process_frame


func _wait_seconds(secs: float) -> void:
	if secs <= 0.0:
		return
	var ticks := maxi(1, roundi(secs * FIXED_FPS))
	for _i in ticks:
		await get_tree().physics_frame
	await get_tree().process_frame


func _resolve_point(target) -> Dictionary:
	if target is Array and target.size() >= 2:
		var x := float(target[0])
		var z := float(target[1]) if target.size() == 2 else float(target[2])
		return {"ok": true, "xz": Vector2(x, z), "is_named": false}
	if target is String:
		var key: String = (target as String).to_lower()
		var actor := _harbour.actor_named(key)
		if actor != null:
			return {"ok": true, "xz": Vector2(actor.global_position.x, actor.global_position.z), "is_named": true}
		for t in _harbour.triggers():
			if t.trigger_id.to_lower() == key or t.dlg_label.to_lower() == key or t.name.to_lower() == key:
				return {"ok": true, "xz": Vector2(t.global_position.x, t.global_position.z), "is_named": true}
	return {"ok": false, "xz": Vector2.ZERO, "is_named": false}
