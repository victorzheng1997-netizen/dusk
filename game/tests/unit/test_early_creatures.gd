extends RefCounted

const ROSTER := {
	"thistlehop": [7, "springheel", "self", "spd", 1],
	"bellfry": [8, "echo_chamber", "foe", "res", -1],
	"briarhound": [10, "thornbound", "foe", "spd", -1],
	"sootmouse": [8, "cinder_scatter", "foe", "atk", -1],
	"cindermoor": [9, "smouldercoat", "self", "def", 2],
	"steamussel": [9, "scalding_jet", "foe", "Burned", 20],
}


func test_early_creatures_learn_signatures_and_have_cues():
	for id: String in ROSTER:
		var row: Array = ROSTER[id]
		var c := Creature.create(id, row[0] - 1)
		T.eq(c.moves.size(), 2, id)
		T.ok(not c.moves.has(row[1]), id)
		c.gain_xp(int(row[0]) ** 3 - c.xp)
		T.eq(c.moves.back(), row[1], id)
		c.gain_xp(15 ** 3 - c.xp)
		T.eq(c.moves, Creature.create(id, 15).moves, id)
		T.eq(c.moves.size(), 4, id)
		for move in c.moves:
			T.ok(not GameData.move(move).is_empty(), move)
			T.ok(BattleFoley.CLIPS.has(move), move)


func test_early_creatures_signature_turns():
	for id: String in ROSTER:
		var row: Array = ROSTER[id]
		var c := Creature.create(id, 15)
		var foe := Creature.create("drownbell", 15)
		foe.moves.assign(["lunge"])
		var battle := BattleEngine.new(c, foe, 42)
		var events := battle.take_turn({"kind": "move", "index": c.moves.find(row[1])})
		T.ok(not events.is_empty(), id)
		T.eq(foe.hp < foe.max_hp(), id != "cindermoor", id)
		if id == "steamussel":
			T.eq(GameData.move(row[1]).effect.chance, row[4])
			continue
		var target := c if row[2] == "self" else foe
		T.eq(target.stages[row[3]], row[4], id)


func test_scalding_jet_can_burn_but_does_not_always_burn():
	var burns := 0
	for seed_value in 50:
		var c := Creature.create("steamussel", 12)
		var foe := Creature.create("tinclaw", 12)
		foe.moves.assign(["pinch"])
		var battle := BattleEngine.new(c, foe, seed_value)
		battle.take_turn({"kind": "move", "index": c.moves.find("scalding_jet")})
		if foe.status == "Burned":
			burns += 1
	T.ok(burns > 0 and burns < 50)
