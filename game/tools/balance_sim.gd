extends SceneTree
## Plays a chapter's fights many times with the real BattleRules and prints
## how hard each one is. Run it with tools/balance.sh, which lists the options.

const MAX_ROUNDS := 40
const MAX_TRIES := 40
const PLANNER_RUNS := 100
const TABLES := ["battles", "species", "moves"]
## Simulated players, worst to best.
##   masher   the strongest hit every time, never uses Rook or reads a plan
##   casual   usually the strongest hit, uses Rook when the need is obvious
##   planner  tries orders ahead of time against what the enemies have shown
const PLAYERS := ["masher", "casual", "planner"]
const TOO_HARD := 60.0

var rng := RandomNumberGenerator.new()
var route := {}
var runs := 1000
var only: PackedStringArray = []
## {species: the moves to bring}, once they know them.
var bring := {}
## {species: its trait}, or "none" for none at all.
var habits := {}


func _init() -> void:
	_main.call_deferred()


func _main() -> void:
	# Only when run as the tool. A test makes one to play single fights.
	if Engine.get_main_loop() != self:
		return
	quit(_report())


func _report() -> int:
	var sets: PackedStringArray = []
	var players := PLAYERS.duplicate()
	var dir := ""
	var name := "chapter1"
	var why := ""
	var rng_seed := 2026
	var sets_of_moves := {}
	var wanted := {}
	var wanted_path := ""
	for arg in OS.get_cmdline_user_args():
		var key := arg.get_slice("=", 0)
		var value := arg.substr(key.length() + 1)
		match key:
			"--routes": dir = value
			"--route": name = value
			"--only": only = value.split(",", false)
			"--set": sets.append_array(value.split(",", false))
			"--why": why = value
			"--moves":
				for part in value.split(",", false):
					var ids := part.get_slice(":", 1).split("+", false)
					var kind := GameData.species(part.get_slice(":", 0))
					var can: Array = (kind.get("learnset", []) + kind.get("taught", [])).map(func(row): return row[1])
					if ids.is_empty() or ids.size() > Creature.MAX_MOVES or Array(ids).any(func(id): return not id in can):
						return _fail("--moves needs up to four moves they learn, like wick:lunge+ember_flick+kindle+black_flame")
					if not Array(ids).any(Creature.builds):
						return _fail("%s needs one attack that builds effort" % part.get_slice(":", 0))
					sets_of_moves[part.get_slice(":", 0)] = ids
			"--traits":
				for part in value.split(",", false):
					var who := part.get_slice(":", 0)
					var t := part.get_slice(":", 1)
					if not (t == "none" or t in GameData.species(who).get("traits", [])):
						return _fail("--traits needs one of their own, or none, like gull:sea_legs")
					wanted[who] = t
			"--path": wanted_path = value
			"--quick": players.erase("planner")
			"--runs", "--seed":
				if not value.is_valid_int() or int(value) < 1:
					return _fail("%s needs a whole number above 0" % key)
				if key == "--runs":
					runs = int(value)
				else:
					rng_seed = int(value)
			_: return _fail("unknown option %s" % arg)
	route = load_route(dir.path_join(name + ".json"))
	var problem := check_route(route)
	if problem != "":
		return _fail("%s: %s" % [name, problem])
	if wanted_path != "":
		for path in route.paths.keys():
			if not wanted_path.to_lower() in path.to_lower():
				route.paths.erase(path)
		if route.paths.is_empty():
			return _fail("no path in %s matches '%s'" % [name, wanted_path])
	for id in Array(only) + ([why] if why != "" else []):
		if GameData.battle(id).is_empty():
			return _fail("no fight called '%s' in game/data/battles.json" % id)
	var before := {}
	if not (sets.is_empty() and sets_of_moves.is_empty() and wanted.is_empty()) and why == "":
		before = _simulate(players, rng_seed)
	bring = sets_of_moves
	habits = wanted
	for species: String in habits:
		sets.append("%s has %s" % [species, habits[species]])
	for species: String in bring:
		sets.append("%s brings %s" % [species, ", ".join(bring[species])])
	for change in sets.slice(0, sets.size() - bring.size() - habits.size()):
		problem = apply_set(change)
		if problem != "":
			return _fail(problem)
	if why != "":
		_explain(why)
		return 0
	_print_table(_simulate(players, rng_seed), before, sets, "planner" in players)
	return 0


func _fail(message: String) -> int:
	printerr("balance: " + message)
	return 2


static func load_route(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}


## An empty string, or what is wrong with the route.
static func check_route(r: Dictionary) -> String:
	if not r.get("paths") is Dictionary or not r.get("start") is Dictionary:
		return "missing or not a route file"
	if Creature.create(str(r.start.get("species", "")), int(r.start.get("level", 0))) == null:
		return "start names an unknown species"
	for path in r.paths:
		for step: Dictionary in r.paths[path]:
			var kind: String = step.keys()[0] if not step.is_empty() else ""
			match kind:
				"fight", "befriend", "reward":
					var b := GameData.battle(step[kind])
					if b.is_empty():
						return "unknown fight '%s' in '%s'" % [step[kind], path]
					if kind == "befriend" and not b.get("wild", false):
						return "'%s' can't be befriended" % step[kind]
				"join":
					if GameData.species(step.join).is_empty() or not step.has("level"):
						return "bad companion '%s' in '%s'" % [step.join, path]
				"home":
					if GameData.species(step.home).is_empty():
						return "bad companion '%s' in '%s'" % [step.home, path]
				"rest", "heal":
					pass
				"learn":
					if GameData.move(step.learn).is_empty() or GameData.species(str(step.get("by", ""))).is_empty():
						return "bad move '%s' in '%s'" % [step.learn, path]
				_:
					return "unknown step '%s' in '%s'" % [kind, path]
	return ""


## Changes one number in the loaded data, never the file. The path is the
## table, then the keys: battles.pike.enemies.0.level=11.
static func apply_set(change: String) -> String:
	var keys := change.get_slice("=", 0).split(".")
	var value := change.substr(change.get_slice("=", 0).length() + 1)
	if not value.is_valid_float() or keys.size() < 3 or not keys[0] in TABLES:
		return "--set needs a table, a path and a number, like battles.pike.enemies.0.level=11"
	var at = GameData._table(keys[0])
	for i in range(1, keys.size() - 1):
		at = _inside(at, keys[i])
		if not (at is Dictionary or at is Array):
			return "nothing at '%s'" % ".".join(keys.slice(0, i + 1))
	if not at is Dictionary or not at.get(keys[-1]) is float:
		return "no number at '%s'" % ".".join(keys)
	at[keys[-1]] = float(value)
	return ""


static func _inside(at: Variant, key: String) -> Variant:
	if at is Array:
		return at[int(key)] if key.is_valid_int() and int(key) < at.size() else null
	return at.get(key)


# Playing through -----------------------------------------------------------

## {"path|habit|player|fight": [one result per playthrough]}
func _simulate(players: Array, rng_seed: int) -> Dictionary:
	rng.seed = rng_seed
	var out := {}
	for path in route.paths:
		for habit in ["rests", "rushes"]:
			for player in players:
				for i in (mini(runs, PLANNER_RUNS) if player == "planner" else runs):
					_play(path, habit, player, out)
	return out


func _starter(data: Dictionary, species: String) -> Creature:
	var c := Creature.create(species, int(data.level))
	if data.has("xp"):
		c.gain_xp(int(data.xp) - c.xp)
	return c


## Plays one path and returns everyone at the end, travelling friends first.
func _play(path: String, habit: String, player: String, out: Dictionary) -> Array:
	var party := [_starter(route.start, route.start.species)]
	# Friends staying at Ada's. They're paid for every fight too.
	var resting := []
	for step: Dictionary in route.paths[path]:
		match step.keys()[0]:
			"join":
				party.append(_starter(step, step.join))
			"home":
				for c: Creature in party.filter(func(c): return c.species_id == step.home):
					party.erase(c)
					resting.append(c)
			"heal":
				_heal(party)
			"rest":
				if habit == "rests":
					_heal(party)
			"reward":
				_pay(party + resting, step.reward)
			"learn":
				for c: Creature in party:
					if c.species_id == step.by:
						c.teach(step.learn)
			"fight", "befriend":
				var id: String = step.values()[0]
				var first := {}
				for attempt in MAX_TRIES:
					var r := _fight(id, party, player, step.has("befriend"), step.get("confront", true))
					if attempt == 0:
						first = r
					first.tries = attempt + 1
					if r.result != "lost":
						_pay(party + resting, id)
					if r.result == "befriended" and step.has("befriend"):
						var d: Dictionary = GameData.battle(id).enemies[0]
						party.append(Creature.create(d.species, int(d.level)))
					if r.result != "lost":
						break
					_heal(party)
					# Nobody has to win a wild fight to carry on.
					if step.has("befriend"):
						break
				# The game heals everyone once a practice bout is over.
				if GameData.battle(id).get("spar", false):
					_heal(party)
				var key := "|".join([path, habit, player, id])
				if not out.has(key):
					out[key] = []
				out[key].append(first)
	return party + resting


func _heal(party: Array) -> void:
	for c: Creature in party:
		c.heal_full()


func _pay(party: Array, id: String) -> void:
	for c: Creature in party:
		c.gain_xp(BattleRules.reward(GameData.battle(id)))


## As many of the chosen moves as it has learned, then what it had.
func _choose_moves(c: Creature) -> void:
	if habits.has(c.species_id):
		c.trait_id = "" if habits[c.species_id] == "none" else habits[c.species_id]
	if not bring.has(c.species_id):
		return
	var picked: Array[String] = []
	for id: String in Array(bring[c.species_id]) + c.moves + c.known:
		if id in c.known and not id in picked and picked.size() < Creature.MAX_MOVES:
			picked.append(id)
	c.moves = picked


func _fight(id: String, party: Array, player: String, friend: bool, confront := true) -> Dictionary:
	for c: Creature in party:
		_choose_moves(c)
	var b := GameData.battle(id)
	# One that won't join is still settled Rook's way.
	friend = friend or not b.get("joins", true)
	var r := BattleRules.create(b, party, rng.randi())
	r.events_on = false
	r.can_confront = confront and not b.get("confront", {}).get("ways", []).is_empty()
	# How close it came, read at the end of every round, before the breather
	# a win gives (which also stands up anyone who fainted).
	var low := 1.0
	var went_down := false
	while r.result == "" and r.round_no < MAX_ROUNDS:
		while not r.empty_places.is_empty():
			r.send_in(r.reserves()[0].id)
		var foe: BattleRules.Unit = r.foes()[0]
		var can_settle := r.friend_action != "wick" or r.wick() != ""
		if friend and can_settle and (foe.hp * 2 <= foe.top or foe.open > 0):
			r.act("rook", "befriend", r.friend_action)
		else:
			match player:
				"masher": _mash(r, friend)
				"casual": _casual(r, friend)
				"planner":
					for c in BattlePilot.plan(r):
						r.act(c[0], c[1], c[2])
		if r.result == "":
			r.end_round()
		var now := _health(r)
		low = minf(low, now.hp)
		went_down = went_down or now.down
	var end := _health(r)
	r.settle()
	return {"result": r.result if r.result != "" else "lost", "turns": r.round_no,
		"hp": end.hp, "low": low, "down": went_down, "tapped": r.tapped}


## The friends' health together, 0 to 1, and whether any of them is down.
static func _health(r: BattleRules) -> Dictionary:
	var hp := 0
	var top := 0
	var down := false
	for u: BattleRules.Unit in r.units.values():
		if not u.foe:
			hp += maxi(u.hp, 0)
			top += u.top
			down = down or not u.up()
	return {"hp": hp / float(maxi(top, 1)), "down": down}


# Players -------------------------------------------------------------------

## [command, target, damage] of their strongest hit. `gentle` avoids knocking
## out something Rook wants to befriend.
func _strongest(r: BattleRules, who: String, gentle := false) -> Array:
	var best := ["", "", -1]
	for d in r.commands(who):
		if not d.ok or d.get("category", "status") == "status":
			continue
		for target: String in r.targets(who, d.id):
			var total := 0
			for foe in (r.foes() if target == "all" else [r.units[target]]):
				var amount: int = r.hit(r.units[who], d.id, foe).amount
				total += -50 if gentle and amount >= foe.hp else mini(amount, foe.hp)
			if total > best[2]:
				best = [d.id, target, total]
	return best


func _mash(r: BattleRules, friend: bool) -> void:
	for u in r.friends():
		var pick := _strongest(r, u.id, friend)
		if pick[0] != "" and r.result == "":
			r.act(u.id, pick[0], pick[1])


func _casual(r: BattleRules, friend: bool) -> void:
	var late := rng.randf() < 0.3
	if not late:
		_casual_rook(r)
	var team := r.friends().map(func(u): return u.id)
	if rng.randf() < 0.5:
		team.reverse()
	for who: String in team:
		if r.result != "" or not who in r.left_to_act():
			continue
		# Anyone would get in front of a friend about to go down.
		var guards := r.commands(who).filter(func(d): return d.ok and d.get("covers", false))
		if not guards.is_empty():
			var mate := r.partner(who)
			var coming := _coming(r).get(mate, 0) as int
			if coming >= r.units[mate].hp and r.units[who].hp * 2 > coming:
				r.act(who, guards[0].id, "self")
				continue
		var pick := _strongest(r, who, friend)
		if rng.randf() < 0.3:
			var all := r.commands(who).filter(func(d): return d.ok and d.id != "switch")
			var d: Dictionary = all[rng.randi_range(0, all.size() - 1)]
			var at := r.targets(who, d.id)
			pick = [d.id, at[rng.randi_range(0, at.size() - 1)]]
		if pick[0] != "":
			r.act(who, pick[0], pick[1])
	if late:
		_casual_rook(r)


## {friend: the damage on its way to them}
func _coming(r: BattleRules) -> Dictionary:
	var coming := {}
	var plans := r.forecast()
	for id in plans:
		for hits in plans[id]:
			for h in hits:
				coming[h.target] = coming.get(h.target, 0) + h.amount
	return coming


## What most people would do: help whoever is badly hurt, use a clue, step in
## for somebody in danger, otherwise read or encourage. Sometimes forgets.
func _casual_rook(r: BattleRules) -> void:
	if r.result != "" or rng.randf() < 0.12:
		return
	var coming := _coming(r)
	var worst := ""
	for id: String in r.targets("rook", "patch"):
		if id in r.field and (worst == "" or r.units[id].hp * r.units[worst].top < r.units[worst].hp * r.units[id].top):
			worst = id
	if worst != "" and r.units[worst].hp * 2 < r.units[worst].top:
		r.act("rook", "patch", worst)
		return
	# Two Taps when something's wrong with Wick, and now and then anyway.
	var wick := r.wick()
	if not r.targets("rook", "taps").is_empty() and rng.randf() < (0.7 if r.units[wick].status != "" else 0.3):
		r.act("rook", "taps", wick)
		var pick := _strongest(r, wick)
		if pick[0] != "" and wick in r.left_to_act():
			r.act(wick, pick[0], pick[1])
		return
	if not r.targets("rook", "confront").is_empty() and rng.randf() < 0.5:
		r.act("rook", "confront", "none")
		return
	for u in r.friends():
		var other := r.partner(u.id)
		if other != "" and r.units[other].hp <= coming.get(other, 0) and u.hp > coming.get(other, 0) and rng.randf() < 0.6:
			if not r.act("rook", "call", u.id).is_empty():
				return
	var unread := r.foes().filter(func(u): return not u.known)
	if not unread.is_empty() or rng.randf() < 0.5:
		var at: Array = r.targets("rook", "read")
		r.act("rook", "read", unread[0].id if not unread.is_empty() else (at[0] if not at.is_empty() else ""))
		return
	var ready := r.targets("rook", "steady")
	if not ready.is_empty():
		r.act("rook", "steady", ready[rng.randi_range(0, ready.size() - 1)])


# Reports -------------------------------------------------------------------

func _print_table(now: Dictionary, before: Dictionary, sets: PackedStringArray, planner: bool) -> void:
	var cap := ", %d for the planner" % PLANNER_RUNS if planner and runs > PLANNER_RUNS else ""
	print("%s, %d playthroughs per row%s" % [route.get("name", "Route"), runs, cap])
	if not before.is_empty():
		print("Trying %s. Brackets show the change from the game as it is." % ", ".join(sets))
	print("First try: fights won (or befriended) the first time. The rest describe wins, before the")
	print("breather a win gives: HP the party's health at the end, low its lowest at the end of a round,")
	print("down how often a friend fainted along the way.")
	var heading := ""
	var hard := []
	for key: String in now:
		var part := key.split("|")
		if not only.is_empty() and not part[3] in only:
			continue
		if heading != part[0] + part[1]:
			heading = part[0] + part[1]
			print("\n%s, %s" % [part[0], "uses every rest" if part[1] == "rests" else "skips optional rests"])
			print("  %-9s%-18s%-19s%-7s%-7s%-6s%-6s%s" % ["player", "fight", "first try", "tries", "turns", "HP", "low", "down"])
		var s := summary(now[key])
		var first := "%3.0f%%" % s.first
		if before.has(key):
			first += " (%+.0f)" % (s.first - summary(before[key]).first)
		var won: bool = s.first > 0
		print("  %-9s%-18s%-19s%-7s%-7d%-6s%-6s%s" % [part[2], part[3], first, "%.1f" % s.tries, s.turns,
			"%.0f%%" % s.hp if won else "-", "%.0f%%" % s.low if won else "-", "%.0f%%" % s.down if won else "-"])
		if part[1] == "rests" and part[2] == "casual" and s.first < TOO_HARD:
			hard.append("%s on '%s' (%.0f%%)" % [part[3], part[0], s.first])
	print("\nBelow %.0f%% for a casual player who rests: %s" % [TOO_HARD, ", ".join(hard) if not hard.is_empty() else "none"])


static func summary(results: Array) -> Dictionary:
	var won := results.filter(func(r): return r.result != "lost")
	var turns := results.map(func(r): return r.turns)
	turns.sort()
	var tries := 0.0
	var hp := 0.0
	var low := 0.0
	var down := 0.0
	for r in results:
		tries += r.tries
	for r in won:
		hp += r.hp
		low += r.low
		down += 1.0 if r.down else 0.0
	var n := float(results.size())
	var w := maxf(won.size(), 1.0)
	return {"first": 100.0 * won.size() / n, "tries": tries / n, "turns": turns[turns.size() / 2],
		"hp": 100.0 * hp / w, "low": 100.0 * low / w, "down": 100.0 * down / w}


## What every hit does both ways, for everyone who could be in the fight.
func _explain(id: String) -> void:
	var b := GameData.battle(id)
	print("Damage to a full guard, then to an open one. Joining levels, nothing else going on.")
	var party := [Creature.create(route.start.species, int(route.start.level))]
	for path in route.paths:
		for step: Dictionary in route.paths[path]:
			var c: Creature = null
			if step.has("join"):
				c = Creature.create(step.join, int(step.level))
			elif step.has("befriend"):
				var d: Dictionary = GameData.battle(step.befriend).enemies[0]
				c = Creature.create(d.species, int(d.level))
			if c and not party.any(func(p): return p.species_id == c.species_id):
				party.append(c)
	for c: Creature in party:
		var r := BattleRules.create(b, [c], 1)
		print("\n%s level %d, %d HP, speed %d" % [c.display_name(), c.level, c.hp, c.stat("spd")])
		for foe in r.foes():
			print("  against %s level %d, %d HP, speed %d, guard %d" % [foe.c.display_name(), foe.c.level, foe.hp, foe.c.stat("spd"), foe.guard])
			for move in c.moves:
				if GameData.move(move).category != "status":
					var shut := r.hit(r.units.p0, move, foe)
					foe.open = 1
					var wide := r.hit(r.units.p0, move, foe)
					foe.open = 0
					print("    deals %-13s%3d %3d   guard %d" % [GameData.move(move).name, shut.amount, wide.amount, shut.guard])
			for move in foe.kit:
				for part in [move, GameData.move(move).get("then", "")]:
					if part != "" and GameData.move(part).category != "status":
						print("    takes %-13s%3d" % [GameData.move(part).name, r.hit(foe, part, r.units.p0).amount])
