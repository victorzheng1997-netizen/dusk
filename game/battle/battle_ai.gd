class_name BattleAI
extends RefCounted
## Picks a move index for `me` against `foe`.


static func choose(me: Creature, foe: Creature, rng: RandomNumberGenerator) -> int:
	var best := -1
	var best_score := -1.0
	var status_moves: Array[int] = []
	for i in me.moves.size():
		var m := GameData.move(me.moves[i])
		if m.is_empty():
			continue
		if m.get("category", "") == "status":
			status_moves.append(i)
			continue
		var score := expected_damage(me, foe, m)
		if score > best_score:
			best_score = score
			best = i
	if not status_moves.is_empty() and foe.status == "" and rng.randf() < 0.3:
		return status_moves[rng.randi_range(0, status_moves.size() - 1)]
	if best == -1:
		return status_moves[0] if not status_moves.is_empty() else 0
	return best


static func expected_damage(me: Creature, foe: Creature, m: Dictionary) -> float:
	var stab := 1.25 if me.types().has(m.get("type", "")) else 1.0
	return float(m.get("power", 0)) * TypeChart.multiplier_vs(m.get("type", ""), foe.types()) \
		* stab * float(m.get("accuracy", 100)) / 100.0
