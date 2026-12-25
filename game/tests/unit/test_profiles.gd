extends RefCounted
## Rook's full pages: what earns a note, what crosses one out, what is new.

const Profiles := preload("res://case/profiles.gd")
const View := preload("res://case/profile_view.gd")
const Pages := preload("res://case/case_pages.gd")
const UI := "res://case/case_file_ui.tscn"


func _notes(id: String, s: GameStateData) -> Dictionary:
	var out := {}
	for part in Profiles.page(id, s).sections:
		for n in part.notes:
			out[n.key] = n
	return out


func _rules() -> Array:
	var out := []
	for id in GameData._table("profiles"):
		for line in _written(id):
			out += line.get("when", []) + line.get("struck", [])
	return out


## Everything on a page that can wait for a scene.
func _written(id: String) -> Array:
	var data: Dictionary = GameData._table("profiles")[id]
	var out: Array = data.facts + data.knows + data.props
	for part in data.sections:
		out += part.notes
	return out


## A save that has seen everything the pages ask about.
func _all_known() -> void:
	Game.new_game()
	Game.busy = false
	for rule in _rules():
		for t in rule.split(" ", false):
			if t.begins_with("clue:"):
				Game.state.case_file.add_clue(t.trim_prefix("clue:"))
			else:
				Game.state.set_flag(t)
	for f in ["bus_arrived", "met_pike"]:
		Game.state.set_flag(f)


func _press(action: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	await tree.process_frame
	Input.action_press(action)
	await tree.process_frame
	Input.action_release(action)
	await tree.process_frame


func _open_people() -> Node:
	var u: Node = load(UI).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(u)
	u.open()
	u.set_page(CaseFileUI.Page.PEOPLE)
	return u


func _done(u: Node) -> void:
	u.free()
	Game.busy = false


func test_notes_wait_for_the_scene_that_earns_them():
	var s := GameStateData.new()
	T.ok("ada/took_in" in _notes("ada", s), "Rook's own memories are there from the start")
	T.ok("ada/ferry" not in _notes("ada", s))
	s.set_flag("trust_cards_ear")
	T.ok("ada/ferry" in _notes("ada", s))
	T.ok("bryony/port" not in _notes("bryony", s))
	s.case_file.add_clue("inn_drink")
	T.ok("bryony/port" in _notes("bryony", s))
	s.set_flag("home_finished")
	T.ok("ada/tin_joke" not in _notes("ada", s), "both flags are needed")
	s.set_flag("miss_ada")
	T.ok("ada/tin_joke" in _notes("ada", s))
	T.eq(Profiles.page("lad", s), {}, "nobody without a page gets an empty one")


func test_a_wrong_note_is_crossed_out_and_kept():
	var s := GameStateData.new()
	T.ok(not _notes("ada", s)["ada/kennels"].struck)
	s.set_flag("split_read")
	var notes := _notes("ada", s)
	T.ok(notes["ada/kennels~"].struck)
	var keys := notes.keys()
	T.eq(keys.find("ada/kennels_kit"), keys.find("ada/kennels~") + 1, "the correction comes next")


func test_new_notes_and_crossings_out_count_as_unread():
	var s := GameStateData.new()
	T.ok(Profiles.unread("ada", s))
	Profiles.mark_read(_notes("ada", s).values(), s)
	T.ok(not Profiles.unread("ada", s))
	s.set_flag("split_read")
	T.ok(Profiles.unread("ada", s))
	T.ok(_notes("ada", s)["ada/kennels~"].fresh)
	T.ok(not _notes("ada", s)["ada/took_in"].fresh)


func test_read_marks_survive_a_save_and_old_saves_load():
	var s := GameStateData.new()
	Profiles.mark_read(_notes("kit", s).values(), s)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	T.ok(not Profiles.unread("kit", GameStateData.from_dict(saved)))
	saved.notes_read.append("kit/cut_from_the_game")
	saved.notes_read.append(7)
	T.ok(not Profiles.unread("kit", GameStateData.from_dict(saved)))
	saved.erase("notes_read")
	T.ok(Profiles.unread("kit", GameStateData.from_dict(saved)))


## A misspelled flag would hide a note for good without anyone noticing.
func test_every_rule_names_something_the_game_records():
	var said := ""
	for dir in ["res://story/", "res://prologue/", "res://core/", "res://battle/", "res://world/", "res://data/"]:
		for f in DirAccess.get_files_at(dir):
			if f.get_extension() in ["dlg", "gd", "json"] and f != "profiles.json":
				said += FileAccess.get_file_as_string(dir + f)
	for id in GameData._table("battles"):
		said += " %s_won" % id
	for rule in _rules():
		for t in rule.split(" ", false):
			if t.begins_with("clue:"):
				T.ok(not GameData.clue(t.trim_prefix("clue:")).is_empty(), t)
			else:
				T.ok("@set %s\n" % t in said or '"%s"' % t in said or " %s " % t in said + " ", t)


func test_notes_read_like_the_rest_of_the_game():
	var seen := {}
	for id in GameData._table("profiles"):
		T.ok(not GameData.speaker(id).is_empty(), id)
		for line in _written(id):
			for said in [line.get("text", ""), line.get("title", ""), line.get("label", "")]:
				T.ok(not "\u2014" in said and not "\u2013" in said and not '"' in said, id + ": " + said)
		for part in GameData._table("profiles")[id].sections:
			for n in part.notes:
				var key := "%s/%s" % [id, n.id]
				T.ok(not seen.has(key), "used twice: " + key)
				seen[key] = true
				T.ok(n.get("who", "rook") == "rook" or View.VOICES.has(n.who), key)


func test_every_picture_on_a_page_exists():
	for id in GameData._table("profiles"):
		var data: Dictionary = GameData._table("profiles")[id]
		for bust in [data.bust] + data.knows.map(func(k): return k.bust) + View.VOICES.values():
			T.ok(ResourceLoader.exists("res://art/busts/%s.png" % bust), bust)
		for line in _written(id):
			var prop: String = line.get("prop", "" if line.has("text") else line.get("id", ""))
			T.ok(prop == "" or ResourceLoader.exists(View.PROPS % prop), prop)


func test_facts_change_as_rook_learns_more():
	var s := GameStateData.new()
	var said := func(id): return Profiles.page(id, s).facts.map(func(f): return f.text)
	T.ok("Helped Ada with the pups." in said.call("kit"))
	s.set_flag("home_kit")
	s.set_flag("home_open")
	T.ok("Runs the kennels." in said.call("kit"))
	T.ok("Helped Ada with the pups." not in said.call("kit"), "the newer job takes its place")
	T.ok(not Profiles.page("bryony", s).knows.any(func(k): return k.name == "Coyle"))
	s.set_flag("coyle_insurance")
	T.ok(Profiles.page("bryony", s).knows.any(func(k): return k.name == "Coyle"))
	T.ok(not Profiles.page("grace", s).facts[2].struck)
	s.set_flag("spoke_grace")
	T.ok(Profiles.page("grace", s).facts[2].struck)


## Rook, Wick, Ada, Kit, Pip and Grace get the fullest pages, with stories.
func test_the_people_closest_to_rook_have_stories():
	for id in ["rook", "wick", "ada", "kit", "pip", "grace"]:
		var data: Dictionary = GameData._table("profiles")[id]
		var stories := []
		for part in data.sections:
			stories += part.notes.filter(func(n): return n.has("title"))
		T.ok(stories.size() >= 3, id)
		T.ok(data.facts.size() >= 4, id)


## Nothing runs off either page or into its neighbour, early on or at the end.
func test_every_page_fits():
	for finished in [false, true]:
		if finished:
			_all_known()
		else:
			Game.new_game()
			Game.busy = false
			for f in ["bus_arrived", "ada_key", "spoke_grace"]:
				Game.state.set_flag(f)
		var u := _open_people()
		for id in GameData._table("profiles"):
			u.read_page(id)
			var shown := []
			for i in u.view.spreads():
				if i > 0:
					T.ok(u.view.turn(1), id)
				shown += u.view.notes().map(func(n): return n.key)
				var foot := 0.0
				for piece in u.view._pages[i].sheet.get_children():
					T.ok(piece.position.y >= maxf(View.HEAD, foot), "%s page %d overlaps" % [id, i + 1])
					foot = piece.get_rect().end.y
					T.ok(foot <= View.FOOT, "%s page %d runs to %d" % [id, i + 1, foot])
					T.ok(piece.get_rect().end.x <= 582, "%s page %d is too wide" % [id, i + 1])
			T.eq(shown, _notes(id, Game.state).keys(), id)
			T.ok(not Profiles.unread(id, Game.state), id)
			T.ok(u.view._tabs[-1].get_rect().end.x <= 582, id + " tabs")
			for c in u.view.get_children():
				if c.has_meta("fact"):
					T.ok(c.get_rect().end.y <= View.FACTS.end.y, "%s facts run to %d" % [id, c.get_rect().end.y])
				if c is Label:
					T.ok(c.position.x + c.get_minimum_size().x <= (290 if c.position.x < 300 else 582), c.text)
		_done(u)


## An answer and a correction only work beside the line they belong to.
func test_an_answer_stays_with_its_line():
	_all_known()
	var u := _open_people()
	for id in GameData._table("profiles"):
		u.read_page(id)
		for p in u.view._pages:
			T.eq(p.notes[0].who, "rook", p.notes[0].key)
			T.ok(not p.notes[-1].struck, p.notes[-1].key)
	_done(u)


func test_the_dot_clears_with_the_last_new_note():
	_all_known()
	var u := _open_people()
	for id in GameData._table("profiles"):
		for part in Profiles.page(id, Game.state).sections:
			if id != "ada":
				Profiles.mark_read(part.notes, Game.state)
	u.read_page("ada")
	T.ok(u._news.visible)
	while u.view.spread < u.view.spreads() - 1:
		await _press("move_right")
	T.ok(not u._news.visible)
	_done(u)


func test_the_page_opens_from_people_and_back():
	_all_known()
	var u := _open_people()
	T.eq(u.entry_ids().slice(0, 3), ["rook", "wick", "ada"])
	T.ok(u._list.get_child(1).has_node("New"))
	T.ok(u._news.visible)
	await _press("move_down")
	await _press("move_down")
	T.ok(u._hint.text.contains("Open page"))
	await _press("confirm")
	T.ok(u.view.visible and not u._leaf.visible)
	T.eq(u.view.id, "ada")
	T.eq(u.view.spread, 0)
	await _press("move_right")
	T.eq(u.view.spread, 1)
	T.eq(u.page(), CaseFileUI.Page.PEOPLE, "left and right turn the page, not the tab")
	await _press("move_down")
	T.ok(u.view.id != "ada" and Profiles.has(u.view.id))
	await _press("cancel")
	T.ok(u.is_open() and u._leaf.visible and not u.view.visible)
	T.eq(u.entry_ids()[u._index], u.view.id, "back to whoever was being read")
	await _press("confirm")
	await _press("case_file")
	T.ok(not u.is_open())
	u.open()
	T.ok(u._leaf.visible and not u.view.visible, "always opens on the list")
	_done(u)


func test_people_without_a_page_have_nothing_to_open():
	_all_known()
	Game.state.case_file.add_clue("working_late")
	var u := _open_people()
	u.select(u.entry_ids().find("lad"))
	T.ok(not u._hint.text.contains("Open page"))
	await _press("confirm")
	T.ok(not u.view.visible)
	_done(u)


func test_reading_clears_the_tags():
	_all_known()
	var u := _open_people()
	for id in GameData._table("profiles"):
		u.read_page(id)
		while u.view.turn(1):
			pass
	u.close_page()
	T.ok(not u._news.visible)
	for row in u._list.get_children():
		T.ok(not row.has_node("New"), row.text)
	_done(u)


func test_marked_clues_survive_reading_a_page():
	_all_known()
	var u := _open_people()
	u.set_page(CaseFileUI.Page.EVIDENCE)
	u.mark()
	var held: Array = u.marked().duplicate()
	u.set_page(CaseFileUI.Page.PEOPLE)
	await _press("confirm")
	await _press("cancel")
	T.eq(u.marked(), held)
	_done(u)


func test_rook_and_ada_join_the_notebook_with_the_bus():
	var s := GameStateData.new()
	T.ok(not Pages.people(s).any(func(p): return p.id == "ada"))
	s.set_flag("bus_arrived")
	T.eq(Pages.people(s)[0].id, "rook")
	T.ok(Pages.people(s).any(func(p): return p.id == "ada" and p.title == "Ada Morrow"))
	T.ok(not Pages.people(s).any(func(p): return p.id == "pip"))
	s.set_flag("ada_key")
	var pip: Array = Pages.people(s).filter(func(p): return p.id == "pip")
	T.ok(ResourceLoader.exists(pip[0].portrait), "Pip has a picture")
