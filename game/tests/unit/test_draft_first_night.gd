extends RefCounted
## Every goodbye reaches the naming, with the same gestures in the same
## order. A gesture needs a beat after it, so Confirm can land it.

const ALWAYS := ["phone", "tail", "ears", "falls", "found"]


func _play(label: String, flag := "") -> Array:
	var parsed := DlgParser.parse(FileAccess.get_file_as_string("res://tools/draft/draft.dlg"))
	var state := GameStateData.new()
	if flag != "":
		state.set_flag(flag)
	var runner := DlgRunner.new(parsed.nodes, state)
	T.ok(runner.start(label))
	var events := []
	for step in 64:
		var event := runner.next()
		if event.t == "end":
			break
		events.append(event)
	T.ok(not runner.is_active())
	return events


func _poses(events: Array) -> Array:
	return events.filter(func(e): return e.t == "pose").map(func(e): return e.pose)


func test_sitting_by_the_bed_needs_only_one_confirm():
	var parsed := DlgParser.parse(FileAccess.get_file_as_string("res://tools/draft/draft.dlg"))
	var state := GameStateData.new()
	var runner := DlgRunner.new(parsed.nodes, state)
	for attempt in 2:
		state.set_flag("d_sitting", false)
		T.ok(runner.start("d4_bed"))
		T.eq(runner.next().t, "end")
		T.ok(state.has_flag("d_sitting"))
		T.ok(state.has_flag("d_tried_sitting"))


func test_all_three_goodbyes_reach_the_naming():
	for route in [["miss_kettle", "rattling"], ["miss_pups", "thumping"], ["miss_ada", "joke"]]:
		var events := _play("d4_call", route[0])
		T.eq(_poses(events), ALWAYS)
		var lines := events.filter(func(e): return e.t == "line").map(func(e): return e.text)
		T.ok(lines.any(func(l): return route[1] in l), route[0])
		T.eq(lines[-1], "That was Wick.")


func test_confirm_can_land_every_gesture():
	for label in ["d4_lean", "d4_lift", "d4_lift_again", "d4_call"]:
		var events := _play(label)
		for i in events.size():
			# The tail only starts wagging. It has nothing to land.
			if events[i].t != "pose" or events[i].pose == "tail":
				continue
			var after: int = i + (2 if events[i + 1].t == "sound" else 1)
			T.eq(events[after].t, "beat", "%s in %s" % [events[i].pose, label])


func test_she_answers_to_words_that_are_in_the_script():
	var events := _play("d4_call")
	var tail := events.find_custom(func(e): return e.t == "pose" and e.pose == "tail")
	var ears := events.find_custom(func(e): return e.t == "pose" and e.pose == "ears")
	T.ok("wick" in events[tail + 1].text)
	var called := events.slice(ears).filter(func(e): return e.t == "line" and "Wick?" in e.text)
	T.eq(called.size(), 1)
