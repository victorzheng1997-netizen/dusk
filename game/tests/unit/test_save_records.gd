extends RefCounted
## Save positions, damaged records and party rules.

const PATH := "user://test_save_records.json"
const GameScript := preload("res://autoload/game.gd")


func _cleanup() -> void:
	for tail in ["", ".tmp", ".v3", ".unreadable", SaveSystem.PREV]:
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


func test_unreadable_saves_are_kept_too():
	for row in [['{"version":3,"future":true}', ".v3"], ["{broken", ".unreadable"], ['{"version":"x"}', ".unreadable"]]:
		_write(row[0])
		T.eq(SaveSystem.load_state(PATH), null)
		var s := GameStateData.new()
		s.party.append(Creature.create("wick", 12))
		T.eq(SaveSystem.save(s, PATH), OK)
		T.eq(FileAccess.get_file_as_string(PATH + row[1]), row[0])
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
