extends RefCounted
## Chapter 7 battles (cost_crew, cost_van, cost_foreman, cost_coyle):
## route outcomes, reward parity, crew vs van difficulty, foreman partner
## cover, Coyle focus-on-exposed orders, and playability at the Chapter 7 floor (Wick 15, Gull 14).


func _floor_pair() -> Array:
	return [Creature.create("wick", 15), Creature.create("gull", 14)]


func _expanded_party() -> Array:
	return [
		Creature.create("wick", 15),
		Creature.create("gull", 14),
		Creature.create("breakwater", 14),
		Creature.create("cairnram", 14),
	]


func _pilot_fight(id: String, party: Array, rng_seed: int, allow_confront := true) -> String:
	var r := BattleRules.create(GameData.battle(id), party, rng_seed)
	r.events_on = false
	r.can_confront = allow_confront
	while r.result == "" and r.round_no < 30:
		while not r.empty_places.is_empty():
			r.send_in(r.reserves()[0].id)
		for step in BattlePilot.plan(r):
			if r.result != "":
				break
			r.act(step[0], step[1], step[2])
		if r.result == "":
			r.end_round()
	r.settle()
	return r.result


func test_four_battles_exist_with_valid_arenas_and_outcomes():
	var previous := Game.state
	for id: String in ["cost_crew", "cost_van", "cost_foreman", "cost_coyle"]:
		var b := GameData.battle(id)
		T.ok(not b.is_empty(), id)
		T.eq(int(b.chapter), 7, id)
		T.eq(b.bust, b.opponent + "_neutral", id)
		T.ok(ResourceLoader.exists("res://art/busts/%s.png" % b.bust), id)
		T.ok(b.get("withdraw", false), id + " allows withdraw")
		T.ok(HarbourLayout.ARENAS.has(b.arena), id + " uses an existing arena")
		T.eq(b.on_win, id + "_win", id)
		T.eq(b.on_lose, "cost_loss", id)
		T.eq(b.on_leave, "cost_withdraw", id)
		for outcome in [["won", id + "_win"], ["lost", "cost_loss"], ["left", "cost_withdraw"]]:
			Game.state = GameStateData.new()
			Game.state.party.assign(_floor_pair())
			Game.state.party[1].hp = 1
			T.eq(Game.handle_battle_end(id, outcome[0]), outcome[1], "%s %s" % [id, outcome[0]])
			T.eq(Game.state.has_flag(id + "_won"), outcome[0] == "won", "%s flag on %s" % [id, outcome[0]])
			if outcome[0] != "won":
				T.eq(Game.state.party[1].hp, Game.state.party[1].max_hp(), "%s heals on %s" % [id, outcome[0]])
	Game.state = previous


func test_reward_parity_and_crew_easier_than_van():
	var crew := GameData.battle("cost_crew")
	var van := GameData.battle("cost_van")
	var foreman := GameData.battle("cost_foreman")
	var coyle := GameData.battle("cost_coyle")
	T.eq(BattleRules.reward(crew), BattleRules.reward(van), "first fights pay equally")
	T.eq(BattleRules.reward(foreman), BattleRules.reward(coyle), "second fights pay equally")
	T.eq(BattleRules.reward(crew) + BattleRules.reward(foreman),
		BattleRules.reward(van) + BattleRules.reward(coyle), "both routes pay equally")
	T.ok(BattleRules.reward(crew) > 0 and BattleRules.reward(foreman) > 0)

	var rc := BattleRules.create(crew, _floor_pair(), 7)
	var rv := BattleRules.create(van, _floor_pair(), 7)
	T.eq(rc.units.e0.c.species_id, "rivetusk")
	T.eq(rv.units.e0.c.species_id, "rivetusk")
	T.ok(crew.enemies[0].plans.has("stamp_twice") and van.enemies[0].plans.has("stamp_twice"))
	T.ok(rc.effort > rv.effort, "crew starts with extra effort")
	T.ok(rc.units.e0.full_guard < rv.units.e0.full_guard, "crew handler has lower guard")
	T.ok(rc.units.e0.top < rv.units.e0.top, "crew handler has lower HP")
	T.ok(rc.units.e0.might < rv.units.e0.might, "crew handler hits softer")
	for r in [rc, rv]:
		for friend: BattleRules.Unit in r.friends():
			var charge: int = r.hit(r.units.e0, "slate_charge", friend).amount
			T.ok(charge < friend.top, "%s survives Slate Charge at the Ch7 floor" % friend.id)


func test_foreman_pair_covers_each_other_until_broken_or_unbraced():
	var b := GameData.battle("cost_foreman")
	var r := BattleRules.create(b, _floor_pair(), 5)
	r.effort = 5
	# Braced Roseshore intercepts single-target Lunge aimed at Cindermoor.
	r.units.e0.braced = true
	r.units.e1.braced = false
	# Preview omits HUD snapshots. Compare the same combat events on both sides.
	r.events_on = false
	var promised := r.preview("p0", "lunge", "e1")
	var ev := r.act("p0", "lunge", "e1")
	T.eq(ev, promised, "preview matches enemy cover")
	T.ok(ev.any(func(e): return e.t == "cover" and e.who == "e0" and e.other == "e1"), "e0 steps in front")
	T.ok(ev.any(func(e): return e.t == "hit" and e.target == "e0"), "hit lands on covering partner")
	T.eq(r.units.e1.hp, r.units.e1.top, "covered partner takes no damage")

	# Gull's Swoop unbraces the covering partner.
	var swoop_pair := _floor_pair()
	swoop_pair[1].moves[0] = "swoop"
	var r2 := BattleRules.create(b, swoop_pair, 5)
	r2.effort = 5
	r2.units.e0.braced = true
	var swoop_ev := r2.act("p1", "swoop", "e1")
	T.ok(swoop_ev.any(func(e): return e.t == "cover" and e.who == "e0"))
	T.ok(not r2.units.e0.braced, "Swoop strips Braced from the covering partner")

	# Area moves still hit both enemies without redirecting.
	var r3 := BattleRules.create(b, _floor_pair(), 5)
	r3.effort = 5
	r3.units.e0.braced = true
	var area_ev := r3.act("p1", "squall", "all")
	T.ok(not area_ev.any(func(e): return e.t == "cover"))
	T.eq(area_ev.filter(func(e): return e.t == "hit").size(), 2)

	# Breaking guard or putting the covering partner to sleep ends cover.
	var r4 := BattleRules.create(b, _floor_pair(), 5)
	r4.effort = 5
	r4.units.e0.braced = true
	r4.units.e0.open = 2
	var open_ev := r4.act("p0", "lunge", "e1")
	T.ok(not open_ev.any(func(e): return e.t == "cover"), "broken partner cannot cover")

	var r5 := BattleRules.create(b, _floor_pair(), 5)
	r5.effort = 5
	r5.units.e0.braced = true
	r5.act("p1", "mourning_cry", "e0")
	var sleep_ev := r5.act("p0", "lunge", "e1")
	T.ok(not sleep_ev.any(func(e): return e.t == "cover"), "sleeping partner cannot cover")

	# Both partners never plan to brace in the same round.
	for s in 40:
		var rp := BattleRules.create(b, _floor_pair(), s)
		var bracing := 0
		for foe: BattleRules.Unit in rp.foes():
			if foe.plans.any(func(p): return GameData.move(p.move).get("self", "") == "Braced"):
				bracing += 1
		T.ok(bracing <= 1, "at most one foreman creature braces on seed %d" % s)


func test_coyle_focuses_both_creatures_onto_exposed_or_ordered_target():
	var b := GameData.battle("cost_coyle")
	for s in 25:
		var r := BattleRules.create(b, _floor_pair(), s)
		r.units.p1.exposed = 2
		for foe: BattleRules.Unit in r.foes():
			foe.plans = BattlePlans.choose(foe, r)
		for foe: BattleRules.Unit in r.foes():
			for p: Dictionary in foe.plans:
				if int(p.place) >= 0:
					T.eq(int(p.place), 1, "exposed friend singled out on seed %d" % s)

	# On Coyle's helper round (round 2), both lock onto the weaker friend, and
	# Confront cancels Coyle's helper bonus.
	var r2 := BattleRules.create(b, _floor_pair(), 11)
	r2.can_confront = true
	r2.units.p0.hp = 12
	r2.units.p0.exposed = 0
	r2.units.p1.exposed = 0
	r2._new_round([])
	T.ok(r2.helping, "round 2 triggers Coyle's order")
	var targets := []
	for foe: BattleRules.Unit in r2.foes():
		for p: Dictionary in foe.plans:
			if int(p.place) >= 0:
				targets.append(int(p.place))
	T.ok(not targets.is_empty() and targets.all(func(place): return place == 0), "both focus weaker friend on Coyle's order")
	var shown := r2.forecast()
	r2.act("rook", "confront", "none")
	T.ok(not r2.helping, "Confront breaks Coyle's order")
	T.eq(shown.e0.size(), r2.units.e0.plans.size())


func test_both_routes_are_winnable_for_floor_and_expanded_parties():
	for pair_builder in [Callable(self, "_floor_pair"), Callable(self, "_expanded_party")]:
		for route in [["cost_crew", "cost_foreman"], ["cost_van", "cost_coyle"]]:
			var party: Array = pair_builder.call()
			var r1 := _pilot_fight(route[0], party, 7, route[0] == "cost_crew")
			T.eq(r1, "won", "%s won" % route[0])
			for c: Creature in party:
				c.gain_xp(BattleRules.reward(GameData.battle(route[0])))
				c.hp = c.max_hp()
			var r2 := _pilot_fight(route[1], party, 7, true)
			T.eq(r2, "won", "%s won after %s" % [route[1], route[0]])


## Tug always joins before this chapter, so the first friend in reserve brings
## most of the extra might, and a second adds a little more.
func test_the_first_reserve_counts_for_most():
	var party := _expanded_party()
	var might := func(size): return BattleRules.create(GameData.battle("cost_coyle"), party.slice(0, size), 3).units.e0.might
	var first: float = might.call(3) - might.call(2)
	var second: float = might.call(4) - might.call(3)
	T.ok(second > 0.0 and first > 2.0 * second, "first %.2f, second %.2f" % [first, second])


## Coyle's order has to be worth stopping.
func test_coyles_order_hits_hard_until_confront_stops_it():
	var r := BattleRules.create(GameData.battle("cost_coyle"), _expanded_party(), 11)
	r.can_confront = true
	r.end_round()
	T.ok(r.helping, "round 2 brings the order")
	var foe: BattleRules.Unit = r.units.e0
	var ordered: int = r.hit(foe, "lunge", r.units.p1).amount
	r.act("rook", "confront", "none")
	var plain: int = r.hit(foe, "lunge", r.units.p1).amount
	T.ok(ordered >= plain * 1.5, "%d with the order, %d without" % [ordered, plain])


## Each finale meets the story party as written, and a Wick who did every fight a
## few levels up, but never beyond that.
func test_finales_keep_up_with_wick():
	for id: String in ["cost_coyle", "cost_foreman"]:
		# What each creature stands at against Wick at 15, 17, 18, 19 and 24.
		var levels: Array = {"cost_coyle": [[19, 19, 20, 21, 21], [18, 18, 19, 19, 19]],
			"cost_foreman": [[19, 19, 20, 21, 21], [19, 19, 20, 21, 21]]}[id]
		var wicks := [15, 17, 18, 19, 24]
		for n in wicks.size():
			# Gull leads, so the fight has to look for Wick.
			var r := BattleRules.create(GameData.battle(id), [Creature.create("gull", 12), Creature.create("wick", wicks[n])], 3)
			for i in levels.size():
				T.eq(r.units["e%d" % i].c.level, levels[i][n], "%s, creature %d against Wick at %d" % [id, i, wicks[n]])
	var pike := BattleRules.create(GameData.battle("pike"), [Creature.create("wick", 30)], 3)
	T.eq(pike.units.e0.c.level, int(GameData.battle("pike").enemies[0].level), "nobody else does")


## After a faint his creatures split between the survivor and whoever steps in,
## unless he gives an order, which goes at the newcomer.
func test_coyles_creatures_split_up_after_a_faint():
	for ordered in [false, true]:
		var newcomer := 0
		var aimed := 0
		for s in 60:
			var r := BattleRules.create(GameData.battle("cost_coyle"), _expanded_party(), s)
			r.units[r.field[1]].hp = 0
			r.round_no = 1 if ordered else 2
			r._new_round([])
			T.eq(r.helping, ordered)
			T.eq(r.empty_places, [1])
			for foe: BattleRules.Unit in r.foes():
				for p: Dictionary in foe.plans:
					if int(p.place) >= 0:
						aimed += 1
						newcomer += int(int(p.place) == 1)
		if ordered:
			T.eq(newcomer, aimed, "his order goes at whoever steps in")
		else:
			T.ok(newcomer > aimed * 0.3 and newcomer < aimed * 0.7, "%d of %d went at the newcomer" % [newcomer, aimed])
