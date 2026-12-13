class_name BattleEngine
extends RefCounted
## One-on-one battle rules with a party behind the player. Pure logic:
## take_turn() returns events for the battle scene to play back. All randomness
## goes through `rng`. Actions:
##   {kind: "move", index}     a move of the active creature
##   {kind: "switch", index}   party slot; costs the turn, free after a faint
##   {kind: "friend", choice}  wild only, matched against friend_action
##   {kind: "leave"}           wild only
## `result` ends as "won", "lost", "befriended" or "left".

const TRAINER_XP_MULTIPLIER := 3
const STATUS_TURNS := {"Shaken": [2, 4], "Asleep": [1, 3], "Soaked": [3, 3], "Burned": [0, 0]}

var player: Creature
var enemy: Creature
var rng := RandomNumberGenerator.new()
var ai_rng := RandomNumberGenerator.new()
var result := ""
var turn := 0
## The live party, never reordered. `player` is whichever member is fighting.
var party: Array
## Species resting at home. They're friends already.
var resting: Array = []
var wild := false
var friend_action := ""
## The active creature fainted and another can fight: only a switch is taken.
var must_switch := false


func _init(p: Creature, e: Creature, rng_seed: int, team := []) -> void:
	player = p
	enemy = e
	party = team if team.has(p) else [p]
	rng.seed = rng_seed
	ai_rng.seed = rng_seed * 7919 + 1


func can_switch(index: int) -> bool:
	if index < 0 or index >= party.size():
		return false
	var c: Creature = party[index]
	return c != player and not c.fainted() and not c.moves.is_empty()


## The first party slot that could step in, or -1.
func first_reserve() -> int:
	for i in party.size():
		if can_switch(i):
			return i
	return -1


func take_turn(action: Dictionary) -> Array:
	var kind: String = action.get("kind", "")
	var index := int(action.get("index", -1))
	if result != "" or not _allowed(kind, index):
		return []
	var ev: Array = []
	if must_switch:
		must_switch = false
		_switch_to(index, ev)
		return ev
	turn += 1
	if kind == "leave":
		result = "left"
		ev.append({"t": "leave"})
		return ev
	# The enemy commits before it sees a switch.
	var e_index := BattleAI.choose(enemy, player, ai_rng)
	var order := [["enemy", e_index]]
	match kind:
		"switch":
			_switch_to(index, ev)
		"friend":
			_befriend(action.get("choice", ""), ev)
		"move":
			order.push_front(["player", index])
			var ps := player.stat("spd")
			var es := enemy.stat("spd")
			if es > ps or (es == ps and rng.randf() < 0.5):
				order.reverse()
	for step in order:
		var side: String = step[0]
		if _creature(side).fainted() or result != "":
			continue
		_act(side, step[1], ev)
		_check_end(ev)
	if result == "" and not must_switch:
		_end_of_turn(ev)
		_check_end(ev)
	return ev


func _allowed(kind: String, index: int) -> bool:
	if must_switch:
		return kind == "switch" and can_switch(index)
	match kind:
		"move":
			return index >= 0 and index < player.moves.size()
		"switch":
			return can_switch(index)
		"friend", "leave":
			return wild
	return false


## The event carries the newcomer as it steps in: the rest of the turn is
## resolved before any of it is shown.
func _switch_to(index: int, ev: Array) -> void:
	var old := player
	for key in Creature.STAT_KEYS:
		old.stages[key] = 0
	player = party[index]
	ev.append({"t": "switch", "side": "player", "index": index, "from": old.species_id,
		"fainted": old.fainted(), "species": player.species_id, "level": player.level,
		"hp": player.hp, "maximum": player.max_hp(), "status": player.status})


func _befriend(choice: String, ev: Array) -> void:
	var reason := ""
	if enemy.species_id in resting or party.any(func(c): return c.species_id == enemy.species_id):
		reason = "owned"
	elif choice != friend_action:
		reason = "wrong"
	elif enemy.hp * 2 > enemy.max_hp():
		reason = "wary"
	else:
		result = "befriended"
	ev.append({"t": "friend", "choice": choice, "reason": reason})


func _act(side: String, index: int, ev: Array) -> void:
	var me := _creature(side)
	var foe := _creature(_other(side))
	match me.status:
		"Asleep":
			me.status_turns -= 1
			ev.append({"t": "skip", "side": side, "reason": "asleep"})
			if me.status_turns <= 0:
				_cure(me, side, ev)
			return
		"Shaken":
			me.status_turns -= 1
			var lost := rng.randf() < 0.25
			if me.status_turns <= 0:
				_cure(me, side, ev)
			if lost:
				ev.append({"t": "skip", "side": side, "reason": "shaken"})
				return
	var id: String = me.moves[index]
	var m := GameData.move(id)
	ev.append({"t": "move", "side": side, "move": id})
	var effect: Dictionary = m.get("effect", {})
	var self_target: bool = effect.get("target", "") == "self"
	if not self_target and rng.randi_range(1, 100) > int(m.get("accuracy", 100)):
		ev.append({"t": "miss", "side": side})
		return
	if m.get("category", "") != "status":
		var hit := damage(me, foe, m)
		foe.hp = maxi(foe.hp - hit.amount, 0)
		ev.append({"t": "damage", "side": _other(side), "amount": hit.amount, "mult": hit.mult, "hp": foe.hp})
		if foe.fainted():
			return
	_apply_effect(side, m, effect, ev)


func _apply_effect(side: String, m: Dictionary, effect: Dictionary, ev: Array) -> void:
	if effect.is_empty():
		return
	var status_move: bool = m.get("category", "") == "status"
	match effect.get("kind", ""):
		"stat":
			var who := side if effect.get("target", "") == "self" else _other(side)
			var c := _creature(who)
			var key: String = effect.stat
			var before: int = c.stages[key]
			c.stages[key] = clampi(before + int(effect.stages), -6, 6)
			if c.stages[key] == before:
				ev.append({"t": "noeffect", "side": who})
			else:
				ev.append({"t": "stat", "side": who, "key": key, "stages": c.stages[key] - before})
		"status":
			var who := _other(side)
			var c := _creature(who)
			if c.status != "":
				if status_move:
					ev.append({"t": "noeffect", "side": who})
				return
			if rng.randi_range(1, 100) > int(effect.get("chance", 100)):
				return
			var s: String = effect.status
			c.status = s
			var span: Array = STATUS_TURNS.get(s, [0, 0])
			c.status_turns = rng.randi_range(span[0], span[1])
			ev.append({"t": "status", "side": who, "status": s})


## Damage of move `m` from `a` to `d`: {amount, mult}.
func damage(a: Creature, d: Creature, m: Dictionary) -> Dictionary:
	var physical: bool = m.get("category", "") == "physical"
	var atk := a.stat("atk" if physical else "foc")
	var def := maxi(d.stat("def" if physical else "res"), 1)
	var base := floori(floori(floori(2.0 * a.level / 5.0 + 2.0) * int(m.get("power", 0)) * atk / float(def)) / 50.0) + 2
	var mult := TypeChart.multiplier_vs(m.get("type", ""), d.types())
	var f := float(base)
	if a.types().has(m.get("type", "")):
		f *= 1.25
	f *= mult
	f *= rng.randf_range(0.85, 1.0)
	if physical and a.status == "Burned":
		f *= 0.5
	if m.get("type", "") == "Ember" and a.status == "Soaked":
		f *= 0.5
	return {"amount": maxi(int(f), 1), "mult": mult}


func _end_of_turn(ev: Array) -> void:
	for side in ["player", "enemy"]:
		var c := _creature(side)
		if c.fainted():
			continue
		if c.status == "Burned":
			var amount := maxi(1, c.max_hp() / 16)
			c.hp = maxi(c.hp - amount, 0)
			ev.append({"t": "damage", "side": side, "amount": amount, "mult": 1.0, "source": "burn", "hp": c.hp})
		elif c.status == "Soaked":
			c.status_turns -= 1
			if c.status_turns <= 0:
				_cure(c, side, ev)


static func xp_reward(species: String, level: int, is_wild: bool) -> int:
	var base := floori(int(GameData.species(species).get("xp_yield", 0)) * level / 7.0)
	return base if is_wild else base * TRAINER_XP_MULTIPLIER


func _check_end(ev: Array) -> void:
	if result != "" or must_switch:
		return
	if enemy.fainted():
		ev.append({"t": "faint", "side": "enemy"})
		result = "won"
		var amount := xp_reward(enemy.species_id, enemy.level, wild)
		ev.append({"t": "xp", "amount": amount})
		for lvl in player.gain_xp(amount):
			ev.append({"t": "level", "level": lvl})
	elif player.fainted():
		ev.append({"t": "faint", "side": "player"})
		must_switch = first_reserve() >= 0
		if not must_switch:
			result = "lost"


func _cure(c: Creature, side: String, ev: Array) -> void:
	c.status = ""
	c.status_turns = 0
	ev.append({"t": "status", "side": side, "status": ""})


func _creature(side: String) -> Creature:
	return player if side == "player" else enemy


func _other(side: String) -> String:
	return "enemy" if side == "player" else "player"
