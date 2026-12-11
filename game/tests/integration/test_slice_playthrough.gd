extends RefCounted
## Plays the whole slice headless through the real story, case file and
## battle code: intro to "To be continued."

const SAVE := "user://test_bot_save.json"

var log: Array[String] = []


## Runs a label to its end. `choices` is consumed in order at each menu.
func _run(label: String, choices: Array = []) -> void:
	var r := DlgRunner.new(Game.story, Game.state)
	T.ok(r.start(label), "start " + label)
	var steps := 0
	while steps < 500:
		steps += 1
		var e := r.next()
		match e.t:
			"line", "narr":
				log.append(e.text)
			"choice":
				T.ok(not choices.is_empty(), "%s: unexpected menu %s" % [label, str(e.options)])
				if choices.is_empty():
					return
				r.choose(choices.pop_front())
			"battle":
				var next_label := _fight(e.id)
				if next_label != "":
					_run(next_label)
				return
			"befriend":
				Game.state.party.append(Creature.create(e.species, e.level))
			"end":
				return
	T.ok(false, label + " never ended")


func _fight(battle_id: String) -> String:
	var b := GameData.battle(battle_id)
	var foe := Creature.create(b.enemy.species, int(b.enemy.level))
	var engine := BattleEngine.new(Game.state.party[0], foe, 7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var turns := 0
	while engine.result == "" and turns < 60:
		engine.take_turn({"kind": "move", "index": BattleAI.choose(engine.player, engine.enemy, rng)})
		turns += 1
	T.ok(engine.result != "", "battle finished")
	return Game.handle_battle_end(battle_id, engine.result)


func test_bot_finishes_slice():
	var old := Game.save_path
	Game.save_path = SAVE
	Game.state = GameStateData.new()
	Game.state.party.append(Creature.create("wick", 12))
	for label in ["intro", "keeper", "pier_end", "ada_door", "lad"]:
		_run(label)
	T.ok(Game.state.has_flag("lad_gone"), "lad beaten and gone")
	_run("gull", [0])  # walk straight up: Gull flees
	T.ok(not Game.state.has_flag("gull_befriended"), "wrong approach fails")
	T.eq(Game.state.party.size(), 1)
	_run("gull", [1, 1])  # sit down, then let Wick go
	T.ok(Game.state.has_flag("gull_befriended"))
	_run("quay_steps")
	T.eq(Game.make_deduction("sawn_planks", "new_boards"), "d_sabotage")
	_run("deduce_d_sabotage")
	var held := Game.state.case_file.clues
	for c in ["keepers_lamp", "new_boards", "changed_lock", "working_late", "sawn_planks"]:
		T.ok(held.has(c), c)
	T.eq(held.size(), 5)
	T.ok(Game.state.has_flag("ded_sabotage"))
	T.ok(Game.state.has_flag("slice_complete"))
	T.eq(Game.state.party.size(), 2)
	T.eq(Game.state.party[1].species_id, "gull")
	T.ok(Game.state.party[0].level >= 12)
	T.ok(log.has("To be continued."), "ends on the card")
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	Game.save_path = old


func test_losing_the_fight_lets_you_retry():
	var old := Game.save_path
	Game.save_path = SAVE
	Game.state = GameStateData.new()
	var w := Creature.create("wick", 12)
	Game.state.party.append(w)
	T.eq(Game.handle_battle_end("lad_quay", "lost"), "lad_after_lose")
	_run("lad_after_lose")
	T.ok(not Game.state.has_flag("lad_gone"))
	_run("lad")
	T.ok(Game.state.has_flag("lad_gone"), "second try wins")
	Game.save_path = old
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
