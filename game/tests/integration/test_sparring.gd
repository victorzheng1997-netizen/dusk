extends RefCounted
## Filling Ada's bowl: who turns up, a fight with nothing at stake, and going
## round again.

const SAVE := "user://test_sparring.json"
const FIGHTS := ["spar_sootmouse", "spar_cindermoor", "spar_steamussel", "spar_tinclaw", "spar_haarmoth",
	"spar_bellfry", "spar_cairnram", "spar_hearth", "spar_tide", "spar_rafters"]

var tree := Engine.get_main_loop() as SceneTree


func _quay(flags := ["lad_gone"]) -> Harbour:
	Game.new_game()
	Game.save_path = SAVE
	Game.busy = false
	Game.state.set_flag("intro_done")
	for f in flags:
		Game.state.set_flag(f)
	var h: Harbour = load("res://maps/harbour.tscn").instantiate()
	tree.root.add_child(h)
	h.battle.text_time = 0.0
	return h


func _done(h: Harbour) -> void:
	h.free()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	Game.save_path = "user://test_run_save.json"
	Game.new_game()
	Game.busy = false


func _at_the_bowl(h: Harbour) -> void:
	var bowl := h.get_node("Triggers/AdaBowl") as Trigger
	h.rook.global_position = bowl.global_position + Vector3(0, 0, 0.9)
	h.rook.face_toward(bowl.global_position)


func _offers(h: Harbour) -> Array:
	for i in 600:
		if h.dialogue.choice_pending() or not h.dialogue.is_open():
			break
		h.dialogue.advance()
		await tree.process_frame
	return h.dialogue._choice_options.map(func(o): return o.label) if h.dialogue.choice_pending() else []


func _pick(h: Harbour, label: String) -> void:
	h.dialogue.choose((await _offers(h)).find(label))


func test_the_bowl_is_only_a_bowl_until_the_lad_has_gone():
	var h := _quay([])
	_at_the_bowl(h)
	T.eq(h._interaction_target().get("label"), "ada_bowl")
	T.ok(h.interact())
	T.eq(await _offers(h), [])
	T.ok(not Game.busy and not Game.state.has_flag("fed_strays"))
	_done(h)


func test_visitors_come_once_rook_has_met_them():
	var h := _quay()
	_at_the_bowl(h)
	T.ok(h.interact())
	T.eq(await _offers(h), ["spar_sootmouse", "spar_cindermoor", "spar_steamussel", "bowl_others", "bowl_leave"])
	await _pick(h, "bowl_others")
	T.eq(await _offers(h), ["spar_tinclaw", "bowl_fill"], "no Bellfry to give Pike away")
	Game.state.set_flag("gull_befriended")
	Game.state.guide.encounter("haarmoth", "marsh")
	await _pick(h, "bowl_fill")
	T.ok("bowl_two" in await _offers(h))
	await _pick(h, "bowl_two")
	T.ok(not "spar_rafters" in await _offers(h))
	await _pick(h, "bowl_fill")
	Game.state.guide.encounter("bellfry", "cannery")
	await _pick(h, "bowl_others")
	T.ok(not "spar_cairnram" in await _offers(h), "no Cairnram before sparring Moss")
	Game.state.set_flag("sparred_cairnram")
	await _pick(h, "bowl_fill")
	await _pick(h, "bowl_others")
	T.ok("spar_cairnram" in await _offers(h), "Cairnram unlocks after sparred_cairnram")
	await _pick(h, "bowl_fill")
	await _pick(h, "bowl_two")
	T.ok("spar_rafters" in await _offers(h))
	await _pick(h, "bowl_fill")
	await _pick(h, "bowl_leave")
	T.eq(await _offers(h), [])
	_done(h)


func test_a_game_costs_nothing_and_can_go_again():
	var h := _quay()
	var wick: Creature = Game.state.party[0]
	wick.hp = 3
	var xp := wick.xp
	h.battle.autoplay = "win"
	_at_the_bowl(h)
	T.ok(h.interact())
	await _pick(h, "spar_sootmouse")
	for outcome in ["win", "lose"]:
		h.battle.autoplay = outcome
		for i in 4000:
			if h.dialogue.choice_pending():
				break
			h.dialogue.advance()
			await tree.process_frame
		T.ok(h.dialogue.choice_pending(), outcome + " comes back to the bowl")
		T.eq([wick.hp, wick.xp], [wick.max_hp(), xp], outcome)
		if outcome == "win":
			h.battle.autoplay = "lose"
			await _pick(h, "bowl_fill")
			await _pick(h, "spar_sootmouse")
	await _pick(h, "bowl_leave")
	await _offers(h)
	T.ok(not Game.busy and h.wick.visible)
	var page: Dictionary = Game.state.guide.pages(Game.state).filter(func(e): return e.id == "sootmouse")[0]
	T.eq(page.places, ["harbour"])
	T.ok(page.notes.size() == 1 and not page.moves.is_empty() and not page.friend)
	_done(h)


func test_stop_ends_the_game():
	var h := _quay()
	_at_the_bowl(h)
	T.ok(h.interact())
	await _pick(h, "spar_cindermoor")
	for i in 1200:
		if h.battle.pending():
			break
		await tree.process_frame
	T.ok(h.battle.pending())
	T.ok(h.battle.hud._tabs.any(func(l): return l.text == "Stop"))
	T.eq(h.battle.rules.commands("rook").map(func(c): return c.id).filter(func(id): return id in ["confront", "befriend"]), [])
	T.ok(h.battle.leave())
	T.ok("bowl_fill" in await _offers(h))
	T.eq(Game.state.party[0].hp, Game.state.party[0].max_hp())
	await _pick(h, "bowl_leave")
	await _offers(h)
	_done(h)


func test_every_visitor_matches_wick_and_has_art_and_a_page():
	for id: String in FIGHTS:
		var b := GameData.battle(id)
		T.ok(b.get("spar", false) and Game.story.has(id), id)
		T.eq(BattleRules.reward(b), 0, id)
		for level in [12, 17]:
			var r := BattleRules.create(b, [Creature.create("gull", 9), Creature.create("wick", level)], 4)
			for u: BattleRules.Unit in r.foes():
				T.eq(u.c.level, level, id)
				for move in u.kit:
					T.ok(not GameData.move(move).is_empty(), move)
			T.ok(r.copy().can_leave(), "the planner's copy knows it's a game")
		for d: Dictionary in b.enemies:
			T.ok(Game.state.guide.HABITAT.has(d.species) and Game.state.guide.TRAITS.has(d.species), d.species)
			T.ok(ResourceLoader.exists("res://art/busts/%s_neutral.png" % d.species), d.species + " needs a portrait")
