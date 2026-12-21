extends RefCounted
## The card beside the party list, and the stats a level brings.

var tree := Engine.get_main_loop() as SceneTree


func _press(action: String) -> void:
	await tree.process_frame
	Input.action_press(action)
	await tree.process_frame
	Input.action_release(action)
	await tree.process_frame


## The Party page with Wick and Gull, and `resting` at Ada's.
func _open(resting: Array = []) -> PauseMenu:
	Game.new_game()
	Game.busy = false
	Game.state.party.append(Creature.create("gull", 12))
	for id in resting:
		Game.state.resting.append(Creature.create(id, 12))
	Game.state.map = "cottage"  # somewhere they can trade places
	var p: PauseMenu = load("res://ui/pause_menu.tscn").instantiate()
	tree.root.add_child(p)
	p.open()
	p._on_chosen("Party")
	await tree.process_frame
	return p


func _done(p: Node) -> void:
	p.free()
	Controls.use(Controls.KEYS)
	Game.new_game()
	Game.busy = false


func _text(card: Node, name: String) -> String:
	var l: Label = card.find_child(name, true, false)
	return l.text if l else ""


func test_the_card_follows_the_cursor():
	var p := await _open()
	var wick: Creature = Game.state.party[0]
	T.ok(p._card.visible)
	T.eq(_text(p._card, "foc"), str(wick.stat("foc")))
	T.eq(_text(p._card, "Sentence"), "Hits harder with elemental moves. Quick.")
	await _press("move_down")
	T.eq(_text(p._card, "spd"), str(Game.state.party[1].stat("spd")))
	T.eq(_text(p._card, "Resting"), "", "nobody at Ada's")
	_done(p)


func test_the_card_names_whoever_is_resting_and_gives_way_to_trading():
	var p := await _open(["tinclaw"])
	T.eq(_text(p._card, "Resting"), "At Ada's: Crumb")
	T.ok(p._card.visible and not p._resting.get_parent().visible)
	await _press("move_down")
	await _press("case_file")
	T.ok(not p._card.visible and p._resting.get_parent().visible, "the list at Ada's while trading")
	await _press("cancel")
	T.ok(p._card.visible and not p._resting.get_parent().visible)
	await _press("confirm")
	T.ok(not p._card.visible, "the moves page covers it")
	_done(p)


func test_every_sentence_fits_its_box():
	var p := await _open()
	for id in GameData._table("species"):
		var c := Creature.create(id, 12)
		p._card.show_friend(c, Game.state.party)
		var l: Label = p._card.find_child("Sentence", true, false)
		T.ok(l.get_line_count() <= 3, "%s: %s" % [id, l.text])
		T.ok(not "focus" in l.text.to_lower(), id)
	_done(p)


func test_only_friends_with_traits_have_a_trait_line():
	var p := await _open()
	for id in GameData._table("species"):
		var c := Creature.create(id, 12)
		p._card.show_friend(c, Game.state.party)
		var said := _text(p._card, "Trait")
		if c.traits().is_empty():
			T.eq(said, "", id)
		else:
			T.eq(said, "Trait   " + GameData.trait_of(c.trait_id).name, id)
	_done(p)


func test_a_level_says_what_went_up():
	Game.new_game()
	var wick: Creature = Game.state.party[0]
	var was := wick.stats()
	var lines := Game.state.reward(13 ** 3 - wick.xp)
	var at := lines.find("Wick reaches level 13.")
	T.ok(at >= 0, str(lines))
	T.eq(lines[at + 1], wick.gains_since(was))
	var plain: String = lines[at + 1].replace("\u00a0", " ")
	T.ok(plain.begins_with("HP +") and "Elemental attack +" in plain, plain)
	T.eq(wick.gains_since(wick.stats()), "", "nothing new, nothing said")
	Game.new_game()
