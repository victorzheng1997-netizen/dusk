extends RefCounted

const UI := "res://case/case_file_ui.tscn"


func _ui() -> Node:
	Game.new_game()
	Game.busy = false
	for c in ["keepers_lamp", "new_boards", "sawn_planks"]:
		Game.state.case_file.add_clue(c)
	var u: Node = load(UI).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(u)
	return u


func _done(u: Node) -> void:
	u.free()
	Game.busy = false


func test_wrong_pair_message_no_record():
	var u := _ui()
	u.open()
	T.eq(u.submit_pair("keepers_lamp", "new_boards"), "")
	T.eq(u.message(), "That doesn't connect.")
	T.eq(Game.state.case_file.deductions, [])
	T.ok(not Game.state.has_flag("ded_sabotage"))
	T.ok(u.is_open(), "no penalty, stays open")
	_done(u)


func test_right_pair_calls_make_deduction():
	var u := _ui()
	var labels := []
	u.deduction_dialogue.connect(func(l): labels.append(l))
	Game.story["deduce_d_sabotage"] = []
	u.open()
	T.eq(u.submit_pair("sawn_planks", "new_boards"), "d_sabotage")
	T.eq(Game.state.case_file.deductions, ["d_sabotage"])
	T.ok(Game.state.has_flag("ded_sabotage"))
	T.eq(u.message(), "The pier was sabotaged")
	T.eq(labels, [], "waits for the card to be read")
	u.dismiss_card()
	T.eq(labels, ["deduce_d_sabotage"])
	T.eq(u.submit_pair("new_boards", "sawn_planks"), "", "already made")
	Game.load_story()
	_done(u)


func test_cannot_open_while_busy():
	var u := _ui()
	Game.busy = true
	T.ok(not u.open())
	T.ok(not u.is_open())
	Game.busy = false
	T.ok(u.open())
	T.ok(Game.busy)
	T.ok(not u.open(), "no stacked open")
	u.close()
	T.ok(not Game.busy)
	_done(u)


func test_marking_two_clues_submits():
	var u := _ui()
	u.open()
	u.select(1)  # new_boards
	u.mark()
	u.select(1)
	u.mark()  # same clue again: unmarks
	T.eq(u.marked(), [])
	u.select(2)
	u.mark()
	u.select(1)
	u.mark()
	T.eq(u.marked(), ["sawn_planks", "new_boards"])
	T.eq(u.confirm_marked(), "d_sabotage")
	T.eq(u.marked(), [])
	_done(u)
