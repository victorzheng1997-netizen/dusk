extends RefCounted


func test_type_chart():
	T.eq(TypeChart.multiplier("Water", "Fire"), 2.0)
	T.eq(TypeChart.multiplier("Fire", "Rock"), 0.5)
	T.eq(TypeChart.multiplier("Wind", "Water"), 1.0)
	T.eq(TypeChart.multiplier("Dark", "Fire"), 0.5)
	T.eq(TypeChart.multiplier("Nonsense", "Water"), 1.0)


func test_eight_type_chart():
	T.eq(TypeChart.TYPES, ["Water", "Fire", "Rock", "Wind", "Nature", "Dark", "Ice", "Electric"])
	var rows := [
		[0.5, 2, 2, 1, 0.5, 1, 2, 1],
		[0.5, 0.5, 0.5, 1, 2, 2, 2, 1],
		[1, 2, 1, 2, 0.5, 1, 1, 2],
		[1, 1, 0.5, 1, 2, 2, 1, 0.5],
		[2, 0.5, 2, 0.5, 1, 1, 0.5, 1],
		[1, 0.5, 1, 2, 1, 2, 1, 2],
		[0.5, 0.5, 2, 1, 2, 1, 0.5, 1],
		[2, 1, 0.5, 2, 1, 0.5, 1, 0.5],
	]
	for i in rows.size():
		var attack: String = TypeChart.TYPES[i]
		for j in rows.size():
			var target: String = TypeChart.TYPES[j]
			T.eq(TypeChart.multiplier(attack, target), float(rows[i][j]), attack + " into " + target)
			for k in range(j + 1, rows.size()):
				var pair := [target, TypeChart.TYPES[k]]
				T.eq(TypeChart.multiplier_vs(attack, pair), float(rows[i][j] * rows[i][k]), attack + " into " + str(pair))


func test_dual_type():
	var wick := ["Fire", "Dark"]
	for t in ["Rock", "Water", "Wind"]:
		T.eq(TypeChart.multiplier_vs(t, wick), 2.0, t)
	T.eq(TypeChart.multiplier_vs("Nature", wick), 0.5)
	T.eq(TypeChart.multiplier_vs("Fire", wick), 1.0)
	T.eq(TypeChart.multiplier_vs("Dark", wick), 1.0)
	T.eq(Creature.create("wick", 12).types(), ["Fire", "Dark"])
	T.eq(Creature.create("tinclaw", 9).types(), ["Rock"])


func test_stat_formula():
	var w := Creature.create("wick", 12)
	T.eq(w.max_hp(), 35)
	T.eq(w.hp, 35)
	T.eq(w.stat("spd"), 21)
	T.eq(w.xp, 1728)


func test_learnset_at_level():
	T.eq(Creature.create("wick", 12).moves, ["lunge", "ember_flick", "low_growl", "black_flame"])
	T.eq(Creature.create("tinclaw", 6).moves, ["pinch", "brine_spray"])
	T.eq(Creature.create("wick", 9).moves, ["lunge", "ember_flick", "low_growl"])


func test_unknown_species_is_null():
	T.eq(Creature.create("missingno", 5), null)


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
	w.heal_full()
	T.eq(w.hp, 35)
	T.ok(not w.fainted())


func test_roundtrip():
	var w := Creature.create("wick", 12)
	w.hp = 20
	var back := Creature.from_dict(JSON.parse_string(JSON.stringify(w.to_dict())))
	T.eq(back.species_id, "wick")
	T.eq(back.level, 12)
	T.eq(back.xp, w.xp)
	T.eq(back.hp, 20)
	T.eq(back.moves, w.moves)


func test_old_saves_catch_up_with_the_new_moves():
	var old := {"species_id": "wick", "level": 13, "moves": ["ember_flick", "lunge", "low_growl", "hold_fast"]}
	T.eq(Creature.from_dict(old).moves, ["ember_flick", "lunge", "low_growl", "black_flame"])
	old = {"species_id": "gull", "level": 10, "moves": ["peck", "gust", "mourning_cry"]}
	T.eq(Creature.from_dict(old).moves, ["peck", "gust", "mourning_cry", "squall"])
	old = {"species_id": "gull", "level": 8, "moves": ["peck", "gust"]}
	T.eq(Creature.from_dict(old).moves, ["peck", "gust"], "nothing early")


func test_gaining_a_level_does_not_wake_the_fainted():
	var w := Creature.create("wick", 12)
	w.hp = 0
	w.gain_xp(600)
	T.eq([w.level, w.hp], [13, 0])


func test_from_dict_rejects_bad_data():
	T.eq(Creature.from_dict({"species_id": "nope", "level": 5}), null)
	var c := Creature.from_dict({"species_id": "wick", "level": 12, "hp": 999})
	T.eq(c.hp, c.max_hp(), "hp clamped")
