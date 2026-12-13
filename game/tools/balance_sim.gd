extends SceneTree
## Plays a chapter's fights many times with the real BattleEngine and prints
## how hard each one is. Run it with tools/balance.sh, which lists the options.

const MAX_TURNS := 100
const MAX_TRIES := 40
const ROLLOUTS := 14
const EXPERT_RUNS := 100
const TABLES := ["battles", "species", "moves"]
## Simulated players, worst to best informed.
##   masher   the first move every time
##   casual   usually the strongest hit, sometimes anything, never switches
##   careful  switches to good matchups and opens with status moves
##   expert   tries every option ahead of time and takes the best
const PLAYERS := ["masher", "casual", "careful"]
const TOO_HARD := 60.0

var rng := RandomNumberGenerator.new()
var route := {}
var runs := 1000
var only: PackedStringArray = []


func _init() -> void:
	_main.call_deferred()


func _main() -> void:
	quit(_report())


func _report() -> int:
	var sets: PackedStringArray = []
	var players := PLAYERS.duplicate()
	var dir := ""
	var name := "chapter1"
	var why := ""
	var rng_seed := 2026
	for arg in OS.get_cmdline_user_args():
		var key := arg.get_slice("=", 0)
		var value := arg.substr(key.length() + 1)
		match key:
			"--routes": dir = value
			"--route": name = value
			"--only": only = value.split(",", false)
			"--set": sets.append_array(value.split(",", false))
			"--why": why = value
			"--expert": players.append("expert")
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
	for id in Array(only) + ([why] if why != "" else []):
		if GameData.battle(id).is_empty():
			return _fail("no fight called '%s' in game/data/battles.json" % id)
	var before := {}
	if not sets.is_empty() and why == "":
		before = _simulate(players, rng_seed)
	for change in sets:
		problem = apply_set(change)
		if problem != "":
			return _fail(problem)
	if why != "":
		_explain(why)
		return 0
	_print_table(_simulate(players, rng_seed), before, sets)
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
				"rest", "heal":
					pass
				_:
					return "unknown step '%s' in '%s'" % [kind, path]
	return ""


## Changes one number in the loaded data, never the file. The path is the
## table, then the keys: battles.pike.enemy.level=11.
static func apply_set(change: String) -> String:
	var keys := change.get_slice("=", 0).split(".")
	var value := change.substr(change.get_slice("=", 0).length() + 1)
	if not value.is_valid_float() or keys.size() < 3 or not keys[0] in TABLES:
		return "--set needs a table, a path and a number, like battles.pike.enemy.level=11"
	var at: Dictionary = GameData._table(keys[0])
	for i in range(1, keys.size() - 1):
		if not at.get(keys[i]) is Dictionary:
			return "nothing at '%s'" % ".".join(keys.slice(0, i + 1))
		at = at[keys[i]]
	if not at.get(keys[-1]) is float:
		return "no number at '%s'" % ".".join(keys)
	at[keys[-1]] = float(value)
	return ""


# Playing through -----------------------------------------------------------

## {"path|habit|player|fight": [one result per playthrough]}
func _simulate(players: Array, rng_seed: int) -> Dictionary:
	rng.seed = rng_seed
	var out := {}
	for path in route.paths:
		for habit in ["rests", "rushes"]:
			for player in players:
				for i in (mini(runs, EXPERT_RUNS) if player == "expert" else runs):
					_play(path, habit, player, out)
	return out


func _play(path: String, habit: String, player: String, out: Dictionary) -> void:
	var party := [Creature.create(route.start.species, int(route.start.level))]
	for step: Dictionary in route.paths[path]:
		match step.keys()[0]:
			"join":
				party.append(Creature.create(step.join, int(step.level)))
			"heal":
				_heal(party)
			"rest":
				if habit == "rests":
					_heal(party)
			"reward":
				var foe: Dictionary = GameData.battle(step.reward).enemy
				var up := party.filter(func(c): return not c.fainted())
				if not up.is_empty():
					up[0].gain_xp(BattleEngine.xp_reward(foe.species, int(foe.level), false))
			"fight", "befriend":
				var id: String = step.values()[0]
				var first := {}
				for attempt in MAX_TRIES:
					var r := _fight(id, party, player, step.has("befriend"))
					if attempt == 0:
						first = r
					first.tries = attempt + 1
					if r.result == "befriended":
						var b := GameData.battle(id)
						party.append(Creature.create(b.enemy.species, int(b.enemy.level)))
					if r.result != "lost":
						break
					_heal(party)
					# Nobody has to win a wild fight to carry on.
					if step.has("befriend"):
						break
				var key := "|".join([path, habit, player, id])
				if not out.has(key):
					out[key] = []
				out[key].append(first)


func _heal(party: Array) -> void:
	for c: Creature in party:
		c.heal_full()


func _fight(id: String, party: Array, player: String, friend: bool) -> Dictionary:
	var b := GameData.battle(id)
	var lead: Creature = null
	for c: Creature in party:
		for key in Creature.STAT_KEYS:
			c.stages[key] = 0
		if lead == null and not c.fainted():
			lead = c
	var e := BattleEngine.new(lead, Creature.create(b.enemy.species, int(b.enemy.level)), rng.randi(), party)
	e.wild = b.get("wild", false)
	e.friend_action = b.get("friend_action", "")
	var memory := {}
	while e.result == "" and e.turn < MAX_TURNS:
		e.take_turn(_action(player, e, memory, friend))
	var hp := 0.0
	for c: Creature in party:
		hp += c.hp / float(c.max_hp()) / party.size()
	return {"result": e.result if e.result != "" else "lost", "turns": e.turn, "hp": hp,
		"down": party.filter(func(c): return c.fainted()).size()}


# Players -------------------------------------------------------------------

func _action(player: String, e: BattleEngine, memory: Dictionary, friend := false) -> Dictionary:
	if friend and not e.must_switch and e.enemy.hp * 2 <= e.enemy.max_hp():
		return {"kind": "friend", "choice": e.friend_action}
	if player == "expert" and not friend:
		return _look_ahead(e)
	var bench := range(e.party.size()).filter(func(i): return e.can_switch(i))
	if e.must_switch:
		if player in ["masher", "casual"]:
			return {"kind": "switch", "index": bench[0]}
		bench.sort_custom(func(a, b): return _matchup(e.party[a], e.enemy) > _matchup(e.party[b], e.enemy))
		return {"kind": "switch", "index": bench[0]}
	if player == "masher":
		return {"kind": "move", "index": 0}
	if player == "casual":
		if rng.randf() < 0.3:
			return {"kind": "move", "index": rng.randi_range(0, e.player.moves.size() - 1)}
		return {"kind": "move", "index": _strongest(e)}
	if e.turn - int(memory.get("switched", -9)) > 2:
		var best := -1
		var best_score := _matchup(e.player, e.enemy) + 0.12
		for i in bench:
			var score := _matchup(e.party[i], e.enemy)
			if score > best_score:
				best_score = score
				best = i
		if best >= 0:
			memory.switched = e.turn
			return {"kind": "switch", "index": best}
	if e.enemy.status == "" and e.enemy.hp * 2 > e.enemy.max_hp() and rng.randf() < 0.5:
		for i in e.player.moves.size():
			var m := GameData.move(e.player.moves[i])
			if m.category == "status" and m.get("effect", {}).get("kind", "") == "status":
				return {"kind": "move", "index": i}
	return {"kind": "move", "index": _strongest(e)}


## Plays every option to the end several times and keeps the best.
func _look_ahead(e: BattleEngine) -> Dictionary:
	var options := []
	if not e.must_switch:
		for i in e.player.moves.size():
			options.append({"kind": "move", "index": i})
	for i in e.party.size():
		if e.can_switch(i):
			options.append({"kind": "switch", "index": i})
	var best: Dictionary = options[0]
	var best_score := -1.0
	for option in options:
		var score := 0.0
		for n in ROLLOUTS:
			var party := e.party.map(_copy)
			var trial := BattleEngine.new(party[e.party.find(e.player)], _copy(e.enemy), rng.randi(), party)
			trial.must_switch = e.must_switch
			trial.turn = e.turn
			trial.take_turn(option)
			var memory := {"switched": trial.turn}
			while trial.result == "" and trial.turn < MAX_TURNS:
				trial.take_turn(_action("careful", trial, memory))
			if trial.result == "won":
				score += 1.0
				for c: Creature in party:
					score += 0.3 * c.hp / c.max_hp() / party.size()
		if score > best_score:
			best_score = score
			best = option
	return best


func _copy(c: Creature) -> Creature:
	var n := Creature.new()
	for key in ["species_id", "level", "xp", "hp", "status", "status_turns"]:
		n.set(key, c.get(key))
	n.moves = c.moves.duplicate()
	n.stages = c.stages.duplicate()
	return n


## Average damage of one move, misses included.
static func expected(a: Creature, d: Creature, id: String) -> float:
	var m := GameData.move(id)
	if m.category == "status":
		return 0.0
	var physical: bool = m.category == "physical"
	var f := floorf(floorf(2.0 * a.level / 5.0 + 2.0) * m.power * a.stat("atk" if physical else "foc")
		/ maxi(d.stat("def" if physical else "res"), 1) / 50.0) + 2.0
	if a.types().has(m.type):
		f *= 1.25
	if (physical and a.status == "Burned") or (m.type == "Ember" and a.status == "Soaked"):
		f *= 0.5
	return f * TypeChart.multiplier_vs(m.type, d.types()) * 0.925 * m.accuracy / 100.0


static func _best_hit(a: Creature, d: Creature) -> float:
	var best := 0.0
	for id in a.moves:
		best = maxf(best, expected(a, d, id))
	return best


func _matchup(c: Creature, foe: Creature) -> float:
	return _best_hit(c, foe) / maxf(foe.hp, 1) - _best_hit(foe, c) / maxf(c.hp, 1)


func _strongest(e: BattleEngine) -> int:
	var best := 0
	for i in e.player.moves.size():
		if expected(e.player, e.enemy, e.player.moves[i]) > expected(e.player, e.enemy, e.player.moves[best]):
			best = i
	return best


# Reports -------------------------------------------------------------------

func _print_table(now: Dictionary, before: Dictionary, sets: PackedStringArray) -> void:
	print("%s, %d playthroughs per row" % [route.get("name", "Route"), runs])
	if not before.is_empty():
		print("Trying %s. Brackets show the change from the game as it is." % ", ".join(sets))
	print("First try: fights won (or befriended) the first time. HP and down: the party after a win.")
	var heading := ""
	var hard := []
	for key: String in now:
		var part := key.split("|")
		if not only.is_empty() and not part[3] in only:
			continue
		if heading != part[0] + part[1]:
			heading = part[0] + part[1]
			print("\n%s, %s" % [part[0], "uses every rest" if part[1] == "rests" else "skips optional rests"])
			print("  %-9s%-15s%-19s%-7s%-7s%-5s%s" % ["player", "fight", "first try", "tries", "turns", "HP", "down"])
		var s := summary(now[key])
		var first := "%3.0f%%" % s.first
		if before.has(key):
			first += " (%+.0f)" % (s.first - summary(before[key]).first)
		print("  %-9s%-15s%-19s%-7s%-7d%-5s%.1f" % [part[2], part[3], first, "%.1f" % s.tries, s.turns,
			"%.0f%%" % s.hp if s.first > 0 else "-", s.down])
		if part[1] == "rests" and part[2] == "casual" and s.first < TOO_HARD:
			hard.append("%s on '%s' (%.0f%%)" % [part[3], part[0], s.first])
	print("\nBelow %.0f%% for a casual player who rests: %s" % [TOO_HARD, ", ".join(hard) if not hard.is_empty() else "none"])


static func summary(results: Array) -> Dictionary:
	var won := results.filter(func(r): return r.result != "lost")
	var turns := results.map(func(r): return r.turns)
	turns.sort()
	var tries := 0.0
	var hp := 0.0
	var down := 0.0
	for r in results:
		tries += r.tries
	for r in won:
		hp += r.hp
		down += r.down
	var n := float(results.size())
	var w := maxf(won.size(), 1.0)
	return {"first": 100.0 * won.size() / n, "tries": tries / n, "turns": turns[turns.size() / 2],
		"hp": 100.0 * hp / w, "down": down / w}


## Speed and average damage both ways, for everyone who could be in the fight.
func _explain(id: String) -> void:
	var enemy: Dictionary = GameData.battle(id).enemy
	var foe := Creature.create(enemy.species, int(enemy.level))
	print("%s: %s level %d, %d HP, speed %d" % [id, foe.display_name(), foe.level, foe.hp, foe.stat("spd")])
	print("Average damage, misses included. Joining levels, full health, no status.")
	var party := [Creature.create(route.start.species, int(route.start.level))]
	for path in route.paths:
		for step: Dictionary in route.paths[path]:
			var c: Creature = null
			if step.has("join"):
				c = Creature.create(step.join, int(step.level))
			elif step.has("befriend"):
				var b: Dictionary = GameData.battle(step.befriend).enemy
				c = Creature.create(b.species, int(b.level))
			if c and not party.any(func(p): return p.species_id == c.species_id):
				party.append(c)
	for c: Creature in party:
		var faster := "moves first" if c.stat("spd") > foe.stat("spd") else ("a coin toss" if c.stat("spd") == foe.stat("spd") else "moves second")
		print("\n%s level %d, %d HP, speed %d, %s" % [c.display_name(), c.level, c.hp, c.stat("spd"), faster])
		for side in [[c, foe, "deals"], [foe, c, "takes"]]:
			for move in side[0].moves:
				if GameData.move(move).category != "status":
					var hit := expected(side[0], side[1], move)
					print("  %s %-13s%5.1f   %d to knock out" % [side[2], GameData.move(move).name, hit, ceili(side[1].hp / hit)])
