extends RefCounted
## Keeps tools/balance/*.json in step with the game, so tools/balance.sh
## never reports on a chapter that no longer exists.

const SIM := preload("res://tools/balance_sim.gd")


func _routes() -> Array:
	var dir := ProjectSettings.globalize_path("res://").path_join("../tools/balance").simplify_path()
	var out := []
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".json"):
			out.append(SIM.load_route(dir.path_join(file)))
	return out


func _route(id: String) -> Dictionary:
	return SIM.load_route(ProjectSettings.globalize_path("res://").path_join("../tools/balance/%s.json" % id).simplify_path())


func test_every_fight_is_on_a_route():
	var covered := []
	var routes := _routes()
	T.ok(not routes.is_empty())
	for route in routes:
		T.eq(SIM.check_route(route), "")
		for path in route.paths:
			for step in route.paths[path]:
				covered.append(step.values()[0])
	for id in GameData._table("battles"):
		T.ok(id in covered, "%s needs a place in tools/balance/*.json" % id)


func test_chapter_one_matches_the_story():
	var route := _route("chapter1")
	var joins := {}
	for label in Game.story:
		for cmd in Game.story[label]:
			if cmd.op == "befriend":
				joins[cmd.arg] = cmd.level
	var previous := Game.state
	Game.new_game()
	T.eq(Game.state.party[0].species_id, route.start.species)
	T.eq(Game.state.party[0].level, int(route.start.level))
	Game.state = previous
	for path in route.paths:
		for step in route.paths[path]:
			if step.has("join"):
				T.eq(joins.get(step.join), int(step.level))


## Later chapters start from typed experience. The campaign route earns it.
func test_later_chapters_start_with_what_the_story_pays():
	var campaign := _route("campaign")
	var wick := Creature.create("wick", int(campaign.start.level))
	var gull: Creature = null
	for step: Dictionary in campaign.paths["Story fights only, ring the crew"]:
		if step.has("join") and step.join == "gull":
			gull = Creature.create("gull", int(step.level))
		elif step.has("fight"):
			if step.fight == "fire_mouse":
				_starts_with(["chapter3", "chapter4"], wick, gull)
			if step.fight == "cost_crew":
				_starts_with(["chapter5", "chapter6", "chapter7"], wick, gull)
				break
			for c: Creature in [wick, gull]:
				if c:
					c.gain_xp(BattleRules.reward(GameData.battle(step.fight)))


func _starts_with(chapters: Array, wick: Creature, gull: Creature) -> void:
	for id: String in chapters:
		var route := _route(id)
		T.eq([int(route.start.level), int(route.start.xp)], [wick.level, wick.xp], id)
		for path in route.paths:
			for step: Dictionary in route.paths[path]:
				if step.get("join", "") == "gull":
					T.eq([int(step.level), int(step.xp)], [gull.level, gull.xp], "%s, %s" % [id, path])


## The game heals after a practice bout, and pays friends staying at Ada's.
func test_the_tool_heals_after_practice_and_pays_those_at_home():
	var sim = SIM.new()
	sim.rng.seed = 4
	sim.route = {"start": {"species": "wick", "level": 15}, "paths": {"p": [
		{"join": "gull", "level": 14}, {"join": "tinclaw", "level": 13}, {"home": "tinclaw"},
		{"fight": "spar_moss"}, {"fight": "quay_match_tide"}]}}
	var party: Array = sim._play("p", "rushes", "casual", {})
	sim.free()
	T.eq(party.map(func(c): return c.species_id), ["wick", "gull", "tinclaw"])
	T.eq(party[2].xp, 13 * 13 * 13 + BattleRules.reward(GameData.battle("quay_match_tide")))
	T.eq(SIM.check_route({"start": {"species": "wick", "level": 15}, "paths": {"p": [{"home": "nobody"}]}}), "bad companion 'nobody' in 'p'")


func test_trying_a_number_rejects_bad_paths():
	var pike: Dictionary = GameData.battle("pike").enemies[0]
	var level: float = pike.level
	T.eq(SIM.apply_set("battles.pike.enemies.0.level=9"), "")
	T.eq(int(pike.level), 9)
	pike.level = level
	for bad in ["battles.pike.enemies.0.lvl=9", "battles.pike.enemies.7.level=9", "battles.nobody.enemies.level=9", "battles.pike.enemies.0.level=high", "clues.a.b=1", "pike"]:
		T.ok(SIM.apply_set(bad) != "", bad)
	T.eq(pike.level, level)


func test_the_casual_player_taps_sometimes():
	var sim = SIM.new()
	sim.rng.seed = 11
	var tapped := 0
	for i in 50:
		var party := [Creature.create("wick", 14), Creature.create("gull", 12)]
		tapped += int(sim._fight("pike", party, "casual", false).tapped)
	sim.free()
	T.ok(tapped > 10 and tapped < 50, "tapped in %d of 50" % tapped)
