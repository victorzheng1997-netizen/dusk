extends RefCounted
## Save format v2 (3D position and facing) and reading v1 saves. Version 1
## is what both the 2D build and the first 2.5D builds wrote, so its text is
## kept here as fixtures rather than made with today's code.

const PATH := "user://test_save_v2.json"
const V1 := '{"version":1,"flags":["intro_done","met_keeper","lad_quay_won","lad_gone"],"party":[{"species_id":"wick","level":13,"xp":2300,"hp":21,"moves":["ember","lunge"],"status":"","status_turns":0}],"case_file":{"clues":["keepers_lamp","working_late"],"deductions":[]},"map":"harbour","cell":[%s],"facing":[0,-1]}'
const GameScript := preload("res://autoload/game.gd")


func _cleanup() -> void:
	for tail in ["", ".tmp", ".v1", ".v3", ".unreadable", SaveSystem.PREV]:
		if FileAccess.file_exists(PATH + tail):
			DirAccess.remove_absolute(PATH + tail)


func _write(text: String) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _saved(fields: Dictionary) -> GameStateData:
	var s := GameStateData.new()
	s.party.append(Creature.create("wick", 12))
	var d := s.to_dict()
	d.merge(fields, true)
	_write(JSON.stringify(d))
	return SaveSystem.load_state(PATH)


func test_position_and_facing_round_trip():
	var s := GameStateData.new()
	s.party.append(Creature.create("wick", 12))
	s.position = Vector3(-3.1234, 2.0461, -11.875)
	s.facing = Vector2(1, -1).normalized()
	T.eq(s.to_dict().version, 2)
	T.eq(SaveSystem.save(s, PATH), OK)
	var back := SaveSystem.load_state(PATH)
	T.ok(back != null and back.has_position())
	T.ok(back.position.distance_to(s.position) < 0.001, str(back.position))
	T.ok(back.facing.distance_to(s.facing) < 0.001, str(back.facing))
	_cleanup()


func test_unset_position_stays_unset():
	var back := _saved({})
	T.ok(back != null and not back.has_position())
	_cleanup()


func test_damaged_position_keeps_the_story():
	for bad in [null, "x", [], [1, 2], [1, "2", 3], [1, 2, null], {"x": 1}, [1e300, 0, 0]]:
		var back := _saved({"position": bad, "flags": ["met_keeper"]})
		T.ok(back != null and back.has_flag("met_keeper"), "story kept for %s" % str(bad))
		T.ok(back != null and not back.has_position(), "no position from %s" % str(bad))
	for bad in [null, "x", [0, 0], [1], [1, "0"], [1e300, 0]]:
		var back := _saved({"position": [1, 0, 1], "facing": bad})
		T.ok(back != null and back.has_position(), "position kept for facing %s" % str(bad))
		T.ok(back != null and back.facing.is_equal_approx(Vector2.DOWN), "default facing for %s" % str(bad))
	_cleanup()


func test_damaged_records_never_raise():
	var wick := {"species_id": "wick", "level": 12}
	for fields in [
		{"party": [wick.merged({"level": []})]},
		{"party": [wick.merged({"xp": {}, "hp": null, "moves": null, "status_turns": "x"})]},
		{"case_file": {"clues": null, "deductions": null}},
		{"case_file": {"clues": 3, "deductions": {"d_sabotage": 1}}},
	]:
		T.ok(_saved(fields) != null, str(fields))
	_cleanup()


func test_v1_saves_keep_everything_but_the_grid_cell():
	for cell in ["-1,-1", "43,7"]:
		_write(V1 % cell)
		var s := SaveSystem.load_state(PATH)
		T.ok(s != null, "v1 loads")
		if s == null:
			continue
		T.ok(s.has_flag("lad_gone") and s.has_flag("met_keeper"))
		T.eq(s.case_file.clues, ["keepers_lamp", "working_late"])
		T.eq(s.party.size(), 1)
		T.eq(s.party[0].level, 13)
		T.eq(s.party[0].hp, 21)
		T.eq(s.party[0].xp, 2300)
		T.ok(not s.has_position(), "a 2D cell is not a place on the quay")
	_cleanup()


func test_reading_v1_leaves_the_file_alone():
	_write(V1 % "43,7")
	var before := FileAccess.get_file_as_string(PATH)
	SaveSystem.load_state(PATH)
	T.eq(FileAccess.get_file_as_string(PATH), before)
	T.ok(not FileAccess.file_exists(PATH + ".v1"))
	_cleanup()


## The old builds can't read v2, and overwriting is the only moment the v1
## file would be lost.
func test_first_save_over_v1_keeps_a_copy():
	_write(V1 % "43,7")
	var before := FileAccess.get_file_as_string(PATH)
	var s := SaveSystem.load_state(PATH)
	T.eq(SaveSystem.save(s, PATH), OK)
	T.eq(FileAccess.get_file_as_string(PATH + ".v1"), before)
	T.eq(int(JSON.parse_string(FileAccess.get_file_as_string(PATH)).version), 2)
	T.eq(SaveSystem.save(s, PATH), OK)
	T.eq(FileAccess.get_file_as_string(PATH + ".v1"), before, "later saves leave the copy")
	T.ok(not FileAccess.file_exists(PATH + ".v2"), "no copies of current saves")
	_cleanup()


func test_unreadable_saves_are_kept_too():
	for row in [['{"version":3,"future":true}', ".v3"], ["{broken", ".unreadable"], ['{"version":"x"}', ".unreadable"]]:
		_write(row[0])
		T.eq(SaveSystem.load_state(PATH), null)
		var s := GameStateData.new()
		s.party.append(Creature.create("wick", 12))
		T.eq(SaveSystem.save(s, PATH), OK)
		T.eq(FileAccess.get_file_as_string(PATH + row[1]), row[0])
		_cleanup()


func test_game_offers_continue_for_v1():
	_write(V1 % "43,7")
	var g = GameScript.new()
	g.save_path = PATH
	T.ok(g.has_save())
	T.ok(g.continue_game())
	T.ok(g.state.has_flag("lad_gone"))
	g.free()
	_cleanup()


func test_saving_signal_lets_the_map_record_rook():
	_cleanup()
	var g = GameScript.new()
	g.save_path = PATH
	g.new_game()
	g.saving.connect(func(): g.state.position = Vector3(1, 0, 2))
	T.eq(g.save_now(), OK)
	T.eq(SaveSystem.load_state(PATH).position, Vector3(1, 0, 2))
	g.free()
	_cleanup()


func test_suite_never_points_at_the_players_save():
	T.ok(Game.save_path != "user://save.json", Game.save_path)


func _friend(id: String, level := 10) -> Dictionary:
	return Creature.create(id, level).to_dict()


## Wick goes where Rook goes, even in a save that lost track of her.
func test_wick_always_travels():
	var s := _saved({"party": [_friend("gull")], "resting": [_friend("wick", 15)]})
	T.eq(s.party[0].species_id, "wick", "back from Ada's, at the front")
	T.eq(s.party[0].level, 15, "as she was")
	T.ok(not s.resting.any(func(c): return c.species_id == "wick"))
	s = _saved({"party": [_friend("gull", 18)], "resting": []})
	T.eq(s.party[0].species_id, "wick", "rejoins when missing")
	T.eq(s.party[0].level, 18, "at the party's level")
	s = _saved({"party": [_friend("gull", 5)], "resting": []})
	T.eq(s.party[0].level, 12, "never below where she starts")
	_cleanup()


func test_a_friend_appears_once():
	var s := _saved({"party": [_friend("wick", 12), _friend("gull"), _friend("gull")], "resting": [_friend("gull"), _friend("tinclaw")]})
	var ids: Array = (s.party + s.resting).map(func(c): return c.species_id)
	T.eq(ids.count("gull"), 1)
	T.eq(ids.count("wick"), 1)
	T.ok("tinclaw" in ids)
	_cleanup()


func test_the_party_never_exceeds_four():
	var many := [_friend("wick", 12)]
	for id in ["gull", "tinclaw", "haarmoth", "kilnback", "fenlure"]:
		many.append(_friend(id))
	var s := _saved({"party": many, "resting": []})
	T.eq(s.party.size(), DlgRunner.PARTY_MAX)
	T.eq(s.party[0].species_id, "wick")
	T.eq(s.resting.map(func(c): return c.species_id), ["kilnback", "fenlure"], "the extras rest at Ada's")
	_cleanup()
