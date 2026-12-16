extends RefCounted
## Two players take Chapter 1 from New Game to the end, the way a person
## would (play_bot.gd). Run with tools/playthrough.sh, not in the normal suite.

var bot: PlayBot


## Hammers Confirm through the prologue's own scenes at real pace: the feed
## and the whistle, the night and the basket, the city and the lap, the
## telephone and the last bus. Every gesture must land where it should
## (the director's auto checks) and the story must reach the funeral.
func test_mashing_player_gets_through_the_prologue():
	bot = PlayBot.new("user://test_playthrough_mash.json")
	bot.mash = true
	await bot.start(true)
	T.ok(Game.state.has_flag("bus_arrived"), "the masher reaches the funeral")
	bot.finish()


## Straight to the end: no detours, every fight fought.
func test_hasty_player_finishes_chapter_one():
	bot = PlayBot.new("user://test_playthrough_hasty.json")
	await bot.start(true)
	bot.begin("quay")
	await bot.talk_to("lad")
	await bot.fight()
	await bot.talk_to("gull", [{"choose": 1}, {"talk": true}, {"choose": 1}, {"talk": true}])
	T.ok(Game.state.has_flag("gull_befriended"), "Gull comes along")
	await bot.talk_to("quay_steps", [{"talk": true}])
	await bot.talk_to("pier_end")
	await bot.connect_clues("new_boards", "sawn_planks")
	T.ok(Game.state.has_flag("slice_complete"))

	bot.begin("homecoming")
	await bot.talk_to("kit", [{"choose": 0}, {"talk": true}])
	T.ok(Game.state.has_flag("ada_key"), "Kit hands over the key")
	await bot.enter("ada_door", "cottage")
	await bot.steps([{"talk": true, "timeout": 16}])
	T.ok(Game.state.has_flag("homecoming"), "Wick's search plays")
	await bot.talk_to("ada_note")
	T.ok(Game.state.case_file.has_clue("ada_note"))
	await bot.enter("go_out", "harbour")
	T.ok(MapPassage.available("marsh_path"), "the marsh opens")

	bot.begin("marsh")
	await bot.enter("marsh_path", "marsh")
	await bot.steps([{"talk": true}])
	await bot.talk_to("ferris", [{"choose": 0}, {"talk": true}])
	await bot.fight_on([{"talk": true}, {"choose": 0}, {"talk": true}])
	await bot.connect_clues("working_late", "punch_cards")
	T.ok(Game.state.case_file.deductions.has("d_shift"))
	await bot.talk_to("tide_staff", [{"choose": 0}, {"talk": true}])
	T.ok(MapPassage.available("works_path"), "the way to the cannery opens")

	bot.begin("cannery")
	await bot.enter("works_path", "cannery")
	await bot.talk_to("pike", [{"choose": 0}, {"talk": true}])
	await bot.fight_on([{"talk": true}, {"choose": 0}, {"talk": true}, {"choose": 0}, {"talk": true}])
	T.ok(Game.state.case_file.has_clue("early_report"), "Pike gives up the report")
	await bot.talk_to("ring", [{"choose": 0}, {"talk": true}])
	await bot.fight_on([{"talk": true}, {"choose": 1}, {"talk": true}])
	T.ok(Game.state.has_flag("ring_won"), "past Drownbell")
	await bot.enter("office_door", "office")
	await _the_end()
	bot.finish()


## Looks into everything, loses the first fight, upsets Gull once, takes
## every peaceful way, and quits and continues after each autosave.
func test_thorough_player_finishes_chapter_one():
	bot = PlayBot.new("user://test_playthrough_thorough.json")
	await bot.start()
	bot.begin("quay")
	await bot.talk_to("keeper")
	await bot.talk_to("pier_end")
	await bot.relaunch()
	await bot.talk_to("ada_door")
	T.ok(Game.state.case_file.has_clue("changed_lock"), "the lock's been changed")
	await bot.talk_to("lad")
	await bot.fight("lose")
	T.ok(not Game.state.has_flag("lad_gone"), "lost the first try")
	await bot.relaunch()
	await bot.talk_to("lad")
	await bot.fight()
	await bot.talk_to("gull", [{"choose": 0}, {"talk": true}])
	T.ok(not Game.state.has_flag("gull_befriended"), "Gull wants patience")
	await bot.relaunch()
	await bot.talk_to("gull", [{"choose": 1}, {"talk": true}, {"choose": 1}, {"talk": true}])
	await bot.talk_to("quay_steps", [{"talk": true}])
	await bot.connect_clues("sawn_planks", "new_boards")
	await bot.relaunch()

	bot.begin("homecoming")
	await bot.talk_to("kit", [{"choose": 0}, {"talk": true}])
	await bot.enter("ada_door", "cottage")
	await bot.steps([{"talk": true, "timeout": 16}])
	await bot.relaunch()
	await bot.enter("go_up", "bedroom")
	await bot.relaunch()
	await bot.talk_to("rook_photo")
	await bot.enter("go_down", "cottage")
	await bot.talk_to("ada_note")
	await bot.connect_clues("ada_note", "keepers_lamp")
	await bot.connect_clues("changed_lock", "ada_note")
	for d in ["d_meeting", "d_search"]:
		T.ok(Game.state.case_file.deductions.has(d), d)
	await bot.enter("go_out", "harbour")
	await bot.relaunch()
	await bot.talk_to("kit")

	bot.begin("inn")
	await bot.enter("inn_door", "inn")
	await bot.relaunch()
	await bot.talk_to("bryony", [{"choose": 0}, {"talk": true}])
	await bot.talk_to("lettie", [{"choose": 0}, {"talk": true}])
	await bot.connect_clues("city_alibi", "inn_drink")
	await bot.talk_to("lettie", [{"choose": 0}, {"talk": true}])
	await bot.enter("inn_up", "inn_room")
	await bot.steps([{"talk": true, "timeout": 8}, {"choose": 0}, {"wait": 3.0}])
	T.ok(not Game.busy, "slept")
	await bot.relaunch()
	await bot.enter("inn_down", "inn")
	await bot.enter("inn_out", "harbour")

	bot.begin("marsh")
	await bot.enter("marsh_path", "marsh")
	await bot.steps([{"talk": true}])
	await bot.relaunch()
	await bot.talk_to("wild_tinclaw", [{"choose": 0}])
	await bot.fight_on([{"talk": true}], "befriend")
	await bot.talk_to("wild_haarmoth", [{"choose": 0}])
	await bot.fight_on([{"talk": true}], "befriend")
	T.eq(Game.state.party.size(), 4, "Crumb and Brim join")
	await bot.relaunch()
	await bot.talk_to("night_bell")
	T.ok(Game.state.has_flag("saw_mitten"))
	await bot.talk_to("ferris", [{"choose": 2}, {"talk": true}])
	T.ok(not Game.state.has_flag("marsh_gate_won"), "no fight with Ferris")
	await bot.play_out()
	await bot.connect_clues("working_late", "punch_cards")
	await bot.talk_to("tide_staff", [{"choose": 0}, {"talk": true}])
	await bot.relaunch()

	bot.begin("cannery")
	await bot.enter("works_path", "cannery")
	await bot.relaunch()
	await bot.talk_to("pike", [{"choose": 0}, {"talk": true}])
	await bot.fight_on([{"talk": true}, {"choose": 0}, {"talk": true}, {"choose": 0}, {"talk": true}])
	await bot.talk_to("yard_rest", [{"choose": 0}, {"talk": true}])
	await bot.talk_to("works_pulley")
	await bot.talk_to("ring", [{"choose": 2}, {"talk": true}])
	T.ok(Game.state.has_flag("ring_spared"), "Drownbell left in peace")
	await bot.play_out()
	await bot.enter("office_door", "office")
	await bot.relaunch()
	await _the_end()
	T.eq(Game.state.party.size(), 4)
	bot.finish()


## The ledger, the pair, and the reveal, then Rook is free.
func _the_end() -> void:
	bot.begin("office")
	await bot.talk_to("ledger")
	await bot.connect_clues("early_report", "ledger")
	await bot.play_out()
	T.ok(Game.state.has_flag("chapter1_complete"), "the chapter ends")
	T.eq(Game.state.case_file.deductions.filter(func(d): return d in ["d_sabotage", "d_payoff"]).size(), 2)
	T.ok(not Game.busy and not bot.h.dialogue.is_open(), "Rook can walk on")
	await bot.relaunch()
	T.ok(not bot.h.dialogue.is_open(), "nothing replays after Continue")
