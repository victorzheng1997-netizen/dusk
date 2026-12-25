extends RefCounted

var tree := Engine.get_main_loop() as SceneTree


func _press(action: String) -> void:
	await tree.process_frame
	Input.action_press(action)
	await tree.process_frame
	Input.action_release(action)
	await tree.process_frame


func test_sightings_are_earned_without_requirements_to_fight():
	var s := GameStateData.new()
	s.party.append(Creature.create("wick", 12))
	s.resting.append(Creature.create("gull", 10))
	for flag in ["gate_tried", "gate_open", "met_pike", "saw_tinclaw", "saw_drownbell"]:
		s.set_flag(flag)
	var old := s.to_dict()
	old.erase("guide")
	s = GameStateData.from_dict(old)
	var pages := s.guide.pages(s)
	T.eq(pages.map(func(e): return e.id), ["wick", "drownbell", "gull", "tinclaw"])
	T.ok(pages[2].friend and not pages[3].friend)
	T.eq(pages[3].places, ["marsh"])
	T.ok(pages.all(func(e): return not e.studied and e.moves.is_empty()))
	s.guide.encounter("bellfry", "cannery")
	s.guide.encounter("tinclaw", "cannery")
	s.guide.encounter("tinclaw", "harbour")
	pages = s.guide.pages(s)
	T.eq(pages[-1].places, ["cannery", "harbour", "marsh"])
	T.eq(pages[1].id, "bellfry")


func test_guide_round_trip_and_unread_changes():
	var s := GameStateData.new()
	s.welcome(Creature.create("wick", 12))
	for i in 2:
		s.guide.encounter("bellfry", "cannery")
		s.guide.study("bellfry")
		s.guide.witness("bellfry", "climb")
	for e in s.guide.pages(s):
		s.guide.read[e.id] = e.stamp
	var path := "user://test_field_guide.json"
	T.eq(SaveSystem.save(s, path), OK)
	var back := SaveSystem.load_state(path)
	DirAccess.remove_absolute(path)
	var pages := back.guide.pages(back)
	T.ok(pages.all(func(e): return not e.unread))
	T.ok(pages[1].studied)
	T.eq(pages[1].places, ["cannery"])
	T.eq(pages[1].moves, ["climb"])
	back.guide.witness("bellfry", "dive")
	T.ok(back.guide.pages(back)[1].unread)
	T.ok(not back.guide.pages(back)[0].unread)
	back.set_flag("photo_seen")
	T.ok(back.guide.pages(back)[0].unread)
	T.eq(back.guide.pages(back)[0].notes.size(), 2)
	T.eq(s.guide.pages(s)[0].notes.size(), 1)
	T.eq(GameStateData.new().guide.observations, {})


func test_bad_guide_fields_do_not_block_a_save():
	var s := GameStateData.from_dict({"guide": {"read": 8, "observations": {
		"wick": {"moves": ["unknown", 2], "studied": "no", "places": ["missing"]},
		"missing": {"moves": ["lunge"]}, "tinclaw": false, "gull": {"places": null}}}})
	T.eq(s.guide.pages(s), [])


func test_guide_navigation_and_back():
	var previous := Game.state
	Game.new_game()
	Game.busy = false
	var p := PauseMenu.new()
	tree.root.add_child(p)
	p.open()
	await _press("move_down")
	T.eq(p._menu.selected(), "Field Guide")
	await _press("move_right")
	T.eq(p._menu.selected(), "Options")
	await _press("move_left")
	T.eq(p._menu.selected(), "Field Guide")
	T.ok(p._updated.visible)
	await _press("confirm")
	var view := p._guide
	T.eq(view.pages.size(), 1)
	T.ok(view._sprite.texture != null and view._frames.size() == 2)
	await _press("move_right")
	T.eq(view.tab, 1)
	T.ok(view._portrait.texture != null and view._frames.size() == 2)
	await _press("cancel")
	T.ok(p.is_open() and p._menu.active and not p._updated.visible)
	T.eq(p._menu.selected(), "Field Guide")
	p.close()
	Game.state.set_flag("saw_haarmoth")
	Game.state.guide.witness("haarmoth", "gust")
	Game.state.guide.witness("haarmoth", "low_growl")
	p.open()
	await _press("move_down")
	await _press("confirm")
	T.eq(view.pages[view.index].id, "haarmoth")
	await _press("move_left")
	T.eq(view.tab, 3)
	await _press("confirm")
	T.eq(view.part, 1)
	await _press("move_down")
	T.eq([view.index, view.part], [0, 0])
	await _press("pause")
	await _press("pause")
	T.ok(not p.is_open() and not Game.busy)
	Game.state.set_flag("prologue_pending")
	p.open()
	T.ok("Field Guide" not in p._menu.items and not p._updated.visible)
	p.close()
	p.free()
	Game.state = previous


func test_all_pages_fit_and_no_future_types():
	var previous := Game.state
	Game.new_game()
	var s := Game.state
	s.guide.encounter("bellfry", "cannery")
	s.guide.encounter("tinclaw", "cannery")
	s.guide.encounter("tinclaw", "harbour")
	for flag in ["saw_haarmoth", "saw_drownbell", "saw_tinclaw", "photo_seen", "sat_with_wick", "wick_bus_ride", "bell_tied", "wick_helped_seal"]:
		s.set_flag(flag)
	for id in ["gull", "tinclaw", "haarmoth"]:
		s.welcome(Creature.create(id, 12))
	s.case_file.add_clue("sawn_planks")
	for e in s.guide.pages(s):
		s.guide.study(e.id)
		for id in e.creature.moves:
			s.guide.witness(e.id, id)
	for id in ["climb", "dive"]:
		s.guide.witness("bellfry", id)
	for id in ["deep_breath", "toll"]:
		s.guide.witness("drownbell", id)
	var p := PauseMenu.new()
	tree.root.add_child(p)
	Game.busy = false
	p.open()
	p._on_chosen("Field Guide")
	var v := p._guide
	T.eq(v.pages.size(), 6)
	for i in v.pages.size():
		v.index = i
		for tab in 4:
			v.tab = tab
			for part in maxi(1, v._parts(v.pages[i])):
				v.part = part
				v._draw_page()
				await tree.process_frame
				T.ok(v._sprite.texture != null and v._portrait.texture != null)
				for panel in v.get_children():
					for child in panel.get_children():
						T.ok(Rect2(Vector2.ZERO, panel.size).encloses(child.get_rect()), str([i, tab, part, child.get_rect()]))
						if child is Label:
							if child.position.x == 87 and child.position.y >= 148:
								T.ok(child.get_rect().end.y <= 285 and child.get_rect().end.x <= 336, child.text)
							T.ok("Electric" not in child.text and "Ice" not in child.text)
				for device in [Controls.PLAYSTATION, Controls.GAMEPAD, Controls.KEYS]:
					Controls.use(device)
					T.ok(p._keys.get_minimum_size().x <= 584, p._keys.text)
	p.close()
	p.free()
	Game.state = previous


## Anyone the player can fight gets a page, so all of them need words and a picture.
func test_every_opponent_has_a_finished_page():
	var previous := Game.state
	Game.new_game()
	var s := Game.state
	var fights: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/battles.json"))
	for id in fights:
		for foe: Dictionary in fights[id].get("enemies", []):
			s.guide.study(foe.species)
			T.ok(s.guide.HABITAT.has(foe.species), foe.species + " needs a habitat")
			T.ok(s.guide.TRAITS.has(foe.species), foe.species + " needs habits")
	var p := PauseMenu.new()
	tree.root.add_child(p)
	Game.busy = false
	p.open()
	p._on_chosen("Field Guide")
	var v := p._guide
	for i in v.pages.size():
		v.index = i
		for tab in [0, 2]:
			v.tab = tab
			v._draw_page()
			await tree.process_frame
			T.ok(v._portrait.texture != null, v.pages[i].id + " needs a picture")
			for panel in v.get_children():
				for child in panel.get_children():
					if child is Label:
						T.ok(Rect2(Vector2.ZERO, panel.size).encloses(child.get_rect()), v.pages[i].id + ": " + child.text)
	p.close()
	p.free()
	Game.state = previous
