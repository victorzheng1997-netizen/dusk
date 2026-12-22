extends RefCounted
## Players take Chapters 1 to 8 from New Game to the end, the way a person
## would (play_bot.gd). Run with tools/playthrough.sh, not in the normal suite.

const MP := preload("res://core/missing_progress.gd")
const Chapters := preload("res://core/chapters.gd")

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


## The prologue again, holding Run to skip every line.
func test_skipping_player_gets_through_the_prologue():
	bot = PlayBot.new("user://test_playthrough_skip_opening.json")
	bot.mash = true
	bot.skip = true
	await bot.start(true)
	T.ok(Game.state.has_flag("bus_arrived"), "skipping reaches the funeral")
	bot.finish()


## Straight to the end of Home: no detours, every fight fought.
func test_hasty_player_finishes_chapters_one_to_eight():
	bot = PlayBot.new("user://test_playthrough_hasty.json")
	await _hasty()


## The same route in a second game, holding Run through every scene.
func test_skipping_player_finishes_chapters_one_to_eight():
	bot = PlayBot.new("user://test_playthrough_skip.json")
	bot.skip = true
	await _hasty()


func _hasty() -> void:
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
	await _hasty_chapter_two()
	await _hasty_chapter_three()
	await _hasty_chapter_four()
	await _friday(false)
	await _saturday(false)
	await _cost(false)
	bot.finish()


## Looks into everything, loses the first fight, upsets Gull once, takes
## every peaceful way, and quits and continues after each autosave, through
## to the end of Home.
func test_thorough_player_finishes_chapters_one_to_eight():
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
	await _thorough_chapter_two()
	await _thorough_chapter_three()
	await _thorough_chapter_four()
	await _friday(true)
	await _saturday(true)
	await _cost(true)
	_check_chapters()
	bot.finish()


## The game keeps a copy as each chapter begins. tools/chapter_starts.sh asks
## for these ones, to ship as the ready-made starts.
func _check_chapters() -> void:
	if bot.stuck():
		return
	for n in range(1, Chapters.TITLES.size() + 1):
		T.ok(Chapters.kept(n) != "", "kept the start of chapter %d" % n)
		T.eq(Chapters.reached(Chapters.start(n)), n)
	var out := OS.get_environment("DUSK_CHAPTER_STARTS")
	if out != "" and not bot.stuck():
		for n in range(1, Chapters.TITLES.size() + 1):
			DirAccess.copy_absolute(Chapters.path_for(n), out.path_join("%d.json" % n))


## Every chapter opens from the title. Then Chapter 7 is played from there to
## the end by the other rescue, with the lines left to move on by themselves.
func test_chapter_select_player_takes_the_other_route():
	bot = PlayBot.new("user://test_playthrough_chapters.json")
	bot.hands_free = true
	for n in [1, 2, 3, 4, 5, 6, 8, 9, 7]:
		await bot.start_chapter(n)
		if bot.stuck():
			break
		await bot.follow()
		T.ok(bot.h.rook.is_on_floor() or bot.h.rook.global_position.is_finite())
		T.eq(Chapters.reached(Game.state), n, "still at the start of chapter %d" % n)
	await _cost(false)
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


## Chapter 2 straight through, from the ledger to the staff gate, walking
## every door. The driver is fought.
func _hasty_chapter_two() -> void:
	bot.begin("ch2 ledger")
	await bot.take("ledger", ["open_paper", "report", "writing", "compare"])
	T.ok(Game.state.has_flag("fund_request"), "Chapter 2 opens")
	bot.begin("ch2 night")
	await bot.go_through("office_out", "cannery")
	await bot.go_through("works_out", "marsh")
	await bot.go_through("marsh_out", "harbour")
	await bot.go_through("ada_door", "cottage")
	T.ok(Game.state.has_flag("records_next"), "the morning plays")
	bot.begin("ch2 records")
	await bot.go_through("go_out", "harbour")
	await bot.go_through("town_road", "records")
	await bot.take("paper_sam", ["lunch", "matched"])
	await bot.take("paper_kit")
	await bot.take("paper_sam", ["ada_index", "compare_sam", "pike_entry", "send_question"])
	await bot.take("paper_kit", ["pipe", "tickets"])
	T.ok(Game.state.has_flag("kennels_next"), "the counter is done")
	bot.begin("ch2 kennels")
	await bot.go_through("records_out", "harbour")
	await bot.go_through("kennel_drive", "kennels")
	await bot.take("paper_kit", ["foreleg", "other_wire", "wire", "door_wound", "friday", "stay_kit", "knew",
			"supported", "wick_pause", "marsh_plan"])
	T.ok(Game.state.has_flag("marsh_lead"))
	bot.begin("ch2 marsh road")
	await bot.go_through("kennels_out", "harbour")
	await bot.go_through("marsh_path", "marsh")
	await bot.go_through("marsh_road", "marsh_road")
	await bot.go(5.2, 0.5)
	await bot.follow(["challenge", "road_fight"])
	T.ok(Game.state.has_flag("pen_open"), "past the driver")
	bot.begin("ch2 pen")
	await bot.go_through("pen_path", "marsh_pen")
	await bot.go_through("feed_door", "feed_room")
	await bot.go_through("feed_out", "marsh_pen", ["wait_back", "help_corner"])
	T.ok(Game.state.has_flag("home_next"))
	bot.begin("ch2 home")
	await bot.go_through("pen_out", "marsh_road")
	await bot.go_through("road_marsh", "marsh")
	await bot.go_through("marsh_out", "harbour")
	await bot.go_through("ada_door", "cottage", ["kit_opens", "speech", "space_offer"])
	await bot.take("paper_phone", ["view_collar"])
	T.ok(Game.state.has_flag("paper_evening"))
	bot.begin("ch2 staff gate")
	await bot.go_through("go_out", "harbour")
	await _up_the_hill()
	await bot.go_through("kit_door", "kit_home")
	await bot.go_through("kit_out", "harbour")
	await bot.go_through("marsh_path", "marsh")
	await bot.go_through("works_path", "cannery")
	T.ok(Game.state.has_flag("chapter_two_done"), "Chapter 2 ends")


## Chapter 3 straight through: the pups, the letter, the practice, Barney's
## home, Grace and the search, then home past Moss without a spar.
func _hasty_chapter_three() -> void:
	bot.begin("ch3 morning")
	await bot.talk_to_wick(["start"])
	T.ok(Game.state.has_flag(MP.STARTED), "Chapter 3 opens")
	bot.begin("ch3 kennel office")
	await bot.go_through("go_out", "harbour")
	await bot.go_through("kennel_drive", "kennels")
	await bot.take("paper_kit")
	T.eq(MP.step(Game.state), "practice", "off to the practice")
	bot.begin("ch3 practice")
	await bot.go_through("kennels_out", "harbour")
	await bot.go_through("west_sign", "west_road")
	await bot.go_through("practice_door", "practice")
	await bot.take("missing_desk", ["bill_check", "collar_check"])
	await bot.take("missing_phone")
	await bot.go_through("practice_out", "west_road")
	T.eq(MP.step(Game.state), "cupboard", "both checks and the photograph")
	bot.begin("ch3 cupboard")
	await bot.go_through("west_quay", "harbour")
	await bot.go_through("kennel_drive", "kennels")
	await bot.take("paper_kit", ["light", "sale", "quiet_chair"])
	await bot.take("paper_kit", ["go"])
	T.eq(bot.h.map_id, "barney_home", "off to Barney's")
	bot.begin("ch3 barney")
	await bot.take("missing_fridge")
	await bot.take("missing_gate")
	T.eq(bot.h.map_id, "kennels", "back from Barney's")
	bot.begin("ch3 grace")
	await bot.take("missing_guide", ["long"])
	await bot.go_through("kennels_out", "harbour")
	await bot.go_through("town_road", "records")
	await bot.take("paper_sam")
	T.eq(MP.step(Game.state), "gauge", "on to the tide gauge")
	bot.begin("ch3 search")
	await bot.go_through("records_out", "harbour")
	await bot.go_through("marsh_path", "marsh")
	await bot.take("tide_staff", ["align", "mill", "gauge", "steps", "across", "solve"])
	T.eq(MP.step(Game.state), "homeward", "the search is solved")
	bot.begin("ch3 home")
	await bot.go_through("marsh_out", "harbour")
	await bot.go_through("ada_door", "cottage", ["bowl"])
	T.eq(MP.step(Game.state), "done", "Chapter 3 ends")
	T.ok(not Game.busy, "Rook can walk on")


## Chapter 4 the short way: Kit rings later, no Barney, no bread, the
## hearing answered right first time, the phone picked up.
func _friday(thorough: bool) -> void:
	bot.begin("ch5 callback")
	await bot.take("fire_notebook", ["trust_call", "trust_key" if thorough else "trust_slip", "trust_ring_her"])
	T.ok(Game.state.has_flag("trust_callback"))
	await bot.relaunch()
	bot.begin("ch5 ramp")
	await bot.talk_to_wick(["trust_leave", "trust_walk_ask" if thorough else "trust_walk_go", "trust_sign"])
	T.ok(Game.state.has_flag("trust_signed"))
	T.eq(Game.state.log.any(func(e): return "reads like an excuse" in e.text), thorough)
	T.eq(bot.h.map_id, "kennels")
	await bot.relaunch()
	bot.begin("ch5 quay")
	await bot.go_through("kennels_out", "harbour")
	if thorough:
		await bot.take("spar_tug", ["trust_fish", "trust_later"])
		await bot.relaunch()
		await bot.take("spar_tug", ["trust_spar"])
		T.ok(Game.state.has_flag("spar_tug_won"))
	else:
		await bot.take("spar_tug", ["trust_tug_walk"])
		T.ok(not Game.state.has_flag("sparred_breakwater"))
	T.ok(Game.state.knows("breakwater"))
	await bot.relaunch()
	T.ok(Game.state.has_flag("tug_done"))
	T.ok(not bot.h.find_npc("spar_tug"))
	T.ok(not bot.h.find_npc("trust_deckhand"))
	if thorough:
		await _friday_bill(true)
		await _friday_nell(true)
		await _friday_cards(true)
	else:
		await _friday_nell(false)
		await _friday_cards(false)
		await _friday_bill(false)
	bot.begin("ch5 close")
	await bot.go_through("kennel_drive", "kennels")
	await bot.take("paper_kit", ["trust_close_hang"])
	T.ok(Game.state.has_flag("chapter_five_done"), "Chapter 5 ends")
	T.eq(Game.state.has_flag("trust_family_blue"), thorough)
	T.eq(Game.state.has_flag("trust_family_green"), not thorough)
	await bot.relaunch()
	T.eq(bot.h.map_id, "kennels")
	T.ok(not bot.h.dialogue.is_open())
	T.ok(not Game.busy, "Rook can walk on")


func _friday_bill(thorough: bool) -> void:
	bot.begin("ch5 bill")
	await bot.go_through("town_road", "records")
	if thorough:
		await bot.take("paper_sam", ["trust_bill_one", "trust_bill_two", "trust_bill_original", "trust_step_away"])
		T.ok(Game.state.has_flag("trust_bill_first") and not Game.state.has_flag("trust_bill_paid"))
		await bot.relaunch()
		await bot.take("paper_sam", ["trust_bill_copy", "trust_bill_two", "trust_bill_visit_vale"])
	else:
		await bot.take("paper_sam", ["trust_bill_original", "trust_bill_copy", "trust_bill_two", "trust_bill_visit_vale"])
	T.eq(bot.h.map_id, "vale_home")
	await bot.take("trust_vale", ["trust_vale_page"])
	T.ok(Game.state.has_flag("trust_vale_done"))
	if thorough:
		await bot.relaunch()
		T.eq(bot.h.map_id, "vale_home")
	await bot.go_through("vale_out", "records")
	await bot.take("paper_worker", ["trust_worker_ask" if thorough else "trust_worker_leave"])
	T.ok(Game.state.has_flag("trust_bill_done"))
	await bot.go_through("records_out", "harbour")


func _friday_nell(thorough: bool) -> void:
	bot.begin("ch5 nell")
	await bot.go_through("marsh_path", "marsh")
	await bot.go_through("works_path", "cannery")
	if thorough:
		await bot.go_through("office_door", "office")
		await bot.take("trust_lane_counter", ["trust_nell_sheet_day", "trust_nell_sheet_right"])
		T.ok(Game.state.has_flag("trust_nell_counter_done"))
		await bot.go_through("office_out", "cannery")
		await bot.take("trust_lane_steps", ["trust_nell_blind_top", "trust_nell_blind_right"])
		T.ok(Game.state.has_flag("trust_nell_steps_done"))
		await bot.take("trust_lad", ["trust_lad_fight"])
		T.ok(Game.state.has_flag("trust_lad_card"), "Coyle's lad gives up the card")
	else:
		await bot.take("trust_lane_steps", ["trust_nell_blind_right"])
		T.ok(Game.state.has_flag("trust_nell_steps_done"))
		await bot.go_through("office_door", "office")
		await bot.take("trust_lane_counter", ["trust_nell_sheet_right"])
		T.ok(Game.state.has_flag("trust_nell_counter_done"))
		await bot.go_through("office_out", "cannery")
	await bot.go_through("works_out", "marsh")
	await bot.go_through("marsh_out", "harbour")
	await bot.go_through("west_sign", "west_road")
	await bot.go_through("practice_door", "practice")
	if thorough:
		await bot.take("missing_desk", ["trust_step_away"])
		T.ok(Game.state.has_flag("trust_nell_page_found") and not Game.state.has_flag("trust_nell_done"))
		await bot.relaunch()
		await bot.take("missing_desk", ["trust_nell_k72", "trust_step_away"])
		await bot.connect_clues("buyback_card", "croft_daybook")
		await bot.take("missing_desk")
	else:
		await bot.take("missing_desk", ["trust_nell_k03"])
	T.ok(Game.state.has_flag("trust_nell_done"))
	await bot.go_through("practice_out", "west_road")
	await bot.go_through("west_quay", "harbour")


func _friday_cards(thorough: bool) -> void:
	bot.begin("ch5 cards")
	await bot.go_through("kennel_drive", "kennels")
	await bot.take("paper_kit", ["trust_cards_may", "trust_cards_later", "trust_cards_ring"])
	T.ok(Game.state.has_flag("trust_cards_family") and not Game.state.has_flag("trust_cards_ear"))
	await bot.take("paper_kit")
	T.ok(Game.state.has_flag("trust_cards_ear"))
	await bot.go_through("kennels_out", "harbour")
	if thorough:
		await bot.take("trust_ferry", ["trust_ferry_third_check", "trust_ferry_both", "trust_ferry_eleven_check",
			"trust_ferry_both", "trust_ferry_over", "trust_ferry_support", "trust_ferry_turn"])
	else:
		await bot.take("trust_ferry", ["trust_ferry_third_check", "trust_ferry_eleven_check",
			"trust_ferry_both", "trust_ferry_support", "trust_ferry_turn"])
	T.ok(Game.state.has_flag("trust_cards_reports"))
	await bot.go_through("ada_door", "cottage")
	await bot.take("paper_kit", ["trust_kitchen_orders", "trust_kitchen_blue" if thorough else "trust_kitchen_green"])
	T.ok(Game.state.has_flag("trust_cards_done"))
	await bot.go_through("go_out", "harbour")


func _hasty_chapter_four() -> void:
	bot.begin("ch4 morning")
	await bot.talk_to_wick(["start"])
	T.ok(Game.state.has_flag("fire_started"), "Chapter 4 opens")
	T.ok(Game.state.has_flag("fire_notice"), "the notice is read")
	bot.begin("ch4 kennels")
	await bot.go_through("go_out", "harbour")
	await bot.go_through("kennel_drive", "kennels")
	await bot.take("paper_kit", ["later"])
	await bot.take("fire_mouse")
	T.ok(Game.state.has_flag("fire_kit_called") and Game.state.has_flag("fire_calls"), "Kit will ring tonight")
	bot.begin("ch4 bus")
	await bot.go_through("kennels_out", "harbour")
	await bot.go_through("west_sign", "west_road", ["bus"])
	T.ok(Game.state.has_flag("fire_bus") and not Game.state.has_flag("fire_photo"), "straight to the stop")
	await bot.talk_to_wick(["board"])
	T.eq(bot.h.map_id, "fire_city", "in the city")
	bot.begin("ch4 hearing")
	await bot.take("fire_lane", ["station", "first", "tape", "owner", "solve", "families", "finish"])
	T.ok(Game.state.has_flag("fire_solved") and Game.state.has_flag("fire_heard"), "the hearing is done")
	T.eq(bot.h.map_id, "fire_city", "back out on the street")
	bot.begin("ch4 flat")
	await bot.take("fire_door", ["upstairs", "flat_answer", "flat_honest"])
	T.eq(bot.h.map_id, "fire_flat", "home to number 6")
	T.ok(Game.state.has_flag("fire_waiting"), "Kit's call")
	await bot.take("fire_notebook", ["flat_route"])
	T.ok(Game.state.has_flag("fire_struck") and Game.state.has_flag("fire_route"), "the question is crossed out")
	T.ok(Game.state.has_flag("chapter_four_done"), "Chapter 4 ends")
	T.ok(not Game.busy, "Rook can walk on")


## Chapter 4 the long way: Wick offered a stay, Rook makes Kit's call,
## Barney and the photograph, a wait at the stop, bread, every wrong answer
## and pointer at the hearing, the phone missed and rung back, and Continue
## after every autosave.
func _thorough_chapter_four() -> void:
	bot.begin("ch4 morning")
	await bot.talk_to_wick(["walk"])
	T.ok(not Game.state.has_flag("fire_started"), "the chapter waits")
	await bot.talk_to_wick(["start"])
	T.ok(Game.state.has_flag("fire_notice"), "the notice is read")
	T.ok(Game.state.log.any(func(l): return l.text == "Ours. I want a night in our bed."), "Wick decided to come")
	await bot.relaunch()
	bot.begin("ch4 kennels")
	await bot.go_through("go_out", "harbour")
	await bot.go_through("kennel_drive", "kennels")
	await bot.take("paper_kit", ["phone"])
	T.ok(Game.state.has_flag("fire_helped"), "Rook made the call")
	await bot.relaunch()
	await bot.take("paper_kit")
	await bot.take("fire_mouse", ["fire_mouse_wait"])
	await bot.take("fire_mouse", [], "befriend")
	T.ok(Game.state.has_flag("fire_mouse_won") and Game.state.has_flag("fire_calls"), "the Sootmouse is asleep")
	await bot.relaunch()
	await bot.take("fire_mouse")
	await bot.take("paper_kit")
	bot.begin("ch4 barney")
	await bot.go_through("kennels_out", "harbour")
	# The photograph plays as soon as the door shuts behind them.
	await bot.go_through("west_sign", "west_road", ["visit", "ease"])
	T.eq(bot.h.map_id, "barney_home", "calling in on Barney")
	T.ok(Game.state.log.any(func(l): return l.text.begins_with("An inch of white border")), "eased the photo out")
	T.ok(Game.state.has_flag("fire_photo"), "the photograph")
	await bot.relaunch()
	await bot.take("missing_fridge")
	await bot.take("missing_fridge")
	T.ok(Game.state.has_flag("fire_shoe"), "a second look")
	await bot.take("missing_gate", ["stay"])
	T.eq(bot.h.map_id, "barney_home", "stayed a little longer")
	await bot.take("missing_gate", ["return"])
	T.eq(bot.h.map_id, "west_road", "back for the bus")
	T.ok(Game.state.has_flag("fire_bus"))
	await bot.relaunch()
	bot.begin("ch4 bus")
	await bot.talk_to_wick(["stay"])
	T.eq(bot.h.map_id, "west_road", "waited a little longer")
	await bot.talk_to_wick(["board"])
	T.eq(bot.h.map_id, "fire_city", "in the city")
	await bot.relaunch()
	bot.begin("ch4 city")
	await bot.take("fire_bakery", ["roll"])
	T.ok(Game.state.has_flag("fire_bread"), "a roll from Alder's")
	await bot.take("fire_lane", ["stay"])
	await bot.relaunch()
	bot.begin("ch4 hearing")
	await bot.take("fire_lane", ["station", "together", "tape", "coat", "stairs", "hint", "tape", "owner",
			"landing", "cuff", "pointer", "transcript", "solve", "knew", "finish"])
	T.ok(Game.state.has_flag("fire_solved") and Game.state.has_flag("fire_heard"), "the hearing is done")
	T.eq(bot.h.map_id, "fire_city", "back out on the street")
	await bot.relaunch()
	await bot.take("fire_bakery")
	bot.begin("ch4 flat")
	await bot.take("fire_door", ["stay"])
	T.eq(bot.h.map_id, "fire_city", "not home yet")
	await bot.take("fire_door", ["upstairs", "flat_miss", "flat_return", "flat_defer"])
	T.ok(Game.state.has_flag("fire_call_missed") and Game.state.has_flag("fire_waiting"), "rang Kit back")
	await bot.relaunch()
	await bot.take("fire_notebook", ["flat_rota"])
	T.ok(Game.state.has_flag("fire_rota") and Game.state.has_flag("chapter_four_done"), "Chapter 4 ends")
	await bot.relaunch()
	T.ok(not bot.h.dialogue.is_open(), "nothing replays after Continue")
	T.eq(SaveSlots.describe(Game.save_path).part, "Chapter 4 finished")


## The foot of the stairs, then up them, the way a player goes. The bot's map
## of the ground thinks the flights can be climbed from the side.
func _up_the_hill() -> void:
	await bot.go(0, -5.0)
	await bot.walk([Vector3(0, 0, -16.0)])


## Chapter 2 with every detour: Drownbell on the way out, the dock worker,
## the washhouse and the kettle, the driver's fight lost and the papers shown
## instead, the stair with Wick, and a quit and continue at every turn.
func _thorough_chapter_two() -> void:
	bot.begin("ch2 ledger")
	await bot.take("ledger", ["open_paper"])
	T.ok(Game.state.has_flag("fund_request"), "Chapter 2 opens")
	await bot.relaunch()
	bot.begin("ch2 night")
	await bot.go_through("office_out", "cannery")
	await bot.take("ring_rest")
	await bot.go_through("works_out", "marsh")
	await bot.go_through("marsh_out", "harbour")
	await bot.go_through("ada_door", "cottage")
	T.ok(Game.state.has_flag("records_next"), "the morning plays")
	bot.begin("ch2 records")
	await bot.go_through("go_out", "harbour")
	await bot.relaunch()
	await bot.go_through("town_road", "records")
	await bot.take("paper_sam", ["lunch", "matched"])
	await bot.relaunch()
	await bot.take("paper_kit")
	await bot.take("paper_sam", ["ada_index", "compare_sam", "pike_entry", "send_question"])
	await bot.take("paper_kit", ["pipe", "tickets"])
	T.ok(Game.state.has_flag("kennels_next"), "the counter is done")
	await bot.take("paper_worker")
	await bot.relaunch()
	bot.begin("ch2 kennels")
	await bot.go_through("records_out", "harbour")
	await bot.go_through("kennel_drive", "kennels")
	await bot.take("paper_kit", ["foreleg", "other_wire", "wire", "door_wound", "friday", "stay_kit", "knew",
			"supported", "wick_pause", "marsh_plan"])
	T.ok(Game.state.has_flag("marsh_lead"))
	await bot.take("kennel_washhouse")
	await bot.take("kennel_kettle", ["kettle_rest"])
	await bot.relaunch()
	bot.begin("ch2 marsh road")
	await bot.go_through("kennels_out", "harbour")
	await bot.go_through("marsh_path", "marsh")
	await bot.go_through("marsh_road", "marsh_road")
	await bot.go(5.2, 0.5)
	await bot.follow(["challenge", "road_fight", "paper_follow"], "lose")
	T.ok(Game.state.has_flag("followed_van") and Game.state.has_flag("reward_marsh_driver"))
	T.ok(Game.state.has_flag("battle_lost"), "lost to the driver")
	T.ok(Game.state.has_flag("pen_open"), "past the driver another way")
	await bot.relaunch()
	bot.begin("ch2 pen")
	await bot.go_through("pen_path", "marsh_pen")
	await bot.relaunch()
	await bot.go_through("feed_door", "feed_room")
	await bot.go_through("feed_out", "marsh_pen", ["wait_back", "help_corner"])
	T.ok(Game.state.has_flag("home_next"))
	await bot.relaunch()
	bot.begin("ch2 home")
	await bot.go_through("pen_out", "marsh_road")
	await bot.go_through("road_marsh", "marsh")
	await bot.go_through("marsh_out", "harbour")
	await bot.go_through("ada_door", "cottage", ["kit_opens", "speech", "space_offer"])
	await bot.take("paper_kit")
	await bot.talk_to_wick()
	T.ok(Game.state.has_flag("sat_stair"), "the stair with Wick")
	await bot.take("paper_phone", ["view_collar"])
	T.ok(Game.state.has_flag("paper_evening"))
	bot.begin("ch2 staff gate")
	await bot.go_through("go_out", "harbour")
	await bot.relaunch()
	await _up_the_hill()
	await bot.go_through("kit_door", "kit_home")
	await bot.relaunch()
	await bot.go_through("kit_out", "harbour")
	await bot.go_through("marsh_path", "marsh")
	await bot.go_through("works_path", "cannery")
	T.ok(Game.state.has_flag("chapter_two_done"), "Chapter 2 ends")
	await bot.relaunch()


## Chapter 3 the long way: started from the cottage phone, the collar, a
## step outside, the phone tried too early, then the bill and the call, the visit
## put off once, a wrong turn at every step of the search, the copy read
## again, and Moss lost to, beaten and asked along.
func _thorough_chapter_three() -> void:
	bot.begin("ch3 morning")
	# After Continue, Wick stands between Rook and the gate and answers
	# confirm first. Walk a step so she falls in behind.
	await bot.go(-6.5, 1.0)
	await bot.go_through("works_out", "marsh")
	await bot.go_through("marsh_out", "harbour")
	await bot.go_through("ada_door", "cottage")
	await bot.take("paper_phone", ["start"])
	T.ok(Game.state.has_flag(MP.STARTED), "Chapter 3 opens from the phone")
	await bot.follow()
	await bot.relaunch()
	for i in 4:
		if MP.step(Game.state) in ["morning", "letter", "ring_grace"]:
			await _morning_errand()
	T.eq(MP.step(Game.state), "office", "the morning is done")
	await bot.relaunch()
	bot.begin("ch3 kennel office")
	if bot.h.map_id != "harbour":
		await bot.go_through("go_out", "harbour")
	await bot.go_through("kennel_drive", "kennels")
	await bot.take("paper_kit")
	await bot.relaunch()
	await bot.connect_clues("friday_sale", "buyback_card")
	await bot.connect_clues("council_pickup", "ada_will")
	bot.begin("ch3 practice")
	await bot.go_through("kennels_out", "harbour")
	await bot.go_through("west_sign", "west_road")
	await bot.go_through("practice_door", "practice")
	await bot.take("missing_desk", ["collar_check", "pause"])
	T.eq(MP.step(Game.state), "practice", "the bill is still to do")
	await bot.go_through("practice_out", "west_road")
	await bot.go_through("practice_door", "practice")
	await bot.relaunch()
	await bot.take("missing_phone")
	T.ok(not Game.state.has_flag(MP.TRANSFERS_REQUESTED), "the county waits for the bill's date")
	await bot.take("missing_desk")
	await bot.connect_clues("ledger", "vet_906")
	await bot.take("missing_phone")
	await bot.go_through("practice_out", "west_road")
	T.eq(MP.step(Game.state), "cupboard", "both checks and the photograph")
	await bot.relaunch()
	bot.begin("ch3 cupboard")
	await bot.go_through("west_quay", "harbour")
	await bot.go_through("kennel_drive", "kennels")
	await bot.take("paper_kit")
	await bot.take("paper_kit", ["pause"])
	T.eq(bot.h.map_id, "kennels", "the visit put off")
	await bot.relaunch()
	await bot.take("paper_kit", ["go"])
	T.eq(bot.h.map_id, "barney_home", "off to Barney's")
	bot.begin("ch3 barney")
	await bot.relaunch()
	await bot.take("missing_fridge")
	await bot.take("missing_gate")
	T.eq(bot.h.map_id, "kennels", "back from Barney's")
	await bot.relaunch()
	bot.begin("ch3 grace")
	await bot.take("missing_guide")
	await bot.go_through("kennels_out", "harbour")
	await bot.go_through("town_road", "records")
	await bot.take("paper_sam")
	await bot.relaunch()
	bot.begin("ch3 search")
	await bot.go_through("records_out", "harbour")
	await bot.go_through("marsh_path", "marsh")
	await bot.take("tide_staff", ["wrong_star", "align", "mill", "gauge", "steps", "short", "across", "none",
			"intent", "solve"])
	T.eq(MP.step(Game.state), "homeward", "the search is solved")
	await bot.relaunch()
	await bot.take("tide_staff")
	bot.begin("ch3 moss")
	await bot.take("spar_moss", ["pause"], "lose")
	T.ok(not Game.state.has_flag("spar_moss_won"), "lost the first spar")
	await bot.relaunch()
	await bot.take("spar_moss", ["moss_join"])
	T.ok(Game.state.has_flag("cairnram_befriended"), "Moss comes along")
	# Four were travelling, so the player picked who goes to rest at Ada's.
	T.ok(Game.state.knows("cairnram") and Game.state.party.size() == 4 and Game.state.resting.size() == 1, "someone rests at Ada's")
	await bot.relaunch()
	bot.begin("ch3 home")
	await bot.go_through("marsh_out", "harbour")
	await bot.go_through("ada_door", "cottage")
	T.eq(MP.step(Game.state), "done", "Chapter 3 ends")
	await bot.relaunch()
	T.ok(not bot.h.dialogue.is_open(), "nothing replays after Continue")


## Whatever the morning asks for, by the notebook's step: the pups at Kit's
## house, the letter at home, or ringing Grace.
func _morning_errand() -> void:
	match MP.step(Game.state):
		"morning":
			if bot.h.map_id == "cottage":
				await bot.go_through("go_out", "harbour")
			await _up_the_hill()
			await bot.go_through("kit_door", "kit_home")
			await bot.take("kit_pups", ["small"])
			await bot.go_through("kit_out", "harbour")
		_:
			if bot.h.map_id != "cottage":
				await bot.go_through("ada_door", "cottage")
			await bot.follow()
			if MP.step(Game.state) in ["letter", "ring_grace"]:
				await bot.take("paper_phone")


func _saturday(thorough: bool) -> void:
	bot.begin("ch6 letter")
	await bot.take("kennel_books", ["knew_offer_start"])
	await bot.take("kennel_washhouse", ["knew_letter_stay" if thorough else "knew_letter_kettle",
			"knew_letter_turn", "knew_letter_listened" if thorough else "knew_letter_quiet"])
	await bot.relaunch()
	await bot.take("kennel_books", ["knew_phone_lane" if thorough else "knew_phone_delay",
			"knew_phone_family" if thorough else "knew_phone_papers"])
	T.ok(Game.state.has_flag("knew_called"))
	bot.begin("ch6 records")
	await bot.go_through("kennels_out", "harbour")
	if thorough:
		# Clover in Ada's vegetable patch: leave it once, then come back for it.
		await bot.take("garden_clover", ["garden_clover_leave"])
		await bot.relaunch()
		await bot.take("garden_clover", ["garden_clover_offer", "garden_clover_join"])
		T.ok(Game.state.knows("thistlehop"), "Clover joins")
		# Back down onto the cobbles before heading for the town road.
		T.ok(await bot.go(5.0, -3.0), "out of the garden")
		# Tobias's last match waits for this chapter, on the way to Records.
		T.ok(not Game.state.has_flag("quay_match_steam_won"))
		await bot.take("quay_stall", ["quay_match_steam"])
		T.ok(Game.state.has_flag("quay_match_steam_won") and Game.state.has_flag("steam_ticket"), "Tobias's new pair")
	else:
		T.ok(bot.h.find_npc("garden_clover") != null, "the hasty bot walks past Clover")
	await bot.go_through("town_road", "records")
	await bot.take("paper_sam", ["knew_latch_turn"])
	await bot.go_through("records_out", "harbour")
	await bot.go_through("marsh_path", "marsh")
	await bot.go_through("works_path", "cannery")
	await bot.go_through("office_door", "office")
	await bot.take("ledger", ["knew_staff_blank"])
	T.ok(Game.state.has_flag("knew_staff") and Game.state.has_flag("knew_latch"))
	await bot.go_through("office_out", "cannery")
	bot.begin("ch6 ward")
	await bot.take("knew_croft", ["knew_croft_tie", "knew_croft_bell", "knew_croft_alone",
			"knew_croft_wait" if thorough else "knew_croft_stairs", "knew_croft_possible"])
	T.eq(bot.h.map_id, "grace_home")
	await bot.relaunch()
	await bot.take("knew_grace", ["knew_grace_partial" if thorough else "knew_grace_direct",
			"knew_grace_arm" if thorough else "knew_grace_door"])
	T.eq(bot.h.map_id, "cannery", "Telling Grace goes straight out to the works")
	await bot.take("knew_croft", ["knew_walk_glasses", "knew_walk_corner"])
	await bot.relaunch()
	T.ok(Game.state.has_flag("chapter_six_done") and not Game.busy, "Chapter 6 ends")
	if thorough:
		await bot.connect_clues("latch_claim", "washing_line")


func _cost(van: bool) -> void:
	bot.begin("ch7 tide board")
	await bot.go_through("works_out", "marsh")
	await bot.go_through("marsh_out", "harbour")
	await bot.go_through("kennel_drive", "kennels")
	await bot.take("kennel_books", ["cost_start"])
	await bot.go_through("kennels_out", "harbour")
	await bot.take("cost_joss", ["cost_j7_wait" if van else "cost_j7_hold",
			"cost_j7_voice", "cost_j7_sit" if van else "cost_j7_write"])
	T.ok(Game.state.has_flag("cost_testimony"))
	await bot.relaunch()
	# Approach along the town side of the fork, above the West Road sign.
	T.ok(await bot.go(-20.0, -1.65), "town road approach")
	await bot.go_through("town_road", "records")
	await bot.take("paper_sam", ["cost_door", "cost_one", "cost_staff"])
	if van:
		await bot.connect_clues("ticket_318", "new_boards")
	await bot.go_through("records_out", "harbour")
	await bot.go_through("kennel_drive", "kennels")
	await bot.take("kennel_books", ["cost_slow"])
	bot.begin("ch7 manifest")
	await bot.take("kennel_books", ["cost_read", "cost_pair"])
	await bot.go_through("kennels_out", "harbour")
	# Approach along the town side of the fork, above the West Road sign.
	T.ok(await bot.go(-20.0, -1.65), "town road approach")
	await bot.go_through("town_road", "records")
	await bot.take("cost_silas", ["cost_early" if van else "cost_when", "cost_missing"])
	if van:
		await bot.connect_clues("signed_finding", "ticket_318")
	await bot.go_through("records_out", "harbour")
	await bot.take("cost_pike", ["cost_hand", "cost_brother" if van else "cost_rest", "cost_left"])
	if van:
		await bot.connect_clues("kit_statement", "pike_statement")
	await bot.go_through("kennel_drive", "kennels")
	await bot.take("kennel_books", ["cost_reason", "cost_crew", "cost_follow" if van else "cost_alert"])
	await bot.relaunch()
	bot.begin("ch7 slip" if van else "ch7 ramp")
	await bot.go_through("kennels_out", "harbour")
	if not van:
		await bot.go_through("marsh_path", "marsh")
		await bot.go_through("works_path", "cannery")
	await bot.take("cost_ramp", ["cost_engage"])
	T.ok(Game.state.has_flag("cost_clear"))
	await bot.relaunch()
	await bot.take("cost_ramp", ["cost_ear", "cost_coyle_fight", "cost_watch"] if van else ["cost_foreman_fight", "cost_car"])
	T.eq(bot.h.get_meta("paper_time"), "evening", "Evening before Continue")
	await bot.relaunch()
	T.ok(Game.state.has_flag("chapter_seven_done") and not Game.busy, "Chapter 7 ends")
	T.eq(Game.state.has_flag("cost_caught"), van)
	T.eq(Game.state.has_flag("cost_escaped"), not van)
	await _last_light(van)


func _last_light(van: bool) -> void:
	bot.begin("ch8 the pier")
	await bot.talk_to_wick(["light_start"])
	T.eq(bot.h.map_id, "harbour")
	# One finds every record in the case file and has already placed Pike in
	# the room. The other asks for help once and picks the rest.
	bot.shows = van
	await bot.take("light_check", ["light_animal", "light_cards", "light_over", "light_ferris",
			"light_register", "light_order", "light_cart", "light_timber", "light_finding"] if van else
			["light_animal", "light_cards", "light_crew_question_pointer", "light_crew_together",
			"light_statement", "light_pike", "light_order", "light_timber", "light_alone"])
	bot.shows = false
	T.ok(Game.state.has_flag("light_vote") and Game.state.has_flag("ded_omission"))
	if van:
		T.eq(Game.state.case_file.clues.size(), GameData._table("clues").size(), "every record found")
		T.eq(Game.state.case_file.deductions.size(), GameData.deductions().size(), "every deduction made")
	await bot.relaunch()
	await bot.take("light_landing", ["light_depart" if van else "light_poster_held"])
	T.ok(Game.state.has_flag("chapter_eight_done"))
	bot.begin("Home")
	await bot.take("kennel_books", ["light_pen", "light_room"] if van else ["light_open", "light_hands"])
	await bot.go_through("kennels_out", "harbour")
	await bot.take("light_grace", ["light_lines" if van else "light_boats"])
	await bot.go_through("ada_door", "cottage")
	await bot.take("ada_cups", ["light_tin", "light_stretch", "light_stay" if van else "light_leave",
			"light_long_path" if van else "light_short_path"])
	T.ok(Game.state.has_flag("home_path"))
	await bot.relaunch()
	T.ok(await bot.go(5.5, 0.0), "walk down to the quay")
	await bot.steps([{"press": "confirm"}])
	T.ok(not Game.state.has_flag("home_done"))
	T.ok(await bot.go(-4.3 if van else -3.0, 0.0), "walk west to the bench")
	await bot.follow()
	T.ok(Game.state.has_flag("home_done"))
	await bot.relaunch()
