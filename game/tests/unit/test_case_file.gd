extends RefCounted


func _cf(clues := []) -> CaseFile:
	var cf := CaseFile.new()
	for c in clues:
		cf.add_clue(c)
	return cf


func test_clue_data_loads():
	T.eq(GameData.clue("keepers_lamp").title, "A lamp at midnight")
	T.eq(GameData.clue("nope"), {})
	T.eq(GameData.deductions().size(), 14)
	T.eq(GameData.clue("ada_note").title, "Ada's note")


func test_add_clue_once():
	var cf := CaseFile.new()
	T.ok(cf.add_clue("new_boards"))
	T.ok(not cf.add_clue("new_boards"))
	T.ok(cf.has_clue("new_boards"))
	T.eq(cf.clues.size(), 1)


func test_unknown_clue_rejected():
	var cf := CaseFile.new()
	T.ok(not cf.add_clue("made_up"))
	T.eq(cf.clues.size(), 0)


func test_deduce_either_order():
	T.eq(_cf(["new_boards", "sawn_planks"]).try_deduce("new_boards", "sawn_planks"), "d_sabotage")
	var cf := _cf(["new_boards", "sawn_planks"])
	T.eq(cf.try_deduce("sawn_planks", "new_boards"), "d_sabotage")
	T.eq(cf.deductions, ["d_sabotage"])


func test_deduce_same_clue_twice_rejected():
	T.eq(_cf(["new_boards", "sawn_planks"]).try_deduce("new_boards", "new_boards"), "")


func test_deduce_missing_clue_rejected():
	T.eq(_cf(["new_boards"]).try_deduce("new_boards", "sawn_planks"), "")


func test_deduce_already_made_rejected():
	var cf := _cf(["new_boards", "sawn_planks"])
	cf.try_deduce("new_boards", "sawn_planks")
	T.eq(cf.try_deduce("sawn_planks", "new_boards"), "")
	T.eq(cf.deductions.size(), 1)


func test_wrong_pair_returns_empty_no_record():
	var cf := _cf(["new_boards", "keepers_lamp", "sawn_planks"])
	T.eq(cf.try_deduce("keepers_lamp", "new_boards"), "")
	T.eq(cf.deductions, [])
	T.eq(cf.try_deduce("new_boards", "sawn_planks"), "d_sabotage")


func test_roundtrip():
	var cf := _cf(["new_boards", "sawn_planks", "keepers_lamp"])
	cf.try_deduce("new_boards", "sawn_planks")
	var back := CaseFile.from_dict(JSON.parse_string(JSON.stringify(cf.to_dict())))
	T.eq(back.clues, cf.clues)
	T.eq(back.deductions, cf.deductions)


func test_from_dict_drops_unknown_ids():
	var back := CaseFile.from_dict({"clues": ["new_boards", "ghost", 5], "deductions": ["d_none"]})
	T.eq(back.clues, ["new_boards"])
	T.eq(back.deductions, [])


func test_midnight_meeting_in_either_order_survives_a_reload():
	for pair in [["ada_note", "keepers_lamp"], ["keepers_lamp", "ada_note"]]:
		var cf := _cf(pair)
		T.eq(cf.try_deduce(pair[0], pair[1]), "d_meeting")
		var saved := CaseFile.from_dict(JSON.parse_string(JSON.stringify(cf.to_dict())))
		T.eq(saved.deductions, ["d_meeting"])
		T.eq(saved.try_deduce(pair[1], pair[0]), "")


func test_every_pair_connects_both_ways_and_reads_like_a_card():
	for d in GameData.deductions():
		for pair in CaseFile.pairs(d):
			for order in [pair, [pair[1], pair[0]]]:
				var cf := _cf(pair)
				T.eq(cf.clues.size(), 2, "%s names real clues" % d.id)
				T.eq(cf.ready().map(func(r): return r.id), [d.id], d.id)
				T.ok(not cf.connected(order[0], order[1]))
				T.eq(cf.try_deduce(order[0], order[1]), d.id)
				T.ok(cf.connected(order[1], order[0]) and cf.ready().is_empty(), d.id)
				T.eq(cf.try_deduce(order[0], order[1]), "", "earned once")
		T.ok(d.hint != "" and d.sets_flag == "ded_" + d.id.substr(2), d.id)


func test_no_pair_proves_two_things():
	var seen := {}
	for d in GameData.deductions():
		for pair in CaseFile.pairs(d):
			var both: Array = pair.duplicate()
			both.sort()
			T.ok(not seen.has(both), "%s and %s" % [seen.get(both, ""), d.id])
			seen[both] = d.id


func test_old_save_gets_the_records_it_has_seen_and_no_deductions():
	var s := GameStateData.new()
	for flag in ["missing_bill", "trust_signed", "knew_account", "cost_timber"]:
		s.set_flag(flag)
	s.case_file.add_clue("ledger")
	var back := GameStateData.from_dict(s.to_dict())
	T.eq(back.case_file.clues, ["ledger", "vet_906", "ward_register", "kit_statement", "washing_line",
			"cart_318", "ticket_318"])
	T.eq(back.case_file.deductions, [])
	T.eq(GameStateData.from_dict(back.to_dict()).case_file.clues, back.case_file.clues, "once only")
	for seen in CaseFile.SEEN:
		T.ok(not GameData.clue(seen[1]).is_empty(), seen[1])


func test_story_award_sets_the_flag_once():
	var s := GameStateData.new()
	T.ok(s.award("d_omission") and s.has_flag("ded_omission"))
	T.ok(not s.award("d_omission"))
	T.eq(s.case_file.deductions, ["d_omission"])
