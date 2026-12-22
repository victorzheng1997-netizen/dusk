extends RefCounted
## Where the story goes next, for the map and the note on loading.

const NextStep := preload("res://core/next_step.gd")
const RecapNote := preload("res://ui/recap_note.gd")
const Profiles := preload("res://case/profiles.gd")
const TownMap := preload("res://ui/town_map.gd")


func _state(flags: Array, clues := [], map := "harbour") -> GameStateData:
	var s := GameStateData.new()
	for f in flags:
		s.set_flag(f)
	for c in clues:
		s.case_file.add_clue(c)
	s.map = map
	return s


func test_chapter_one_steps_in_order():
	var s := _state(["funeral_pending"], [], "churchyard")
	var seen := [NextStep.of(s).map]
	for f in ["service_done", "farewell", "intro_done", "lad_gone", "gull_befriended", "quay_steps_searched", "clue:new_boards",
			"ded_sabotage", "ada_key", "homecoming", "clue:ada_note", "marsh_arrived", "gate_open", "clue:early_report",
			"ring_won", "clue:ledger", "ded_payoff", "chapter1_complete"]:
		var before: Dictionary = NextStep.of(s)
		if f.begins_with("clue:"):
			s.case_file.add_clue(f.trim_prefix("clue:"))
		else:
			s.set_flag(f)
		T.ok(NextStep.of(s) != before, f + " moves the story on")
		if NextStep.of(s).map != seen[-1]:
			seen.append(NextStep.of(s).map)
	T.eq(seen, ["chapel", "churchyard", "harbour", "cottage", "marsh", "cannery", "office"])
	s.set_flag("fund_request")
	T.eq(NextStep.of(s).map, "cottage", "and Chapter 2 takes over")


func test_a_different_order_and_older_saves_are_never_sent_back():
	T.eq(NextStep.of(_state([])).map, "harbour", "a save from before the funeral")
	var s := _state(["intro_done", "ada_key", "homecoming", "quay_steps_searched", "gull_befriended", "lad_gone"], ["ada_note"])
	T.eq(NextStep.of(s).map, "marsh", "the pier can wait")
	T.eq(NextStep.of(_state(["intro_done", "gate_open"])).map, "cannery")


func test_nothing_in_the_prologue_or_at_the_end():
	T.ok(NextStep.of(_state(["prologue_pending"])).is_empty())
	T.eq(NextStep.last(_state(["prologue_pending"])), "")
	T.ok(RecapNote.words(_state(["prologue_pending"])).is_empty())
	T.ok(RecapNote.words(_state(["prologue_done", "home_walk", "home_done"])).is_empty())


func _five(flags := [], map := "harbour") -> GameStateData:
	return _state(["fund_request", "chapter_two_done", "missing_started", "chapter_three_done", "fire_started",
			"chapter_four_done", "trust_callback", "trust_friday", "trust_signed"] + flags, [], map)


func test_chapter_five_marks_every_open_lead():
	var maps := func(s): return NextStep.stops(s).map(func(n): return n.map)
	T.eq(maps.call(_five()), ["harbour", "cannery", "records", "kennels"])
	T.eq(maps.call(_five(["tug_done", "trust_bill_done"])), ["cannery", "kennels"])
	var closing := _five(["tug_done", "trust_nell_done", "trust_bill_done", "trust_cards_done"])
	T.eq(maps.call(closing), ["kennels"])
	T.eq(maps.call(_five([], "vale_home")), ["vale_home"])


func test_recap_follows_the_story():
	T.ok("sawn them nearly through" in NextStep.last(_state(["intro_done", "gull_befriended"], ["sawn_planks"])))
	T.ok("Coyle got away" in NextStep.last(_five(["chapter_five_done", "chapter_seven_done", "cost_escaped"])))
	T.ok("in custody" in NextStep.last(_five(["chapter_five_done", "chapter_seven_done", "cost_caught"])))


## A line that waits on a flag nothing sets would never be seen.
func test_every_rule_can_be_met():
	var sources := ""
	for dir in ["res://story", "res://prologue", "res://world", "res://world/places", "res://core", "res://autoload"]:
		for f in DirAccess.get_files_at(dir):
			if f.get_extension() in ["gd", "dlg"]:
				sources += FileAccess.get_file_as_string(dir + "/" + f)
	for d in GameData.deductions():
		sources += '"%s"' % d.get("sets_flag", "")
	var rules := []
	for beat in GameData.recap():
		rules += beat.when
		T.ok(not "—" in beat.text and not "–" in beat.text, beat.text)
	for row in NextStep.FIRST:
		rules += row[0]
		T.ok(row[1] in TownMap.PLACES, row[1])
	T.ok(GameData.recap().size() > 50)
	for rule: String in rules:
		for token in rule.split(" "):
			if token.begins_with("clue:"):
				T.ok(not GameData.clue(token.trim_prefix("clue:")).is_empty(), token)
			else:
				T.ok(("@set " + token) in sources or ('"%s"' % token) in sources, token)


func test_recap_note_fits_and_leaves_when_something_opens():
	var tree := Engine.get_main_loop() as SceneTree
	Game.busy = false
	for beat in GameData.recap():
		var note := RecapNote.new({"last": beat.text, "next": "Look through the May ledger and ward cards with Kit at the kennels."}, true)
		tree.root.add_child(note)
		var sheet: Control = note._slip
		var low := 0.0
		for c in sheet.get_children():
			if c is Label:
				T.ok(c.position.y >= low, "%s overlaps the line above" % c.text)
				T.ok(c.get_line_count() * c.get_line_height() <= c.size.y + 1, "all of it shows: " + c.text)
				low = maxf(low, c.position.y + c.size.y)
				T.ok(c.position.x + c.size.x <= RecapNote.WIDTH, beat.text)
		T.ok(low < 190, "%s: %s" % [low, beat.text])
		note.free()
	var note := RecapNote.new({"last": "A.", "next": ""}, true)
	tree.root.add_child(note)
	await tree.process_frame
	T.ok(is_instance_valid(note))
	Game.busy = true
	await tree.process_frame
	await tree.process_frame
	T.ok(not is_instance_valid(note), "a scene takes over")
	Game.busy = false


func test_next_stop_option_is_kept_and_quiets_the_goal():
	var path := "user://test_next_stop.cfg"
	var o := Options.new()
	T.ok(o.next_stop)
	o.next_stop = false
	o.save(path)
	T.ok(not Options.load_from(path).next_stop)
	DirAccess.remove_absolute(path)
	var old := Game.options
	Game.options = Options.new()
	var s := _state(["intro_done"])
	T.ok(RecapNote.words(s).next != "")
	Game.options.next_stop = false
	T.eq(RecapNote.words(s).next, "")
	T.ok(RecapNote.words(s).last != "")
	Game.options = old


func test_map_marks_the_next_stop_unless_turned_off():
	var old := Game.state
	var options := Game.options
	Game.options = Options.new()
	Game.state = _state(["intro_done", "fund_request", "chapter_two_done", "chapter_three_done", "fire_started", "chapter_four_done",
			"trust_callback", "trust_friday", "trust_signed", "tug_done"])
	var m: Control = TownMap.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	var keys := Label.new()
	m.add_child(keys)
	var says := func(text: String): return m.get_children().any(func(c): return c is Label and c.text == text)
	m.open(Label.new())
	T.eq(m.selected, "cannery")
	T.eq(m.stops.keys(), ["cannery", "records", "kennels"])
	T.ok("kennels" in m.places, "marked before it has been visited")
	T.ok(says.call("NEXT STOP"))
	T.ok(says.call(m.stops.cannery))
	Game.state.map_pin = "harbour"
	m.open(Label.new())
	T.eq(m.selected, "harbour", "the player's own pin comes first")
	Game.state.map_pin = ""
	Game.options.next_stop = false
	m.open(Label.new())
	T.eq(m.selected, "harbour")
	T.ok(m.stops.is_empty() and not says.call("NEXT STOP"))
	m.free()
	Game.state = old
	Game.options = options


## Nothing pointed at Chapter 5 for anyone who loaded a game after Chapter 4.
func test_the_flat_says_how_to_start_chapter_five():
	var flags := ["prologue_done", "intro_done", "fund_request", "chapter_two_done", "chapter_three_done", "fire_started", "chapter_four_done"]
	T.eq(NextStep.of(_state(flags, [], "fire_flat")).goal, "Check the notebook by the window to start Chapter 5.")
	T.ok(not "Chapter 5" in NextStep.of(_state(flags + ["trust_callback"], [], "fire_flat")).goal)
