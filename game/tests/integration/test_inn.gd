extends RefCounted
## Exercise the same routes as the movies, with no teleports or story cheats.

const NAV := preload("res://tests/harbour_nav.gd")
const SAVE := "user://inn_visit_test.json"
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
	Game.state.party[0].hp = 1
	await tree.scene_changed
	var director := ShotDirector.new()
	director.shot_data = data
	director.quit_on_finish = false
	tree.current_scene.add_child(director)
	var report: Dictionary = await director.finished
	T.eq(report.stuck, [])
	T.eq(report.timed_out, [])
	director.queue_free()
	T.ok(not Game.busy)


func test_interviews_to_evidence_to_rest_and_continue():
	await _route("inn")
	var saved := SaveSystem.load_state(SAVE)
	T.eq(saved.case_file.deductions, ["d_alibi"])
	T.eq(saved.case_file.clues, ["inn_drink", "city_alibi"])
	for flag in ["met_bryony", "met_lettie", "lettie_truth", "lettie_trusted", "bryony_confided", "bed_claimed", "room_visited", "inn_visited"]:
		T.ok(saved.has_flag(flag), flag)
	T.eq(saved.party[0].hp, saved.party[0].max_hp())
	T.ok(not saved.has_flag("inn_rest_pending"))
	var h := tree.current_scene as Harbour
	T.eq(Game.state.map, "inn_room")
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
	T.ok(h.wick.is_physics_processing() and not h.dialogue.is_open())
	_clean()


func test_every_room_interaction_reachable_and_can_return():
	_start()
	for id in ["inn", "inn_room"]:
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


func _finish(h: Harbour, choices: Array) -> void:
	for tick in 480:
		if not Game.busy:
			break
		if h.dialogue.choice_pending():
			T.ok(not choices.is_empty(), "unexpected prompt")
			h.dialogue.choose(choices.pop_front() if not choices.is_empty() else 0)
		elif h.dialogue.is_open():
			h.dialogue.advance()
		await tree.process_frame
	T.ok(not Game.busy and not h.dialogue.is_open())
	T.eq(choices, [])


func test_lettie_first_and_optional_insurance():
	for tone in [1, 2]:
		_start()
		T.eq(Game.travel("inn", Vector3.INF, Vector2.UP), OK)
		await tree.scene_changed
		var h := tree.current_scene as Harbour
		T.ok(not MapPassage.available("inn_up"))
		h.dialogue_requested.emit("lettie")
		await _finish(h, [tone])
		T.ok(not MapPassage.available("inn_up"))
		T.eq(Game.state.case_file.clues, ["city_alibi"])
		h.dialogue_requested.emit("bryony")
		await _finish(h, [tone])
		T.ok(MapPassage.available("inn_up"))
		T.eq(Game.state.case_file.clues, ["city_alibi", "inn_drink"])
		h.dialogue_requested.emit("lettie")
		await _finish(h, [])
		T.ok(not Game.state.has_flag("lettie_truth"))
		h.dialogue_requested.emit("bryony")
		await _finish(h, [0, 0])
		T.ok(Game.state.has_flag("coyle_insurance"))
		T.eq(Game.make_deduction("city_alibi", "inn_drink"), "d_alibi")
		h.dialogue_requested.emit("lettie")
		await _finish(h, [tone])
		var saved := SaveSystem.load_state(SAVE)
		T.ok(saved.has_flag("lettie_truth") and not saved.has_flag("lettie_trusted"))
		T.eq(saved.case_file.clues.size(), 2)
		_clean()


func test_decline_then_repeat_rest_with_gull_and_go_back_downstairs():
	_start()
	Game.state.set_flag("met_bryony")
	Game.state.party.append(Creature.create("gull", 10))
	for member in Game.state.party:
		member.hp = 1
	T.eq(Game.travel("inn_room", Vector3.INF, Vector2.UP), OK)
	await tree.scene_changed
	var h := tree.current_scene as Harbour
	T.ok(Game.busy and not h.wick.is_physics_processing())
	T.eq(h.wick.pose, "sleep")
	T.ok(not SaveSystem.load_state(SAVE).has_flag("bed_claimed"))
	await _finish(h, [1])
	T.ok(h.wick.is_physics_processing() and h.wick.get_node("Shadow").visible)
	T.ok(Game.state.has_flag("bed_claimed"))
	for member in SaveSystem.load_state(SAVE).party:
		T.eq(member.hp, 1)
	# Revisit by the front of the bed, using the real Rest interaction.
	h.rook.position = Vector3(-2.85, 0, -0.42)
	h.rook.face_toward(Vector3(-2.85, 0, -1.46))
	T.ok(h.interact())
	T.ok(h.dialogue.is_open() and not h.dialogue.choice_pending(), "fresh description before repeat choice")
	await _finish(h, [0])
	var saved := SaveSystem.load_state(SAVE)
	T.eq(saved.party.size(), 2)
	for member in saved.party:
		T.eq(member.hp, member.max_hp())
	h.rook.position = Vector3(3.3, 0, 2.1)
	h.rook.face_toward(Vector3(3.3, 0, 3))
	T.ok(h.interact())
	for tick in 100:
		if not Game.busy:
			break
		await tree.process_frame
	T.ok(not Game.busy)
	h = tree.current_scene
	T.eq(h.map_id, "inn")
	T.ok(h.rook.position.distance_to(Vector3(6.4, 0, 1.38)) < 0.08)
	T.eq(SaveSystem.load_state(SAVE).map, "inn")
	_clean()


func test_every_approach_establishes_the_alibi_and_drink_in_either_order():
	for bryony_choice in 3:
		for lettie_choice in 3:
			for first in ["bryony", "lettie"]:
				var state := GameStateData.new()
				for witness in [first, "lettie" if first == "bryony" else "bryony"]:
					var runner := DlgRunner.new(Game.story, state)
					T.ok(runner.start(witness))
					var words := ""
					var choices := 0
					for step in 40:
						if not runner.is_active():
							break
						var event := runner.next()
						if event.t == "choice":
							choices += 1
							runner.choose(bryony_choice if witness == "bryony" else lettie_choice)
						elif event.t == "line":
							words += event.text.to_lower() + " "
					T.ok(not runner.is_active(), witness)
					T.eq(choices, 1)
					var facts := ["lettie", "night ada died", "port and hot water", "midnight"]
					if witness == "lettie":
						facts = ["first train", "morning after", "city all night"]
					for fact in facts:
						T.ok(fact in words, "%s missing %s" % [witness, fact])
					state = GameStateData.from_dict(state.to_dict())
				T.ok(state.case_file.has_clue("city_alibi") and state.case_file.has_clue("inn_drink"))
				T.eq(state.has_flag("bryony_confided"), bryony_choice == 0)
				T.eq(state.has_flag("lettie_kind"), lettie_choice == 0)


func test_lettie_only_hears_about_a_key_rook_has_tried_or_collected():
	for flags in [[], ["tried_lock"], ["ada_key"], ["tried_lock", "ada_key"]]:
		var state := GameStateData.new()
		for flag in flags:
			state.set_flag(flag)
		var runner := DlgRunner.new(Game.story, state)
		T.ok(runner.start("lettie_will"))
		var words := ""
		for step in 24:
			var event := runner.next()
			if event.t == "end":
				break
			if event.get("speaker") == "rook":
				words += event.text
		T.eq("Kit" in words, "ada_key" in flags)
		T.eq("won't turn" in words, flags == ["tried_lock"])
		T.ok(state.case_file.has_clue("city_alibi") and not runner.is_active())


func test_lettie_followups_preserve_the_debt_and_the_players_confidence():
	for kind in [true, false]:
		for approach in 3:
			var s := GameStateData.new()
			s.set_flag("ded_alibi")
			s.set_flag("lettie_kind", kind)
			var run := DlgRunner.new(Game.story, s)
			T.ok(run.start("lettie"))
			var words := ""
			for i in 48:
				if not run.is_active():
					break
				var event := run.next()
				if event.t == "choice":
					T.ok(not "Bryony" in event.options[1].text, "Keep the promise made at the bar")
					run.choose(approach)
				elif event.t == "line":
					words += event.text.to_lower() + " "
			T.ok(not run.is_active() and s.has_flag("lettie_truth"))
			T.ok("harrow" in words and "lamp" in words and "gate" in words, words)
			T.eq("glass" in words, kind)
			T.eq(s.has_flag("lettie_trusted"), approach == 0)
