class_name BattlePlans
extends RefCounted
## Picks what an enemy means to do this round. A fight lists each enemy's moves
## with how often it uses them: {"gust": 5, "climb": 3}. This is the only luck
## in a fight, and the player sees the answer before acting.

## How often it goes for whoever looks worse off, rather than anyone.
const PICKS_ON_WEAKER := 0.4


## [{move, place, stopped}], one for each move it makes.
static func choose(u: BattleRules.Unit, r: BattleRules) -> Array:
	var out := []
	if u.charge != "":
		out.append(_plan(u.charge, r))
	while out.size() < u.acts:
		out.append(_plan(_pick(u, r, out.map(func(p): return p.move)), r))
	return out


static func _plan(move: String, r: BattleRules) -> Dictionary:
	var m := GameData.move(move)
	var aimed: bool = m.category != "status" or m.get("gives", "") != ""
	return {"move": move, "place": _place(r) if aimed and not m.get("all", false) else -1, "stopped": ""}


static func _pick(u: BattleRules.Unit, r: BattleRules, already: Array) -> String:
	var weights := {}
	var total := 0.0
	for id: String in u.kit:
		if _worth_it(id, u, r, already):
			weights[id] = float(u.kit[id])
			total += weights[id]
	var roll := r.rng.randf() * total
	for id: String in weights:
		roll -= weights[id]
		if roll < 0.0:
			return id
	return u.kit.keys()[0]


## No bracing with nothing to brace for, no shaking the shaken, and never two
## quiet moves in one round.
static func _worth_it(id: String, u: BattleRules.Unit, r: BattleRules, already: Array) -> bool:
	var m := GameData.move(id)
	if m.category != "status":
		return true
	if already.any(func(a): return GameData.move(a).category == "status"):
		return false
	if m.get("then", "") != "":
		return not m.then in already
	if m.get("self", "") == "Braced":
		return r.round_no > 1 and u.open == 0 and u.guard < u.full_guard
	if m.get("gives", "") != "":
		return r.friends().any(func(f): return f.status != m.gives)
	return true


static func _place(r: BattleRules) -> int:
	var up := range(r.field.size()).filter(func(i): return r.units[r.field[i]].up())
	if up.size() < 2:
		return up[0] if not up.is_empty() else 0
	if r.rng.randf() < PICKS_ON_WEAKER:
		var share := func(i): return float(r.units[r.field[i]].hp) / r.units[r.field[i]].top
		return up[0] if share.call(up[0]) <= share.call(up[1]) else up[1]
	return up[r.rng.randi_range(0, 1)]
