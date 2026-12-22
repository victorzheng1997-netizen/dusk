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
	T.eq(u.submit_pair("keepers_lamp", "sawn_planks"), "")
	T.eq(u.message(), "What did the new boards replace?")
	T.ok(u._msg.get_minimum_size().x <= 564)
	T.eq(Game.state.case_file.deductions, [])
	T.ok(not Game.state.has_flag("ded_sabotage"))
	T.ok(u.is_open(), "no penalty, stays open")
	T.ok(not u._msg.get_rect().intersects(u._hint.get_rect()))
	u.close()
	u.open()
	T.eq(u._msg.text, "", "no feedback left over from the last session")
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


func test_all_six_clues_fit():
	var u := _ui()
	Game.state.case_file.add_clue("changed_lock")
	Game.state.case_file.add_clue("working_late")
	Game.state.case_file.add_clue("ada_note")
	u.open()
	T.eq(u._list.get_child_count(), 6)
	for i in u.clues().size():
		u.select(i)
		await u.get_tree().process_frame
		var info := GameData.clue(u.clues()[i])
		var row: Label = u._list.get_child(i)
		T.eq(row.text, info.title)
		T.ok(row.has_node("Cursor"))
		T.ok(row.get_combined_minimum_size().x <= 272, info.title)
		T.ok(u._list.get_rect().end.y <= u._hint.position.y)
		T.eq(u._title.text, info.title)
		T.ok(u._title.get_rect().end.x <= u._paper.size.x - 12, info.title)
		T.eq(u._body.text, info.text)
		T.eq(u._body.get_visible_line_count(), u._body.get_line_count(), info.title)
		T.ok(u._body.get_rect().end.y <= u._source.position.y, info.title)
		T.eq(u._source.text, "Source: " + info.source)
	_done(u)


func _press(action: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	await tree.process_frame
	Input.action_press(action)
	await tree.process_frame
	Input.action_release(action)
	await tree.process_frame


func test_keyboard_pair_and_dismiss():
	var u := _ui()
	var labels := []
	u.deduction_dialogue.connect(func(l): labels.append(l))
	u.open()
	await _press("move_up")
	await _press("confirm")
	T.eq(u.marked(), ["sawn_planks"], "wrap to last clue")
	T.ok(u._hint.text.contains("Unmark"))
	await _press("move_down")
	T.ok(u._list.get_child(0).has_node("Cursor"), "wrap to first clue")
	T.ok(u._hint.text.contains("Mark second"))
	await _press("confirm")
	await _press("cancel")
	T.eq(u.marked(), ["sawn_planks"], "undo only the last mark")
	await _press("move_down")
	await _press("confirm")
	T.ok(u._hint.text.contains("Connect pair"))
	await _press("confirm")
	T.ok(u.card_visible() and not u._paper.visible, "only the deduction is visible")
	T.eq(u._card_title.text, u.message())
	T.eq(u._card_text.get_visible_line_count(), u._card_text.get_line_count())
	T.eq(labels, [])
	await _press("cancel")
	T.ok(not u.card_visible())
	T.eq(labels, ["deduce_d_sabotage"])
	_done(u)


func _full_notebook() -> CaseFileUI:
	var u: CaseFileUI = _ui()
	for id in ["changed_lock", "working_late", "ada_note", "city_alibi", "inn_drink"]:
		Game.state.case_file.add_clue(id)
	for flag in ["service_done", "spoke_grace", "intro_done", "ada_key", "homecoming",
			"asked_kit", "inn_visited", "met_bryony", "met_lettie", "room_visited"]:
		Game.state.set_flag(flag)
	Game.state.party.append(Creature.create("gull", 10))
	u.open()
	return u


func test_empty_tabs_wrap_and_reopen():
	var u := _ui()
	Game.state.case_file = CaseFile.new()
	Game.state.party.clear()
	Game.state.map = "churchyard"
	u.open()
	T.eq(u.page(), CaseFileUI.Page.EVIDENCE)
	T.eq(u._title.text, "No clues yet.")
	T.ok(u._hint.text.contains(Controls.fill("{left_right}")))
	await _press("move_left")
	T.eq(u.page(), CaseFileUI.Page.DEDUCTIONS)
	T.eq(u._title.text, "No deductions yet.")
	for action in ["move_down", "move_up", "confirm", "move_right", "confirm", "move_right"]:
		await _press(action)
	T.eq(u.page(), CaseFileUI.Page.PEOPLE)
	T.eq(u.entry_ids(), [])
	T.eq(u._list.get_child_count(), 0)
	T.eq(u.marked(), [])
	T.ok(not u.card_visible())
	await _press("move_right")
	T.eq(u.entry_ids(), ["churchyard", "chapel"])
	T.eq(u._source.text, "You are here")
	await _press("cancel")
	T.ok(not Game.busy)
	u.open()
	T.eq(u.page(), CaseFileUI.Page.EVIDENCE)
	_done(u)


func test_eight_clues_keep_both_slots_across_tabs():
	var u := _full_notebook()
	T.eq(u.entry_ids(), u.clues())
	T.eq(u.clues().size(), 8)
	await _press("confirm")
	await _press("move_up")
	T.eq(u._index, 7)
	T.eq(u._count.text, "8 / 8")
	T.eq(u._list.get_child(5).text, GameData.clue("inn_drink").title)
	await _press("confirm")
	for tab in [CaseFileUI.Page.PEOPLE, CaseFileUI.Page.PLACES, CaseFileUI.Page.DEDUCTIONS]:
		await _press("move_right")
		T.eq(u.page(), tab)
		await _press("confirm")
		if tab == CaseFileUI.Page.PEOPLE:
			T.ok(u.view.visible, "confirm opens Wick's page")
			await _press("cancel")
		elif tab == CaseFileUI.Page.PLACES:
			T.ok(u._field.visible, "confirm opens the field map")
			T.eq(u._field.selected, u.entry_ids()[u._index])
			T.eq(u._field.find_children("Place_*", "Label", false, false).size(), 1)
			await _press("run")
			T.ok(u._field.all_names)
			T.eq(u._field.find_children("Place_*", "Label", false, false).size(), u._field.places.size())
			await _press("run")
			T.ok(not u._field.all_names)
			await _press("cancel")
			T.ok(not u._field.visible and u.is_open())
		T.eq(u.marked(), ["keepers_lamp", "inn_drink"])
		T.ok(u._slots[0].is_visible_in_tree() and u._slots[1].is_visible_in_tree())
		T.eq(u._slots[0].text, "[1]  " + GameData.clue("keepers_lamp").title)
		T.eq(u._slots[1].text, "[2]  " + GameData.clue("inn_drink").title)
		T.eq(u.confirm_marked(), "")
	await _press("cancel")
	T.eq(u.marked(), ["keepers_lamp"])
	await _press("move_right")
	T.eq(u._index, 7, "return to the selected clue")
	await _press("move_down")
	T.eq(u._index, 0)
	T.ok(u._list.get_child(0).has_node("Cursor"))
	await _press("case_file")
	T.ok(not u.is_open())
	u.open()
	T.eq(u.marked(), [])
	_done(u)


func test_three_earned_cards_review_without_story_or_state_changes():
	var u := _full_notebook()
	var labels := []
	u.deduction_dialogue.connect(func(l): labels.append(l))
	T.eq(Game.make_deduction("inn_drink", "city_alibi"), "d_alibi")
	u.set_page(CaseFileUI.Page.DEDUCTIONS)
	T.eq(u.entry_ids(), ["d_alibi"], "no unearned cards")
	T.eq(Game.make_deduction("new_boards", "sawn_planks"), "d_sabotage")
	T.eq(Game.make_deduction("keepers_lamp", "ada_note"), "d_meeting")
	var before := Game.state.to_dict()
	u.set_page(CaseFileUI.Page.EVIDENCE)
	u.mark()
	await _press("move_left")
	T.eq(u.entry_ids(), ["d_alibi", "d_sabotage", "d_meeting"])
	for i in 3:
		var title := u._title.text
		T.eq(u._index, i)
		T.eq(u._body.get_visible_line_count(), u._body.get_line_count(), title)
		await _press("confirm")
		T.ok(u.card_visible() and not u._paper.visible)
		T.eq(u._card_title.text, title)
		T.eq(u._card_text.text, u._body.text)
		T.eq(u._card_text.get_visible_line_count(), u._card_text.get_line_count(), title)
		T.ok(u._card_text.get_rect().end.y <= 196, title)
		await _press("move_right")
		T.eq(u.page(), CaseFileUI.Page.DEDUCTIONS)
		await _press("cancel" if i == 0 else "confirm")
		T.ok(u.is_open() and not u.card_visible())
		T.eq(u.marked(), ["keepers_lamp"])
		await _press("move_down")
	T.eq(u._index, 0)
	T.eq(labels, [])
	T.eq(Game.state.to_dict(), before)
	_done(u)


func test_people_and_places_only_reveal_earned_facts():
	var u := _ui()
	Game.state.case_file = CaseFile.new()
	Game.state.map = "churchyard"
	u.open()
	u.set_page(CaseFileUI.Page.PEOPLE)
	T.eq(u.entry_ids(), ["wick"])
	T.ok(not u._body.text.contains("mayor"))
	Game.state.set_flag("service_done")
	Game.state.set_flag("spoke_keeper")
	u.set_page(CaseFileUI.Page.PEOPLE)
	T.eq(u.entry_ids(), ["rook", "wick", "ada", "jean", "harrow", "keeper"])
	u.select(5)
	T.ok(not u._body.text.contains("lamp"))
	Game.state.case_file.add_clue("keepers_lamp")
	u.set_page(CaseFileUI.Page.PEOPLE)
	T.ok(u._body.text.contains("lamp"))
	Game.state.map = "inn"
	u.set_page(CaseFileUI.Page.PLACES)
	T.ok("inn" in u.entry_ids() and "inn_room" not in u.entry_ids())
	Game.state.set_flag("met_bryony")
	Game.state.map = "harbour"
	u.set_page(CaseFileUI.Page.PLACES)
	T.ok("inn_room" in u.entry_ids())
	u.set_page(CaseFileUI.Page.PEOPLE)
	T.ok("bryony" in u.entry_ids() and "lettie" not in u.entry_ids())
	Game.state.set_flag("met_lettie")
	Game.state.case_file.add_clue("city_alibi")
	u.set_page(CaseFileUI.Page.PEOPLE)
	u.select(u.entry_ids().find("lettie"))
	T.ok(u._body.text.contains("city") and not u._body.text.contains("Harrow"))
	Game.state.case_file.add_clue("inn_drink")
	u.set_page(CaseFileUI.Page.PEOPLE)
	T.ok(u._body.text.contains("city"), "holding both clues is not the deduction")
	Game.make_deduction("city_alibi", "inn_drink")
	u.set_page(CaseFileUI.Page.PEOPLE)
	T.ok(u._body.text.contains("Ask") and not u._body.text.contains("Harrow"))
	Game.state.set_flag("lettie_truth")
	u.set_page(CaseFileUI.Page.PEOPLE)
	T.ok(u._body.text.contains("owes Harrow"))
	_done(u)


func test_long_pages_fit_parchment_and_follow_cursor():
	var u := _full_notebook()
	u.close()
	Game.state.set_flag("met_pike")
	Game.state.set_flag("pike_cart")
	Game.state.set_flag("pike_lock_checked")
	Game.state.set_flag("ded_payoff")
	Game.state.set_flag("gate_open")
	Game.state.set_flag("saw_drownbell")
	Game.state.set_flag("ring_won")
	Game.state.case_file.add_clue("early_report")
	Game.state.case_file.add_clue("ledger")
	Game.state.set_flag("saw_tinclaw")
	Game.state.set_flag("saw_haarmoth")
	Game.state.set_flag("quay_steps_searched")
	Game.state.case_file.add_clue("punch_cards")
	T.eq(Game.make_deduction("working_late", "punch_cards"), "d_shift")
	u.open()
	T.ok(Rect2(0, 0, 640, 360).encloses(u._paper.get_rect()))
	u.select(1)
	u.mark()
	u.select(7)
	u.mark()
	for tab in [CaseFileUI.Page.EVIDENCE, CaseFileUI.Page.PEOPLE, CaseFileUI.Page.PLACES]:
		u.set_page(tab)
		var total := u.entry_ids().size()
		T.ok(total > 6)
		u.select(0)
		await _press("move_up")
		T.eq(u._index, total - 1)
		await _press("move_down")
		T.eq(u._index, 0)
		for i in total:
			u.select(i)
			await u.get_tree().process_frame
			var title := u._title.text
			var selected := []
			T.eq(u._list.get_child_count(), 6)
			for row in u._list.get_children():
				if row.has_node("Cursor"):
					selected.append(row.text)
				T.ok(row.get_combined_minimum_size().x <= 272, row.text)
			T.eq(selected, [title])
			T.ok(u._list.get_rect().end.y <= 246, title)
			T.ok(u._list.get_rect().end.x <= 298, title)
			T.eq(u._body.get_visible_line_count(), u._body.get_line_count(), title)
			T.ok(u._body.get_rect().end.y <= 246, title)
			for label in [u._title, u._source, u._hint, u._slots[0], u._slots[1]]:
				T.ok(label.get_rect().end.x <= 588, label.text)
			T.ok(not u._body.get_rect().intersects(u._title.get_rect()), title)
			if u._source.text != "":
				T.ok(not u._body.get_rect().intersects(u._source.get_rect()), title)
			if tab == CaseFileUI.Page.PEOPLE:
				var id := u.entry_ids()[i]
				T.ok(u._source.text != "", "relationship for " + id)
				var path: String = u._entries[i].portrait
				if id in ["bryony", "lettie", "haarmoth", "tinclaw", "ferris"]:
					T.eq(path, "res://art/portraits/%s/%s_neutral.png" % [id, id])
				T.ok(u._portrait.visible and u._portrait.texture != null, title)
				T.ok(not u._portrait.get_rect().intersects(u._body.get_rect()), title)
			else:
				T.ok(not u._portrait.visible, title)
	_done(u)


func test_every_record_and_card_in_the_campaign_fits():
	var u := _ui()
	Game.state.case_file = CaseFile.new()
	for id in GameData._table("clues"):
		Game.state.case_file.add_clue(id)
	u.open()
	for i in u.clues().size():
		u.select(i)
		await u.get_tree().process_frame
		var title: String = u._title.text
		T.eq(u._body.get_visible_line_count(), u._body.get_line_count(), title)
		T.ok(u._body.get_rect().end.y <= u._source.position.y, title)
		T.ok(u._title.get_minimum_size().x <= 270, title)
		for row in u._list.get_children():
			T.ok(row.get_combined_minimum_size().x <= 272, row.text)
	for d in GameData.deductions():
		u._set_message(d.hint)
		T.ok(u._msg.get_minimum_size().x <= 564, d.hint)
		u._read_card(d)
		await u.get_tree().process_frame
		T.eq(u._card_text.get_visible_line_count(), u._card_text.get_line_count(), d.id)
		T.ok(u._card_title.get_minimum_size().x <= 480, d.id)
		Game.state.award(d.id)
	u._show_card(false)
	u.set_page(CaseFileUI.Page.DEDUCTIONS)
	for i in GameData.deductions().size():
		u.select(i)
		await u.get_tree().process_frame
		T.eq(u._body.get_visible_line_count(), u._body.get_line_count(), u._title.text)
	_done(u)


func test_says_when_a_link_is_waiting_or_already_made():
	var u := _ui()
	Game.state.set_flag("fund_request")
	u.open()
	T.eq(u.message(), CaseFileUI.WORTH)
	T.eq(u.submit_pair("new_boards", "sawn_planks"), "d_sabotage")
	u.dismiss_card()
	T.eq(u.submit_pair("sawn_planks", "new_boards"), "")
	T.eq(u.message(), CaseFileUI.LINKED)
	u.close()
	u.open()
	T.eq(u.message(), "Check Places for your next lead.")
	_done(u)


func test_shows_one_record_for_a_conversation():
	var u := _ui()
	var shown := []
	var backs := []
	u.presented.connect(func(id): shown.append(id))
	u.put_away.connect(func(): backs.append(true))
	Game.busy = true
	u.present("Who saw it?")
	T.eq(u.message(), "Who saw it?")
	T.eq(u.entry_ids(), ["keepers_lamp", "new_boards", "sawn_planks"])
	await _press("move_right")
	T.eq(u.page(), CaseFileUI.Page.EVIDENCE, "no other pages")
	T.ok(not u._tabs[1].visible)
	await _press("move_down")
	await _press("confirm")
	T.eq(shown, ["new_boards"])
	T.ok(not u.is_open() and Game.busy, "the conversation still holds the game")
	u.present("Who saw it?")
	T.eq(u._index, 1, "back where the player was")
	T.eq(u.marked(), [])
	await _press("cancel")
	T.eq(backs.size(), 1)
	T.ok(not u.is_open() and Game.busy)
	u.present("Who saw it?", ["sawn_planks", "ledger"])
	T.eq(u.entry_ids(), ["sawn_planks"], "only what is listed and held")
	await _press("case_file")
	Game.busy = false
	T.ok(u.open())
	T.ok(u._tabs[1].visible)
	T.eq(u.entry_ids().size(), 3)
	_done(u)
