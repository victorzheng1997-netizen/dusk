extends RefCounted
## Friends who aren't travelling: where they live, trading places, and Call.

const SAVE := "user://test_call_home.json"

var tree := Engine.get_main_loop() as SceneTree


func _party(resting: Array) -> void:
	Game.new_game()
	Game.save_path = SAVE
	Game.busy = false
	for id in ["gull", "drownbell", "kilnback"]:
		Game.state.party.append(Creature.create(id, 12))
	for id in resting:
		Game.state.resting.append(Creature.create(id, 12))
	for f in ["intro_done", "homecoming", "ada_key", "service_done", "marsh_arrived"]:
		Game.state.set_flag(f)


func _done() -> void:
	if tree.current_scene:
		tree.current_scene.free()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	Game.save_path = "user://test_run_save.json"
	Game.new_game()
	Game.busy = false


func _home() -> Harbour:
	T.eq(Game.travel("cottage", Vector3(0, 0, 2.4), Vector2.UP), OK)
	await tree.scene_changed
	await tree.physics_frame
	return tree.current_scene as Harbour


func _residents(h: Harbour) -> Array:
	return h.npcs().filter(func(n): return n.dlg_label.begins_with(Residents.LABEL) and not n.is_queued_for_deletion())


func test_friends_at_home_stand_about_the_kitchen_and_can_come_along():
	_party(["tinclaw", "haarmoth", "bellfry", "thistlehop", "cairnram", "fenlure"])
	var h := await _home()
	var here := _residents(h)
	T.eq(here.size(), 6)
	for n: Npc in here:
		T.ok(n.visible and n._animal_frame("idle") != null, n.name)
		T.ok(h.rook.footing(n.global_position).is_finite(), "%s has somewhere to stand" % n.name)
		for other: Npc in here:
			T.ok(other == n or other.global_position.distance_to(n.global_position) > 1.0)
	h.rook.global_position = here[0].global_position + Vector3(-0.8, 0, 0)
	h.rook.face_toward(here[0].global_position)
	T.eq(h._interaction_target().label, "home_tinclaw")
	T.eq(h.action_for(h._interaction_target()), "Approach")
	T.eq(h.name_for(h._interaction_target()), "Crumb", "friends go by their own names")
	h.play_scene("home_tinclaw")
	for i in 400:
		if h.pause_menu.is_open():
			break
		if h.dialogue.is_open():
			h.dialogue.advance()
		await tree.process_frame
	T.ok(h.pause_menu.is_open(), "straight to the party")
	T.eq(h.pause_menu._roster.selected, 1)
	Game.state.swap(1, 0)
	h.pause_menu.party_changed.emit()
	h.pause_menu.close()
	await tree.process_frame
	var now := _residents(h).map(func(n): return n.dlg_label)
	T.ok(not "home_tinclaw" in now and now.size() == 6, "Crumb left and somebody else came home")
	_done()


func test_trading_places_needs_a_roof_or_a_rest():
	_party(["tinclaw"])
	for at in [["cottage", true], ["inn", true], ["cannery", true], ["marsh", false], ["harbour", false]]:
		Game.state.map = at[0]
		T.eq(Game.state.can_trade(), at[1], at[0])
	var p: PauseMenu = load("res://ui/pause_menu.tscn").instantiate()
	tree.root.add_child(p)
	p.open()
	p._on_chosen("Party")
	T.ok("Crumb" in p._card.find_child("Resting", true, false).text and not "Trade" in p._keys.text, "shown, but not to be moved from here")
	p.free()
	_done()


func test_every_kind_at_home_can_answer_the_whistle():
	for id in ["gull", "tinclaw", "haarmoth", "kilnback", "fenlure", "cairnram", "thistlehop", "bellfry", "breakwater"]:
		var r := BattleRules.create(GameData.battle("pike"), [Creature.create("wick", 12)], 3, [Creature.create(id, 12)])
		T.ok(not r.commands("rook").filter(func(d): return d.id == "whistle")[0].ok, "costs 2")
		r.effort = 2
		var before := r.foes().map(func(u): return [u.hp, u.guard, u.status, u.plans.map(func(p): return p.stopped)])
		var ev := r.act("rook", "whistle", "h0")
		T.eq([ev[0].t, ev[1].t, ev[-1].t], ["rook", "arrive", "depart"], id)
		T.ok(before != r.foes().map(func(u): return [u.hp, u.guard, u.status, u.plans.map(func(p): return p.stopped)]) or r.units.p0.braced, id + " did something")
		T.eq([r.effort, r.units.size()], [0, 3], "nobody new on the field")
		r.end_round()
		r.effort = 5
		T.eq(r.targets("rook", "whistle"), [], "once each")


func test_nobody_at_home_means_no_whistle():
	var r := BattleRules.create(GameData.battle("pike"), [Creature.create("wick", 12)], 3)
	T.ok(not r.commands("rook").any(func(d): return d.id == "whistle"))


func test_call_plays_out_on_the_stage():
	_party(["tinclaw", "haarmoth"])
	for f in ["pair_lesson", "switch_hint_seen"]:
		Game.state.set_flag(f)
	T.eq(Game.travel("cannery", Vector3(-1.66, 0, 1), Vector2.RIGHT), OK)
	await tree.scene_changed
	await tree.physics_frame
	var h := tree.current_scene as Harbour
	var b := h.battle
	b.text_time = 0.0
	b.battle_seed = 3
	T.ok(b.prepare("pike"))
	await h.stage.enter("pike", b.lineup(false), b.lineup(true), h.find_npc("pike"))
	b.start(h.stage)
	while not b.pending():
		await tree.process_frame
	b.rules.effort = 5
	b.hud.refresh(b.rules.now())
	b.hud.show_choice("rook", "whistle", "h0")
	T.eq(b.hud._rows.map(func(r): return r.label.text).slice(0, 3), ["Crumb", "Brim", ""])
	T.ok("half damage" in b.hud._note.text, b.hud._note.text)
	var seen := []
	h.stage.child_entered_tree.connect(func(n): if n is BattleFighter: seen.append(n.name))
	T.ok(b.choose("rook", "whistle", "h0"))
	while not b.pending():
		await tree.process_frame
	T.ok("h0" in seen.map(func(n): return str(n)), "Crumb ran in")
	T.ok(not h.stage.fighters.has("h0"), "and went home")
	T.ok(b.rules.units.p0.braced and b.rules.units.p1.braced)
	b.autoplay = "lose"
	b.end_turn()
	while b.visible_now():
		if b.replacing():
			b.send_in(b.rules.reserves()[0].id)
		await tree.process_frame
	await h.stage.exit()
	_done()


func test_friends_at_home_keep_up():
	_party(["tinclaw"])
	var crumb: Creature = Game.state.resting[0]
	var before := crumb.xp
	var lines := Game.state.reward(5000)
	T.eq(crumb.xp - before, 5000)
	T.eq(crumb.level, Game.state.party[1].level)
	T.ok("Ada's" in lines[-1] and not lines[-1].contains("Crumb"), "one line for all of them")
	T.ok(not "Ada's" in Game.state.reward(1)[-1], "and only when somebody grew")
	_done()


## Everyone who can live at Ada's has a line of their own, told beside their portrait.
func test_every_friend_at_home_has_their_own_line():
	for id in ["gull", "tinclaw", "haarmoth", "breakwater", "cairnram", "thistlehop", "reedveil", "roseshore", "maplebur"]:
		var scene: Array = Game.story.get(Residents.LABEL + id, [])
		T.ok(scene.any(func(c): return c.op == "line" and c.speaker == id), id + " has a line at home")
