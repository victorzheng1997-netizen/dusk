extends RefCounted

const SCRIPT := """
=== a
keeper(wary): One.
> Two.
@end
=== branch
@if met -> b
rook: Not met.
@end
=== b
rook: Met.
=== pick
* Left -> l
* Right -> r
=== l
> Went left.
=== r
> Went right.
=== clues
@clue keepers_lamp
@clue keepers_lamp
@clue made_up
> Done.
=== fall
> Only line.
=== events
@set seen
@clear seen
@battle lad_quay
@befriend gull 8
@pose wick growl
@icon wick alert
"""


func _runner(state := GameStateData.new()) -> DlgRunner:
	var parsed := DlgParser.parse(SCRIPT)
	T.eq(parsed.errors, [])
	return DlgRunner.new(parsed.nodes, state)


func test_runs_lines_in_order():
	var r := _runner()
	T.ok(r.start("a"))
	T.eq(r.next(), {"t": "line", "speaker": "keeper", "mood": "wary", "text": "One."})
	T.eq(r.next(), {"t": "narr", "text": "Two."})
	T.eq(r.next(), {"t": "end"})


func test_set_and_if_branching():
	var s := GameStateData.new()
	var r := _runner(s)
	r.start("branch")
	T.eq(r.next().text, "Not met.")
	r.next()
	s.set_flag("met")
	r.start("branch")
	T.eq(r.next().text, "Met.")


func test_set_clear_and_events():
	var s := GameStateData.new()
	var r := _runner(s)
	r.start("events")
	T.eq(r.next(), {"t": "battle", "id": "lad_quay"})
	T.ok(not s.has_flag("seen"), "cleared after set")
	T.eq(r.next(), {"t": "befriend", "species": "gull", "level": 8})
	T.eq(r.next(), {"t": "pose", "actor": "wick", "pose": "growl"})
	T.eq(r.next(), {"t": "icon", "actor": "wick", "icon": "alert"})
	T.eq(r.next(), {"t": "end"})


func test_choice_then_choose():
	var r := _runner()
	r.start("pick")
	var e := r.next()
	T.eq(e.t, "choice")
	T.eq(e.options.size(), 2)
	r.choose(1)
	T.eq(r.next().text, "Went right.")


func test_choose_out_of_range_ignored():
	var r := _runner()
	r.start("pick")
	r.next()
	r.choose(5)
	r.choose(-1)
	T.eq(r.next().t, "choice", "still pending")
	r.choose(0)
	T.eq(r.next().text, "Went left.")


func test_choose_without_pending_choice_ignored():
	var r := _runner()
	r.start("a")
	r.choose(0)
	T.eq(r.next().text, "One.")


func test_clue_event_only_when_new():
	var s := GameStateData.new()
	var r := _runner(s)
	r.start("clues")
	T.eq(r.next(), {"t": "clue", "id": "keepers_lamp"})
	T.eq(r.next(), {"t": "narr", "text": "Done."})
	T.ok(s.case_file.has_clue("keepers_lamp"))


func test_start_while_active_rejected():
	var r := _runner()
	T.ok(r.start("a"))
	T.ok(not r.start("fall"))
	T.eq(r.next().text, "One.", "first dialogue continues")
	T.ok(not _runner().start("no_such_label"))


func test_end_and_fall_off_end():
	var r := _runner()
	r.start("a")
	r.next()
	r.next()
	T.eq(r.next(), {"t": "end"})
	T.ok(not r.is_active())
	r.start("fall")
	T.ok(r.is_active())
	r.next()
	T.eq(r.next(), {"t": "end"})
	T.ok(not r.is_active())
	T.eq(r.next(), {"t": "end"}, "next after end stays ended")


func test_goto_loop_guard():
	T.allow_errors()
	var parsed := DlgParser.parse("=== x\n@goto x")
	var r := DlgRunner.new(parsed.nodes, GameStateData.new())
	r.start("x")
	T.eq(r.next(), {"t": "end"})


func test_state_roundtrip():
	var s := GameStateData.new()
	s.set_flag("met")
	s.set_flag("off", false)
	s.map = "pier"
	s.position = Vector3(4, 0, 7)
	s.facing = Vector2.LEFT
	s.party.append(Creature.create("wick", 12))
	s.case_file.add_clue("new_boards")
	var d = JSON.parse_string(JSON.stringify(s.to_dict()))
	T.eq(d.version, GameStateData.SAVE_VERSION)
	var back := GameStateData.from_dict(d)
	T.ok(back.has_flag("met"))
	T.ok(not back.has_flag("off"))
	T.eq(back.map, "pier")
	T.eq(back.position, Vector3(4, 0, 7))
	T.eq(back.facing, Vector2.LEFT)
	T.eq(back.party.size(), 1)
	T.eq(back.party[0].level, 12)
	T.ok(back.case_file.has_clue("new_boards"))


func test_heal_restores_the_whole_party():
	var s := GameStateData.new()
	for id in ["wick", "gull"]:
		s.party.append(Creature.create(id, 10))
	s.party[0].hp = 0
	s.party[1].hp = 3
	var r := DlgRunner.new(DlgParser.parse("=== a\n@heal\n> Better.").nodes, s)
	T.ok(r.start("a"))
	T.eq(r.next(), {"t": "heal"})
	for c in s.party:
		T.eq(c.hp, c.max_hp())
	T.eq(r.next().text, "Better.")
	T.eq(DlgParser.parse("=== a\n@heal wick").errors.size(), 1)


# Every reply ends with Rook and Wick checking each other over, and the
# next fight starts with everyone on their feet.
func test_the_party_recovers_after_pike():
	for reply in 2:
		var s := GameStateData.new()
		s.party.append(Creature.create("wick", 12))
		s.party.append(Creature.create("gull", 10))
		s.party[0].hp = 0
		s.party[1].hp = 2
		var r := DlgRunner.new(Game.story, s)
		T.ok(r.start("pike_after"))
		for i in 80:
			var event := r.next()
			if event.t == "end":
				break
			if event.t == "choice":
				r.choose(reply)
		T.ok(not r.is_active())
		for c in s.party:
			T.eq(c.hp, c.max_hp())


func test_some_options_wait_for_a_flag():
	var parsed := DlgParser.parse("=== a\n* One -> b\n* [met] Two -> c\n* [seen_bellfry] Three -> b\n=== b\n> B.\n=== c\n> C.\n=== none\n* [met] Two -> c\n> On.")
	T.eq(parsed.errors, [])
	var state := GameStateData.new()
	var r := DlgRunner.new(parsed.nodes, state)
	r.start("a")
	T.eq(r.next().options.map(func(o): return o.text), ["One"])
	T.eq(r.next().options.size(), 1, "asking again changes nothing")
	state.set_flag("met")
	state.guide.encounter("bellfry", "cannery")
	r = DlgRunner.new(parsed.nodes, state)
	r.start("a")
	T.eq(r.next().options.map(func(o): return o.text), ["One", "Two", "Three"])
	r.choose(1)
	T.eq(r.next().text, "C.")
	r = DlgRunner.new(parsed.nodes, GameStateData.new())
	r.start("none")
	T.eq(r.next().text, "On.", "nothing to choose, so it carries on")
