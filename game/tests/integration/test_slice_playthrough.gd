extends RefCounted
## A bot plays the slice through the title screen on the real quay (play_bot.gd).

const SAVE := "user://test_bot_save.json"
const ALL_CLUES := ["changed_lock", "keepers_lamp", "new_boards", "sawn_planks", "working_late"]

var bot := PlayBot.new(SAVE)


func _check_ending() -> void:
	T.ok(Game.state.has_flag("slice_complete"))
	T.eq(Game.state.case_file.deductions, ["d_sabotage"])
	T.eq(Game.state.party.map(func(c): return c.species_id), ["wick", "gull"])
	T.ok(not Game.busy and not bot.h.dialogue.is_open(), "Rook can walk on")
	await bot.relaunch()
	T.ok(not bot.h.dialogue.is_open(), "nothing replays")
	await bot.walk(bot.nav().path_to([PlayBot.Nav.cell_of(HarbourLayout.SPAWN)], bot.h.rook.global_position))
	T.ok(bot.h.rook.global_position.distance_to(HarbourLayout.SPAWN) < 0.3, "and can walk home")


## Looks into everything, loses the fight first, upsets Gull once, and
## quits and continues at each turn of the story.
func test_thorough_player_finishes_the_slice():
	await bot.start()
	await bot.walk([Vector3(-9,0,0.1), Vector3(-9,0,-2.85)])
	await bot.cross(Vector2.UP, "inn")
	await bot.relaunch()
	await bot.walk([Vector3(0,0,3.73)])
	await bot.cross(Vector2.DOWN, "harbour")
	await bot.relaunch()
	await bot.visit(bot.h.find_npc("keeper"), "keeper")
	await bot.visit(bot.h.get_node("Triggers/PierEnd"), "pier_end")
	await bot.relaunch()
	await bot.visit(bot.h.get_node("Triggers/AdaDoor"), "ada_door")
	await bot.visit(bot.h.find_npc("lad"), "lad")
	await bot.fight("lose")
	T.ok(not Game.state.has_flag("lad_gone"), "lost")
	await bot.relaunch()
	await bot.visit(bot.h.find_npc("lad"), "lad")
	await bot.fight()
	T.ok(Game.state.has_flag("lad_gone"), "won the retry")
	await bot.relaunch()
	await bot.visit(bot.h.find_npc("gull"), "gull")
	await bot.steps([{"choose": 0, "beat": 0.0}, {"talk": true}])
	T.ok(not Game.state.has_flag("gull_befriended"), "Gull wants patience")
	await bot.relaunch()
	await bot.visit(bot.h.find_npc("gull"), "gull")
	await bot.steps([{"choose": 1, "beat": 0.0}, {"talk": true}, {"choose": 1, "beat": 0.0}, {"talk": true}])
	T.ok(Game.state.has_flag("gull_befriended"))
	await bot.relaunch()
	await bot.visit(bot.h.get_node("Triggers/QuaySteps"), "quay_steps")
	await bot.steps([{"talk": true}])
	await bot.relaunch()
	var held := Game.state.case_file.clues.duplicate()
	held.sort()
	T.eq(held, ALL_CLUES)
	await bot.connect_clues("sawn_planks", "new_boards")
	await _check_ending()
	bot.finish()


## Straight for the fight, then back for the one clue the ending needs.
func test_hasty_player_finishes_out_of_order():
	await bot.start(true)
	await bot.visit(bot.h.find_npc("lad"), "lad")
	await bot.fight()
	await bot.visit(bot.h.find_npc("gull"), "gull")
	await bot.steps([{"choose": 1, "beat": 0.0}, {"talk": true}, {"choose": 1, "beat": 0.0}, {"talk": true}])
	await bot.visit(bot.h.get_node("Triggers/QuaySteps"), "quay_steps")
	await bot.steps([{"talk": true}])
	await bot.visit(bot.h.get_node("Triggers/PierEnd"), "pier_end")
	T.eq(Game.state.case_file.clues, ["working_late", "sawn_planks", "new_boards"])
	await bot.connect_clues("new_boards", "sawn_planks")
	await _check_ending()
	bot.finish()
