extends RefCounted
## Wick learns Behind Me when she steps in front of Rook in Pike's scene, not
## at a level.


## Runs `label` up to its battle, and gives back what the player read.
func _play(s: GameStateData, label: String) -> Array:
	if Game.story.is_empty():
		Game.load_story()
	var run := DlgRunner.new(Game.story, s)
	T.ok(run.start(label), label)
	var said := []
	for i in 80:
		var e := run.next()
		if e.t in ["battle", "end"]:
			break
		if e.t == "narr":
			said.append(e.text)
	return said


func _knows(c: Creature) -> bool:
	return "behind_me" in c.known


func test_wick_no_longer_learns_it_by_level():
	T.ok(not _knows(Creature.create("wick", 15)))
	var w := Creature.create("wick", 12)
	w.gain_xp(15 ** 3)
	T.ok(not _knows(w), "levelling past 13 teaches nothing of it")


func test_pikes_scene_teaches_it_once():
	var s := GameStateData.new()
	s.party.append(Creature.create("wick", 13))
	s.resting.append(Creature.create("gull", 12))
	var said := _play(s, "pike_press")
	T.eq(said.filter(func(t): return t.contains("learns")), ["Wick learns Behind Me."])
	T.ok(_knows(s.party[0]))
	T.ok("behind_me" in s.party[0].unseen, "she already brings four, so the Party page marks it")
	T.ok(s.has_flag("pike_tried"))
	said = _play(s, "pike_press")
	T.eq(said.filter(func(t): return t.contains("learns")), [], "the rematch says nothing")


func test_a_resting_wick_learns_it_too():
	var s := GameStateData.new()
	s.party.append(Creature.create("gull", 12))
	s.resting.append(Creature.create("wick", 13))
	T.ok("Wick learns Behind Me." in _play(s, "pike_press"))
	T.ok(_knows(s.resting[0]))


func test_old_saves_catch_up():
	var w := Creature.create("wick", 14).to_dict()
	var d := {"flags": ["pike_tried"], "party": [w]}
	var s := GameStateData.from_dict(d)
	T.ok(_knows(s.party[0]))
	s = GameStateData.from_dict(s.to_dict())
	T.eq(s.party[0].known.count("behind_me"), 1, "once")
	T.ok(not _knows(GameStateData.from_dict({"flags": [], "party": [w]}).party[0]), "not before the scene")


func test_teach_says_whether_it_was_new():
	var w := Creature.create("wick", 12)
	T.ok(w.teach("behind_me"))
	T.ok(not w.teach("behind_me"))


func test_the_parser_checks_learn():
	T.ok(not DlgParser.parse("=== a\n@learn wick").errors.is_empty())
	T.ok(not DlgParser.parse("=== a\n@learn wick made_up_move").errors.is_empty())
	T.eq(DlgParser.parse("=== a\n@learn wick behind_me").errors, [])


func test_a_taught_move_keeps_its_place_after_loading():
	var w := Creature.create("wick", 13)
	w.teach("behind_me")
	w.gain_xp(14 ** 3 - w.xp)
	var back := Creature.from_dict(JSON.parse_string(JSON.stringify(w.to_dict())))
	T.eq([back.known, back.unseen], [w.known, w.unseen])
