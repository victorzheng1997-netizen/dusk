extends RefCounted
## Moss's spar on the marsh bank in Chapter 3: the data, the two-beat Slate
## Charge, how it scales, and where each outcome leads.


func _friend(species: String, level: int, moves: Array) -> Creature:
	var c := Creature.create(species, level)
	c.moves.assign(moves)
	return c


func _pair() -> Array:
	return [_friend("wick", 15, ["lunge", "ember_flick", "low_growl", "black_flame"]),
		_friend("gull", 14, ["peck", "gust", "mourning_cry", "squall"])]


## Moss with only the wind-up, so a test doesn't hang on luck.
func _stamping(more := {}) -> BattleRules:
	var b := GameData.battle("spar_moss").duplicate(true)
	b.enemies[0].acts = 1  # Isolate the warning from the other action.
	b.enemies[0].plans = {"stamp_twice": 1}
	b.merge(more, true)
	return BattleRules.create(b, _pair(), 3)


func test_spar_data():
	var b := GameData.battle("spar_moss")
	T.ok(b.spar)
	T.eq(b.arena, "marsh_gate")
	T.ok(HarbourLayout.ARENAS.has(b.arena), "an arena that exists")
	T.eq([b.on_win, b.on_lose, b.on_leave], ["missing_moss_win", "missing_moss_stop", "missing_moss_stop"])
	T.eq(b.enemies.size(), 1)
	T.eq(b.enemies[0].species, "cairnram")
	T.ok(b.enemies[0].plans.has("stamp_twice"))
	T.eq(BattleRules.reward(b), 0, "a spar pays nothing")


func test_stamp_twice_readies_slate_charge():
	var m := GameData.move("stamp_twice")
	T.eq([m.type, m.category, m.then], ["Rock", "status", "slate_charge"])
	T.ok(BattleFoley.CLIPS.has("stamp_twice"))
	var r := _stamping({"effort": 5})
	T.eq(r.units.e0.plans[0].move, "stamp_twice")
	T.eq(r.end_round().filter(func(e): return e.t == "hit").size(), 0, "the stamp itself does no harm")
	T.eq(r.units.e0.plans[0].move, "slate_charge")
	T.eq(r.end_round().filter(func(e): return e.t == "hit").size(), 1)
	T.eq(r.units.e0.plans[0].move, "stamp_twice", "back to the start")


func test_sleep_stops_the_charge():
	var r := _stamping({"effort": 5})
	r.end_round()
	T.eq(r.units.e0.plans[0].move, "slate_charge")
	r.act("p1", "mourning_cry", "e0")
	T.eq(r.end_round().filter(func(e): return e.t == "hit").size(), 0)
	T.eq(r.units.e0.plans[0].move, "stamp_twice")


func test_moss_matches_wick_and_toughens_against_two():
	var r := BattleRules.create(GameData.battle("spar_moss"), _pair(), 3)
	var moss = r.units.e0
	T.eq(moss.c.level, 15, "Wick's level")
	T.eq(moss.full_guard, 4)
	T.eq(moss.acts, 2)
	T.eq(moss.top, roundi(moss.c.max_hp() * 1.55 * BattleRules.SPAR_HEALTH))
	T.ok(is_equal_approx(moss.might, 0.56 * BattleRules.SPAR_MIGHT))
	var solo := BattleRules.create(GameData.battle("spar_moss"), [_pair()[0]], 3)
	T.eq(solo.units.e0.top, roundi(solo.units.e0.c.max_hp() * 1.55), "no extra against Wick alone")
	T.ok(is_equal_approx(solo.units.e0.might, 0.56))


func test_moss_by_name_only_as_a_friend():
	var c := Creature.create("cairnram", 14)
	T.eq(c.own_name(), "Moss")
	T.eq(c.display_name(), "Cairnram")
	for move in ["lunge", "hold_fast", "bramble_rush", "slate_charge"]:
		T.ok(move in c.known, move)


func test_outcomes_heal_and_lead_on():
	var previous := Game.state
	for result in ["won", "lost", "left"]:
		Game.state = GameStateData.new()
		Game.state.party.assign(_pair())
		Game.state.party[1].hp = 1
		var next := Game.handle_battle_end("spar_moss", result)
		T.eq(next, "missing_moss_win" if result == "won" else "missing_moss_stop", result)
		T.eq(Game.state.has_flag("spar_moss_won"), result == "won", result)
		T.ok(Game.state.has_flag("sparred_cairnram"), result)
		T.eq(Game.state.party[1].hp, Game.state.party[1].max_hp(), "healed after " + result)
	Game.state = previous


func test_older_spars_end_as_before():
	var previous := Game.state
	Game.state = GameStateData.new()
	Game.state.party.assign(_pair())
	T.eq(Game.handle_battle_end("spar_bellfry", "won"), "spar_win")
	T.eq(Game.handle_battle_end("spar_bellfry", "left"), "spar_stop")
	T.eq(Game.handle_battle_end("spar_bellfry", "lost"), "spar_loss")
	T.ok(not Game.state.has_flag("spar_bellfry_won"))
	for result in ["won", "lost", "left"]:
		T.eq(Game.handle_battle_end("quay_hedge", result), GameData.battle("quay_hedge").on_finish)
	T.ok(not Game.state.has_flag("quay_hedge_won"))
	Game.state = previous


func test_moss_charge_is_visible_and_interruptible_with_two_actions():
	var warned := false
	for seed_value in 32:
		var r := BattleRules.create(GameData.battle("spar_moss"), _pair(), seed_value)
		var moss = r.units.e0
		T.eq(moss.plans.size(), 2)
		T.ok(not moss.plans.any(func(p): return p.move == "slate_charge"))
		if not moss.plans.any(func(p): return p.move == "stamp_twice"):
			continue
		warned = true
		r.end_round()
		T.eq(moss.plans[0].move, "slate_charge")
		T.ok(not r.forecast().e0[0].is_empty())
		r.effort = 5
		r.act("p1", "mourning_cry", "e0")
		T.ok(r.forecast().e0[0].is_empty())
		T.eq(moss.plans[0].stopped, "asleep")
	T.ok(warned)


## Both actions can target the same companion. A fresh starter pair should
## survive even Slate Charge and Bramble Rush together at the bank.
func test_moss_full_health_pair_can_survive_both_hits():
	for level in [14, 15, 16]:
		var pair := [Creature.create("wick", level), Creature.create("gull", level - 1)]
		var r := BattleRules.create(GameData.battle("spar_moss"), pair, 3)
		for friend in r.friends():
			var charge: int = r.hit(r.units.e0, "slate_charge", friend).amount
			var rush: int = r.hit(r.units.e0, "bramble_rush", friend).amount
			T.ok(charge + rush < friend.top, friend.id + " at level " + str(friend.c.level))
			T.ok(charge > rush)


## Moss saves Slate Charge for whoever is worse off, and its other action that
## round follows the charge. Both arrows show before the player acts.
func test_moss_charges_the_weaker_and_follows_up():
	T.eq(GameData.battle("spar_moss").enemies[0].habits, ["charges_the_weaker"])
	for hurt in [0, 1]:
		var r := _stamping({"effort": 5})
		r.units.e0.acts = 2
		r.units.e0.kit = {"stamp_twice": 1, "lunge": 1}
		var friend: BattleRules.Unit = r.units[r.field[hurt]]
		friend.hp = roundi(friend.top * 0.4)
		r.end_round()
		var plans: Array = r.units.e0.plans
		T.eq(plans[0].move, "slate_charge")
		T.eq(plans[0].place, hurt, "the charge goes at the one who's hurt")
		T.eq(plans[1].move, "lunge")
		T.eq(plans[1].place, hurt, "and the other action follows it")


func test_moss_portraits_before_and_after_joining():
	var s := GameStateData.new()
	var pages := preload("res://case/case_pages.gd")
	var entry := func(note): return note.id == "cairnram"
	T.ok(pages.people(s).filter(entry).is_empty())
	s.set_flag("saw_cairnram")
	var sighting: Dictionary = pages.people(s).filter(entry).front()
	T.eq(sighting.title, "Cairnram")
	var moss := Creature.create("cairnram", 14)
	s.resting.append(moss)
	var joined := pages.people(s).filter(entry)
	T.eq(joined.size(), 1)
	T.eq(joined[0].title, "Moss")
	var small := PartyRoster.portrait_of(moss)
	T.eq(small.resource_path, sighting.portrait)
	T.eq(small.get_size(), Vector2(160, 160))
	T.eq(PartyRoster.Journal.bust("cairnram", true).get_size(), Vector2(640, 640))
