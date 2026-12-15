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
	var route: Dictionary = _routes()[0]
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
