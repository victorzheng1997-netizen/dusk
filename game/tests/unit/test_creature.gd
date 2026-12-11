extends RefCounted


func test_type_chart():
	T.eq(TypeChart.multiplier("Tide", "Ember"), 2.0)
	T.eq(TypeChart.multiplier("Ember", "Stone"), 0.5)
	T.eq(TypeChart.multiplier("Gale", "Tide"), 1.0)
	T.eq(TypeChart.multiplier("Gloom", "Ember"), 0.5)
	T.eq(TypeChart.multiplier("Nonsense", "Tide"), 1.0)


func test_dual_type():
	var wick := ["Ember", "Gloom"]
	for t in ["Stone", "Tide", "Gale"]:
		T.eq(TypeChart.multiplier_vs(t, wick), 2.0, t)
	T.eq(TypeChart.multiplier_vs("Wild", wick), 0.5)
	T.eq(TypeChart.multiplier_vs("Ember", wick), 1.0)
	T.eq(TypeChart.multiplier_vs("Gloom", wick), 1.0)
	T.eq(Creature.create("wick", 12).types(), ["Ember", "Gloom"])
	T.eq(Creature.create("tinclaw", 9).types(), ["Stone"])


func test_stat_formula():
	var w := Creature.create("wick", 12)
	T.eq(w.max_hp(), 35)
	T.eq(w.hp, 35)
	T.eq(w.stat("spd"), 21)
	T.eq(w.xp, 1728)


func test_learnset_at_level():
	T.eq(Creature.create("wick", 12).moves, ["ember_flick", "lunge", "low_growl", "hold_fast"])
	T.eq(Creature.create("tinclaw", 6).moves, ["pinch", "brine_spray"])
	T.eq(Creature.create("wick", 9).moves, ["ember_flick", "lunge", "low_growl"])


func test_unknown_species_is_null():
	T.eq(Creature.create("missingno", 5), null)


func test_stage_multiplier():
	var w := Creature.create("wick", 12)
	var base := w.stat("def")
	w.stages.def = 1
	T.eq(w.stat("def"), int(base * 1.5))
	w.stages.def = -2
	T.eq(w.stat("def"), int(base * 0.5))
	w.stages.def = 9
	T.eq(w.stat("def"), int(base * 4.0), "clamped to +6")


func test_gain_xp_levels_up():
	var w := Creature.create("wick", 12)
	w.hp -= 10
	var before_max := w.max_hp()
	var levels := w.gain_xp(600)
	T.eq(levels, [13])
	T.eq(w.level, 13)
	T.eq(w.hp, 25 + (w.max_hp() - before_max))


func test_gain_xp_learns_and_drops_oldest():
	var t := Creature.create("tinclaw", 6)
	T.eq(t.gain_xp(7 * 7 * 7 - 6 * 6 * 6), [7])
	T.eq(t.moves, ["pinch", "brine_spray", "shell_up"])


func test_heal_full():
	var w := Creature.create("wick", 12)
	w.hp = 1
	w.status = "Burned"
	w.status_turns = 2
	w.stages.atk = 3
	w.heal_full()
	T.eq(w.hp, 35)
	T.eq(w.status, "")
	T.eq(w.stages.atk, 0)
	T.ok(not w.fainted())


func test_roundtrip():
	var w := Creature.create("wick", 12)
	w.hp = 20
	w.status = "Soaked"
	var back := Creature.from_dict(JSON.parse_string(JSON.stringify(w.to_dict())))
	T.eq(back.species_id, "wick")
	T.eq(back.level, 12)
	T.eq(back.xp, w.xp)
	T.eq(back.hp, 20)
	T.eq(back.moves, w.moves)
	T.eq(back.status, "Soaked")


func test_from_dict_rejects_bad_data():
	T.eq(Creature.from_dict({"species_id": "nope", "level": 5}), null)
	var c := Creature.from_dict({"species_id": "wick", "level": 12, "hp": 999})
	T.eq(c.hp, c.max_hp(), "hp clamped")
