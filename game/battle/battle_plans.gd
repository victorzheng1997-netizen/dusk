class_name BattlePlans
extends RefCounted
## Picks what an enemy means to do this round. A fight lists each enemy's moves
## with how often it uses them: {"gust": 5, "climb": 3}. This is the only luck
## in a fight, and the player sees the answer before acting.

## How often it goes for whoever looks worse off, rather than anyone.
const PICKS_ON_WEAKER := 0.4


## [{move, place, stopped}], one for each move it makes. A fight can give an
## enemy habits in battles.json:
##   "charges_the_weaker": what it wound up for goes at whoever looks worse off,
##     and its other moves that round follow.
##   "covers_partner": raises guard to cover a living partner when neither is
##     braced yet.
##   "focus_exposed": locks aimed moves onto an exposed friend, or the weaker
##     friend when the owner is directing an order. When a friend has just
##     fallen, an order goes at whoever steps in, and otherwise they split up.
##   "eases_if_left": lashes out after a hit, and braces after a round in which
##     nobody touched it, though never twice running.
static func choose(u: BattleRules.Unit, r: BattleRules) -> Array:
	var out := []
	var aim := _focus_target(r) if "focus_exposed" in u.habits else -1
	if u.charge != "":
		var p := _plan(u.charge, r)
		if aim >= 0 and p.place >= 0:
			p.place = aim
		elif "charges_the_weaker" in u.habits and p.place >= 0:
			aim = _weaker(r)
			p.place = aim
		out.append(p)
	while out.size() < u.acts:
		var p := _plan(_pick(u, r, out.map(func(q): return q.move)), r)
		if aim >= 0 and p.place >= 0:
			p.place = aim
		out.append(p)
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
	if "eases_if_left" in u.habits:
		return (m.get("self", "") == "Braced") == (r.round_no > 1 and not u.struck and not u.braced)
	if m.category != "status":
		return true
	if already.any(func(a): return GameData.move(a).category == "status"):
		return false
	if m.get("then", "") != "":
		return not m.then in already
	if m.get("self", "") == "Braced":
		if already.any(func(a): return GameData.move(a).get("self", "") == "Braced"):
			return false
		if "covers_partner" in u.habits and r.foes().size() > 1:
			return u.open == 0 and not _partner_bracing(u, r)
		return r.round_no > 1 and u.open == 0 and u.guard < u.full_guard
	if m.get("gives", "") != "":
		return r.friends().any(func(f): return f.status != m.gives)
	return true


static func _partner_bracing(u: BattleRules.Unit, r: BattleRules) -> bool:
	for other: BattleRules.Unit in r.foes():
		if other == u:
			continue
		if other.braced:
			return true
		if other.plans.any(func(p): return GameData.move(p.move).get("self", "") == "Braced"):
			return true
	return false


static func _focus_target(r: BattleRules) -> int:
	var up := range(r.field.size()).filter(func(i): return r.units[r.field[i]].up())
	if up.is_empty():
		return -1
	# Someone fell and a friend is about to step in. An order goes at the
	# newcomer. Otherwise they split up, so one faint doesn't bring the next.
	if not r.empty_places.is_empty():
		return r.empty_places[0] if r.helping else r.rng.randi_range(0, r.field.size() - 1)
	var exposed := up.filter(func(i): return r.units[r.field[i]].exposed > 0)
	if exposed.size() == 1:
		return exposed[0]
	if exposed.size() > 1 or r.helping:
		return _weaker(r)
	return -1


static func _place(r: BattleRules) -> int:
	var up := range(r.field.size()).filter(func(i): return r.units[r.field[i]].up())
	if up.size() < 2:
		return up[0] if not up.is_empty() else 0
	if r.rng.randf() < PICKS_ON_WEAKER:
		return _weaker(r)
	return up[r.rng.randi_range(0, 1)]


## The place of whoever has the smaller share of their health left.
static func _weaker(r: BattleRules) -> int:
	var up := range(r.field.size()).filter(func(i): return r.units[r.field[i]].up())
	if up.size() < 2:
		return up[0] if not up.is_empty() else 0
	var share := func(i): return float(r.units[r.field[i]].hp) / r.units[r.field[i]].top
	return up[0] if share.call(up[0]) <= share.call(up[1]) else up[1]
