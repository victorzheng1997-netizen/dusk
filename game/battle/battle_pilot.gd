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
			var actors := at.left_to_act()
			for who: String in actors:
				for id: String in at._command_ids(who):
					if id == "befriend":
						continue
					var tgs := at.targets(who, id)
					if tgs.is_empty():
						continue
					for target: String in tgs:
						var trial := at.copy()
						trial._quiet = true
						trial.act(who, id, target)
						var moves: Array = row[2].duplicate()
						moves.append([who, id, target])
						var done_round := trial.result != "" or trial.left_to_act().is_empty()
						next.append([score(trial, done_round), null if done_round else trial, moves])
		next.sort_custom(func(a, b): return a[0] > b[0])
		beam = next.slice(0, BEAM)
		if not beam.is_empty() and beam[0][0] >= best[0]:
			best = beam[0]
		# Stop expanding finished rounds.
		var live := []
		for row in beam:
			if row[1] != null:
				live.append(row)
		beam = live
	return best[2]


## How good things look once the enemies have done what they showed.
static func score(r: BattleRules, consume := false) -> float:
	if r.result == "won":
		return 1000.0
	var eff := r.effort
	var pat := r.patches
	var after := r if consume else r.copy()
	after._quiet = true
	if after.result == "":
		after._enemies_act()
		if after.result == "":
			after._tick([])
	if after.result == "won":
		return 1000.0
	var total := 1.5 * eff + 4.0 * pat
	for u in after.units.values():
		var share: float = float(u.hp) / u.top
		if u.foe:
			total -= 100.0 * share + 8.0 * int(u.hp > 0)
			total += 4.0 * (u.full_guard - u.guard) * int(u.open == 0) + 12.0 * int(u.open > 0)
			total += 6.0 * int(u.status == "Burned" or u.status == "Shaken") * int(u.up())
			total -= 18.0 * int(u.charge != "")
		else:
			total += 60.0 * share - 45.0 * int(not u.up()) - 8.0 * int(u.status == "Burned" or u.status == "Shaken")
	return total
