extends RefCounted
## Every rule of a fight, with no screen. The design is in
## docs/superpowers/specs/2026-12-13-dusk-battle-rework-design.md.

const WICK := ["lunge", "ember_flick", "low_growl", "black_flame"]
const GULL := ["peck", "gust", "mourning_cry", "squall"]


func test_rescue_reserve_scaling():
	var b := GameData.battle("cost_coyle")
	var pair := [Creature.create("wick", 15), Creature.create("gull", 14)]
	var small := [Creature.create("haarmoth", 13), Creature.create("reedveil", 13)]
	var big := [Creature.create("cairnram", 14), Creature.create("breakwater", 14)]
	var base := BattleRules.create(b, pair, 1)
	var light := BattleRules.create(b, pair + small, 1)
	var heavy := BattleRules.create(b, pair + big, 1)
	for id in ["e0", "e1"]:
		T.ok(base.units[id].might < light.units[id].might and light.units[id].might < heavy.units[id].might)
		T.ok(base.units[id].top < light.units[id].top and light.units[id].top < heavy.units[id].top)


func _friend(species: String, level: int, moves: Array) -> Creature:
	var c := Creature.create(species, level)
	c.moves.assign(moves)
	return c


func _team(extra := []) -> Array:
	return [_friend("wick", 13, WICK), _friend("gull", 12, GULL)] + extra


func _foe(species: String, plans: Dictionary, more := {}) -> Dictionary:
	var d := {"species": species, "level": 11, "health": 1.7, "guard": 4, "plans": plans}
	d.merge(more, true)
	return d


## Tinclaw and Greywing unless told otherwise, so both types of weakness are
## about.
func _rules(foes := [], team := [], more := {}) -> BattleRules:
	var b := {"enemies": foes if not foes.is_empty() else [_foe("tinclaw", {"pinch": 1}), _foe("gull", {"gust": 1})]}
	b.merge(more)
	return BattleRules.create(b, team if not team.is_empty() else _team(), 3)


func _of(ev: Array, t: String) -> Array:
	return ev.filter(func(e): return e.t == t)


## Points every plan at one place, so a test doesn't hang on luck.
func _aim(r: BattleRules, place: int) -> void:
	for u in r.foes():
		for p in u.plans:
			p.place = place


# Rounds and effort -----------------------------------------------------------

func test_everyone_acts_once_in_any_order():
	var r := _rules()
	T.eq(r.left_to_act(), ["rook", "p0", "p1"])
	T.ok(not r.act("p1", "peck", "e0").is_empty())
	T.ok(r.act("p1", "peck", "e0").is_empty(), "twice in one round")
	T.ok(not r.act("rook", "read", "e0").is_empty())
	T.ok(not r.act("p0", "lunge", "e1").is_empty())
	T.eq(r.left_to_act(), [])
	r.end_round()
	T.eq(r.left_to_act().size(), 3)


func test_effort_builds_spends_and_stops_at_five():
	var r := _rules()
	T.eq(r.effort, 1)
	r.act("p0", "lunge", "e0")
	T.eq(r.effort, 2)
	r.act("p1", "mourning_cry", "e1")
	T.eq(r.effort, 0)
	r.end_round()
	T.eq(r.effort, 1)
	T.eq(r.targets("p0", "black_flame"), [], "costs 3")
	r.effort = 5
	r.act("p0", "lunge", "e0")
	T.eq(r.effort, 5)
	T.eq(_rules([], [], {"effort": 0}).effort, 0)


func test_nothing_misses_and_the_same_hit_always_does_the_same():
	var seen := {}
	for i in 20:
		var r := BattleRules.create({"enemies": [_foe("tinclaw", {"pinch": 1})]}, _team(), i)
		seen[_of(r.act("p0", "lunge", "e0"), "hit")[0].amount] = true
	T.eq(seen.size(), 1)


func test_winning_and_losing():
	var r := _rules()
	r.units.e0.hp = 1
	r.units.e1.hp = 1
	r.act("p0", "lunge", "e0")
	T.eq(r.result, "")
	T.eq(_of(r.act("p1", "peck", "e1"), "end").size(), 1)
	T.eq(r.result, "won")
	T.eq(r.left_to_act(), [])
	r = _rules()
	r.units.p0.hp = 1
	r.units.p1.hp = 1
	_aim(r, 0)
	T.eq(_of(r.end_round(), "faint").size(), 2, "the second one turns on whoever's left")
	T.eq(r.result, "lost")
	T.eq(_rules([], [_friend("wick", 12, WICK)]).left_to_act(), ["rook", "p0"])


func test_the_fight_is_written_back_to_the_party():
	var team := _team()
	var r := _rules([], team)
	var full: int = team[0].hp
	_aim(r, 0)
	r.end_round()
	T.eq(team[0].hp, full)
	r.settle()
	T.eq(team[0].hp, r.units.p0.hp)
	T.ok(team[0].hp < full)


# Guard, sleep and Alert ------------------------------------------------------

func test_only_hits_they_are_weak_to_wear_guard():
	var r := _rules()
	r.act("p0", "lunge", "e0")          # Nature into Rock
	T.eq(r.units.e0.guard, 3)
	r.act("p1", "gust", "e0")           # Wind into Rock
	T.eq(r.units.e0.guard, 3)
	r.end_round()
	r.act("p0", "low_growl", "all")     # Dark, but not a hit
	T.eq(r.units.e1.guard, 4)
	# Black Flame takes one more than a weakness does.
	r = _rules([_foe("bellfry", {"gust": 1}, {"guard": 6})], [], {"effort": 5})
	r.act("p0", "black_flame", "e0")
	T.eq(r.units.e0.guard, 4)


func test_weakness_shows_after_a_telling_hit_or_a_read():
	var r := _rules()
	T.ok(not r.units.e0.known)
	r.act("p0", "lunge", "e0")
	T.ok(r.units.e0.known)
	r.act("rook", "read", "e1")
	T.ok(r.units.e1.known)
	r.act("p1", "peck", "e1")           # resisted, but it was read
	T.eq(r.units.e1.guard, 3)
	T.ok(not r.units.e1.marked)


func test_breaking_guard_costs_one_move_and_opens_it_until_the_end_of_next_round():
	var r := _rules([_foe("tinclaw", {"pinch": 1})])
	var shut: int = r.hit(r.units.p1, "peck", r.units.e0).amount
	r.units.e0.guard = 1
	var ev := r.act("p0", "lunge", "e0")
	T.ok(_of(ev, "broken")[0].stopped)
	T.ok(r.hit(r.units.p1, "peck", r.units.e0).amount >= floori(shut * 1.3))
	ev = r.end_round()
	T.eq(_of(ev, "lost").size(), 1)
	T.eq(_of(ev, "hit").size(), 0)
	T.eq(r.units.e0.open, 1)
	r.act("p0", "lunge", "e0")
	T.eq(r.units.e0.guard, 0, "nothing left to wear down")
	ev = r.end_round()
	T.eq(_of(ev, "hit").size(), 1, "it acts while open")
	T.eq(r.units.e0.guard, r.units.e0.full_guard)


func test_a_lone_boss_loses_one_of_its_two_moves():
	var r := _rules([_foe("drownbell", {"lunge": 1}, {"acts": 2})])
	T.eq(r.units.e0.plans.size(), 2)
	r.units.e0.guard = 1
	r.act("p0", "lunge", "e0")
	var ev := r.end_round()
	T.eq(_of(ev, "lost").size(), 1)
	T.eq(_of(ev, "hit").size(), 1)


func test_sleep_stops_a_move_and_a_hit_gives_it_back():
	var r := _rules([], [], {"effort": 5})
	r.act("p1", "mourning_cry", "e0")
	T.eq(r.units.e0.plans[0].stopped, "asleep")
	T.eq(r.forecast().e0, [[]])
	var hit: Dictionary = _of(r.act("p0", "lunge", "e0"), "hit")[0]
	T.eq(hit.combo, "pounce")
	T.eq(r.units.e0.status, "")
	T.eq(r.units.e0.plans[0].stopped, "")
	T.eq(r.units.e0.guard, 2, "weak to it, and a combo")
	T.eq(_of(r.end_round(), "lost").size(), 0)


func test_nothing_is_stopped_two_rounds_running():
	var r := _rules([_foe("tinclaw", {"pinch": 1})], [], {"effort": 5})
	r.act("p1", "mourning_cry", "e0")
	T.eq(_of(r.end_round(), "hit").size(), 0)
	T.ok(r.units.e0.alert)
	r.effort = 5
	T.ok(not _of(r.act("p1", "mourning_cry", "e0"), "status")[0].stopped)
	T.eq(r.units.e0.status, "Asleep", "it still dozes off, so it can be pounced on")
	r.units.e0.guard = 1
	r.act("p0", "lunge", "e0")
	T.eq(r.units.e0.open, 2)
	T.eq(_of(r.end_round(), "hit").size(), 1)
	T.ok(not r.units.e0.alert)


func test_waking_one_stops_counting_as_stopped():
	var r := _rules([_foe("tinclaw", {"pinch": 1})], [], {"effort": 5})
	r.act("p1", "mourning_cry", "e0")
	r.act("p0", "lunge", "e0")
	r.end_round()
	T.ok(not r.units.e0.alert)


func test_a_heavy_move_takes_two_rounds_and_can_be_stopped():
	for stop in [false, true]:
		var r := _rules([_foe("gull", {"climb": 1})], [], {"effort": 5})
		T.eq(r.units.e0.plans[0].move, "climb")
		r.end_round()
		T.eq(r.units.e0.plans[0].move, "dive")
		if stop:
			r.act("p1", "mourning_cry", "e0")
		T.eq(_of(r.end_round(), "hit").size(), 0 if stop else 1)
		T.eq(r.units.e0.plans[0].move, "climb", "back to the start either way")


# Rook ------------------------------------------------------------------------

func test_steady_helps_the_next_attack_only():
	var r := _rules()
	var plain: int = r.hit(r.units.p0, "lunge", r.units.e0).amount
	r.units.p0.status = "Shaken"
	r.act("rook", "steady", "p0")
	T.eq(r.units.p0.status, "")
	T.ok(absi(r.hit(r.units.p0, "lunge", r.units.e0).amount - roundi(plain * 1.5)) <= 1)
	r.act("p0", "lunge", "e0")
	T.ok(not r.units.p0.steady)


func test_stepping_in_takes_the_other_ones_hits():
	var r := _rules([_foe("tinclaw", {"pinch": 1})])
	_aim(r, 0)
	var own: int = r.hit(r.units.e0, "pinch", r.units.p1).amount
	r.act("rook", "call", "p1")
	T.eq(r.lands_on(r.units.e0.plans[0]), "p1")
	var hit: Dictionary = _of(r.end_round(), "hit")[0]
	T.eq(hit.target, "p1")
	T.ok(hit.amount < own)
	T.eq(r.cover, "")
	# A hit already coming their way isn't softened.
	_aim(r, 1)
	r.act("rook", "call", "p1")
	r.effort = 5
	T.eq(_of(r.end_round(), "hit")[0].amount, own)


func test_stepping_in_and_bracing_do_not_add_up():
	var tin := _friend("tinclaw", 11, ["pinch", "brine_spray", "shell_up"])
	var r := _rules([_foe("gull", {"gust": 1})], [_friend("wick", 13, WICK), tin])
	_aim(r, 0)
	r.act("p1", "shell_up", "self")
	var braced: int = r.hit(r.units.e0, "gust", r.units.p1).amount
	r.act("rook", "call", "p1")
	T.eq(_of(r.end_round(), "hit")[0].amount, braced)


func test_stepping_in_does_not_stop_a_move_that_hits_everyone():
	var r := _rules([_foe("drownbell", {"toll": 1})])
	r.act("rook", "call", "p1")
	T.eq(_of(r.end_round(), "hit").map(func(e): return e.target), ["p0", "p1"])


func test_patching_up():
	var r := _rules([], [], {"effort": 5})
	T.eq(r.targets("rook", "patch"), [])
	r.units.p0.hp = 5
	r.units.p0.status = "Burned"
	r.act("rook", "patch", "p0")
	T.eq(r.units.p0.hp, 5 + roundi(r.units.p0.top * 0.45))
	T.eq(r.units.p0.status, "")
	r.end_round()
	r.effort = 5
	r.units.p1.hp = 0
	T.ok(_of(r.act("rook", "patch", "p1"), "rook")[0].revived)
	T.ok(not "p1" in r.left_to_act(), "up, but not in time to act")
	r.end_round()
	r.effort = 5
	T.eq(r.targets("rook", "patch"), [], "twice a fight")


func test_confront_needs_something_found_out():
	var r := _rules([], [], {"helper": {"every": 1, "bonus": 1.5}})
	T.ok(r.helping)
	T.eq(r.targets("rook", "confront"), [])
	var row: Dictionary = r.commands("rook").back()
	T.eq([row.id, row.ok], ["confront", false])
	var before: int = r.forecast().e0[0][0].amount
	r.can_confront = true
	r.act("rook", "confront", "none")
	T.eq([r.units.e0.guard, r.units.e1.guard], [3, 3])
	T.ok(r.forecast().e0[0][0].amount < before)
	r.end_round()
	T.ok(not r.helping)
	T.eq(r.targets("rook", "confront"), [])


func test_rook_alone_with_one_creature_is_not_offered_step_in():
	var r := _rules([], [_friend("wick", 12, WICK)])
	T.eq(r.commands("rook").map(func(d): return d.id), ["read", "steady", "patch", "confront"], "Two Taps waits for round two")


# Conditions ------------------------------------------------------------------

func test_burn_ticks_and_flares_once():
	var r := _rules()
	r.act("p0", "ember_flick", "e1")
	T.eq(r.units.e1.status, "Burned")
	var hit: Dictionary = _of(r.act("p1", "gust", "e1"), "hit")[0]
	T.eq(hit.combo, "flare")
	T.eq(r.units.e1.status, "", "the flare puts it out")
	r.end_round()
	r.act("p0", "ember_flick", "e1")
	T.eq(_of(r.end_round(), "burn").size(), 1)


## Whoever starts it, it hurts at the end of three rounds.
func test_a_burn_lasts_three_rounds_on_either_side():
	for on in ["p0", "e1"]:
		var r := _rules()
		var from: String = "e1" if on == "p0" else "p0"
		r._afflict(r.units[from], r.units[on], "Burned", [])
		for u in r.foes():
			u.plans = []
		T.eq([0, 1, 2, 3, 4].map(func(_i):
			var ev := []
			r._tick(ev)
			return _of(ev, "burn").size()).count(1), 3, on)


func test_a_new_condition_replaces_the_old():
	var r := _rules()
	r.act("p0", "ember_flick", "e1")
	r.end_round()
	r.act("p0", "low_growl", "all")
	T.eq(r.units.e1.status, "Shaken")


func test_shaken_lasts_two_of_their_rounds_on_either_side():
	var r := _rules([_foe("haarmoth", {"gust": 1})])
	r.act("p0", "low_growl", "all")
	r.end_round()
	T.eq(r.units.e0.status, "Shaken")
	r.end_round()
	T.eq(r.units.e0.status, "")
	r = _rules([_foe("haarmoth", {"low_growl": 1, "gust": 0.0001})])
	r.end_round()
	T.eq([r.units.p0.status, r.units.p1.status], ["Shaken", "Shaken"])
	r.units.e0.kit = {"gust": 1}
	r.units.e0.plans = BattlePlans.choose(r.units.e0, r)
	r.end_round()
	T.eq(r.units.p0.status, "Shaken")
	r.end_round()
	T.eq(r.units.p0.status, "")


func test_bracing_halves_until_your_next_turn():
	var tin := _friend("tinclaw", 11, ["pinch", "shell_up"])
	var r := _rules([_foe("gull", {"gust": 1})], [tin])
	var plain: int = r.hit(r.units.e0, "gust", r.units.p0).amount
	r.act("p0", "shell_up", "self")
	T.ok(absi(_of(r.end_round(), "hit")[0].amount - roundi(plain * 0.5)) <= 1)
	T.ok(not r.units.p0.braced)
	# An enemy's lasts through your turn, and gives back a guard.
	r = _rules([_foe("tinclaw", {"shell_up": 1})])
	r.units.e0.guard = 2
	r.units.e0.plans = [{"move": "shell_up", "place": -1, "stopped": ""}]
	r.end_round()
	T.ok(r.units.e0.braced)
	T.eq(r.units.e0.guard, 3)


func test_soaked_halves_ember_and_makes_everyone_quicker():
	var r := _rules([_foe("tinclaw", {"pinch": 1})])
	var dry: int = r.hit(r.units.p0, "black_flame", r.units.e0).amount
	var ember: int = r.hit(r.units.p0, "ember_flick", r.units.e0).amount
	r.units.p0.status = "Soaked"
	T.ok(r.hit(r.units.p0, "ember_flick", r.units.e0).amount < ember)
	T.ok(r.hit(r.units.p0, "black_flame", r.units.e0).amount < dry)


func test_exposed_takes_more():
	var r := _rules([], [_friend("bellfry", 12, ["echo_chamber", "gust"]), _friend("gull", 12, GULL)], {"effort": 5})
	var before: int = r.hit(r.units.p1, "peck", r.units.e0).amount
	r.act("p0", "echo_chamber", "e0")
	T.ok(r.hit(r.units.p1, "peck", r.units.e0).amount > before)
	r.end_round()
	T.ok(r.units.e0.exposed > 0)
	r.end_round()
	T.eq(r.units.e0.exposed, 0)


func test_the_quicker_one_takes_less():
	var r := _rules([_foe("tinclaw", {"pinch": 1})])
	var quick: int = r.hit(r.units.e0, "pinch", r.units.p0).amount
	r.units.p0.status = "Soaked"
	T.ok(r.hit(r.units.e0, "pinch", r.units.p0).amount > quick)


# Reserves --------------------------------------------------------------------

func _reserve() -> Array:
	return _team([_friend("tinclaw", 11, ["pinch", "brine_spray", "shell_up"]), _friend("haarmoth", 11, ["gust", "hold_fast"])])


func test_switching_takes_the_turn_and_the_newcomer_takes_the_hit():
	var r := _rules([_foe("gull", {"gust": 1})], _reserve())
	_aim(r, 0)
	T.eq(r.commands("p0").back().id, "switch")
	T.eq(r.targets("p0", "switch"), ["p2", "p3"])
	r.units.p0.steady = true
	r.act("p0", "switch", "p2")
	T.eq(r.field, ["p2", "p1"])
	T.eq(r.left_to_act(), ["rook", "p1"])
	T.ok(r.units.p0.steady and not r.units.p2.steady)
	T.eq(_of(r.end_round(), "hit")[0].target, "p2")
	T.eq(r.left_to_act(), ["rook", "p2", "p1"])


func test_whoever_steps_in_cannot_switch_out():
	var r := _rules([], _reserve())
	r.act("rook", "call", "p0")
	T.eq(r.targets("p0", "switch"), [])
	T.eq(r.targets("p1", "switch"), ["p2", "p3"])


func test_a_reserve_comes_in_free_after_a_faint():
	var r := _rules([], _reserve())
	r.units.p0.hp = 1
	_aim(r, 0)
	r.end_round()
	T.eq(r.empty_places, [0])
	T.eq(r.left_to_act(), [], "that comes first")
	T.ok(r.end_round().is_empty())
	T.ok(r.send_in("p1").is_empty(), "already out there")
	T.eq(_of(r.send_in("p3"), "switch")[0].fainted, true)
	T.eq(r.left_to_act(), ["rook", "p3", "p1"])
	r.effort = 5
	r.act("rook", "patch", "p0")
	T.ok(r.units.p0.up() and not "p0" in r.field, "patched up, waiting in reserve")


func test_both_down_at_once_is_not_the_end_with_friends_in_reserve():
	var r := _rules([], _reserve())
	r.units.p0.hp = 1
	r.units.p1.hp = 1
	r.end_round()
	T.eq(r.result, "")
	T.eq(r.empty_places, [0, 1])
	r.send_in("p2")
	r.send_in("p3")
	T.eq(r.left_to_act(), ["rook", "p2", "p3"])


func test_a_reserve_patched_up_mid_round_waits_for_the_next():
	var r := _rules([], _team([_friend("tinclaw", 11, ["pinch"])]), {"effort": 5})
	r.units.p2.hp = 0
	r.units.p1.hp = 0
	r.act("rook", "patch", "p2")
	T.eq(r.empty_places, [])
	T.ok(not r.act("p0", "lunge", "e0").is_empty())
	_aim(r, 0)
	T.ok(not r.end_round().is_empty())
	T.eq(r.empty_places, [1])


# Wild fights -----------------------------------------------------------------

func test_befriending():
	var wild := {"wild": true, "friend_action": "offer"}
	var r := _rules([_foe("tinclaw", {"pinch": 1})], [], wild)
	T.eq(r.commands("rook").back().id, "befriend")
	T.eq(_of(r.act("rook", "befriend", "offer"), "rook")[0].reason, "wary")
	r.end_round()
	r.units.e0.open = 2
	T.eq(_of(r.act("rook", "befriend", "wait"), "rook")[0].reason, "wrong")
	T.eq(r.result, "")
	r.units.e0.open = 2
	r.end_round()
	T.eq(_of(r.act("rook", "befriend", "offer"), "end")[0].result, "befriended", "a broken guard is enough")
	r = _rules([_foe("tinclaw", {"pinch": 1})], [], wild)
	r.units.e0.hp = r.units.e0.top / 2
	r.owned = true
	T.eq(_of(r.act("rook", "befriend", "offer"), "rook")[0].reason, "owned")
	r.leave()
	T.eq(r.result, "left")
	T.ok(_rules().leave().is_empty(), "nobody walks out on a person")


# Across the whole game -------------------------------------------------------

func test_every_fight_names_real_things():
	for id in GameData._table("battles"):
		var b := GameData.battle(id)
		T.ok(b.enemies.size() in [1, 2], id)
		for d in b.enemies:
			T.ok(not GameData.species(d.species).is_empty(), id)
			T.ok(d.plans.keys().any(func(m): return GameData.move(m).get("category", "status") != "status"), "%s needs a hit" % id)
			for move in d.plans:
				T.ok(not GameData.move(move).is_empty(), "%s: %s" % [id, move])


func test_every_move_a_friend_can_learn_says_what_it_does():
	for species in GameData._table("species"):
		for row in GameData.species(species).learnset:
			var m := GameData.move(row[1])
			T.ok(m.get("note", "") != "", row[1])
			T.ok(int(m.get("cost", 0)) <= BattleRules.MAX_EFFORT, row[1])
			T.ok(m.category != "status" or m.has("gives") or m.has("self") or m.has("gain") or m.has("team"), row[1])
			T.ok(m.get("gives", "Exposed") in BattleRules.LASTS.keys() + ["Exposed"], row[1])


## Presses at random through every fight. Whatever happens: somebody can always
## act or the round can end, the preview is what lands, the plans on screen are
## what lands, and nobody is shut out two rounds running.
func test_random_fights_never_stick_and_never_lie():
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for n in 240:
		var id: String = GameData._table("battles").keys()[n % GameData._table("battles").size()]
		var team := _reserve().slice(0, 1 + n % 4)
		# Any four of what they know at level 16, in any order.
		for c: Creature in team:
			c.gain_xp(maxi(16 ** 3 - c.xp, 0))
			var known := c.known.duplicate()
			for i in c.moves.size():
				c.moves[i] = known.pop_at(rng.randi_range(0, known.size() - 1))
		var r := BattleRules.create(GameData.battle(id), team, n)
		r.events_on = false
		r.can_confront = n % 2 == 0
		var idle := {}
		while r.result == "" and r.round_no < 60:
			while not r.empty_places.is_empty():
				var spare := r.reserves()
				T.ok(not r.send_in(spare[rng.randi_range(0, spare.size() - 1)].id).is_empty(), id)
			for who: String in r.left_to_act():
				if not who in r.left_to_act():
					continue  # the last one to act ended it
				var open := r.commands(who).filter(func(d): return d.ok)
				T.ok(who == "rook" or not open.is_empty(), "%s has nothing to do in %s" % [who, id])
				if open.is_empty() or rng.randf() < 0.15:
					continue
				var d: Dictionary = open[rng.randi_range(0, open.size() - 1)]
				var at := r.targets(who, d.id)
				var target: String = at[rng.randi_range(0, at.size() - 1)]
				var promised := r.preview(who, d.id, target)
				var ev := r.act(who, d.id, target)
				T.ok(ev == promised, "%s %s %s in %s: %s, not %s" % [who, d.id, target, id, JSON.stringify(ev), JSON.stringify(promised)])
			if r.result != "":
				break
			var shown := r.forecast()
			var ev := r.end_round()
			for foe in shown:
				for i in shown[foe].size():
					var landed := _of(ev, "hit").filter(func(e): return e.who == foe and e.plan == i).map(
						func(e): return {"target": e.target, "amount": e.amount})
					T.ok(landed == shown[foe][i], "%s in %s: %s, not %s" % [foe, id, JSON.stringify(landed), JSON.stringify(shown[foe][i])])
				var lost := _of(ev, "lost").filter(func(e): return e.who == foe).size()
				var all_lost: bool = lost > 0 and lost == shown[foe].size()
				T.ok(not (all_lost and idle.get(foe, false)), "%s shut out twice in %s" % [foe, id])
				idle[foe] = all_lost
		T.ok(r.round_no < 60 or r.result != "", id)


## One thing over and over shouldn't beat anybody who matters.
func test_no_single_move_wins_the_big_fights():
	for id in ["marsh_gate", "pike", "ring"]:
		for wick in WICK:
			for gull in GULL:
				var wins := 0
				for n in 6:
					var r := BattleRules.create(GameData.battle(id), _team(), n)
					r.events_on = false
					while r.result == "" and r.round_no < 40:
						for pick in [["p0", wick], ["p1", gull]]:
							var at := r.targets(pick[0], pick[1])
							if not at.is_empty() and pick[0] in r.left_to_act():
								r.act(pick[0], pick[1], at[0])
						r.end_round()
					wins += int(r.result == "won")
				T.ok(wins < 6, "%s and %s every round beats %s" % [wick, gull, id])


func test_a_win_gives_some_health_back_and_a_loss_does_not():
	for won in [true, false]:
		var r := _rules()
		var c: Creature = r.units.p0.c
		r.units.p0.hp = 0
		r.result = "won" if won else "lost"
		r.settle()
		T.eq(c.hp, ceili(r.units.p0.top * BattleRules.BREATHER) if won else 0)
		r.units.p0.hp = r.units.p0.top
		r.settle()
		T.eq(c.hp, c.max_hp())


func test_story_enemies_brace_for_a_full_team():
	var pike := GameData.battle("pike")
	var two := BattleRules.create(pike, _team(), 3)
	var four := BattleRules.create(pike, _team([_friend("tinclaw", 12, ["pinch"]), _friend("haarmoth", 12, ["gust"])]), 3)
	T.ok(four.units.e0.top > two.units.e0.top and four.units.e0.might > two.units.e0.might)
	var tired := _friend("tinclaw", 12, ["pinch"])
	tired.hp = 0
	T.eq(BattleRules.create(pike, _team([tired]), 3).units.e0.top, two.units.e0.top, "only those who can fight count")
	var wild := GameData.battle("wild_tinclaw")
	T.eq(BattleRules.create(wild, _team([_friend("haarmoth", 12, ["gust"])]), 3).units.e0.top, BattleRules.create(wild, _team(), 3).units.e0.top)


# Moves friends learn later ---------------------------------------------------

func test_tailwind_builds_two_and_stops_at_five():
	var r := _rules([], [_friend("wick", 13, WICK), _friend("gull", 12, ["gust", "tailwind"])])
	T.eq(r.targets("p1", "tailwind"), ["self"])
	T.ok(not r.act("p1", "tailwind", "self").is_empty())
	T.eq(r.effort, 3)
	T.eq([r.units.e0.hp, r.units.e1.hp], [r.units.e0.top, r.units.e1.top], "it isn't an attack")
	r.end_round()
	T.eq(r.effort, 4)
	r.act("p1", "tailwind", "self")
	T.eq(r.effort, 5)


func test_behind_me_takes_the_other_ones_hits_at_half():
	var team := [_friend("wick", 13, ["lunge", "behind_me"]), _friend("gull", 12, GULL)]
	var foes := [_foe("tinclaw", {"pinch": 1}), _foe("gull", {"gust": 1})]
	var r := _rules(foes, team)
	_aim(r, 1)
	var full: int = r.forecast().e0[0][0].amount
	T.ok(not r.act("p0", "behind_me", "self").is_empty())
	T.eq([r.effort, r.cover, r.units.p0.braced], [0, "p0", true])
	var shown := r.forecast()
	T.eq([shown.e0[0][0].target, shown.e1[0][0].target], ["p0", "p0"])
	# Wick is sturdier than Gull, so compare with her own hit, uncovered.
	var plain := _rules(foes, team)
	_aim(plain, 0)
	T.ok(absi(shown.e0[0][0].amount * 2 - plain.forecast().e0[0][0].amount) <= 1 and full > 0)
	var ev := r.end_round()
	T.eq(_of(ev, "hit").map(func(e): return e.target), ["p0", "p0"])
	T.eq(r.units.p1.hp, r.units.p1.top)
	T.eq([r.cover, r.units.p0.braced], ["", false], "only this round")


func test_behind_me_needs_somebody_to_cover_and_nobody_covering():
	var alone := _rules([], [_friend("wick", 13, ["lunge", "behind_me"])])
	T.eq(alone.targets("p0", "behind_me"), [])
	var team := [_friend("wick", 13, ["lunge", "behind_me"]), _friend("gull", 12, GULL)]
	var r := _rules([], team, {"effort": 3})
	r.act("rook", "call", "p1")
	T.eq(r.targets("p0", "behind_me"), [], "Gull is in front already")
	r = _rules([], team, {"effort": 3})
	r.act("p0", "behind_me", "self")
	T.eq(r.targets("rook", "call"), [])
	r = _rules([], team, {"effort": 3})
	r.units.p1.hp = 0
	T.eq(r.targets("p0", "behind_me"), [], "she's the only one standing")


func test_behind_me_does_not_stop_a_move_that_hits_everyone():
	var r := _rules([_foe("drownbell", {"toll": 1})], [_friend("wick", 13, ["lunge", "behind_me"]), _friend("gull", 12, GULL)])
	var before: Array = r.forecast().e0[0]
	r.act("p0", "behind_me", "self")
	var after: Array = r.forecast().e0[0]
	T.eq(after.map(func(h): return h.target), ["p0", "p1"])
	T.eq(after[1].amount, before[1].amount, "Gull still takes all of it")
	T.ok(after[0].amount < before[0].amount)


func test_swoop_ends_a_brace_before_it_lands():
	var swoop := func(braced: bool) -> Array:
		var r := _rules([], [_friend("wick", 13, WICK), _friend("gull", 13, ["gust", "swoop"])], {"effort": 3})
		r.units.e0.braced = braced
		var told := _of(r.preview("p1", "swoop", "e0"), "hit")
		var ev := r.act("p1", "swoop", "e0")
		T.eq(_of(ev, "hit")[0].amount, told[0].amount, "what it showed")
		T.ok(not r.units.e0.braced)
		return [_of(ev, "hit")[0].amount, r.effort]
	T.eq(swoop.call(true), swoop.call(false))
	T.eq(swoop.call(true)[1], 1)


func test_kindle_is_far_stronger_on_a_burn_and_puts_it_out():
	var hit := func(status: String) -> Dictionary:
		var r := _rules([], [_friend("wick", 14, ["ember_flick", "kindle"])], {"effort": 3})
		r.units.e1.status = status
		r.units.e1.left = 2
		var guard: int = r.units.e1.guard
		var told: int = _of(r.preview("p0", "kindle", "e1"), "hit")[0].amount
		var ev := r.act("p0", "kindle", "e1")
		T.eq(_of(ev, "hit")[0].amount, told)
		T.eq(r.units.e1.guard, guard, "not one of the combinations")
		return {"amount": told, "status": r.units.e1.status}
	var burned: Dictionary = hit.call("Burned")
	var dry: Dictionary = hit.call("")
	T.ok(absf(float(burned.amount) / dry.amount - 1.8) < 0.1, "%d against %d" % [burned.amount, dry.amount])
	T.eq(burned.status, "")
	T.eq(hit.call("Shaken").status, "Shaken", "only burns go out")


func test_shelter_braces_the_whole_side_for_two():
	var r := _rules([_foe("tinclaw", {"pinch": 1})], [_friend("tinclaw", 11, ["pinch", "shelter"]), _friend("wick", 13, WICK)], {"effort": 3})
	T.eq(r.targets("p0", "shelter"), ["self"])
	T.ok(not r.act("p0", "shelter", "self").is_empty())
	T.eq([r.effort, r.units.p0.braced, r.units.p1.braced], [1, true, true])
	r.end_round()
	T.eq([r.units.p0.braced, r.units.p1.braced], [false, false], "only this round")
	T.eq(_rules([], [_friend("tinclaw", 11, ["pinch", "shelter"])]).targets("p0", "shelter"), [], "it costs 2")


func test_pry_hits_and_leaves_it_exposed():
	var r := _rules([], [_friend("tinclaw", 13, ["pinch", "pry"])], {"effort": 3})
	var told: int = _of(r.preview("p0", "pry", "e0"), "hit")[0].amount
	var ev := r.act("p0", "pry", "e0")
	T.eq(_of(ev, "hit")[0].amount, told)
	T.ok(r.units.e0.exposed > 0 and r.effort == 1)


func test_downdraft_is_far_stronger_on_a_weakened_enemy_and_ends_it():
	var hit := func(status: String) -> Dictionary:
		var r := _rules([], [_friend("haarmoth", 11, ["gust", "downdraft"])], {"effort": 3})
		r.units.e1.status = status
		r.units.e1.left = 2
		var told: int = _of(r.preview("p0", "downdraft", "e1"), "hit")[0].amount
		T.eq(_of(r.act("p0", "downdraft", "e1"), "hit")[0].amount, told)
		return {"amount": told, "status": r.units.e1.status}
	var weak: Dictionary = hit.call("Shaken")
	var plain: Dictionary = hit.call("")
	T.ok(absf(float(weak.amount) / plain.amount - 1.8) < 0.15, "%d against %d" % [weak.amount, plain.amount])
	T.eq(weak.status, "")
	T.eq(hit.call("Soaked").status, "Soaked", "only a weakness ends")


func test_drowse_puts_one_to_sleep_and_a_hit_wakes_it():
	var r := _rules([_foe("tinclaw", {"pinch": 1}), _foe("gull", {"gust": 1})], [_friend("haarmoth", 13, ["gust", "drowse"]), _friend("wick", 13, WICK)], {"effort": 3})
	T.eq(r.targets("p0", "drowse"), ["e0", "e1"])
	r.act("p0", "drowse", "e0")
	T.eq(r.units.e0.status, "Asleep")
	T.eq(r.units.e0.plans[0].stopped, "asleep")
	r.act("p1", "lunge", "e0")
	T.eq(r.units.e0.status, "", "a hit wakes it")
	T.eq(r.units.e0.plans[0].stopped, "")


func test_crumb_and_brim_choose_from_five_by_thirteen():
	for row in [["tinclaw", ["pinch", "brine_spray", "shell_up", "shelter", "pry"]], ["haarmoth", ["gust", "hold_fast", "low_growl", "downdraft", "drowse"]]]:
		var c := Creature.create(row[0], 10)
		T.eq(c.moves.size(), 3, row[0])
		c.gain_xp(13 ** 3 - c.xp)
		T.eq(c.known, row[1], row[0])
		T.eq(c.moves, row[1].slice(0, 4), row[0] + " fills its empty slot and keeps the rest waiting")
		for move in row[1]:
			T.ok(BattleFoley.CLIPS.has(move) and GameData.move(move).has("note"), move)


# Traits ----------------------------------------------------------------------

func _with(c: Creature, t: String) -> Creature:
	T.ok(c.choose_trait(t), t)
	return c


func _told(ev: Array) -> Array:
	return _of(ev, "trait").map(func(e): return e.trait)


func test_every_friend_has_two_traits_and_starts_with_the_first():
	for row in [["wick", "low_light"], ["gull", "lookout"], ["tinclaw", "hard_shell"], ["haarmoth", "soft_wings"]]:
		var c := Creature.create(row[0], 12)
		T.eq(c.traits().size(), 2, row[0])
		T.eq(c.trait_id, row[1])
		for t in c.traits():
			T.ok(GameData.trait_of(t).get("note", "") != "", t)
		T.ok(not c.choose_trait("salvager" if row[0] != "tinclaw" else "dust"), "only its own")
	var saved := _with(Creature.create("gull", 12), "sea_legs").to_dict()
	T.eq(Creature.from_dict(saved).trait_id, "sea_legs")
	saved.erase("trait")
	T.eq(Creature.from_dict(saved).trait_id, "lookout", "older saves get the first")
	saved.trait = "made_up"
	T.eq(Creature.from_dict(saved).trait_id, "lookout")


func test_low_light_hits_harder_at_half_health():
	var hit := func(hp_share: float, t: String) -> int:
		var r := _rules([], [_with(_friend("wick", 13, WICK), t)])
		r.units.p0.hp = roundi(r.units.p0.top * hp_share)
		return _of(r.preview("p0", "lunge", "e0"), "hit")[0].amount
	T.ok(hit.call(0.45, "low_light") > hit.call(0.45, "faithful"))
	T.eq(hit.call(0.9, "low_light"), hit.call(0.9, "faithful"))


func test_faithful_only_cuts_hits_meant_for_her_partner():
	var taken := func(t: String, covering: bool) -> int:
		var team := [_with(_friend("wick", 13, ["lunge", "behind_me"]), t), _friend("gull", 12, GULL)]
		var r := _rules([_foe("tinclaw", {"pinch": 1})], team)
		_aim(r, 1 if covering else 0)
		if covering:
			r.act("p0", "behind_me", "self")
		return r.forecast().e0[0][0].amount
	T.ok(taken.call("faithful", true) < taken.call("low_light", true))
	T.eq(taken.call("faithful", false), taken.call("low_light", false), "not a hit aimed at her")


func test_lookout_hits_something_winding_up_harder():
	var hit := func(t: String, winding: bool) -> int:
		var team := [_friend("wick", 13, WICK), _with(_friend("gull", 12, GULL), t)]
		var r := _rules([_foe("tinclaw", {"pinch": 1}), _foe("gull", {"climb": 1})], team)
		r.units.e1.charge = "dive" if winding else ""
		var told: int = _of(r.preview("p1", "peck", "e1"), "hit")[0].amount
		T.eq(_of(r.act("p1", "peck", "e1"), "hit")[0].amount, told)
		return told
	T.ok(hit.call("lookout", true) > hit.call("sea_legs", true))
	T.eq(hit.call("lookout", false), hit.call("sea_legs", false), "nothing winding up")


func test_sea_legs_shakes_off_the_first_condition():
	var team := [_friend("wick", 13, WICK), _with(_friend("gull", 12, GULL), "sea_legs")]
	var r := _rules([_foe("tinclaw", {"brine_spray": 1}), _foe("gull", {"gust": 1})], team)
	_aim(r, 1)
	var ev := r.end_round()
	T.eq(_told(ev), ["sea_legs"])
	T.eq(r.units.p1.status, "")
	_aim(r, 1)
	r.end_round()
	T.eq(r.units.p1.status, "Soaked", "only the first")


func test_hard_shell_takes_the_edge_off_the_first_hit():
	var first := func(t: String) -> Array:
		var r := _rules([_foe("tinclaw", {"pinch": 1})], [_with(_friend("tinclaw", 12, ["pinch", "shell_up"]), t)])
		var shown: int = r.forecast().e0[0][0].amount
		var ev := r.end_round()
		T.eq(_of(ev, "hit")[0].amount, shown, "the forecast knows")
		var second: int = r.forecast().e0[0][0].amount
		return [shown, second, _told(ev)]
	var shell: Array = first.call("hard_shell")
	var plain: Array = first.call("salvager")
	T.ok(shell[0] < plain[0] and shell[1] == plain[1])
	T.eq(shell[2], ["hard_shell"])


func test_salvager_finds_one_effort_when_a_guard_breaks():
	var team := [_friend("wick", 13, WICK), _with(_friend("tinclaw", 12, ["pinch", "shell_up"]), "salvager")]
	var r := _rules([_foe("tinclaw", {"pinch": 1}, {"guard": 1}), _foe("gull", {"gust": 1}, {"guard": 1})], team)
	var ev := r.act("p0", "lunge", "e0")
	T.eq(_told(ev), ["salvager"])
	T.eq(r.effort, 3, "1, 1 for Lunge and 1 found")
	ev = r.act("rook", "read", "e1")
	ev = r.act("p1", "pinch", "e1")
	T.eq(_told(ev), [], "once a fight")
	var full := _rules([_foe("tinclaw", {"pinch": 1}, {"guard": 1})], team, {"effort": 5})
	T.eq(_told(full.act("p0", "lunge", "e0")), [], "no room for it")
	T.eq(_told(_rules([_foe("tinclaw", {"pinch": 1}, {"guard": 1})], team, {"effort": 5}).preview("p0", "lunge", "e0")), [], "the preview agrees")


func test_soft_wings_turns_physical_hits_while_healthy():
	var taken := func(t: String, move: String, share: float) -> int:
		var r := _rules([_foe("tinclaw", {move: 1})], [_with(_friend("haarmoth", 12, ["gust", "low_growl"]), t)])
		r.units.p0.hp = roundi(r.units.p0.top * share)
		return r.forecast().e0[0][0].amount
	T.ok(taken.call("soft_wings", "pinch", 1.0) < taken.call("dust", "pinch", 1.0))
	T.eq(taken.call("soft_wings", "brine_spray", 1.0), taken.call("dust", "brine_spray", 1.0), "not focus")
	T.eq(taken.call("soft_wings", "pinch", 0.4), taken.call("dust", "pinch", 0.4), "not when hurt")


func test_dust_makes_its_first_weakening_last_longer_on_everyone():
	var team := [_friend("wick", 13, WICK), _with(_friend("haarmoth", 12, ["gust", "low_growl"]), "dust")]
	var r := _rules([], team)
	var ev := r.act("p1", "low_growl", "all")
	T.eq(_told(ev), ["dust"])
	T.eq([r.units.e0.left, r.units.e1.left], [3, 3])
	r.end_round()
	r.units.e0.status = ""
	r.act("p1", "low_growl", "all")
	T.eq(r.units.e0.left, 2, "only its first")
	var plain := _rules([], [_friend("wick", 13, WICK), _friend("haarmoth", 12, ["gust", "low_growl"])])
	plain.act("p1", "low_growl", "all")
	T.eq(plain.units.e0.left, 2)


func test_traits_only_work_on_the_field():
	var team := [_friend("wick", 13, WICK), _friend("gull", 12, GULL), _with(_friend("tinclaw", 12, ["pinch", "shell_up"]), "salvager")]
	var r := _rules([_foe("tinclaw", {"pinch": 1}, {"guard": 1})], team)
	T.eq(_told(r.act("p0", "lunge", "e0")), [], "Crumb is in reserve")


## Clover (Chapter 6): Snatch gets past a brace, Scatterseed reaches everyone,
## Skittish once it has moved, First Bite in the opening round.
func test_clover_moves_and_traits():
	var c := Creature.create("thistlehop", 15)
	T.eq(c.moves, ["lunge", "gust", "springheel", "snatch"], "joins bringing Snatch")
	T.ok("hold_fast" in c.known and not "scatterseed" in c.known)
	c.gain_xp(16 ** 3 - c.xp)
	T.ok("scatterseed" in c.known, "Scatterseed at 16")
	T.eq(c.traits(), ["skittish", "first_bite"])
	for t in c.traits():
		T.ok(GameData.trait_of(t).get("note", "") != "", t)
	T.ok(GameData.move("scatterseed").all)

	var r := _rules([_foe("tinclaw", {"pinch": 1})], [_with(_friend("thistlehop", 15, ["snatch", "lunge"]), "skittish")])
	var clover: BattleRules.Unit = r.units.p0
	var foe: BattleRules.Unit = r.units.e0
	var open_snatch: int = r.hit(clover, "snatch", foe).amount
	var open_lunge: int = r.hit(clover, "lunge", foe).amount
	foe.braced = true
	T.eq(r.hit(clover, "snatch", foe).amount, open_snatch, "a brace doesn't stop Snatch")
	T.ok(r.hit(clover, "lunge", foe).amount < open_lunge, "it does stop Lunge")
	foe.braced = false
	var fresh: int = r.hit(foe, "pinch", clover).amount
	r.acted[clover.id] = true
	T.ok(r.hit(foe, "pinch", clover).amount < fresh, "Skittish once it has moved")

	var b := _rules([_foe("tinclaw", {"pinch": 1})], [_with(_friend("thistlehop", 15, ["lunge"]), "first_bite")])
	var plain := _rules([_foe("tinclaw", {"pinch": 1})], [_with(_friend("thistlehop", 15, ["lunge"]), "skittish")])
	var opening: int = b.hit(b.units.p0, "lunge", b.units.e0).amount
	T.ok(opening > plain.hit(plain.units.p0, "lunge", plain.units.e0).amount, "First Bite in round one")
	b.end_round()
	plain.end_round()
	T.eq(b.hit(b.units.p0, "lunge", b.units.e0).amount, plain.hit(plain.units.p0, "lunge", plain.units.e0).amount,
			"and only round one")
