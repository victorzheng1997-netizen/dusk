extends RefCounted

const PATH := "user://test_save.json"
const GameScript := preload("res://autoload/game.gd")


func _cleanup() -> void:
	for p in [PATH, PATH + ".tmp", PATH + ".unreadable", PATH + SaveSystem.PREV]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _write(text: String) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_save_load_roundtrip():
	var s := GameStateData.new()
	s.set_flag("met_keeper")
	s.case_file.add_clue("new_boards")
	s.case_file.add_clue("sawn_planks")
	s.case_file.try_deduce("new_boards", "sawn_planks")
	var w := Creature.create("wick", 12)
	w.hp = 17
	w.gain_xp(100)
	s.party.append(w)
	s.map = "harbour"
	s.position = Vector3(9, 0, 1)
	s.facing = Vector2.RIGHT
	T.eq(SaveSystem.save(s, PATH), OK)
	var back := SaveSystem.load_state(PATH)
	T.ok(back != null)
	T.ok(back.has_flag("met_keeper"))
	T.eq(back.case_file.clues, ["new_boards", "sawn_planks"])
	T.eq(back.case_file.deductions, ["d_sabotage"])
	T.eq(back.party[0].hp, 17)
	T.eq(back.party[0].xp, w.xp)
	T.eq(back.party[0].moves, w.moves)
	T.eq(back.map, "harbour")
	T.eq(back.position, Vector3(9, 0, 1))
	T.eq(back.facing, Vector2.RIGHT)
	_cleanup()


func test_missing_file_returns_null():
	_cleanup()
	T.eq(SaveSystem.load_state(PATH), null)


func test_corrupt_file_returns_null():
	_write("{not json")
	T.eq(SaveSystem.load_state(PATH), null)
	_write("[1, 2, 3]")
	T.eq(SaveSystem.load_state(PATH), null)
	_write("")
	T.eq(SaveSystem.load_state(PATH), null)
	_cleanup()


func test_wrong_version_returns_null():
	var d := GameStateData.new().to_dict()
	d.version = GameStateData.SAVE_VERSION + 1
	_write(JSON.stringify(d))
	T.eq(SaveSystem.load_state(PATH), null)
	d.erase("version")
	_write(JSON.stringify(d))
	T.eq(SaveSystem.load_state(PATH), null)
	_cleanup()


func test_garbage_fields_do_not_crash():
	_write(JSON.stringify({"version": 2, "flags": "x", "party": [{"species_id": 3}, "y"], "case_file": 7, "position": "z", "facing": [1]}))
	T.eq(SaveSystem.load_state(PATH), null, "garbage is rejected, not half-loaded")
	_cleanup()


func test_new_game_defaults():
	var g = GameScript.new()
	g.new_game()
	T.eq(g.state.party.size(), 1)
	T.eq(g.state.party[0].species_id, "wick")
	T.eq(g.state.party[0].level, 12)
	T.ok(not g.state.has_position(), "the map picks the spawn")
	T.eq(g.state.map, "harbour")
	T.eq(g.state.case_file.clues.size(), 0)
	g.free()


func test_continue_and_has_save():
	_cleanup()
	var g = GameScript.new()
	g.save_path = PATH
	T.ok(not g.has_save())
	T.ok(not g.continue_game())
	g.new_game()
	g.state.set_flag("x")
	T.eq(g.save_now(), OK)
	T.ok(g.has_save())
	g.new_game()
	T.ok(g.continue_game())
	T.ok(g.state.has_flag("x"))
	_write("{broken")
	T.ok(not g.has_save(), "corrupt save greys out Continue")
	g.new_game()
	T.eq(g.state.party.size(), 1, "new game still works")
	g.free()
	_cleanup()


func test_make_deduction_sets_flag_and_emits():
	var g = GameScript.new()
	g.new_game()
	var got := []
	g.deduction_made.connect(func(id): got.append(id))
	g.state.case_file.add_clue("new_boards")
	g.state.case_file.add_clue("sawn_planks")
	T.eq(g.make_deduction("keepers_lamp", "new_boards"), "")
	T.eq(g.make_deduction("sawn_planks", "new_boards"), "d_sabotage")
	T.ok(g.state.has_flag("ded_sabotage"))
	T.eq(got, ["d_sabotage"])
	T.eq(g.make_deduction("new_boards", "sawn_planks"), "", "already made")
	g.free()


func test_busy_signal():
	var g = GameScript.new()
	var got := []
	g.busy_changed.connect(func(b): got.append(b))
	g.busy = true
	g.busy = true
	g.busy = false
	T.eq(got, [true, false])
	g.free()


func test_battle_data():
	var b := GameData.battle("lad_quay")
	T.eq(b.enemies[0].species, "tinclaw")
	T.eq(int(b.enemies[0].level), 8)
	T.ok(b.tutorial)
	for id in ["rook", "wick", "gull", "keeper", "lad"]:
		T.ok(GameData.speaker(id).has("name"), id)


# Review (important): a scene started without the title has no party; its
# autosave must not replace the player's save with one that won't load.
func test_autosave_skips_a_state_with_no_party():
	var old := Game.save_path
	var old_state := Game.state
	Game.save_path = "user://test_empty_party_save.json"
	if FileAccess.file_exists(Game.save_path):
		DirAccess.remove_absolute(Game.save_path)
	Game.state = GameStateData.new()
	Game.autosave()
	T.ok(not FileAccess.file_exists(Game.save_path), "no save with an empty party")
	Game.state = old_state
	Game.save_path = old


func _state(flag: String) -> GameStateData:
	var s := GameStateData.new()
	s.party.append(Creature.create("wick", 12))
	s.set_flag(flag)
	return s


## Each save keeps the one before it, so one damaged file never costs the game.
func test_saving_keeps_the_previous_good_save():
	_cleanup()
	SaveSystem.save(_state("first"), PATH)
	T.ok(not FileAccess.file_exists(PATH + SaveSystem.PREV), "nothing to keep on the first save")
	SaveSystem.save(_state("second"), PATH)
	var prev := SaveSystem.load_state(PATH + SaveSystem.PREV)
	T.ok(prev != null and prev.has_flag("first"), "the first save waits beside the second")
	T.ok(SaveSystem.load_state(PATH).has_flag("second"))
	_cleanup()


func test_a_damaged_save_falls_back_to_the_one_before():
	_cleanup()
	SaveSystem.save(_state("first"), PATH)
	SaveSystem.save(_state("second"), PATH)
	_write("{damaged")
	var back := SaveSystem.load_state(PATH)
	T.ok(back != null and back.has_flag("first"), "the earlier copy opens instead")
	T.ok(SaveSystem.recovered(PATH), "and the game knows it did")
	_cleanup()
	T.eq(SaveSystem.load_state(PATH), null, "a save the player deleted stays deleted")


func test_a_damaged_save_never_replaces_the_earlier_copy():
	_cleanup()
	SaveSystem.save(_state("first"), PATH)
	SaveSystem.save(_state("second"), PATH)
	_write("{damaged")
	SaveSystem.save(_state("third"), PATH)
	T.ok(SaveSystem.load_state(PATH + SaveSystem.PREV).has_flag("first"), "the good copy survives")
	T.ok(SaveSystem.load_state(PATH).has_flag("third"))
	T.ok(not SaveSystem.recovered(PATH))
	_cleanup()


## A save from a newer Dusk isn't damaged. Opening the copy before it would
## quietly lose the newer progress, so it opens nothing and says why.
func test_a_newer_save_never_falls_back_to_the_one_before():
	_cleanup()
	SaveSystem.save(_state("first"), PATH)
	SaveSystem.save(_state("second"), PATH)
	var newer := _state("third").to_dict()
	newer.version = GameStateData.SAVE_VERSION + 1
	_write(JSON.stringify(newer))
	T.ok(SaveSystem.newer(PATH))
	T.eq(SaveSystem.load_state(PATH), null, "the earlier copy stays put")
	T.ok(not SaveSystem.recovered(PATH))
	T.ok(not SaveSystem.newer(PATH + SaveSystem.PREV), "an ordinary save isn't newer")
	T.ok(not SaveSystem.newer("user://no_such_save.json"))
	_write("{damaged")
	T.ok(not SaveSystem.newer(PATH), "damaged is not newer")
	_cleanup()


func test_continue_from_the_earlier_copy_says_so_once():
	var old_path := Game.save_path
	var old_state := Game.state
	Game.save_path = PATH
	_cleanup()
	SaveSystem.save(_state("first"), PATH)
	SaveSystem.save(_state("second"), PATH)
	_write("{damaged")
	Game.take_notice()
	T.ok(Game.continue_game())
	T.ok(Game.state.has_flag("first"))
	T.eq(Game.take_notice(), "Your last save was damaged, so this is the one before it.")
	T.eq(Game.take_notice(), "", "said once")
	_cleanup()
	Game.save_path = old_path
	Game.state = old_state


## A full disk mustn't let the player think they're saved. Said once, not at
## every autosave, and again only after a save has worked.
func test_a_failed_autosave_says_so_once():
	var old_path := Game.save_path
	var old_state := Game.state
	var bad := "user://no_such_folder/test_save.json"
	Game.state = _state("x")
	Game.take_notice()
	Game.save_path = bad
	Game.autosave()
	T.eq(Game.take_notice(), Game.SAVE_FAILED)
	Game.autosave()
	T.eq(Game.take_notice(), "", "not again while it keeps failing")
	Game.save_path = PATH
	Game.autosave()
	Game.save_path = bad
	Game.autosave()
	T.eq(Game.take_notice(), Game.SAVE_FAILED, "a new failure after a save worked")
	_cleanup()
	Game.save_path = old_path
	Game.state = old_state
