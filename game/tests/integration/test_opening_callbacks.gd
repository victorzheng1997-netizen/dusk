extends RefCounted
## How Chapter 1 remembers the goodbye.

const FLAGS := ["miss_kettle", "miss_pups", "miss_ada"]
const SAVE := "user://test_opening_callbacks.json"

var tree := Engine.get_main_loop() as SceneTree
var old_state := Game.state
var old_path := Game.save_path
var old_busy := Game.busy


func _finish() -> void:
	if tree.current_scene:
		tree.current_scene.free()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	Game.state = old_state
	Game.save_path = old_path
	Game.busy = old_busy


func _hear(label: String, choice := 0) -> Array:
	var runner := DlgRunner.new(Game.story, Game.state)
	T.ok(runner.start(label), label)
	var lines := []
	for i in 64:
		var event := runner.next()
		match event.t:
			"end": return lines
			"choice": runner.choose(choice)
			"line", "narr": lines.append(event.text)
	T.ok(false, "unclosed " + label)
	return lines


func _has(lines: Array, words: String) -> bool:
	return lines.any(func(l): return words in l)


func test_chapter_one_answers_each_goodbye_and_the_silence():

	var steps := ["rattle from the kitchen", "scramble of paws", "leaving room for one more"]
	var tea := ["twist of paper", "Four flights in the city", "She'd remembered her joke"]
	for goodbye in 3:
		for quiet in 2:
			Game.new_game()
			for flag in ["packed_ticket", "prologue_done", "funeral_pending", "bus_arrived", "service_done", FLAGS[goodbye]]:
				Game.state.set_flag(flag)
			var grave := _hear("ada_grave", quiet)
			T.ok(_has(grave, "I never told you what Wick did last Sunday."))
			T.eq(_has(grave, "straight to the front door"), quiet == 0)
			T.eq(_has(grave, "three descending notes"), quiet == 1)
			T.eq(Game.state.has_flag("told_ada"), quiet == 0)
			T.eq(Game.state.has_flag("sat_with_wick"), quiet == 1, "saying nothing is remembered too")
			T.ok(Game.state.has_flag("farewell"))
			var quay := _hear("intro")
			T.ok(_has(quay, "I don't remember hanging up."))
			T.ok(not _has(quay, "4:10"), "the player has already heard the call")
			T.ok(Game.state.has_flag("intro_done"))
			# Later scenes follow what Rook said at the grave.
			var gull := _hear("gull_trust")
			T.eq([_has(gull, "Like me at the front door."), _has(gull, "Ada's three notes")], [quiet == 0, quiet == 1])
			var home := _hear("ada_homecoming")
			var kettle := _hear("ada_tea")
			for i in 3:
				T.eq(_has(home, steps[i]), i == goodbye, steps[i])
				T.eq(_has(kettle, tea[i]), i == goodbye, tea[i])
	_finish()


## The rewritten grave on the real hill, read as fast as Confirm allows.
func test_the_grave_plays_both_replies_on_the_hill():
	for quiet in 2:

		Game.busy = false
		Game.save_path = SAVE
		Game.new_game()
		for flag in ["packed_ticket", "prologue_done", "funeral_pending", "bus_arrived", "service_done", "miss_ada"]:
			Game.state.set_flag(flag)
		T.eq(Game.travel("churchyard", Vector3(5, 0, 1), Vector2.UP), OK)
		await tree.scene_changed
		var h := tree.current_scene as Harbour
		T.ok(not h.dialogue.is_open())
		h.dialogue_requested.emit("ada_grave")
		T.ok(h.dialogue.is_open())
		for i in 60:
			if not h.dialogue.is_open():
				break
			if h.dialogue.choice_pending():
				h.dialogue.choose(quiet)
			else:
				h.dialogue.advance()
		T.ok(not h.dialogue.is_open() and not Game.busy)
		T.ok(MapPassage.available("quay_road"), "the road down opens")
		var saved := SaveSystem.load_state(SAVE)
		T.eq([saved.has_flag("told_ada"), saved.has_flag("sat_with_wick")], [quiet == 0, quiet == 1])
		T.ok(saved.has_flag("farewell") and saved.has_flag("miss_ada"))
		_finish()
