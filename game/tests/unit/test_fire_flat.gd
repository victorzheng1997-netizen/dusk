extends RefCounted
## Chapter 4 scenes 7 and 8 (fire_flat.dlg): flat arrival, evening call,
## notebook strike-through, both closing questions and chapter card.

const PATH := "res://story/fire_flat.dlg"


func _parsed() -> Dictionary:
	return DlgParser.parse(FileAccess.get_file_as_string(PATH))


func _run(nodes: Dictionary, s: GameStateData, label: String, choices: Array) -> Dictionary:
	var r := DlgRunner.new(nodes, s)
	T.ok(r.start(label), "start " + label)
	var ci := 0
	var out := {"lines": [], "sounds": [], "cards": [], "menus": []}
	for _step in 200:
		var e := r.next()
		match e.t:
			"end":
				return out
			"line":
				out.lines.append(e.text)
			"narr":
				if e.get("card", false):
					out.cards.append(e.text)
				else:
					out.lines.append(e.text)
			"sound":
				out.sounds.append(e.id)
			"choice":
				out.menus.append(e.options.map(func(o): return o.text))
				T.ok(ci < choices.size(), "%s ran out of planned choices" % label)
				r.choose(choices[ci])
				ci += 1
	T.ok(false, "%s did not end" % label)
	return out


func test_fire_flat_parses_fits_box_and_has_valid_portraits():
	var raw := FileAccess.get_file_as_string(PATH)
	T.ok(not raw.contains(char(0x2014)) and not raw.contains(char(0x2013)), "no dashes")
	var parsed := _parsed()
	T.eq(parsed.errors, [], "parse errors")
	T.ok(parsed.nodes.has("fire_evening") and parsed.nodes.has("fire_notebook"))
	# No label collisions with other story files.
	for f in DirAccess.get_files_at("res://story"):
		if f.ends_with(".dlg") and f != "fire_flat.dlg":
			var other: Dictionary = DlgParser.parse(FileAccess.get_file_as_string("res://story/" + f)).nodes
			for label in parsed.nodes:
				T.ok(not other.has(label), "duplicate label '%s' in %s" % [label, f])
	# Box fit, choice width/height, portraits and Rook gender-neutral check.
	var box := DialogueBox.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(box)
	var re := RegEx.create_from_string("(?i)\\b(he|she|him|her|his|hers|himself|herself)\\b")
	for label in parsed.nodes:
		for c in parsed.nodes[label]:
			if c.op == "line" or c.op == "narr":
				var layout := DialogueLayout.narration() if c.op == "narr" else DialogueLayout.speech(true)
				box._write(c.text, layout.text, c.op == "narr")
				var rows := box._text.get_line_count()
				T.ok(layout.text.position.y + rows * DialogueBox.ROW <= DialogueLayout.FLOOR, "%s: %d rows: %s" % [label, rows, c.text])
				if (c.text.contains("detective") or c.text.contains("Rook") or c.text.contains("you")) and c.get("speaker", "") != "rook":
					T.ok(re.search(c.text) == null, "gendered Rook check %s: %s" % [label, c.text])
				if c.op == "line" and c.mood != "neutral":
					var bpath := DialogueBox.BUSTS % [c.speaker, c.mood]
					T.ok(ResourceLoader.exists(bpath), "%s needs %s" % [label, bpath])
			elif c.op == "choice":
				box._show_choices(c.options)
				var width := box._choices.get_combined_minimum_size().x
				T.ok(width <= DialogueLayout.COLUMN, "%s: %d wide" % [label, width])
				T.ok(box._choices.position.y + box._choices.size.y <= DialogueLayout.FLOOR, label)
	box.free()


func test_evening_invited_bread_helped_answer_honest():
	var nodes: Dictionary = _parsed().nodes
	var s := GameStateData.new()
	for f in ["missing_invited_wick", "fire_bread", "fire_helped", "fire_heard"]:
		s.set_flag(f)
	# Choices: Pick up (0), Honest (0)
	var res := _run(nodes, s, "fire_evening", [0, 0])
	var joined := "\n".join(res.lines)
	T.ok("hearing file" in joined)
	T.ok("The crusty end?" in joined)
	T.ok("I brought one." in joined)
	T.ok(not ("bit by the wall" in joined))
	T.ok("bell that sticks" in joined)
	T.ok("I just rang you on it." in joined)
	T.ok("I'm glad you picked up." in joined)
	T.ok("telephone" in res.sounds)
	T.ok(s.has_flag("fire_waiting"))
	T.ok(not s.has_flag("chapter_four_done"))


func test_evening_stay_no_bread_kit_called_miss_defer():
	var nodes: Dictionary = _parsed().nodes
	var s := GameStateData.new()
	for f in ["missing_offered_wick_stay", "fire_kit_called"]:
		s.set_flag(f)
	# Choices: Let it ring (1), Ring the ward (0), Defer (1)
	var res := _run(nodes, s, "fire_evening", [1, 0, 1])
	var joined := "\n".join(res.lines)
	T.ok(not ("The crusty end?" in joined))
	T.ok("I've left you the bit by the wall." in joined)
	T.ok(not ("I brought one." in joined))
	T.ok("I'm on the ward phone." in joined)
	T.ok("long-legged dog" in joined)
	T.ok("I just left a message on it." in joined)
	T.ok("Thanks for ringing straight back." in joined)
	T.ok("telephone" in res.sounds)
	T.ok(s.has_flag("fire_waiting"))
	T.ok(not s.has_flag("chapter_four_done"))


func test_evening_old_save_defaults_cleanly():
	var nodes: Dictionary = _parsed().nodes
	var s := GameStateData.new()
	# No wick flag, no bread, neither helped nor kit_called.
	var res := _run(nodes, s, "fire_evening", [0, 1])
	var joined := "\n".join(res.lines)
	T.ok("I've left you the bit by the wall." in joined)
	T.ok("long-legged dog" in joined)
	T.ok(s.has_flag("fire_waiting"))


func test_notebook_both_closing_questions_and_chapter_card():
	var nodes: Dictionary = _parsed().nodes
	for pick in [[0, "fire_route", "fire_rota", "sketch"], [1, "fire_rota", "fire_route", "column"]]:
		var s := GameStateData.new()
		s.set_flag("fire_waiting")
		# Turn back (0), Cross out (0), Route (0) or Rota (1)
		var res := _run(nodes, s, "fire_notebook", [0, 0, pick[0]])
		var joined := "\n".join(res.lines)
		T.ok("Who let Nell into the cannery?" in joined)
		T.ok(pick[3] in joined)
		T.ok("pen" in res.sounds)
		T.ok(s.has_flag("fire_struck"))
		T.ok(s.has_flag(pick[1]), pick[1])
		T.ok(not s.has_flag(pick[2]), "not " + pick[2])
		T.ok(s.has_flag("chapter_four_done"))
		T.eq(res.cards, ["End of Chapter 4   /   The Fire"])
