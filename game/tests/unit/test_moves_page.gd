extends RefCounted
## Choosing the four moves a friend brings, from the Party page.

var tree := Engine.get_main_loop() as SceneTree


func _press(action: String) -> void:
	await tree.process_frame
	Input.action_press(action)
	await tree.process_frame
	Input.action_release(action)
	await tree.process_frame


## The Party page with Wick and Gull at `level`.
func _open(level: int) -> PauseMenu:
	Game.new_game()
	Game.busy = false
	Game.state.party.append(Creature.create("gull", 10))
	for c: Creature in Game.state.party:
		c.gain_xp(maxi(level ** 3 - c.xp, 0))
	if level >= 14:
		# Past Pike's scene, where Wick learns Behind Me.
		Game.state.set_flag("pike_tried")
		Game.state.party[0].teach("behind_me")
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


func _note(p: PauseMenu) -> String:
	return p._moves.find_child("Note", true, false).text


func test_swapping_one_for_another():
	var p := await _open(14)
	var wick: Creature = Game.state.party[0]
	await _press("confirm")
	T.ok(p._moves.visible and not p._roster.is_visible_in_tree() and not p._nav.visible)
	await _press("move_down")
	await _press("move_down")
	await _press("confirm")
	T.eq([p._moves.leaving, p._moves.bringing], [2, 0])
	await _press("move_down")
	await _press("confirm")
	T.eq(wick.moves, ["lunge", "ember_flick", "behind_me", "black_flame"])
	T.eq([p._moves.leaving, p._moves.bringing], [2, -1], "ready for another")
	await _press("cancel")
	T.ok(not p._moves.visible and p._roster.is_visible_in_tree())
	T.eq([p._sub, p._roster.selected], ["party", 0])
	await _press("cancel")
	T.eq(p._sub, "")
	T.ok(p.is_open())
	_done(p)


func test_back_goes_one_step_at_a_time_and_changes_nothing():
	var p := await _open(14)
	await _press("move_down")
	await _press("confirm")
	T.eq(p._moves.friend, Game.state.party[1])
	await _press("confirm")
	await _press("cancel")
	T.ok(p._moves.visible and p._moves.bringing == -1)
	await _press("cancel")
	T.ok(not p._moves.visible)
	T.eq(p._roster.selected, 1)
	T.eq(Game.state.party[1].moves, ["peck", "gust", "mourning_cry", "squall"])
	_done(p)


func test_a_refused_swap_says_why():
	var p := await _open(14)
	var wick: Creature = Game.state.party[0]
	wick.swap_move("lunge", "kindle")
	await _press("confirm")
	await _press("move_down")
	await _press("confirm")
	await _press("move_down")
	await _press("confirm")
	T.eq(_note(p), "Wick needs one attack that builds effort.")
	T.ok("ember_flick" in wick.moves and p._moves.bringing == 1, "still choosing")
	await _press("move_up")
	T.ok(not "needs" in _note(p))
	await _press("confirm")
	T.ok("lunge" in wick.moves)
	_done(p)


func test_nothing_else_to_bring_yet():
	var p := await _open(12)
	await _press("confirm")
	await _press("confirm")
	T.eq(p._moves.bringing, -1)
	T.eq(_note(p), "Wick doesn't know any others yet.")
	await _press("cancel")
	T.ok(not p._moves.visible)
	_done(p)


func test_new_moves_are_marked_until_looked_at():
	var p := await _open(14)
	var wick: Creature = Game.state.party[0]
	p._refresh_marker()
	T.ok(p._learned.visible and p._roster.get_child(0).has_node("New"))
	await _press("confirm")
	await _press("confirm")
	T.eq(wick.unseen, ["kindle", "behind_me"], "the marker stays while the page is open")
	await _press("cancel")
	await _press("cancel")
	T.eq(wick.unseen, ["behind_me"], "only the one under the cursor was read")
	await _press("confirm")
	await _press("confirm")
	await _press("move_down")
	await _press("cancel")
	await _press("cancel")
	T.eq(wick.unseen, [])
	T.ok(not p._roster.get_child(0).has_node("New"))
	T.ok(p._learned.visible, "Gull has some too")
	_done(p)


func test_everything_fits():
	var p := await _open(14)
	var wick: Creature = Game.state.party[0]
	# As many as anyone is planned to know, and the longest names.
	for id in GameData._table("moves"):
		if GameData.move(id).has("note") and not id in wick.known and wick.known.size() < 15:
			wick.known.append(id)
	await _press("confirm")
	for device in [Controls.PLAYSTATION, Controls.KEYS]:
		Controls.use(device)
		for right in wick.spare().size():
			p._moves.bringing = right
			p._moves._draw_page()
			await tree.process_frame
			for panel: Control in p._moves.get_children():
				for item: Control in panel.get_children():
					T.ok(Rect2(Vector2.ZERO, panel.size).encloses(item.get_rect()), "%s %s" % [item.name, item.get_rect()])
					if item is Label and item.text != "":
						var lines: int = item.get_line_count()
						T.ok(item.get_minimum_size().x <= item.size.x + 0.5 and lines * item.get_line_height() <= item.size.y + 4, "%s: %d lines in %s" % [item.text, lines, item.size])
	_done(p)


func test_a_win_names_the_new_move_and_says_where_to_choose_once():
	Game.new_game()
	var s := Game.state
	var lines := s.reward(14 ** 3 - s.party[0].xp)
	T.ok("Wick learns Kindle." in lines, str(lines))
	T.ok("Choose which moves to bring on the Party page." in lines)
	s.party.append(Creature.create("gull", 12))
	s.party[1].moves.resize(2)
	s.party[1].moves.append_array(["squall", "tailwind"])
	lines = s.reward(13 ** 3 - s.party[1].xp)
	T.ok("Gull learns Swoop." in lines, str(lines))
	T.ok(not "Choose which moves to bring on the Party page." in lines, "once is enough")
	Game.new_game()


func test_the_trait_under_the_four_switches_to_the_other():
	var p := await _open(12)
	var wick: Creature = Game.state.party[0]
	await _press("confirm")
	for i in wick.moves.size():
		await _press("move_down")
	T.ok(p._moves._on_trait())
	T.ok(p._keys.text.contains("Switch trait"))
	await _press("confirm")
	T.eq(wick.trait_id, "faithful")
	T.eq(_note(p), "Wick will bring Faithful.")
	await _press("move_right")
	T.eq(wick.trait_id, "low_light", "left and right switch too")
	await _press("move_down")
	T.eq(p._moves.leaving, 0, "round to the first move")
	T.eq(wick.moves, Creature.create("wick", 12).moves, "the moves are untouched")
	_done(p)


func test_hits_say_physical_or_elemental_wherever_their_note_is_shown():
	T.eq(UiArt.about(GameData.move("pinch")), "Physical. A hard nip.")
	T.eq(UiArt.about(GameData.move("ember_flick")), "Elemental. Burns for three rounds.")
	T.eq(UiArt.about(GameData.move("hold_fast")), "Takes half damage this round.")
	T.ok(BattleHud._about_move(GameData.move("lunge")).begins_with("Physical. A solid hit."))
	var p := await _open(12)
	await _press("confirm")
	T.ok(_texts(p._moves).has("Physical. A solid hit."), "Lunge, first in Wick's four")
	_done(p)


func _texts(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l): return l.text)
