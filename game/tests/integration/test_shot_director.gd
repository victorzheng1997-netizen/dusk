extends RefCounted
## Headless integration and unit tests for ShotDirector.

const HARBOUR := "res://maps/harbour.tscn"
const SAVE := "user://test_shot_director_save.json"

var _old_save := ""


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _spawn(args := PackedStringArray()) -> Harbour:
	_old_save = Game.save_path
	Game.save_path = SAVE
	Game.new_game()
	Game.busy = false
	Game.state.set_flag("intro_done")
	var h: Harbour = load(HARBOUR).instantiate()
	h.run_dialogue = true
	h.dev_args = args
	_tree().root.add_child(h)
	return h


func _done(h: Harbour) -> void:
	if is_instance_valid(h):
		h.queue_free()
		await _tree().process_frame
	Game.busy = false
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	Game.save_path = _old_save


func _run_shot(h: Harbour, data: Dictionary) -> Dictionary:
	var d := ShotDirector.new()
	d.shot_data = data
	d.quit_on_finish = false
	h.add_child(d)
	var report: Dictionary = await d.finished
	return report


func test_parse_shot_formats():
	var arr := ShotDirector.parse_shot_value([{"wait": 0.1}], "clip")
	T.ok(arr.ok, "bare step array")
	T.ok(not arr.is_batch)
	T.eq(arr.shots.size(), 1)
	T.eq(arr.shots[0].name, "clip")

	var single := ShotDirector.parse_shot_value({"name": "demo", "beat": 0.5, "steps": [{"wait": 0.1}]})
	T.ok(single.ok, "single shot dict")
	T.eq(single.shots[0].beat, 0.5)

	var batch := ShotDirector.parse_shot_value({"shots": [{"name": "a", "steps": []}, {"name": "b", "steps": []}]})
	T.ok(batch.ok, "batch dict")
	T.ok(batch.is_batch)
	T.eq(batch.shots.size(), 2)

	var bad := ShotDirector.parse_shot_value({"foo": 1})
	T.ok(not bad.ok, "missing steps fails")

	var empty_batch := ShotDirector.parse_shot_value({"shots": []})
	T.ok(not empty_batch.ok, "empty shots fails")


func test_walk_to_and_face():
	var h := _spawn()
	var rep := await _run_shot(h, {
		"name": "walk_test",
		"steps": [
			{"walk_to": [2.0, 1.0]},
			{"face": [2.0, -2.0]},
			{"still": "arrived"},
		],
	})
	T.eq(rep.timed_out, [], "no timeouts")
	T.eq(rep.stuck, [], "not stuck")
	T.ok(absf(h.rook.global_position.x - 2.0) <= 0.3, "rook reached x=2.0")
	T.ok(absf(h.rook.global_position.z - 1.0) <= 0.3, "rook reached z=1.0")
	T.eq(h.rook.facing, "up", "rook faced north")
	T.eq(h.rook.input_override, null, "input_override cleared")
	T.ok(rep.stills.has("arrived"), "still recorded")
	await _done(h)


func test_walk_to_stuck_finishes_cleanly():
	var h := _spawn()
	# Walk straight south into the quay edge wall (z=2.6 blocks movement).
	var rep := await _run_shot(h, {
		"name": "stuck_test",
		"steps": [
			{"walk_to": [0.0, 8.0], "stuck_timeout": 0.25, "timeout": 5.0},
		],
	})
	T.eq(rep.timed_out, [], "stuck stops before timeout")
	T.eq(rep.stuck.size(), 1, "recorded stuck step")
	T.eq(h.rook.input_override, null, "input_override cleared after stuck")
	await _done(h)


func test_walk_to_timeout():
	var h := _spawn()
	var rep := await _run_shot(h, {
		"name": "timeout_test",
		"steps": [
			{"walk_to": [12.0, 1.0], "timeout": 0.15},
		],
	})
	T.eq(rep.timed_out.size(), 1, "recorded timeout")
	T.eq(rep.timed_out[0].action, "walk_to")
	T.eq(h.rook.input_override, null)
	await _done(h)


func test_talk_tobias_with_mid_still():
	var h := _spawn()
	var rep := await _run_shot(h, {
		"name": "tobias_test",
		"beat": 0.05,
		"steps": [
			{"teleport": [5.5, 1.0]},
			{"walk_to": [7.2, 1.0], "stop_distance": 1.0},
			{"face": [7.2, 1.0]},
			{"talk": true, "lines": 3},
			{"still": "tobias_mid"},
			{"talk": true},
		],
	})
	T.eq(rep.timed_out, [], "no timeouts")
	T.ok(not h.dialogue.is_open(), "dialogue closed")
	T.ok(Game.state.has_flag("met_keeper"), "met_keeper flag set")
	T.ok(Game.state.case_file.has_clue("keepers_lamp"), "keepers_lamp clue added")
	T.ok(rep.stills.has("tobias_mid"), "mid-dialogue still recorded")
	T.ok(rep.stills["tobias_mid"] > rep.start_frame and rep.stills["tobias_mid"] < rep.end_frame, "still frame within shot")
	await _done(h)


func test_talk_inline_stills():
	var h := _spawn()
	var rep := await _run_shot(h, {
		"name": "inline_still",
		"steps": [
			{"teleport": [6.2, 1.0]},
			{"face": [7.2, 1.0]},
			{"talk": {"beat": 0.05, "stills": {"line_two": 2, "line_five": 5}}},
		],
	})
	T.eq(rep.timed_out, [], "no timeouts")
	T.ok(rep.stills.has("line_two") and rep.stills.has("line_five"), "inline stills recorded")
	T.ok(rep.stills["line_five"] > rep.stills["line_two"], "line 5 frame after line 2")
	await _done(h)


func test_choice_menu_gull():
	var h := _spawn()
	var rep := await _run_shot(h, {
		"name": "gull_choice",
		"beat": 0.05,
		"steps": [
			{"set_flags": ["lad_gone"]},
			{"teleport": [19.6, 1.6]},
			{"face": [20.5, 1.6]},
			{"talk": true},
			{"choose": 1, "beat": 0.05},
			{"talk": true},
			{"choose": 1, "beat": 0.05},
			{"talk": true},
		],
	})
	T.eq(rep.timed_out, [], "no timeouts on gull choices")
	T.ok(not h.dialogue.is_open(), "dialogue finished")
	T.ok(Game.state.has_flag("gull_befriended"), "gull befriended via choices")
	T.eq(Game.state.party.size(), 2, "gull joined party")
	await _done(h)


func test_open_case_file_and_pause():
	var h := _spawn()
	var rep := await _run_shot(h, {
		"name": "ui_test",
		"steps": [
			{"add_clues": ["keepers_lamp", "new_boards"]},
			{"open": "case_file"},
			{"still": "case_open"},
			{"press": "move_down"},
			{"close": "case_file"},
			{"open": "pause"},
			{"still": "pause_open"},
			{"close": "pause"},
		],
	})
	T.eq(rep.timed_out, [], "no timeouts")
	T.ok(not h.case_ui.is_open(), "case_file closed")
	T.ok(not h.pause_menu.is_open(), "pause closed")
	T.ok(rep.stills.has("case_open") and rep.stills.has("pause_open"), "ui stills recorded")
	T.ok(not Game.busy, "not busy after closing menus")
	await _done(h)


func test_set_flags_refreshes_npcs():
	var h := _spawn()
	T.ok(h.find_npc("lad").visible, "lad starts visible")
	var rep := await _run_shot(h, {
		"name": "flags_test",
		"steps": [
			{"set_flags": ["lad_gone"]},
		],
	})
	T.eq(rep.timed_out, [])
	T.ok(not h.find_npc("lad").visible, "lad hidden after set_flags")
	await _done(h)


func test_deterministic_frame_counts():
	var shot := {
		"name": "det",
		"beat": 0.1,
		"steps": [
			{"teleport": [5.2, 1.0]},
			{"walk_to": [6.2, 1.0]},
			{"face": [7.2, 1.0]},
			{"still": "before"},
			{"talk": true, "lines": 2},
			{"still": "mid"},
			{"talk": true},
			{"wait": 0.2},
			{"still": "after"},
		],
	}
	var h1 := _spawn()
	var r1 := await _run_shot(h1, shot)
	await _done(h1)

	var h2 := _spawn()
	var r2 := await _run_shot(h2, shot)
	await _done(h2)

	T.eq(r1.end_frame - r1.start_frame, r2.end_frame - r2.start_frame, "identical shot duration")
	for k in ["before", "mid", "after"]:
		T.eq(r1.stills[k] - r1.start_frame, r2.stills[k] - r2.start_frame, "identical still offset for %s" % k)


func test_cli_hook_loads_file_and_writes_report():
	var shot_file := "user://test_shot_cli.json"
	var report_file := "user://test_shot_cli_report.json"
	var f := FileAccess.open(shot_file, FileAccess.WRITE)
	f.store_string(JSON.stringify({
		"name": "cli_test",
		"steps": [
			{"wait": 0.1},
			{"still": "snap"},
		],
	}))
	f.close()

	var h := _spawn(PackedStringArray([
		"--dev-shot=" + shot_file,
		"--dev-shot-report=" + report_file,
	]))
	var d := h.get_node_or_null("ShotDirector") as ShotDirector
	T.ok(d != null, "Harbour attached ShotDirector from --dev-shot=")
	var rep: Dictionary = await d.finished
	T.ok(FileAccess.file_exists(report_file), "report file written")
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(report_file))
	T.ok(parsed is Dictionary, "report is valid JSON object")
	T.eq(parsed.name, "cli_test")
	T.eq(int(parsed.stills["snap"]), int(rep.stills["snap"]))

	await _done(h)
	DirAccess.remove_absolute(shot_file)
	DirAccess.remove_absolute(report_file)


func test_walk_to_actor_name_and_clear_flags():
	var h := _spawn()
	var rep := await _run_shot(h, {
		"name": "named_walk",
		"steps": [
			{"set_flags": ["lad_gone"]},
			{"clear_flags": ["lad_gone"]},
			{"teleport": [5.0, 1.0]},
			{"walk_to": "tobias"},
			{"face": "tobias"},
		],
	})
	T.eq(rep.timed_out, [], "no timeout walking to named actor")
	T.eq(rep.stuck, [], "not stuck walking to named actor")
	T.ok(h.find_npc("lad").visible, "lad visible again after clear_flags")
	var dist := Vector2(h.rook.global_position.x - 7.2, h.rook.global_position.z - 1.0).length()
	T.ok(dist <= Harbour.REACH, "within interact reach of tobias (%.2fm)" % dist)
	T.eq(h.rook.facing, "right", "facing tobias")
	await _done(h)


func test_dialogue_step_direct_label():
	var h := _spawn()
	var rep := await _run_shot(h, {
		"name": "direct_dlg",
		"beat": 0.05,
		"steps": [
			{"dialogue": "keeper_again"},
			{"still": "keeper_line"},
			{"talk": true},
		],
	})
	T.eq(rep.timed_out, [], "no timeouts on direct dialogue")
	T.ok(not h.dialogue.is_open(), "dialogue closed cleanly")
	T.ok(rep.stills.has("keeper_line"), "still captured")
	await _done(h)


func test_director_can_choose_moves_and_resume_dialogue():
	var h := _spawn()
	var rep := await _run_shot(h, {
		"name": "lad", "beat": 0.0,
		"steps": [
			{"teleport": [15.9, 1.7]}, {"face": "lad"}, {"talk": true},
			{"battle": [1], "beat": 0.05, "text_time": 0.01,
				"stills": {"menu": "pick", "player_attack": "lunge", "foe_hurt": "hit"}},
			{"talk": true}, {"walk_to": [18.5, 1.7]},
		],
	})
	T.eq(rep.timed_out, [])
	T.eq(rep.stuck, [])
	T.ok(rep.stills.pick < rep.stills.lunge and rep.stills.lunge < rep.stills.hit)
	T.ok(Game.state.case_file.has_clue("working_late") and h.rook.position.x > 18.0)
	T.ok(not Game.busy and not h.dialogue.is_open())
	await _done(h)


## Run the same route as the delivered film. With the intro started, the
## route must earn each clue, cross the barricade and use the live case UI.
func test_harbour_ending_walkthrough():
	var shot := ShotDirector.load_shot_file("tools/shots/harbour_ending.json")
	T.ok(shot.ok, "harbour ending shot exists")
	if not shot.ok:
		return
	var h := _spawn()
	Game.state.set_flag("intro_done", false)
	var route: Dictionary = shot.shots[0]
	for step in route.steps:
		for cheat in ["set_flags", "add_clues", "teleport", "clear_flags"]:
			T.ok(not step.has(cheat), "earn the ending without " + cheat)
		if step.has("dialogue"):
			T.eq(step.dialogue, "intro")
	var rep := await _run_shot(h, route)
	T.eq(rep.stuck, [])
	T.eq(rep.timed_out, [])
	for flag in ["intro_done", "lad_gone", "gull_befriended", "quay_steps_searched", "ded_sabotage", "slice_complete"]:
		T.ok(Game.state.has_flag(flag), flag)
	T.eq(Game.state.case_file.clues, ["new_boards", "keepers_lamp", "changed_lock", "working_late", "sawn_planks"])
	T.eq(Game.state.case_file.deductions, ["d_sabotage"])
	T.eq(Game.state.party.size(), 2)
	T.ok(h.get_node("World/Landing/PlankEnds").visible)
	T.ok(not h.get_node("Triggers/QuaySteps").is_active(Game.state))
	T.ok(Game.busy and h.dialogue.ending.visible and not h.case_ui.is_open())
	T.eq(h.dialogue.visible_text(), "Ada's cottage")
	T.eq(h.wick.facing, "up")
	T.ok(not h.interact(), "card holds the input lock")
	# Confirm returns control, saves the complete result, and frees the camera.
	await _run_shot(h, {"steps": [{"press": "confirm"}, {"wait": 0.95}]})
	T.ok(not h.dialogue.ending.visible and not h.dialogue.is_open() and not Game.busy)
	T.ok(not h.get_node("CameraRig")._framing)
	T.ok(h.wick.input_override == null and h.wick.is_physics_processing())
	var saved := SaveSystem.load_state(SAVE)
	T.ok(saved != null and saved.has_flag("slice_complete"))
	if saved:
		T.eq(saved.case_file.deductions, ["d_sabotage"])
		T.eq(saved.party.size(), 2)
		if saved.party.size() == 2:
			T.eq(saved.party[1].species_id, "gull")
	T.eq(Game.make_deduction("new_boards", "sawn_planks"), "", "no second ending")
	await _done(h)


func test_gull_refusals_and_retry():
	var h := _spawn()
	var rep := await _run_shot(h, {"beat": 0.0, "steps": [
		{"set_flags": ["lad_gone"]}, {"teleport": [19.4, 1.6]}, {"face": "gull"},
		{"talk": true}, {"choose": 0, "beat": 0}, {"talk": true},
		{"talk": true}, {"choose": 1, "beat": 0}, {"talk": true},
		{"choose": 0, "beat": 0}, {"talk": true}, {"wait": 0.9},
	]})
	T.eq(rep.timed_out, [])
	T.ok(not Game.state.has_flag("gull_befriended"))
	T.eq(Game.state.party.size(), 1)
	T.ok(h.find_npc("gull").get_node("Sprite").is_visible_in_tree())
	T.ok(not h.get_node("GullScene/Guide").visible)
	T.ok(not h.get_node("World/Landing/PlankEnds").visible)
	T.ok(not h.get_node("CameraRig")._framing)
	T.ok(h.interact() and h.dialogue.speaker_name() == "Gull")
	await _done(h)


func test_battle_moves_rehearsal_leaves_party_and_story_alone():
	var shot := ShotDirector.load_shot_file("tools/shots/battle_moves.json")
	T.ok(shot.ok)
	if not shot.ok:
		return
	var h := _spawn()
	var wick: Creature = Game.state.party[0]
	var hp := wick.hp
	var rep := await _run_shot(h, shot.shots[0])
	T.eq(rep.timed_out, [])
	T.eq(rep.stuck, [])
	T.eq(rep.stills.size(), 10)
	for step in shot.shots[0].steps:
		for move in step.get("moves", []):
			T.ok(rep.stills.has(move), move)
	T.eq(Game.state.party.size(), 1)
	T.eq(Game.state.party[0], wick)
	T.eq(wick.hp, hp)
	T.ok(not Game.busy and not Game.state.has_flag("lad_gone"))
	T.eq(h.stage.get_child_count(), 0)
	await _done(h)
