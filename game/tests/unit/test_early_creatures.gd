extends RefCounted

const ROSTER := {
	"thistlehop": [7, "springheel", "p0", "Braced"],
	"bellfry": [8, "echo_chamber", "e0", "Exposed"],
	"briarhound": [10, "thornbound", "e0", "Exposed"],
	"sootmouse": [8, "cinder_scatter", "e0", "Shaken"],
	"cindermoor": [9, "smouldercoat", "p0", "Braced"],
	"steamussel": [9, "scalding_jet", "e0", "Burned"],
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
		var foes := [{"species": "drownbell", "level": 15, "health": 3.0, "guard": 4, "plans": {"lunge": 1}}]
		var r := BattleRules.create({"enemies": foes, "effort": 5}, [Creature.create(id, 15)], 42)
		var before: int = r.units.e0.hp
		T.ok(not r.act("p0", row[1], r.targets("p0", row[1])[0]).is_empty(), id)
		T.eq(r.units.e0.hp < before, id != "cindermoor", id)
		var on: BattleRules.Unit = r.units[row[2]]
		match row[3]:
			"Braced": T.ok(on.braced, id)
			"Exposed": T.ok(on.exposed > 0, id)
			_: T.eq(on.status, row[3], id)
