extends RefCounted
## Two Taps: Rook taps their knee and Wick comes back to their side. Anything
## wrong with her ends and she acts again this round. Once a fight, from round 2.

const WICK := ["lunge", "ember_flick", "low_growl", "black_flame"]


## Wick and Gull against one Tinclaw that takes a long time to beat.
func _rules(team := []) -> BattleRules:
	if team.is_empty():
		var wick := Creature.create("wick", 13)
		wick.moves.assign(WICK)
		team = [wick, Creature.create("gull", 12)]
	var foe := {"species": "tinclaw", "level": 11, "health": 6.0, "guard": 4, "plans": {"pinch": 1}}
	return BattleRules.create({"enemies": [foe]}, team, 3)


func _ids(r: BattleRules) -> Array:
	return r.commands("rook").map(func(d): return d.id)


func _taps(ev: Array) -> Dictionary:
	for e in ev:
		if e.t == "rook" and e.id == "taps":
			return e
	return {}


func test_not_in_round_one_then_once():
	var r := _rules()
	T.ok(not "taps" in _ids(r), "not on the list in round one")
	T.eq(r.targets("rook", "taps"), [])
	r.end_round()
	T.ok("taps" in _ids(r), "on Rook's list from round two")
	T.eq(r.targets("rook", "taps"), ["p0"])
	T.ok(not _taps(r.act("rook", "taps", "p0")).is_empty())
	r.end_round()
	T.eq(r.targets("rook", "taps"), [], "once a fight")


func test_wick_acts_again_after_acting():
	var r := _rules()
	r.end_round()
	r.act("p0", "lunge", "e0")
	T.ok(not "p0" in r.left_to_act())
	r.act("rook", "taps", "p0")
	T.ok("p0" in r.left_to_act(), "back for another go")
	r.act("p0", "lunge", "e0")
	T.ok(not "p0" in r.left_to_act(), "and only one more")


func test_wick_gets_two_turns_if_she_has_not_acted():
	var r := _rules()
	r.end_round()
	r.act("rook", "taps", "p0")
	r.act("p0", "lunge", "e0")
	T.ok("p0" in r.left_to_act(), "a second turn")
	r.act("p0", "lunge", "e0")
	T.ok(not "p0" in r.left_to_act())
	r.end_round()
	r.act("p0", "lunge", "e0")
	T.ok(not "p0" in r.left_to_act(), "the extra turn doesn't carry over")


func test_it_ends_her_condition():
	for status in ["Burned", "Soaked", "Shaken", "Asleep"]:
		var r := _rules()
		r.end_round()
		r.units.p0.status = status
		var e := _taps(r.act("rook", "taps", "p0"))
		T.eq(r.units.p0.status, "", status)
		T.eq(e.get("cleared", ""), status)
		T.ok("p0" in r.left_to_act(), status + ": she can act")


func test_not_while_she_is_away():
	var r := _rules()
	r.end_round()
	r.units.p0.hp = 0
	T.eq(r.targets("rook", "taps"), [], "fainted")
	var wick := Creature.create("wick", 13)
	r = _rules([Creature.create("gull", 12), Creature.create("tinclaw", 12), wick])
	r.end_round()
	T.eq(r.targets("rook", "taps"), [], "in reserve")
	T.eq(r.wick(), "")


func test_a_copy_remembers():
	var r := _rules()
	r.end_round()
	r.act("p0", "lunge", "e0")
	r.act("rook", "taps", "p0")
	var c := r.copy()
	T.ok(c.tapped)
	T.eq(c.left_to_act(), r.left_to_act())
	T.eq(c.targets("rook", "taps"), [])


func test_it_costs_no_effort():
	var r := _rules()
	r.end_round()
	var before := r.effort
	T.ok(not _taps(r.act("rook", "taps", "p0")).is_empty(), "it happened")
	T.eq(r.effort, before)


func test_it_ends_exposed_too():
	var r := _rules()
	r.end_round()
	r.units.p0.exposed = 2
	r.act("rook", "taps", "p0")
	T.eq(r.units.p0.exposed, 0)
