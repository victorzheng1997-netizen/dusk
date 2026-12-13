extends RefCounted
## Exercise the same routes as the movies, with no teleports or story cheats.

const NAV := preload("res://tests/harbour_nav.gd")
const SAVE := "user://cottage_visit_test.json"
var tree := Engine.get_main_loop() as SceneTree
var old_state := Game.state
var old_path := Game.save_path
var old_busy := Game.busy


func _start() -> void:
	Game.new_game()
	Game.save_path = SAVE
	Game.busy = false
	Game.state.set_flag("intro_done")


func _clean() -> void:
	if tree.current_scene:
		tree.current_scene.free()
	Game.busy = old_busy
	Game.save_path = old_path
	Game.state = old_state
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)


func _route(id: String) -> void:
	var data: Dictionary = ShotDirector.load_shot_file("tools/shots/" + id + ".json").shots[0]
	for step in data.steps:
		for op in ["set_flags", "clear_flags", "teleport", "add_clues", "dialogue"]:
			T.ok(not step.has(op), "earn each step")
		if step.has("talk"):
			step.beat = 0.01
	_start()
	T.eq(Game.travel("harbour", Vector3.INF, Vector2.DOWN), OK)
	await tree.scene_changed
	var director := ShotDirector.new()
	director.shot_data = data
	director.quit_on_finish = false
	tree.current_scene.add_child(director)
	var report: Dictionary = await director.finished
	T.eq(report.stuck, [])
	T.eq(report.timed_out, [])
	director.queue_free()
	for f in ["ada_key", "homecoming"]:
		T.ok(Game.state.has_flag(f), f)
	T.ok(not Game.busy)
	T.eq(Game.state.case_file.clues.count("changed_lock"), 1)


func test_kit_to_upstairs_and_continue():
	await _route("homecoming")
	T.ok(Game.state.has_flag("photo_seen"))
	T.ok(Game.state.has_flag("ribbon_seen"))
	T.ok(Game.state.has_flag("kit_confided"))
	var h := tree.current_scene as Harbour
	T.eq(Game.state.map, "bedroom")
	var at := h.rook.position
	var facing := h.rook.facing_vec
	T.eq(Game.save_now(), OK)
	h.free()
	Game.new_game()
	T.ok(Game.continue_game())
	T.eq(tree.change_scene_to_file(Game.map_path(Game.state.map)), OK)
	await tree.scene_changed
	h = tree.current_scene
	T.ok(at.distance_to(h.rook.position) < 0.05)
	T.ok(facing.is_equal_approx(h.rook.facing_vec))
	T.ok(not Game.busy)
	T.ok(not h.has_node("Homecoming"))
	_clean()


func test_direct_question_to_evidence_and_back():
	await _route("adas_note")
	var saved := SaveSystem.load_state(SAVE)
	T.eq(saved.map, "harbour")
	T.ok(not saved.has_flag("kit_confided"))
	T.ok(saved.has_flag("asked_kit"))
	T.ok(saved.has_flag("ded_meeting"))
	T.eq(saved.case_file.deductions, ["d_meeting"])
	T.eq(saved.case_file.clues, ["keepers_lamp", "changed_lock", "ada_note"])
	_clean()


func test_every_room_interaction_reachable_and_can_return():
	_start()
	for id in ["cottage", "bedroom"]:
		var h: Harbour = load(Game.map_path(id)).instantiate()
		h.run_dialogue = false
		tree.root.add_child(h)
		await tree.physics_frame
		await tree.physics_frame
		var nav := NAV.new(h, h.rook.position)
		T.eq(nav.pockets(), [])
		T.ok(nav.ground.size() > 480)
		for spot in h.triggers():
			T.ok(not nav.spots_for(spot).is_empty(), spot.dlg_label)
			T.ok(MapPassage.available(spot.dlg_label) or Game.story.has(spot.dlg_label))
		for cell in nav.ground:
			T.ok(h._footing(h.rook, nav.point(cell)).is_finite(), str(cell))
		h.free()
	_clean()


func test_returning_downstairs_faces_the_room_and_does_not_restart():
	_start()
	Game.state.set_flag("ada_key")
	Game.state.set_flag("homecoming")
	T.eq(Game.travel("bedroom", Vector3(3.3, 0, 2.32), Vector2.DOWN), OK)
	await tree.scene_changed
	var h := tree.current_scene as Harbour
	T.ok(h.interact())
	T.ok(Game.busy)
	T.ok(not h.interact(), "only one transition")
	for i in 55:
		await tree.process_frame
	h = tree.current_scene
	T.eq(h.map_id, "cottage")
	T.eq(h.rook.facing, "down")
	T.ok(not Game.busy and not h.has_node("Homecoming"))
	T.ok(h.rook.position.distance_to(Vector3(5, 0, 1.15)) < 0.06)
	T.eq(SaveSystem.load_state(SAVE).map, "cottage")
	_clean()


func test_quitting_during_search_restarts_at_door_then_never_repeats():
	_start()
	Game.state.set_flag("ada_key")
	T.eq(Game.travel("cottage", Vector3(0, 0, 2.4), Vector2.UP), OK)
	await tree.scene_changed
	for i in 83:
		await tree.physics_frame
	var h := tree.current_scene as Harbour
	T.ok(h.has_node("Homecoming") and Game.busy)
	T.ok(not h.interact())
	var saved := SaveSystem.load_state(SAVE)
	T.ok(not saved.has_flag("homecoming"))
	T.ok(saved.position.distance_to(Vector3(0, 0, 2.4)) < 0.06)
	h.free()
	Game.busy = false
	T.ok(Game.continue_game())
	T.eq(tree.change_scene_to_file(Game.map_path(Game.state.map)), OK)
	await tree.scene_changed
	h = tree.current_scene
	var peak := 0.0
	for i in 850:
		peak = maxf(peak, h.wick.position.y)
		if h.dialogue.is_open():
			break
		await tree.physics_frame
	T.ok(peak > 2.4, "Wick went upstairs")
	T.ok(h.dialogue.is_open() and h.wick.visible)
	T.ok(h.wick.position.distance_to(h.rook.position) < 1.5)
	for i in 10:
		h.dialogue.advance()
	await tree.process_frame
	T.ok(not Game.busy and h.wick.input_override == null and h.rook.input_override == null)
	T.ok(SaveSystem.load_state(SAVE).has_flag("homecoming"))
	_clean()


func test_completed_quay_save_keeps_party_and_opens_kit():
	_start()
	var old := FileAccess.open(SAVE, FileAccess.WRITE)
	old.store_string(preload("res://tests/integration/test_map_travel.gd").OLD_V2 % '"map":"harbour",')
	old.close()
	T.ok(Game.continue_game())
	T.eq(tree.change_scene_to_file(Game.map_path(Game.state.map)), OK)
	await tree.scene_changed
	var h := tree.current_scene as Harbour
	h.dialogue_requested.emit("kit")
	for i in 100:
		if not h.dialogue.is_open():
			break
		if h.dialogue.choice_pending():
			h.dialogue.choose(0)
		else:
			h.dialogue.advance()
	T.ok(not h.dialogue.is_open(), "Kit finishes before the autosave is read")
	var saved := SaveSystem.load_state(SAVE)
	T.ok(saved.has_flag("ada_key") and saved.has_flag("slice_complete"))
	T.eq(saved.case_file.deductions, ["d_sabotage"])
	T.eq(saved.party.size(), 2)
	T.eq(saved.party[0].hp, 21)
	T.eq(saved.party[1].species_id, "gull")
	T.ok(not Game.busy)
	_clean()


func _read_scene(s: GameStateData, label: String) -> String:
	var runner := DlgRunner.new(Game.story, s)
	T.ok(runner.start(label))
	var lines := ""
	for i in 60:
		var event := runner.next()
		if event.t == "end":
			return lines
		lines += event.get("text", "") + "\n"
	T.ok(false, "unexpected choice or cycle at " + label)
	return lines


func test_second_discovery_points_to_the_works_in_both_orders():
	for home_first in [true, false]:
		var s := GameStateData.new()
		s.set_flag("gull_befriended")
		s.set_flag("spoke_grace")
		var note := ""
		var steps := ""
		if home_first:
			note = _read_scene(s, "ada_note")
			steps = _read_scene(s, "quay_steps")
		else:
			steps = _read_scene(s, "quay_steps")
			note = _read_scene(s, "ada_note")
		T.ok("Nell" in note and "marsh" in (steps if home_first else note))
		T.ok(s.case_file.has_clue("ada_note") and s.case_file.has_clue("sawn_planks"))


func test_trust_and_insurance_pay_off_after_a_reload():
	var s := GameStateData.new()
	s.set_flag("kit_confided")
	s.set_flag("ded_meeting")
	s.set_flag("met_bryony")
	s.set_flag("coyle_insurance")
	_read_scene(s, "kit")
	T.ok(s.has_flag("kit_tomorrow"))
	_read_scene(s, "bryony")
	T.ok(not s.has_flag("window_confirmed"))
	s.set_flag("read_ledger")
	s = GameStateData.from_dict(s.to_dict())
	T.ok("September" in _read_scene(s, "bryony"))
	T.ok(s.has_flag("window_confirmed") and s.has_flag("kit_tomorrow"))
	T.ok("September" not in _read_scene(s, "bryony"))


func test_skipped_pier_stays_in_the_notebook_until_examined():
	var s := GameStateData.new()
	s.set_flag("gull_befriended")
	s.case_file.add_clue("ada_note")
	T.ok("end of that pier" in _read_scene(s, "quay_steps"))
	var pages := preload("res://case/case_pages.gd")
	var quay := func(): return pages.places(s).filter(func(p): return p.id == "harbour")[0].text
	T.ok("end of the pier" in quay.call() and "marsh" not in quay.call())
	T.ok("where those planks came from" in _read_scene(s, "pike"))
	_read_scene(s, "pier_end")
	T.ok("East to the marsh" in quay.call())


func test_ferris_trust_and_insurance_leads_survive_late_deductions():
	var s := GameStateData.new()
	s.set_flag("ferris_confided")
	T.ok("watch book" in _read_scene(s, "pike_cards"))
	T.ok(s.has_flag("pike_page") and not s.has_flag("pike_shift_checked"))
	s = GameStateData.from_dict(s.to_dict())
	var ledger := _read_scene(s, "ledger")
	T.ok("September" in ledger and "NIGHT WATCH" in ledger)
	T.ok(s.has_flag("found_watch_page"))
	s.set_flag("met_bryony")
	_read_scene(s, "bryony_insurance")
	T.ok("September" in _read_scene(s, "bryony"))
	T.ok(s.has_flag("window_confirmed"))


func test_finale_keeps_all_three_optional_leads():
	var s := GameStateData.new()
	for flag in ["asked_kit", "stayed_at_star", "service_done", "read_ada_note", "pike_lock_checked"]:
		s.set_flag(flag)
	var finale := _read_scene(s, "last_page")
	T.ok("Kit" in finale and "tide gauge" in finale and "council" in finale)
	T.ok(s.has_flag("chapter1_complete"))


func test_unpaired_boards_and_revisited_desk_give_route_specific_hints():
	var s := GameStateData.new()
	s.case_file.add_clue("sawn_planks")
	T.ok("case file" not in _read_scene(s, "pike"))
	s.case_file.add_clue("new_boards")
	T.ok("case file" in _read_scene(s, "pike"))
	T.ok(not s.has_flag("ded_sabotage"))
	s.set_flag("service_done")
	_read_scene(s, "ada_note")
	var again := _read_scene(GameStateData.from_dict(s.to_dict()), "ada_note")
	T.ok("drawer" in again and "smoke" in again and "Midnight" in again, again)
	s.set_flag("marsh_star")
	T.ok("tide gauge" in _read_scene(s, "last_page"))
	T.ok(not s.has_flag("stayed_at_star"))


func test_kit_shows_the_key_before_either_reply_in_both_visit_orders():
	for door_first in [false, true]:
		for reply in [0, 1]:
			var state := GameStateData.new()
			if door_first:
				_read_scene(state, "ada_door")
			var runner := DlgRunner.new(Game.story, state)
			T.ok(runner.start("kit"))
			var shown := false
			var handed_over := false
			var pip_cues := []
			var pip_moods := []
			var replies := 0
			for step in 60:
				if not runner.is_active():
					break
				var event := runner.next()
				if event.t == "pose" and event.actor == "kit" and event.pose == "key":
					shown = true
				elif event.t == "pose" and event.actor == "kit" and event.pose == "handover":
					T.ok(shown and not state.has_flag("ada_key"))
					handed_over = true
				elif event.t == "pose" and event.actor == "pip":
					T.ok(handed_over and state.has_flag("ada_key"))
					pip_cues.append(event.pose)
				elif event.t == "line" and event.speaker == "pip":
					pip_moods.append(event.mood)
				elif event.t == "choice":
					T.ok(shown)
					replies += 1
					runner.choose(reply)
			T.ok(not runner.is_active())
			T.eq(replies, 1)
			T.ok(handed_over)
			T.eq(pip_cues, ["show", "hide", "rest"])
			T.eq(pip_moods, ["neutral", "sly"])
			T.eq(state.has_flag("kit_confided"), reply == 0)
			T.ok(state.has_flag("ada_key"))
			T.eq(state.case_file.clues, ["changed_lock"])
