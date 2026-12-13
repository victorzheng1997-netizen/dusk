extends RefCounted

const LUNGE := 1  # index in Wick's level 12 moves
const EMBER := 0


func _fight(seed := 1, wick_lvl := 12, foe := "tinclaw", foe_lvl := 9) -> BattleEngine:
	return BattleEngine.new(Creature.create("wick", wick_lvl), Creature.create(foe, foe_lvl), seed)


func _of(events: Array, t: String) -> Array:
	return events.filter(func(e): return e.t == t)


func test_faster_moves_first():
	var b := _fight(3)
	var moves := _of(b.take_turn({"kind": "move", "index": LUNGE}), "move")
	T.eq(moves[0].side, "player", "Wick spd 21 beats Tinclaw spd 12")
	b = _fight(3)
	b.player.stages.spd = -6
	moves = _of(b.take_turn({"kind": "move", "index": LUNGE}), "move")
	T.eq(moves[0].side, "enemy")


func test_type_multiplier_reported():
	for seed in 20:
		var dmg := _of(_fight(seed).take_turn({"kind": "move", "index": LUNGE}), "damage")
		for d in dmg:
			if d.side == "enemy":
				T.eq(d.mult, 2.0)
				return
	T.ok(false, "Lunge never landed in 20 seeds")


func test_damage_bounds():
	var seen := {}
	for seed in 200:
		var b := _fight(seed)
		b.enemy.moves = ["shell_up"] as Array[String]
		b.enemy.stages.def = 0
		for d in _of(b.take_turn({"kind": "move", "index": LUNGE}), "damage"):
			if d.side == "enemy":
				T.ok(d.amount >= 13 and d.amount <= 16, "damage %d" % d.amount)
				seen[d.amount] = true
	T.ok(seen.size() >= 3, "random factor varies damage: %s" % str(seen.keys()))


func test_shaken_can_skip():
	var skips := 0
	for seed in 100:
		var b := _fight(seed)
		b.player.status = "Shaken"
		b.player.status_turns = 4
		for e in _of(b.take_turn({"kind": "move", "index": LUNGE}), "skip"):
			if e.side == "player":
				T.eq(e.reason, "shaken")
				skips += 1
	T.ok(skips > 10 and skips < 45, "about 25%% of turns lost, got %d" % skips)


func test_asleep_skips():
	var b := _fight(1)
	b.player.status = "Asleep"
	b.player.status_turns = 2
	var ev := b.take_turn({"kind": "move", "index": LUNGE})
	T.eq(_of(ev, "skip")[0].reason, "asleep")
	T.ok(_of(ev, "move").all(func(e): return e.side != "player"))
	b.take_turn({"kind": "move", "index": LUNGE})
	T.eq(b.player.status, "", "wakes after its turns")


func test_burn_ticks():
	var b := _fight(1)
	b.enemy.status = "Burned"
	b.enemy.moves = ["shell_up"] as Array[String]
	var ev := b.take_turn({"kind": "move", "index": 2})  # Low Growl: no damage
	var burns := ev.filter(func(e): return e.t == "damage" and e.get("source", "") == "burn")
	T.eq(burns.size(), 1)
	T.eq(burns[0].side, "enemy")
	T.eq(burns[0].amount, maxi(1, b.enemy.max_hp() / 16))


func test_status_immunity_when_statused():
	var landed := 0
	for seed in 10:
		var b := _fight(seed)
		b.enemy.status = "Soaked"
		b.enemy.status_turns = 3
		b.enemy.moves = ["shell_up"] as Array[String]
		var ev := b.take_turn({"kind": "move", "index": 2})  # Low Growl would Shake it
		T.eq(b.enemy.status, "Soaked")
		if _of(ev, "miss").is_empty():
			T.eq(_of(ev, "noeffect").size(), 1)
			landed += 1
	T.ok(landed > 0)


func test_soaked_wears_off():
	var b := _fight(1)
	b.enemy.status = "Soaked"
	b.enemy.status_turns = 3
	b.enemy.moves = ["shell_up"] as Array[String]
	b.player.moves = ["hold_fast"] as Array[String]
	for i in 3:
		b.take_turn({"kind": "move", "index": 0})
	T.eq(b.enemy.status, "")


func test_win_grants_xp():
	var b := _fight(1)
	b.enemy.hp = 1
	var ev := b.take_turn({"kind": "move", "index": LUNGE})
	if _of(ev, "miss").size() > 0:
		ev = b.take_turn({"kind": "move", "index": LUNGE})
	T.eq(b.result, "won")
	T.eq(_of(ev, "faint")[0].side, "enemy")
	T.eq(_of(ev, "xp")[0].amount, 231)
	T.eq(b.player.xp, 1728 + 231)


func test_wild_xp_keeps_base_yield():
	var b := _fight(1)
	b.wild = true
	b.enemy.hp = 0
	b._check_end([])
	T.eq(b.player.xp, 1728 + 77)


func test_win_levels_up():
	var b := _fight(1, 12, "tinclaw", 60)
	b.enemy.hp = 1
	b.player.stages.spd = 6
	var ev := b.take_turn({"kind": "move", "index": EMBER})
	T.eq(b.result, "won")
	T.ok(_of(ev, "level").size() >= 1)


func test_loss():
	var b := _fight(1)
	b.player.hp = 1
	b.player.stages.spd = -6
	b.enemy.moves = ["pinch"] as Array[String]
	b.take_turn({"kind": "move", "index": LUNGE})
	T.eq(b.result, "lost")
	T.eq(b.player.xp, 1728, "no xp on a loss")


func test_no_actions_after_result():
	var b := _fight(1)
	b.enemy.hp = 1
	while b.result == "":
		b.take_turn({"kind": "move", "index": LUNGE})
	T.eq(b.take_turn({"kind": "move", "index": LUNGE}), [])


func test_bad_action_ignored():
	var b := _fight(1)
	T.eq(b.take_turn({"kind": "move", "index": 9}), [])
	T.eq(b.take_turn({"kind": "run"}), [])
	T.eq(b.turn, 0)


func test_ai_prefers_super_effective():
	var rng := RandomNumberGenerator.new()
	var wick := Creature.create("wick", 12)
	var tin := Creature.create("tinclaw", 9)
	tin.status = "Shaken"  # no status rolls
	T.eq(BattleAI.choose(wick, tin, rng), LUNGE)
	wick.status = "Shaken"
	T.eq(tin.moves[BattleAI.choose(tin, wick, rng)], "pinch")


## The story fight uses Tinclaw at level 8 (ledger Task 6 ruling).
func _play(seed: int, lunge_only: bool) -> String:
	var b := _fight(seed, 12, "tinclaw", 8)
	var ai_rng := RandomNumberGenerator.new()
	ai_rng.seed = seed + 1000
	var turns := 0
	while b.result == "" and turns < 50:
		var i := LUNGE if lunge_only else BattleAI.choose(b.player, b.enemy, ai_rng)
		b.take_turn({"kind": "move", "index": i})
		turns += 1
	return b.result


func test_tutorial_balance():
	var ai_wins := 0
	var lunge_wins := 0
	for seed in 200:
		if _play(seed, false) == "won":
			ai_wins += 1
		if _play(seed, true) == "won":
			lunge_wins += 1
	T.ok(ai_wins >= 190, "AI wins %d/200" % ai_wins)
	T.ok(lunge_wins >= 180, "Lunge-only wins %d/200" % lunge_wins)


## Wick and a Mourngull against a Tinclaw that only braces.
func _party_fight(seed := 1) -> BattleEngine:
	var team := [Creature.create("wick", 12), Creature.create("gull", 10)]
	var b := BattleEngine.new(team[0], Creature.create("tinclaw", 8), seed, team)
	b.enemy.moves = ["shell_up"] as Array[String]
	return b


func _wild_fight(action := "offer") -> BattleEngine:
	var b := _fight(1, 12, "tinclaw", 8)
	b.enemy.moves = ["shell_up"] as Array[String]
	b.wild = true
	b.friend_action = action
	return b


func test_switch_costs_the_turn_and_keeps_party_order():
	var b := _party_fight()
	var wick: Creature = b.party[0]
	wick.stages.atk = 2
	var ev := b.take_turn({"kind": "switch", "index": 1})
	T.eq(ev[0].t, "switch")
	T.eq(ev[0].species, "gull")
	T.eq(ev[0].hp, b.party[1].max_hp())
	T.eq(_of(ev, "move").map(func(e): return e.side), ["enemy"])
	T.eq(b.turn, 1)
	T.eq(b.player, b.party[1])
	T.eq(b.party[0], wick, "Wick keeps slot one")
	T.eq(wick.stages.atk, 0)


func test_switch_refuses_active_fainted_and_unknown_slots():
	var b := _party_fight()
	for index in [0, -1, 2]:
		T.eq(b.take_turn({"kind": "switch", "index": index}), [])
	b.party[1].hp = 0
	T.eq(b.take_turn({"kind": "switch", "index": 1}), [])
	T.eq(b.turn, 0)


func test_faint_needs_a_free_replacement():
	var b := _party_fight()
	b.player.hp = 1
	b.player.stages.spd = -6
	b.enemy.moves = ["pinch"] as Array[String]
	var ev := b.take_turn({"kind": "move", "index": LUNGE})
	T.eq(_of(ev, "faint").size(), 1)
	T.eq(b.result, "")
	T.ok(b.must_switch)
	T.eq(b.take_turn({"kind": "move", "index": LUNGE}), [])
	T.eq(b.take_turn({"kind": "switch", "index": 0}), [])
	ev = b.take_turn({"kind": "switch", "index": 1})
	T.eq(ev.map(func(e): return e.t), ["switch"], "the enemy gets no free hit")
	T.eq(b.turn, 1)
	T.ok(not b.must_switch)
	b.player.hp = 1
	b.player.stages.spd = -6
	b.take_turn({"kind": "move", "index": 0})
	T.eq(b.result, "lost", "nobody left")


func test_befriend_needs_the_right_action_and_half_health():
	for action in ["offer", "wait"]:
		var b := _wild_fight(action)
		var wrong := "wait" if action == "offer" else "offer"
		b.enemy.hp = b.enemy.max_hp() / 2 + 1
		var ev := b.take_turn({"kind": "friend", "choice": action})
		T.eq(_of(ev, "friend")[0].reason, "wary")
		T.eq(_of(ev, "move").size(), 1, "the enemy still acts")
		b.enemy.hp = b.enemy.max_hp() / 2
		ev = b.take_turn({"kind": "friend", "choice": wrong})
		T.eq(_of(ev, "friend")[0].reason, "wrong")
		T.eq(b.turn, 2)
		T.eq(b.result, "")
		ev = b.take_turn({"kind": "friend", "choice": action})
		T.eq(ev, [{"t": "friend", "choice": action, "reason": ""}])
		T.eq(b.result, "befriended")
		T.eq(b.party.size(), 1, "Game adds the newcomer")


func test_befriend_refuses_owned_species_but_not_for_lack_of_room():
	var b := _wild_fight()
	b.enemy.hp = 1
	b.party = [b.player, Creature.create("tinclaw", 8)]
	var ev := b.take_turn({"kind": "friend", "choice": "offer"})
	T.eq(_of(ev, "friend")[0].reason, "owned")
	b.party = [b.player]
	b.resting = ["tinclaw"]
	ev = b.take_turn({"kind": "friend", "choice": "offer"})
	T.eq(_of(ev, "friend")[0].reason, "owned", "resting counts")
	b.resting = []
	while b.party.size() < DlgRunner.PARTY_MAX:
		b.party.append(Creature.create("gull", 8))
	ev = b.take_turn({"kind": "friend", "choice": "offer"})
	T.eq(_of(ev, "friend")[0].reason, "")
	T.eq(b.result, "befriended", "someone can rest instead")


func test_only_wild_fights_can_be_left():
	var b := _wild_fight()
	T.eq(b.take_turn({"kind": "leave"}), [{"t": "leave"}])
	T.eq(b.result, "left")
	b = _fight()
	for kind in ["leave", "friend"]:
		T.eq(b.take_turn({"kind": kind, "choice": "offer"}), [])
	T.eq(b.turn, 0)
