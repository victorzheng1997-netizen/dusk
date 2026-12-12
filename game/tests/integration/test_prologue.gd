extends RefCounted

const SAVE := "user://test_departure.json"
var tree := Engine.get_main_loop() as SceneTree
var old_state := Game.state
var old_path := Game.save_path
var old_busy := Game.busy


func _start() -> void:
	Game.save_path = SAVE
	Game.busy = false
	Game.new_game()
	Game.state.set_flag("prologue_pending")
	Game.state.set_flag("funeral_pending")
	T.eq(Game.travel("cottage", Vector3.INF, Vector2.DOWN), OK)
	await tree.scene_changed


func _finish() -> void:
	tree.current_scene.free()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	Game.state = old_state
	Game.save_path = old_path
	Game.busy = old_busy


func _read(box: DialogueBox, choice := 0) -> void:
	for i in 80:
		if not box.is_open():
			return
		if box.choice_pending():
			box.choose(choice)
		else:
			box.advance()
	T.ok(false, "unclosed memory")


func test_prologue_walk_to_bus_and_back_to_present():
	await _start()
	var data: Dictionary = ShotDirector.load_shot_file("tools/shots/prologue.json").shots[0]
	for step in data.steps:
		if step.has("talk"):
			step.beat = 0.01
	var director := ShotDirector.new()
	director.shot_data = data
	director.quit_on_finish = false
	tree.current_scene.add_child(director)
	var report: Dictionary = await director.finished
	T.eq(report.stuck, [])
	T.eq(report.timed_out, [])
	director.queue_free()
	T.eq(Game.state.map, "churchyard")
	T.ok(Game.state.has_flag("miss_ada") and Game.state.has_flag("prologue_done"))
	T.ok(not Game.state.has_flag("prologue_pending"))
	T.ok(tree.current_scene.wick.visible)
	_read(tree.current_scene.dialogue)
	T.ok(Game.state.has_flag("bus_arrived"))
	T.ok(SaveSystem.load_state(SAVE).has_flag("miss_ada"))
	_finish()


func test_prologue_continue_keeps_tickets_and_never_enters_the_present_day_house():
	await _start()
	var h := tree.current_scene as Harbour
	_read(h.dialogue)
	T.ok(not h.wick.visible and not MapPassage.available("morning_bus"))
	for spot in h.triggers():
		T.ok(spot.dlg_label.begins_with("morning_") and Game.story.has(spot.dlg_label), spot.dlg_label)
	h.dialogue_requested.emit("morning_ada_tea")
	_read(h.dialogue)
	T.ok(Game.continue_game())
	T.eq(Game.travel("cottage",Game.state.position,Game.state.facing),OK)
	await tree.scene_changed
	h = tree.current_scene
	T.ok(not h.dialogue.is_open() and not Game.busy)
	T.ok(MapPassage.available("morning_bus"))
	T.ok(not Game.state.has_flag("homecoming"))
	T.eq(Game.state.case_file.clues, [])
	_finish()


func test_departure_choice_survives_reload_and_changes_the_kitchen_once():
	var replies := []
	for choice in 3:
		var state := GameStateData.new()
		var runner := DlgRunner.new(Game.story, state)
		T.ok(runner.start("morning_goodbye"))
		for i in 48:
			if not runner.is_active():
				break
			var event := runner.next()
			if event.t == "choice":
				runner.choose(choice if event.options.size() == 3 else 1)
		T.ok(not runner.is_active())
		state = GameStateData.from_dict(state.to_dict())
		T.ok(state.has_flag(["miss_kettle", "miss_pups", "miss_ada"][choice]))
		runner = DlgRunner.new(Game.story, state)
		T.ok(runner.start("ada_tea"))
		runner.next()
		var first := runner.next()
		T.ok(state.has_flag("kettle_memory"))
		T.ok(not replies.has(first.text))
		replies.append(first.text)
		for i in 12:
			if not runner.is_active():
				break
			runner.next()
		T.ok(runner.start("ada_tea"))
		runner.next()
		T.ok(runner.next().text != first.text)
