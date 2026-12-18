class_name BattlePilot
extends RefCounted
## Plays the player's side of a fight well: tries orders ahead of time against
## what the enemies have shown. For the balance tool, benchmarks and recordings.

const BEAM := 3


## The choices for this round, in order: [[who, command, target]].
static func plan(r: BattleRules) -> Array:
	var beam := [[score(r), r, []]]
	var best: Array = beam[0]
	while not beam.is_empty():
		var next := []
		for row in beam:
			var at: BattleRules = row[1]
			for who: String in at.left_to_act():
				for d in at.commands(who):
					if not d.ok or d.id == "befriend":
						continue
					for target: String in at.targets(who, d.id):
						var trial := at.copy()
						trial.act(who, d.id, target)
						var moves: Array = row[2].duplicate()
						moves.append([who, d.id, target])
						next.append([score(trial), trial, moves])
		next.sort_custom(func(a, b): return a[0] > b[0])
		beam = next.slice(0, BEAM)
		if not beam.is_empty() and beam[0][0] >= best[0]:
			best = beam[0]
	return best[2]


## How good things look once the enemies have done what they showed.
static func score(r: BattleRules) -> float:
	if r.result == "won":
		return 1000.0
	var after := r.copy()
	if after.result == "":
		after._enemies_act()
		if after.result == "":
			after._tick([])
	if after.result == "won":
		return 1000.0
	var total := 1.5 * r.effort + 4.0 * r.patches
	for u in after.units.values():
		var share: float = float(u.hp) / u.top
		if u.foe:
			total -= 100.0 * share + 8.0 * int(u.hp > 0)
			total += 4.0 * (u.full_guard - u.guard) * int(u.open == 0) + 12.0 * int(u.open > 0)
			total += 6.0 * int(u.status in ["Burned", "Shaken"]) * int(u.up())
			total -= 18.0 * int(u.charge != "")
		else:
			total += 60.0 * share - 45.0 * int(not u.up()) - 8.0 * int(u.status in ["Burned", "Shaken"])
	return total
