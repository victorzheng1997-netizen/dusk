extends RefCounted
## Regression tests for the final review findings.

const SAVE := "user://test_review_save.json"


func _rm(p: String) -> void:
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)


func _write(text: String) -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


# Critical: a save taken between the win and the follow-up must not lock the story.
func test_won_but_lad_still_there_finishes_follow_up():
	Game.state = GameStateData.new()
	Game.state.party.append(Creature.create("wick", 12))
	Game.state.set_flag("lad_quay_won")
	var r := DlgRunner.new(Game.story, Game.state)
	r.start("lad")
	var saw_battle := false
	for i in 50:
		var e := r.next()
		if e.t == "battle":
			saw_battle = true
		if e.t == "end":
			break
	T.ok(not saw_battle, "no second fight")
	T.ok(Game.state.has_flag("lad_gone"))
	T.ok(Game.state.case_file.has_clue("working_late"))


func test_win_does_not_autosave_mid_dialogue():
	var old := Game.save_path
	Game.save_path = SAVE
	_rm(SAVE)
	Game.new_game()
	Game.handle_battle_end("lad_quay", "won")
	T.ok(not FileAccess.file_exists(SAVE), "no checkpoint before the follow-up runs")
	Game.save_path = old


func test_dialogue_end_autosaves():
	var old := Game.save_path
	Game.save_path = SAVE
	_rm(SAVE)
	Game.new_game()
	Game.state.set_flag("intro_done")
	var ow: Node = load("res://maps/harbour.tscn").instantiate()
	_root().add_child(ow)
	_rm(SAVE)  # the map-enter autosave
	ow.dialogue_requested.emit("inn_door")
	for i in 8:
		ow.dialogue.advance()
	T.ok(not Game.busy)
	T.ok(FileAccess.file_exists(SAVE), "saved after the dialogue")
	ow.free()
	Game.busy = false
	_rm(SAVE)
	Game.save_path = old


# Important: malformed saves.
func test_malformed_saves_rejected():
	for text in ['{"version":1}', '{"version":1.5,"party":[]}', '{"version":1,"flags":null,"party":[{"species_id":"wick","level":12}]}',
			'{"version":1,"party":[]}', '{"version":1,"party":"x","flags":[],"case_file":{}}']:
		_write(text)
		T.eq(SaveSystem.load_state(SAVE), null, text)
	_rm(SAVE)


func test_minimal_valid_save_loads():
	_write('{"version":1,"flags":[],"party":[{"species_id":"wick","level":12}],"case_file":{"clues":[],"deductions":[]},"map":"harbour","cell":[3,7],"facing":[0,1]}')
	var s := SaveSystem.load_state(SAVE)
	T.ok(s != null)
	T.eq(s.party.size(), 1)
	_rm(SAVE)


func test_battle_with_no_party_is_not_a_win():
	T.allow_errors()
	Game.state = GameStateData.new()
	var b: Node = load("res://battle/battle_scene.tscn").instantiate()
	b.autoplay = true
	b.text_time = 0.0
	_root().add_child(b)
	var result: String = await b.start("lad_quay")
	T.eq(result, "lost")
	b.free()
	Game.new_game()


# Important: New Game must not silently replace a save.
func test_title_defaults_to_continue_and_confirms_new_game():
	var old := Game.save_path
	Game.save_path = SAVE
	Game.new_game()
	Game.save_now()
	var t: Node = load("res://ui/title_screen.tscn").instantiate()
	_root().add_child(t)
	T.eq(t.selected_item(), "Continue")
	t.choose("New Game")
	T.ok(t.confirming(), "asks before replacing the save")
	T.ok(FileAccess.file_exists(SAVE))
	t.choose("No")
	T.ok(not t.confirming())
	t.free()
	_rm(SAVE)
	Game.save_path = old


# Important: the deduction card is read before the follow-up dialogue.
func test_deduction_card_waits_for_player():
	Game.new_game()
	Game.state.case_file.add_clue("new_boards")
	Game.state.case_file.add_clue("sawn_planks")
	var u: Node = load("res://case/case_file_ui.tscn").instantiate()
	_root().add_child(u)
	var labels := []
	u.deduction_dialogue.connect(func(l): labels.append(l))
	u.open()
	u.submit_pair("new_boards", "sawn_planks")
	T.ok(u.card_visible())
	T.eq(labels, [], "not yet")
	u.dismiss_card()
	T.eq(labels, ["deduce_d_sabotage"])
	u.free()
	Game.busy = false


# Important: window can't shrink below one whole scale.
func test_window_min_size():
	Game.options.apply(Engine.get_main_loop())
	T.eq(_root().min_size, Vector2i(320, 180))


# A dialogue that ends at once must not leave its caller waiting.
func test_run_returns_when_dialogue_ends_immediately():
	Game.new_game()
	Game.story["empty_now"] = [{"op": "end"}]
	var b: Node = load("res://dialogue/dialogue_box.tscn").instantiate()
	_root().add_child(b)
	var done := [false]
	var f := func():
		await b.run("empty_now")
		done[0] = true
	f.call()
	T.ok(done[0], "run() returned")
	T.ok(not Game.busy)
	b.free()
	Game.load_story()


# HP bars follow the hit being shown, not the end of the turn.
func test_damage_events_carry_hp_after_hit():
	var b := BattleEngine.new(Creature.create("wick", 12), Creature.create("tinclaw", 8), 3)
	for e in b.take_turn({"kind": "move", "index": 1}):
		if e.t == "damage":
			T.ok(e.has("hp"), "damage event has hp")
