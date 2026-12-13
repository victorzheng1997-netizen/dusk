extends RefCounted
## Verifies the three late-game creatures (kilnback, fenlure, cairnram):
## species data, signature moves, audio foley, art frames, and battle logic.

const NEW_SPECIES := {
	"kilnback": {
		"types": ["Ember", "Stone"],
		"moves": ["ember_flick", "shell_up", "banked_coal", "kiln_heave"],
		"world": ["idle_right_0", "pose_brace", "pose_rest"],
	},
	"fenlure": {
		"types": ["Wild", "Tide"],
		"moves": ["brine_spray", "marsh_snare", "low_growl", "undertow"],
		"world": ["idle_right_0", "pose_lure", "pose_coil"],
	},
	"cairnram": {
		"types": ["Wild", "Stone"],
		"moves": ["lunge", "hold_fast", "bramble_rush", "slate_charge"],
		"world": ["idle_right_0", "pose_watch", "pose_graze"],
	},
}


func test_late_species_have_data_moves_foley_and_art():
	for id: String in NEW_SPECIES:
		var spec: Dictionary = NEW_SPECIES[id]
		var c := Creature.create(id, 15)
		T.eq(c.types(), spec.types, id + " types")
		T.eq(c.moves, spec.moves, id + " level 15 moves")
		for move_id: String in spec.moves:
			var m := GameData.move(move_id)
			T.ok(not m.is_empty(), "move exists: " + move_id)
			T.ok(BattleFoley.CLIPS.has(move_id), "foley exists: " + move_id)
		for pose: String in BattleFighter.POSES:
			var bpath := "res://art/world/battle/%s/%s.png" % [id, pose]
			T.ok(ResourceLoader.exists(bpath), "battle frame exists: " + bpath)
		for wpose: String in spec.world:
			var wpath := "res://art/world/chars/%s/%s.png" % [id, wpose]
			T.ok(ResourceLoader.exists(wpath), "world frame exists: " + wpath)


func test_late_creature_matchups_and_marsh_snare_speed_drop():
	var kiln := Creature.create("kilnback", 15)
	var fen := Creature.create("fenlure", 15)
	var ram := Creature.create("cairnram", 15)
	# Kilnback: 4x weak to Tide, 0.25x resistant to Ember
	T.eq(TypeChart.multiplier_vs("Tide", kiln.types()), 4.0)
	T.eq(TypeChart.multiplier_vs("Ember", kiln.types()), 0.25)
	# Cairnram: Tide and Gale hit neutrally
	T.eq(TypeChart.multiplier_vs("Tide", ram.types()), 1.0)
	T.eq(TypeChart.multiplier_vs("Gale", ram.types()), 1.0)
	# Marsh Snare deals Wild focus damage and drops foe speed by 1 stage
	var eng := BattleEngine.new(fen, ram, 42, [fen])
	var snare_idx := fen.moves.find("marsh_snare")
	T.ok(snare_idx >= 0, "fenlure knows marsh_snare")
	var hp_before := ram.hp
	var ev := eng.take_turn({"kind": "move", "index": snare_idx})
	T.ok(ram.hp < hp_before, "marsh_snare dealt damage")
	T.eq(ram.stages["spd"], -1, "marsh_snare lowered speed by 1")
	T.ok(ev.any(func(e): return e.get("t") == "stat" and e.get("key") == "spd" and e.get("stages") == -1), "emitted speed drop event")
