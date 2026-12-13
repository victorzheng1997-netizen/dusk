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
	var pike: Dictionary = GameData.battle("pike").enemy
	var level: float = pike.level
	T.eq(SIM.apply_set("battles.pike.enemy.level=9"), "")
	T.eq(int(pike.level), 9)
	pike.level = level
	for bad in ["battles.pike.enemy.lvl=9", "battles.nobody.enemy.level=9", "battles.pike.enemy.level=high", "clues.a.b=1", "pike"]:
		T.ok(SIM.apply_set(bad) != "", bad)
	T.eq(pike.level, level)


# The estimate behind the simulated players has to agree with the real rules.
func test_expected_damage_matches_the_engine():
	var wick := Creature.create("wick", 12)
	var gull := Creature.create("gull", 11)
	for pair in [[wick, gull], [gull, wick]]:
		var e := BattleEngine.new(pair[0], pair[1], 3)
		for id in pair[0].moves:
			var m := GameData.move(id)
			if m.category == "status":
				continue
			var total := 0.0
			for i in 400:
				total += e.damage(pair[0], pair[1], m).amount
			var average: float = total / 400.0 * m.accuracy / 100.0
			T.ok(absf(average - SIM.expected(pair[0], pair[1], id)) < 0.8, "%s %.1f" % [id, average])
