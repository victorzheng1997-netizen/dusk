extends RefCounted
## A fifth friend: who travels, who rests, and Wick always staying.

const OTHERS := ["gull", "tinclaw", "haarmoth"]

var tree := Engine.get_main_loop() as SceneTree


func _full() -> GameStateData:
	Game.new_game()
	Game.state.map = "inn"
	Game.busy = false
	for id in OTHERS:
		Game.state.party.append(Creature.create(id, 12))
	return Game.state


func _species(list: Array) -> Array:
	return list.map(func(c): return c.species_id)


func _menu() -> PauseMenu:
	var p: PauseMenu = load("res://ui/pause_menu.tscn").instantiate()
	tree.root.add_child(p)
	return p


func _press(action: String) -> void:
	await tree.process_frame
	Input.action_press(action)
	await tree.process_frame
	Input.action_release(action)
	await tree.process_frame


func _done(p: Node = null) -> void:
	if p:
		p.free()
	Game.new_game()
	Game.busy = false


func test_a_fifth_friend_rests_and_nobody_is_lost():
	var s := _full()
	T.ok(not s.welcome(Creature.create("drownbell", 14)))
	T.eq(_species(s.party), ["wick", "gull", "tinclaw", "haarmoth"])
	T.eq(_species(s.resting), ["drownbell"])
	T.ok(s.knows("drownbell") and s.knows("gull") and not s.knows("brindlefin"))
	_done()


func test_with_room_a_friend_joins_as_before():
	Game.new_game()
	T.ok(Game.state.welcome(Creature.create("gull", 10)))
	T.eq(_species(Game.state.party), ["wick", "gull"])
	T.eq(Game.state.resting, [])
	_done()


func test_swapping_keeps_the_place_and_never_moves_wick():
	var s := _full()
	s.welcome(Creature.create("drownbell", 14))
	T.ok(not s.swap(0, 0), "Wick stays")
	T.ok(not s.swap(9, 0) and not s.swap(1, 9) and not s.swap(-1, 0) and not s.swap(1, -1))
	T.ok(s.swap(2, 0))
	T.eq(_species(s.party), ["wick", "gull", "drownbell", "haarmoth"])
	T.eq(_species(s.resting), ["tinclaw"])
	_done()


func test_resting_friends_are_saved_and_old_saves_have_none():
	var s := _full()
	s.welcome(Creature.create("drownbell", 14))
	s.resting[0].hp = 3
	var back := GameStateData.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	T.eq(_species(back.resting), ["drownbell"])
	T.eq([back.resting[0].level, back.resting[0].hp], [14, 3])
	T.eq(GameStateData.from_dict({}).resting, [])
	T.eq(GameStateData.from_dict({"resting": [1, {"species_id": "nobody"}]}).resting, [])
	_done()


func test_a_rest_heals_everyone():
	var s := _full()
	s.welcome(Creature.create("drownbell", 14))
	for c in s.party + s.resting:
		c.hp = 1
	s.heal_everyone()
	for c in s.party + s.resting:
		T.eq(c.hp, c.max_hp(), c.species_id)
	_done()


func test_befriending_with_a_full_party_works_and_asks_who_rests():
	_full()
	var r := BattleRules.create(GameData.battle("wild_haarmoth"), Game.state.party, 1)
	r.units.e0.hp = 1
	r.act("rook", "befriend", "wait")
	T.eq(r.result, "befriended")
	# Someone already resting can't join twice.
	Game.state.party.pop_back()
	Game.state.resting.append(Creature.create("haarmoth", 12))
	Game.state.party.append(Creature.create("drownbell", 12))
	T.eq(Game.handle_battle_end("wild_haarmoth", "befriended"), GameData.battle("wild_haarmoth").on_leave)
	Game.state.resting.clear()
	T.eq(Game.handle_battle_end("wild_haarmoth", "befriended"), GameData.battle("wild_haarmoth").on_friend)
	T.eq(_species(Game.state.resting), ["haarmoth"])
	T.ok(Game.state.has_flag("haarmoth_befriended"))
	T.ok(Game.choose_who_rests)
	Game.choose_who_rests = false
	_done()


func test_with_nobody_resting_there_is_nothing_to_trade():
	_full()
	var p := _menu()
	p.open()
	p._on_chosen("Party")
	T.ok(not p._resting.get_parent().visible)
	T.eq(p._roster.selected, 0)
	T.ok(not "Trade" in p._keys.text)
	await tree.process_frame
	await _press("case_file")
	T.eq([p._resting.selected, p._sub], [-1, "party"])
	await _press("cancel")
	T.eq(p._sub, "")
	_done(p)


func test_trading_waits_for_somewhere_to_rest():
	var s := _full()
	s.resting.append(Creature.create("drownbell", 14))
	s.map = "marsh"
	var p := _menu()
	p.open()
	p._on_chosen("Party")
	await tree.process_frame
	await _press("move_down")
	T.ok(not "Trade" in p._keys.text)
	var hint: Label = p._card.get_node("Resting")
	T.ok(hint.is_visible_in_tree() and "Drownbell" in hint.text and "Rest to swap" in hint.text, hint.text)
	await _press("case_file")
	T.eq(p._resting.selected, -1)
	_done(p)


func test_swap_from_the_party_page():
	var s := _full()
	s.welcome(Creature.create("drownbell", 14))
	s.resting.append(Creature.create("gull", 9))
	var p := _menu()
	p.open()
	p._on_chosen("Party")
	await tree.process_frame
	T.ok(p._card.visible and "Drownbell" in p._card.find_child("Resting", true, false).text, "the card names who's at Ada's")
	T.eq(p._roster.selected, 0)
	T.ok(not "Trade" in p._keys.text)
	await _press("case_file")
	T.eq(p._resting.selected, -1, "Wick always comes along")
	await _press("move_up")
	T.eq(p._roster.selected, 3)
	await _press("move_down")
	await _press("move_down")
	await _press("move_down")
	T.ok("Trade" in p._keys.text)
	await _press("case_file")
	T.eq(p._resting.selected, 0)
	T.ok(p._resting.get_parent().visible and not p._card.visible, "the list replaces the card while trading")
	await _press("cancel")
	T.eq([p._resting.selected, p._roster.selected, p._sub], [-1, 2, "party"], "one step back")
	await _press("case_file")
	await _press("move_down")
	await _press("confirm")
	T.eq(_species(s.party), ["wick", "gull", "gull", "haarmoth"])
	T.eq(_species(s.resting), ["drownbell", "tinclaw"])
	T.ok(p.is_open())
	await _press("cancel")
	T.eq(p._sub, "")
	_done(p)


func test_choosing_who_rests_for_a_new_friend():
	for leave in [false, true]:
		var s := _full()
		s.welcome(Creature.create("drownbell", 14))
		var p := _menu()
		T.ok(p.open_newcomer())
		T.ok(Game.busy)
		T.eq([p._resting.selected, p._roster.selected], [0, 1])
		await tree.process_frame
		await _press("cancel" if leave else "confirm")
		T.eq(_species(s.resting), ["drownbell"] if leave else ["gull"])
		T.ok(not p.is_open() and not Game.busy, "straight back to the world")
		_done(p)


func test_everything_on_the_swap_page_fits():
	var s := _full()
	for id in ["drownbell", "haarmoth"]:
		s.resting.append(Creature.create(id, 100))
	var p := _menu()
	p.open()
	p._on_chosen("Party")
	p._show_party(1)
	await tree.process_frame
	for device in [Controls.PLAYSTATION, Controls.KEYS]:
		Controls.use(device)
		var l := p._keys
		T.ok(l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x <= l.size.x, l.text)
	var panel: Control = p._resting.get_parent()
	T.ok(Rect2(Vector2.ZERO, Options.GRID).encloses(panel.get_rect()))
	T.ok(not panel.get_rect().intersects(p._roster.get_parent().get_rect()))
	T.ok(Rect2(Vector2.ZERO, panel.size).encloses(p._resting.get_rect()))
	_done(p)


func test_the_party_page_shows_what_everyone_is_weak_to():
	var s := _full()
	s.resting.append(Creature.create("drownbell", 14))
	var p := _menu()
	p.open()
	p._on_chosen("Party")
	await tree.process_frame
	var icons := func(row: Control) -> Array:
		var strip: Control = row.get_node("Weak")
		T.ok(Rect2(Vector2.ZERO, row.size).encloses(strip.get_rect()), "stays in its row")
		return strip.get_children().map(func(i): return i.name + (" crossed" if i.get_child_count() else ""))
	T.eq(icons.call(p._roster.get_child(0)), ["Water", "Wind", "Fire crossed"])
	T.eq(icons.call(p._roster.get_child(1)), ["Rock", "Nature crossed"], "nothing Electric until it turns up")
	T.eq(icons.call(p._resting.get_child(0)), ["Nature", "Wind", "Water crossed"])
	T.ok("Weak to Water, Wind. Resists Fire." in p._roster.get_child(0).accessibility_name)
	_done(p)
