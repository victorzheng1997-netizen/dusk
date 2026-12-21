extends RefCounted
## Chapter 4's hearing: the puzzle, its retries and pointers, the resume point
## and both ways Rook answers the reviewer.

const PATH := "res://story/fire_hearing.dlg"


func _nodes() -> Dictionary:
	var parsed := DlgParser.parse(FileAccess.get_file_as_string(PATH))
	T.eq(parsed.errors, [])
	return parsed.nodes


## Plays from `label`, taking the option that leads to each of `picks` in
## turn. Returns every event, and fails if a pick isn't offered.
func _play(state: GameStateData, label: String, picks: Array) -> Array:
	var r := DlgRunner.new(_nodes(), state)
	T.ok(r.start(label), label)
	var events := []
	for n in 400:
		var e := r.next()
		events.append(e)
		if e.t == "end":
			T.eq(picks, [], "every pick was used")
			return events
		if e.t == "choice":
			T.ok(not picks.is_empty(), "a choice nobody planned for")
			if picks.is_empty():
				return events
			var want: String = picks.pop_front()
			var i: int = e.options.map(func(o): return o.label).find(want)
			T.ok(i >= 0, "%s offered" % want)
			if i < 0:
				return events
			r.choose(i)
	T.ok(false, "never ended")
	return events


func _said(events: Array, text: String) -> bool:
	return events.any(func(e): return e.get("text", "").contains(text))


func _confirms(events: Array) -> int:
	return events.filter(func(e): return e.t == "sound" and e.id == "confirm").size()


func test_every_jump_lands_and_menus_stay_small():
	var nodes := _nodes()
	for label in nodes:
		for c in nodes[label]:
			if c.op == "choice":
				T.ok(c.options.size() <= 5, label)
				for o in c.options:
					T.ok(nodes.has(o.label), "%s -> %s" % [label, o.label])
			elif c.op in ["goto", "if", "ifnot"]:
				T.ok(nodes.has(c.get("label", c.get("arg", ""))), "%s jumps" % label)
	for label in ["fire_hearing", "fire_after_tape", "fire_steps"]:
		T.ok(nodes.has(label), label)


func test_story_loads_without_clashing_labels():
	var own := _nodes()
	for f in DirAccess.get_files_at("res://story"):
		if f.ends_with(".dlg") and f != "fire_hearing.dlg":
			var other: Dictionary = DlgParser.parse(FileAccess.get_file_as_string("res://story/" + f)).nodes
			for label in own:
				T.ok(not other.has(label), "%s also in %s" % [label, f])


func test_direct_route_solves_first_time():
	var s := GameStateData.new()
	var ev := _play(s, "fire_hearing", ["hearing_tape", "hearing_owner", "hearing_solve", "hearing_families", "hearing_finish"])
	T.ok(s.has_flag("fire_solved") and s.has_flag("fire_heard") and s.has_flag("hearing_marked"))
	T.eq(_confirms(ev), 2, "one for each answer")
	T.ok(not _said(ev, "Try again."))
	T.ok(_said(ev, "Correction already on file"))
	T.ok(_said(ev, "They'd opened up the hall across the road."))
	T.ok(not _said(ev, "I didn't ask her."), "the other answer's lines stay out")
	T.ok(_said(ev, "I wanted to go back in there and tell him yes."))
	T.eq(ev[-1].t, "end")


func test_every_wrong_turn_retries_without_losing_progress():
	var s := GameStateData.new()
	var picks := ["hearing_tape",
		"hearing_coat", "hearing_stairs", "hearing_hint", "hearing_tape", "hearing_owner",
		"hearing_landing", "hearing_cuff", "hearing_pointer", "hearing_transcript", "hearing_solve",
		"hearing_knew", "hearing_finish"]
	var ev := _play(s, "fire_hearing", picks)
	for hint in ["What did I add?", "What did I call them?", "Who spoke next?", "When did we start talking about the owner?"]:
		T.ok(_said(ev, hint), hint)
	T.ok(_said(ev, "She recognised a coat."))
	T.ok(_said(ev, "difference between “somebody”") and _said(ev, "Read the speaker names."))
	T.eq(ev.filter(func(e): return e.get("text", "") == "How tall is he?").size(), 2, "played twice")
	T.ok(_said(ev, "Witness: “How tall is he?”"), "the transcript reads back")
	T.eq(_confirms(ev), 2, "retries never chime")
	T.ok(_said(ev, "I didn't ask her.") and not _said(ev, "I had to walk through it"))
	T.ok(_said(ev, "I wanted to go back in there and tell him yes."), "both answers reach the hall")
	T.ok(s.has_flag("fire_solved") and s.has_flag("fire_heard"))


func test_nothing_is_solved_before_the_answer():
	var s := GameStateData.new()
	var r := DlgRunner.new(_nodes(), s)
	r.start("fire_hearing")
	var e := r.next()
	while e.t != "choice":
		e = r.next()
	r.choose(0)
	while e.t != "choice" or e.options.size() < 5:
		e = r.next()
	T.ok(not s.has_flag("hearing_marked") and not s.has_flag("fire_solved") and not s.has_flag("fire_heard"))


func test_resume_at_the_deduction():
	var s := GameStateData.new()
	var ev := _play(s, "fire_after_tape", ["hearing_owner", "hearing_solve", "hearing_knew", "hearing_finish"])
	T.ok(not _said(ev, "Would you like me to read it?"), "no second introduction")
	T.ok(s.has_flag("fire_heard"))
	s = GameStateData.new()
	s.set_flag("hearing_marked")
	ev = _play(s, "fire_after_tape", ["hearing_solve", "hearing_families", "hearing_finish"])
	T.ok(_said(ev, "Where does the owner first come into the conversation?"))
	T.ok(not _said(ev, "Which words go beyond"), "the underline is kept")
	s = GameStateData.new()
	s.set_flag("hearing_marked")
	s.set_flag("fire_solved")
	ev = _play(s, "fire_after_tape", ["hearing_families", "hearing_finish"])
	T.eq(ev[0].text, "Rook's thumb stays on the stop key.")
	T.eq(_confirms(ev), 0, "no second reward")


func test_steps_after_travel():
	var ev := _play(GameStateData.new(), "fire_steps", [])
	T.ok(_said(ev, "Whichever one you like."))
