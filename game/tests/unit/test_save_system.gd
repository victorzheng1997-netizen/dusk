extends RefCounted

const PATH := "user://test_save.json"
const GameScript := preload("res://autoload/game.gd")


func _cleanup() -> void:
	for p in [PATH, PATH + ".tmp", PATH + ".unreadable"]:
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
	w.status = "Burned"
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
	T.eq(back.party[0].status, "Burned")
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
	_write(JSON.stringify({"version": 1, "flags": "x", "party": [{"species_id": 3}, "y"], "case_file": 7, "position": "z", "facing": [1]}))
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
	T.eq(b.enemy.species, "tinclaw")
	T.eq(int(b.enemy.level), 8)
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
