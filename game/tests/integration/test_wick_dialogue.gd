extends RefCounted
## Run the harbour's optional conversations on an isolated state.

func _visit(state: GameStateData, choice := -1, sounds := []) -> Array:
	var runner := DlgRunner.new(Game.story, state)
	T.ok(runner.start("wick_idle"))
	var lines := []
	for i in 24:
		var event := runner.next()
		match event.t:
			"choice":
				T.eq(event.options.size(), 3)
				if choice < 0:
					T.ok(false, "unexpected choice during Wick's follow-up")
					return lines
				runner.choose(choice)
				choice = -1
			"line", "narr":
				lines.append(event.get("speaker", "narr"))
			"sound":
				sounds.append(event.id)
			"pose":
				T.ok(event.actor in ["wick", "rook"])
			"end":
				T.eq(choice, -1, "choice was offered")
				return lines
			_:
				T.ok(false, "unexpected story event: " + event.t)
	T.ok(false, "Wick's conversation did not finish")
	return lines


func test_two_taps_remembers_the_bus_across_a_reload():
	var state := GameStateData.new()
	state.party.append(Creature.create("wick", 12))
	var cues := []
	T.eq(_visit(state, 2, cues), ["wick", "narr", "wick", "rook", "rook", "wick", "rook"])
	T.eq(cues, ["two_taps", "bus_memory"])
	cues.clear()
	state = GameStateData.from_dict(state.to_dict())
	T.ok(state.has_flag("wick_bus_ride"))
	T.eq(_visit(state), ["wick", "rook", "wick"])
	T.eq(_visit(state, -1, cues), ["wick", "narr", "wick"])
	T.eq(_visit(state, 2, cues), ["wick", "narr", "wick", "wick", "rook"])
	T.eq(cues, ["chain", "two_taps", "two_taps"], "the memory score plays only once")


func test_scratch_and_decline_leave_the_memory_available():
	var state := GameStateData.new()
	for option in [0, 1]:
		_visit(state, option)
		_visit(state)
		T.eq(_visit(state), ["wick", "narr"])
		T.ok(not state.has_flag("wick_bus_ride"))
	_visit(state, 2)
	T.ok(state.has_flag("wick_bus_ride"))
