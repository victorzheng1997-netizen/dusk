extends RefCounted
## Tug's optional practice spar in Chapter 5: Breakwater data, Ice visibility,
## the two-beat Rime Swell -> Breaker Wall tell, scaling, survival and outcomes.


func _friend(species: String, level: int, moves: Array) -> Creature:
	var c := Creature.create(species, level)
	c.moves.assign(moves)
	return c


func _pair(wick_level := 15) -> Array:
	return [
		_friend("wick", wick_level, ["lunge", "ember_flick", "low_growl", "black_flame"]),
		_friend("gull", wick_level - 1, ["peck", "gust", "mourning_cry", "squall"]),
	]


## Tug with only the frost wind-up, so a test does not depend on luck.
func _swelling(more := {}) -> BattleRules:
	var b: Dictionary = GameData.battle("spar_tug").duplicate(true)
	b.enemies[0].acts = 1
	b.enemies[0].plans = {"rime_swell": 1}
	b.merge(more, true)
	return BattleRules.create(b, _pair(), 5)


func test_spar_data():
	var b: Dictionary = GameData.battle("spar_tug")
	T.ok(b.spar)
	T.eq(int(b.chapter), 5, "Chapter 5 unlocks Ice in Study")
	T.ok(HarbourLayout.ARENAS.has(b.arena), "an arena that exists")
	T.eq([b.on_win, b.on_lose, b.on_leave], ["trust_tug_win", "trust_tug_lose", "trust_tug_stop"])
	T.eq(b.enemies.size(), 1)
	T.eq(b.enemies[0].species, "breakwater")
	T.ok(b.enemies[0].plans.has("rime_swell"))
	T.eq(BattleRules.reward(b), 0, "a spar pays nothing")


func test_breakwater_species_and_ice_visibility():
	var c := Creature.create("breakwater", 14)
	T.ok(c != null)
	T.eq(c.display_name(), "Breakwater")
	T.eq(c.types(), ["Ice"])
	T.eq(c.data().weak, ["Fire", "Water"])
	T.eq(c.data().resists, ["Ice"])
	T.eq(c.moves, ["rime_shove", "hold_fast", "brine_spray", "breaker_wall"])
	T.eq(TypeChart.met(c, "resists", 4), [], "Ice stays hidden before Chapter 5")
	T.eq(TypeChart.met(c, "resists", 5), ["Ice"], "Chapter 5 reveals Ice resistance")
	T.eq(TypeChart.met(c, "weak", 5), ["Fire", "Water"])
	var s := GameStateData.new()
	s.set_flag("fire_started")
	T.eq(s.chapter(), 4, "Chapter 4 reports 4")
	T.eq(TypeChart.met(c, "resists", s.chapter()), [], "Chapter 4 state hides Ice")
	s.set_flag("trust_callback")
	T.eq(s.chapter(), 5, "Chapter 5 reports 5")
	T.eq(TypeChart.met(c, "resists", s.chapter()), ["Ice"], "Chapter 5 state reveals Ice")


func test_rime_swell_readies_breaker_wall():
	var m: Dictionary = GameData.move("rime_swell")
	T.eq([m.type, m.category, m.then], ["Ice", "status", "breaker_wall"])
	var bw: Dictionary = GameData.move("breaker_wall")
	T.eq([bw.type, bw.category, bw.self], ["Ice", "physical", "Braced"])
	var r := _swelling({"effort": 5})
	T.eq(r.units.e0.plans[0].move, "rime_swell")
	T.eq(r.end_round().filter(func(e): return e.t == "hit").size(), 0, "frost buildup does no damage")
	T.eq(r.units.e0.plans[0].move, "breaker_wall")
	T.ok(not r.forecast().e0[0].is_empty())
	T.eq(r.end_round().filter(func(e): return e.t == "hit").size(), 1)
	T.ok(r.units.e0.braced, "Breaker Wall leaves Tug braced")
	T.eq(r.units.e0.plans[0].move, "rime_swell", "back to the start")


func test_sleep_and_guard_break_stop_breaker_wall():
	var r := _swelling({"effort": 5})
	r.end_round()
	T.eq(r.units.e0.plans[0].move, "breaker_wall")
	r.act("p1", "mourning_cry", "e0")
	T.ok(r.forecast().e0[0].is_empty())
	T.eq(r.end_round().filter(func(e): return e.t == "hit").size(), 0)
	T.eq(r.units.e0.plans[0].move, "rime_swell")

	# Guaranteed Fire hits (Ember Flick + Study) break guard and cancel the charge.
	var r2 := _swelling({"effort": 5})
	r2.end_round()
	var tug: BattleRules.Unit = r2.units.e0
	tug.guard = 2
	r2.act("rook", "read", "e0")
	r2.act("p0", "ember_flick", "e0")
	T.eq(tug.open, 2, "Study + Ember Flick breaks 2 guard")
	T.eq(tug.plans[0].stopped, "open")
	T.eq(r2.end_round().filter(func(e): return e.t == "hit").size(), 0)


func test_breaker_wall_braces_player_tug_and_avoids_redundant_hold_fast():
	# Player Tug using Breaker Wall braces for the enemy's half of the round.
	var tug := Creature.create("breakwater", 14)
	var b := {"enemies": [{"species": "tinclaw", "level": 14, "health": 2.0, "guard": 3, "plans": {"pinch": 1}}], "effort": 5}
	var r := BattleRules.create(b, [tug], 5)
	r.act("p0", "breaker_wall", "e0")
	T.ok(r.units.p0.braced, "player Tug is braced after Breaker Wall")

	# Enemy Tug never pairs Hold Fast with an already-queued Breaker Wall.
	for seed_value in 40:
		var r2 := BattleRules.create(GameData.battle("spar_tug"), _pair(), seed_value)
		var foe: BattleRules.Unit = r2.units.e0
		r2.round_no = 2
		foe.guard = foe.full_guard - 1
		foe.charge = "breaker_wall"
		var plans: Array = BattlePlans.choose(foe, r2)
		T.eq(plans[0].move, "breaker_wall")
		T.ok(plans[1].move != "hold_fast", "no redundant brace on seed %d" % seed_value)


func test_tug_matches_wick_and_toughens_against_two():
	var r := BattleRules.create(GameData.battle("spar_tug"), _pair(15), 5)
	var tug: BattleRules.Unit = r.units.e0
	T.eq(tug.c.level, 15, "matches Wick's level")
	T.eq(tug.full_guard, 4)
	T.eq(tug.acts, 2)
	T.eq(tug.top, roundi(tug.c.max_hp() * 1.65 * BattleRules.SPAR_HEALTH))
	T.ok(is_equal_approx(tug.might, 0.65 * BattleRules.SPAR_MIGHT))

	var solo := BattleRules.create(GameData.battle("spar_tug"), [_pair(15)[0]], 5)
	T.eq(solo.units.e0.top, roundi(solo.units.e0.c.max_hp() * 1.65), "no extra against Wick alone")
	T.ok(is_equal_approx(solo.units.e0.might, 0.65))


func test_full_health_pair_survives_worst_round_and_ice_hits_moss():
	for level in [14, 15, 16]:
		var pair := [Creature.create("wick", level), Creature.create("gull", level - 1)]
		var r := BattleRules.create(GameData.battle("spar_tug"), pair, 5)
		for friend: BattleRules.Unit in r.friends():
			var wall: int = r.hit(r.units.e0, "breaker_wall", friend).amount
			var shove: int = r.hit(r.units.e0, "rime_shove", friend).amount
			T.ok(wall + shove < friend.top, "%s survives at level %d" % [friend.id, friend.c.level])
			T.ok(wall > shove)

	var with_moss := [Creature.create("wick", 15), Creature.create("cairnram", 14)]
	var rm := BattleRules.create(GameData.battle("spar_tug"), with_moss, 5)
	var moss: BattleRules.Unit = rm.units.p1
	var ice_hit: Dictionary = rm.hit(rm.units.e0, "breaker_wall", moss)
	T.eq(ice_hit.mult, TypeChart.WEAKNESS, "Ice hits Cairnram for weakness")
	T.ok(ice_hit.amount + rm.hit(rm.units.e0, "rime_shove", moss).amount < moss.top, "Moss survives worst round")


func test_outcomes_heal_and_route_without_breaking_older_spars():
	var previous := Game.state
	var expected := {"won": "trust_tug_win", "lost": "trust_tug_lose", "left": "trust_tug_stop"}
	for result: String in expected:
		Game.state = GameStateData.new()
		Game.state.party.assign(_pair(15))
		Game.state.party[1].hp = 1
		var next := Game.handle_battle_end("spar_tug", result)
		T.eq(next, expected[result], result)
		T.eq(Game.state.has_flag("spar_tug_won"), result == "won", result)
		T.ok(Game.state.has_flag("sparred_breakwater"), result)
		T.eq(Game.state.party[1].hp, Game.state.party[1].max_hp(), "healed after " + result)

	Game.state = GameStateData.new()
	Game.state.party.assign(_pair(15))
	T.eq(Game.handle_battle_end("spar_bellfry", "won"), "spar_win")
	T.eq(Game.handle_battle_end("quay_hedge", "lost"), GameData.battle("quay_hedge").on_finish)
	Game.state = previous


func test_breakwater_roundtrips_and_full_party_rests():
	var tug := Creature.create("breakwater", 14)
	tug.hp = 27
	var back := Creature.from_dict(JSON.parse_string(JSON.stringify(tug.to_dict())))
	T.eq(back.species_id, "breakwater")
	T.eq(back.level, 14)
	T.eq(back.hp, 27)
	T.eq(back.moves, ["rime_shove", "hold_fast", "brine_spray", "breaker_wall"])

	var s := GameStateData.new()
	for id: String in ["wick", "gull", "tinclaw", "haarmoth"]:
		s.welcome(Creature.create(id, 14))
	T.ok(not s.welcome(tug), "fifth friend rests at Ada's")
	T.eq(s.resting.size(), 1)
	T.eq(s.resting[0].species_id, "breakwater")
	T.ok(not s.can_rest(0), "Wick stays in the party")
