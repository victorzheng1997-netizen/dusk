extends RefCounted
## Verifies the three late-game creatures (kilnback, fenlure, cairnram):
## species data, signature moves, audio foley, art frames, and battle logic.

const NEW_SPECIES := {
	"kilnback": {
		"types": ["Fire", "Rock"],
		"moves": ["ember_flick", "shell_up", "banked_coal", "kiln_heave"],
		"world": ["idle_right_0", "pose_brace", "pose_rest"],
	},
	"fenlure": {
		"types": ["Nature", "Water"],
		"moves": ["brine_spray", "marsh_snare", "low_growl", "undertow"],
		"world": ["idle_right_0", "pose_lure", "pose_coil"],
	},
	"cairnram": {
		"types": ["Nature", "Rock"],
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


func test_late_creature_matchups_and_marsh_snare():
	var kiln := Creature.create("kilnback", 15)
	var fen := Creature.create("fenlure", 15)
	var ram := Creature.create("cairnram", 15)
	# Kilnback: 4x weak to Water, 0.25x resistant to Fire
	T.eq(TypeChart.multiplier_vs("Water", kiln.types()), 4.0)
	T.eq(TypeChart.multiplier_vs("Fire", kiln.types()), 0.25)
	# Cairnram: Water and Wind hit neutrally
	T.eq(TypeChart.multiplier_vs("Water", ram.types()), 1.0)
	T.eq(TypeChart.multiplier_vs("Wind", ram.types()), 1.0)
	# Marsh Snare hurts, and leaves them open to more.
	var foes := [{"species": "cairnram", "level": 15, "health": 2.0, "guard": 4, "plans": {"lunge": 1}}]
	var r := BattleRules.create({"enemies": foes, "effort": 2}, [fen], 42)
	var before: int = r.units.e0.hp
	r.act("p0", "marsh_snare", "e0")
	T.ok(r.units.e0.hp < before and r.units.e0.exposed > 0)
