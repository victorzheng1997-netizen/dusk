extends RefCounted

const Cost := preload("res://tests/integration/test_cost.gd")
const Eight := preload("res://world/chapter_eight.gd")
const Visits := preload("res://tests/integration/test_trust_investigations.gd")
const Rig := Visits.Fire.Rig
const Runner := preload("res://tests/integration/test_late_fights.gd")
const BASE := Cost.END + ["knows_worker", "cost_started", "cost_pike", "cost_finding", "cost_timber",
	"cost_testimony", "cost_manifest", "cost_decided", "cost_clear", "chapter_seven_done"]


func test_last_light_both_rescues():
	for van in [false, true]:
		var rig := Rig.new()
		var run := Visits.new()
		rig._start(BASE + (["cost_van", "cost_caught", "clock_wound", "miss_ada"] if van else ["cost_crew", "cost_escaped", "miss_kettle"]))
		var room := await rig._enter("harbour" if van else "cannery")
		room.play_scene("wick_idle")
		await run._follow(rig, room, ["light_start"])
		room = await run._arrive(rig, "harbour")
		T.eq(Game.state.chapter(), 8)
		T.eq(room.get_meta("paper_time"), "day")
		await run._talk(rig, room, "light_check", ["light_animal", "light_cards", "light_over",
			"light_crew_other", "light_crew_question_pointer", "light_crew_report", "light_ferris", "light_register", "light_kit_again", "light_too_soon",
			"light_pike", "light_limit", "light_intent", "light_order", "light_cart", "light_report",
			"light_timber", "light_alone" if van else "light_finding"])
		T.ok(Game.state.has_flag("light_vote"))
		T.ok(run._said("Every Wednesday, Ada sat him down to dinner"))
		T.ok(run._said("at Records handing in his keys"))
		T.ok(run._said("white original of ticket 318"))
		T.ok(run._said("inquiry into Sam Harrow, Mayor Harrow and Sergeant Pike"))
		T.ok(run._said("off Coyle's van" if van else "out of Coyle's yard"))
		T.eq(run._lines_with("an hour off").size(), 1)
		T.ok(not run._said("Joss"))
		room = await run._continue(rig, "after vote")
		await run._talk(rig, room, "light_landing", ["light_depart" if van else "light_poster_held"])
		room = await run._arrive(rig, "kennels")
		T.ok(Game.state.has_flag("chapter_eight_done"))
		await run._talk(rig, room, "kennel_books", ["light_pen", "light_room"] if van else ["light_open", "light_hands"])
		T.ok(run._said("I'm safe."))
		T.eq(Game.state.has_flag("home_open"), not van)
		room = await rig._enter("harbour")
		await run._talk(rig, room, "light_grace", ["light_lines" if van else "light_boats"])
		T.ok(run._said("search the marsh path for Nell"))
		T.ok(run._said("a picture of Barney"))
		room = await rig._enter("cottage")
		await run._talk(rig, room, "ada_cups", ["light_tin", "light_stretch", "light_stay"])
		room = await run._arrive(rig, "harbour")
		await run._follow(rig, room, ["light_long_path" if van else "light_short_path"])
		T.ok(Game.state.has_flag("home_path"))
		T.ok(run._said("something funny" if van else "Take the paper out"))
		T.ok(Game.continue_game())
		room = await rig._enter(Game.state.map, Game.state.position, Game.state.facing)
		T.ok(not room.dialogue.is_open(), "the walk resumes outside the cottage")
		T.ok(room.dialogue.toast_visible() and "Walk west" in room.dialogue._toast.text, "Continue reminds the player")
		var sun := room.get_node("World/CostStage/LastLight") as DirectionalLight3D
		for preset in ["low", "high", "low", Game.options.graphics]:
			preload("res://world/graphics_quality.gd").apply(room, preset)
			T.eq(sun.shadow_enabled, preset != "low")
		T.ok(not room.get_node("Lights/LampWestLight").visible)
		_check_west_reflections(room, false)
		T.eq(Eight.destination(Game.state), {})
		T.eq(room._interaction_target(), {})
		room.rook.position = Vector3(-5.5, 0, 0)
		room._process(0)
		T.ok(not room.dialogue.toast_visible(), "walking clears the prompt")
		await run._follow(rig, room, [])
		T.ok(Game.state.has_flag("home_done"))
		T.ok(not room.has_node("World/CostStage/LastLight"))
		T.ok(room.get_node("Lights/LampWestLight").visible)
		_check_west_reflections(room, true)
		await run._continue(rig, "Home")
		T.eq(Visits.Fire.Slots.describe(Game.save_path).part, "Home finished")
		rig._done()


func _check_west_reflections(room: Harbour, lit: bool) -> void:
	var lamp := room.get_node("Lights/LampWestLight") as OmniLight3D
	for surface in ["QuaySlab", "QuayWet", "Water"]:
		var mesh := room.get_node("World/" + surface) as MeshInstance3D
		var key := "reflect_pos" if surface == "Water" else "sources"
		var sources: PackedVector4Array = mesh.material_override.get_shader_parameter(key)
		var found := false
		for entry in sources:
			if is_equal_approx(entry.x, lamp.position.x):
				found = true
		T.eq(found, lit, surface)


func test_last_light_checkpoints():
	var run := Runner.new()
	var plan := ["light_ferris", "light_statement", "light_pike", "light_order", "light_timber", "light_finding"]
	for checkpoint in ["opened", "cards", "kit", "pike", "order", "ticket", "corroborated"]:
		var s := run._state(BASE + ["light_started", "light_" + checkpoint])
		s = GameStateData.from_dict(s.to_dict())
		run._run(s, "light_check", plan.duplicate())
		T.ok(s.has_flag("light_vote"), checkpoint)
		plan.pop_front()
	for open in [false, true]:
		for offer in ["money", "hands", "room"]:
			var s := run._state(BASE + ["light_started", "chapter_eight_done"])
			var suffix := "_pen" if not open and offer != "room" else ""
			run._run(s, "light_home", ["light_open" if open else "light_pen", "light_" + offer + suffix])
			T.ok(s.has_flag("home_" + offer))
			T.eq(s.has_flag("home_open"), open)


func test_last_light_interrupted_reading():
	var rig := Rig.new()
	var run := Visits.new()
	rig._start(BASE + ["cost_van", "cost_caught", "light_started"])
	var room := await rig._enter("harbour")
	T.ok(rig._use(room, "light_check"))
	var box := room.dialogue
	for i in 300:
		if box.choice_pending():
			if Game.state.has_flag("light_opened"):
				break
			box.choose(0)
		else:
			box.advance()
	T.ok(Game.state.has_flag("light_opened"))
	T.ok(Game.continue_game())
	T.ok(Game.state.has_flag("light_opened"))
	Game.busy = false
	room = await rig._enter(Game.state.map, Game.state.position, Game.state.facing)
	await run._talk(rig, room, "light_check", ["light_ferris", "light_statement",
		"light_pike", "light_order", "light_timber", "light_finding"])
	T.ok(Game.state.has_flag("light_vote"))
	T.eq(run._lines_with("a couple of those mugs").size(), 1)
	rig._done()


func test_last_light_walk_recovery_and_replay():
	var run := Runner.new()
	var s := run._state(BASE + ["light_started", "chapter_eight_done", "home_memorial", "home_kit", "home_room"])
	for memory in ["miss_pups", ""]:
		var state := GameStateData.from_dict(s.to_dict())
		state.map = "cottage"
		if memory != "":
			state.set_flag(memory)
		var shown := []
		run._run(state, "light_kitchen", ["light_tin", "light_stretch", "light_leave"], "won", shown)
		T.ok(shown.any(func(line): return ("stairs" if memory != "" else "line clear") in line))
		Eight.recover_walk(state)
		T.eq(state.map, "harbour")
		for path in ["light_short_path", "light_long_path"]:
			run._run(state, "light_walk", [path])
			run._run(state, "light_finish", [])
			T.ok(state.has_flag("home_done"))
			run._run(state, "light_after", ["light_again"])
			T.ok(state.has_flag("home_finished"))
			T.ok(not state.has_flag("home_path") and not state.has_flag("home_long"))
			T.ok(state.has_flag("home_room") and state.has_flag("chapter_eight_done"))


func test_last_light_saved_diagonal_and_return_visits():
	var rig := Rig.new()
	rig._start(BASE + ["light_started", "light_vote", "chapter_eight_done", "home_kit", "home_memorial",
		"home_walk", "home_done", "cost_escaped", "home_open"])
	var room := await rig._enter("harbour", Vector3(5.4, 0, 0), Vector2(-1, 1))
	T.eq(room.rook.facing, "down")
	T.eq(Eight.scene_for("kennels", "kennel_books"), "light_books")
	T.eq(Eight.scene_for("records", "paper_sam"), "light_sam")
	var notes := Cost.Pages.places(Game.state)
	T.ok(notes.any(func(note): return note.id == "harbour" and "bench" in note.text))
	T.ok(notes.any(func(note): return note.id == "cottage" and "biscuit tin" in note.text))
	rig._done()


func test_last_light_detours():
	var rig := Rig.new()
	var visits := Visits.new()
	rig._start(BASE + ["light_started", "cost_escaped"])
	var counter := await rig._enter("records")
	await visits._talk(rig, counter, "paper_sam", [])
	T.ok(visits._said("wear that copy out"))
	T.eq(Eight.scene_for("office", "ledger"), "light_copy")
	var marsh := await rig._enter("marsh")
	await visits._talk(rig, marsh, "tide_staff", [])
	T.ok(visits._said("little star") and not visits._said("Find the original search orders"))
	for flag in ["", "light_vote", "chapter_eight_done", "home_kit", "home_memorial"]:
		if flag != "":
			Game.state.set_flag(flag)
		var room := await rig._enter("kennels")
		T.eq(Harbour.ChapterThree.scene_for("marsh", "tide_staff"), "light_gauge")
		T.eq(room.find_npc("paper_kit").visible, Game.state.has_flag("chapter_eight_done"), flag)
		room = await rig._enter("cottage")
		T.eq(Harbour.ChapterThree.scene_for("cottage", "paper_phone"), "paper_phone_quiet", flag)
		if flag == "home_memorial":
			T.ok(not "tin" in Eight.destination(Game.state).goal)
			T.eq(Eight.scene_for("cottage", "ada_cups"), "light_kitchen")
	var records := await rig._enter("records")
	await visits._talk(rig, records, "paper_sam", [])
	T.ok(visits._said("original") and visits._said("You can tell the police"))
	Game.state.log.clear()
	records = await rig._enter("records")
	await visits._talk(rig, records, "paper_sam", [])
	T.ok(visits._said("All requests go through dispatch") and not visits._said("You can tell the police"))
	rig._done()


func test_last_light_promises():
	var run := Runner.new()
	for offer in ["hands", "money", "room"]:
		var state := run._state(BASE + ["light_started", "light_vote", "chapter_eight_done",
			"home_memorial", "home_kit", "home_" + offer])
		var shown := []
		run._run(state, "light_kitchen", ["light_tin", "light_stretch", "light_leave"], "won", shown)
		T.ok({"hands": "alarm", "money": "envelope", "room": "clean sheets"}[offer] in shown[0])
		T.ok(shown.any(func(line): return "well away from the door" in line))
		T.ok(shown.any(func(line): return "unwraps" in line))


func test_last_light_hold_and_replay_slot():
	var rig := Rig.new()
	var visits := Visits.new()
	rig._start(BASE + ["light_started", "light_vote", "chapter_eight_done", "home_kit",
		"home_memorial", "home_walk", "home_done", "home_path"])
	var room := await rig._enter("harbour")
	room.play_scene("wick_idle")
	await visits._follow(rig, room, ["light_again"])
	room = await visits._arrive(rig, "harbour")
	await visits._follow(rig, room, ["light_long_path"])
	T.eq(Visits.Fire.Slots.describe(Game.save_path).part, "Home finished")
	room.rook.position = Vector3(8.5, 0, -3.38)
	room.set_meta("walk_hold", -1.0)
	Input.action_press("confirm")
	T.ok(not Eight.walk_step(room, 1.0), "ignore a press carried over from dialogue")
	Input.action_release("confirm")
	T.ok(not Eight.walk_step(room, 0.1))
	Input.action_press("confirm")
	T.ok(not Eight.walk_step(room, 0.1), "a tap cannot skip the walk")
	T.ok(Eight.walk_step(room, 0.8), "a deliberate hold can")
	T.ok(not room.dialogue.toast_visible(), "skipping clears the prompt")
	Input.action_release("confirm")
	for i in 120:
		if room.dialogue.is_open():
			break
		await rig.tree.process_frame
	await visits._follow(rig, room, [])
	T.ok(Game.state.has_flag("home_done"))
	T.ok(room.rook.position.x < Eight.BENCH.x)
	rig._done()


func test_last_light_stage_cleanup():
	var rig := Rig.new()
	rig._start(BASE + ["light_started", "light_vote", "cost_caught"])
	var room := await rig._enter("harbour")
	var boat := room.get_node("Props/GullBoat") as Node3D
	T.ok(not boat.visible)
	Eight.before(room, "light_custody")
	T.ok(room.has_node("World/CostStage/Launch/Books"))
	var escort := room.get_node("Npcs/Escort") as Npc
	T.ok(escort.frames_dir.ends_with("/driver") and escort.facing == "left")
	Game.state.set_flag("chapter_eight_done")
	Eight.setup(room)
	T.ok(boat.visible and not room.has_node("World/CostStage/Launch"))
	T.ok(not room.get_node("Npcs/Escort").visible)
	Game.state.set_flag("home_kit")
	Game.state.set_flag("home_memorial")
	Game.state.set_flag("home_money")
	room = await rig._enter("cottage")
	Eight.before(room, "light_kitchen")
	T.ok(room.has_node("World/CostStage/Phone"))
	T.ok(not room.get_node("World/KitchenStool").visible)
	T.ok(room.get_node("Npcs/TinGull").visible and room.wick.visible)
	Eight.setup(room)
	T.ok(room.get_node("World/KitchenStool").visible)
	T.ok(not room.get_node("Npcs/TinGull").visible)
	rig._done()


func test_hearing_preserves_finding_choice_on_resume():
	for showed in [false, true]:
		var rig := Rig.new()
		var flags := BASE + ["cost_van", "cost_caught", "light_started", "light_opened",
				"light_cards", "light_kit", "light_pike", "light_order", "light_ticket", "light_corroborated"]
		if showed:
			flags.append("light_showed_finding")
		rig._start(flags)
		var room := await rig._enter("harbour")
		T.ok(rig._use(room, "light_check"))
		var stage := room.get_node("World/CostStage")
		T.eq(stage.has_node("Finding"), showed)
		T.eq(stage.has_node("Reverse"), showed)
		if showed:
			T.ok(not stage.get_node("Finding").visible)
		await Visits.new()._follow(rig, room, [])
		T.ok(Game.state.has_flag("light_vote"))
		rig._done()


func _tap(rig, action: String) -> void:
	await rig.tree.process_frame
	Input.action_press(action)
	await rig.tree.process_frame
	Input.action_release(action)
	await rig.tree.process_frame


## Confirm until the box waits on a menu again.
func _to_menu(rig, box: DialogueBox) -> void:
	for i in 400:
		if box.choice_pending() or not box.is_open():
			break
		box.advance()
		await rig.tree.process_frame
	for i in 30:
		await rig.tree.process_frame
		box._choice_wait = 0.0


func test_hearing_answered_from_the_case_file():
	var rig := Rig.new()
	rig._start(BASE + ["cost_van", "cost_caught", "light_started", "light_opened"])
	for id in ["ledger", "punch_cards", "working_late", "early_report"]:
		Game.state.case_file.add_clue(id)
	var room := await rig._enter("harbour")
	T.ok(rig._use(room, "light_check"))
	var box := room.dialogue
	var file := room.case_ui
	await _to_menu(rig, box)
	T.eq(box._menu.map(func(r): return r[0]), [DialogueBox.LOOK, "Ask for a pointer."])
	await _tap(rig, "confirm")
	T.ok(file.is_open() and box.choice_pending())
	T.eq(file.message(), "What can I show them about the night shift?")
	T.eq(file.entry_ids().size(), 4)
	await _tap(rig, "cancel")
	T.ok(not file.is_open() and box.choice_pending() and Game.busy, "back to the question")
	await _tap(rig, "confirm")
	await _tap(rig, "confirm")
	T.ok(not file.is_open() and Game.busy)
	T.ok(Game.state.log.any(func(l): return "Two entries" in str(l)), "the log names the record")
	T.eq(box._plain, "That won't tell them who was in the cannery.")
	await _to_menu(rig, box)
	await _tap(rig, "move_down")
	await _tap(rig, "confirm")
	await _to_menu(rig, box)
	T.eq(box._menu.map(func(r): return r[0]), [DialogueBox.LOOK, "Go through it together."])
	await _tap(rig, "confirm")
	T.eq(file.entry_ids(), ["punch_cards", "working_late", "early_report"], "the pointer narrows it")
	await _tap(rig, "confirm")
	await _to_menu(rig, box)
	T.ok(Game.state.has_flag("light_cards") and not Game.state.has_flag("light_pointed"))
	T.eq(box._menu[1][0], "Ask for a pointer.", "the next question starts afresh")
	# Quit with the case file open over the second question.
	for i in 20:
		if file.is_open():
			break
		await _tap(rig, "confirm")
	T.ok(file.is_open())
	T.eq(Game.save_now(), OK)
	T.ok(Game.continue_game())
	Game.busy = false
	room = await rig._enter(Game.state.map, Game.state.position, Game.state.facing)
	T.ok(not room.case_ui.is_open() and not Game.busy, "Rook is free after Continue")
	T.ok(rig._use(room, "light_check"))
	await _to_menu(rig, room.dialogue)
	T.ok(room.dialogue._menu[0][0] == DialogueBox.LOOK and Game.state.has_flag("light_cards"), "the same question")
	T.ok(room.dialogue._choice_options.any(func(o): return o.label == "light_statement"))
	rig._done()


func test_hearing_can_be_finished_without_a_single_record():
	var run := Runner.new()
	var s := run._state(BASE + ["light_started", "light_opened"])
	run._run(s, "light_check", ["light_crew_question_pointer", "light_crew_together",
		"light_told_question_pointer", "light_told_together", "light_heard_question_pointer", "light_heard_together",
		"light_order", "light_proof_pointer", "light_proof_together", "light_left_out_pointer", "light_alone"])
	T.ok(s.has_flag("light_vote") and not s.has_flag("light_pointed"))
	T.ok(s.has_flag("ded_omission"), "the table proves it")


func test_connections_made_early_pay_off():
	var run := Runner.new()
	var s := run._state(BASE + ["light_started", "light_opened", "ded_passed_time"])
	run._run(s, "light_check", ["light_ferris", "light_statement", "light_order", "light_timber", "light_finding"])
	T.ok(s.has_flag("light_vote"), "straight from Kit to Pike")
	for case in [
		["cost_silas", ["cost_early", "cost_missing"], "ded_advance_order", "It was Wednesday", "cost_finding"],
		["cost_pike", ["cost_hand", "cost_brother", "cost_left"], "ded_omission", "And himself", "cost_pike"],
		["trust_nell_practice", [], "ded_barney_ward", "What did you ring the vet about", "trust_nell_done"],
		["missing_request", [], "ded_vet_receipt", "every claim he's made", ""],
	]:
		var state := run._state(["trust_nell_practice_open", "trust_nell_page_found", case[2]])
		var shown := []
		run._run(state, case[0], case[1], "won", shown)
		T.ok(shown.any(func(l): return case[3] in l), case[0])
		T.ok(case[4] == "" or state.has_flag(case[4]), case[0])
