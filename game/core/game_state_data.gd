class_name GameStateData
extends RefCounted
## Everything that goes in a save: flags, party, case file and position.

## Version 2 stores where Rook stands in metres. Version 1 had a 2D grid cell.
const SAVE_VERSION := 2
const LOG_MAX := 200
const LOG_KINDS := ["line", "narr", "choice", "break"]

var flags := {}
var party: Array = []  # of Creature
## Friends there's no room for. They keep their level and can swap back in.
var resting: Array = []  # of Creature
var guide := preload("res://core/field_guide.gd").new()
var case_file := CaseFile.new()
var visited := {}
var map_pin := ""
var map := "harbour"
## Rook's feet, in metres. INF means nowhere yet: the map uses its spawn.
var position := Vector3.INF
## Unit vector on the ground (x, z).
var facing := Vector2.DOWN
## What each examined thing would say next, as a hash of its words.
## It twinkles again once the story changes them.
var looked := {}
## The notes on people's pages the player has turned to (case/profiles.gd).
var notes_read := {}
## The latest things said, oldest first: {kind, who, text}. A "break" starts
## each conversation.
var log: Array[Dictionary] = []


func has_position() -> bool:
	return position.is_finite()


func set_flag(f: String, v := true) -> void:
	if v:
		flags[f] = true
	else:
		flags.erase(f)


func has_flag(f: String) -> bool:
	return flags.get(f, false) == true


func knows(species: String) -> bool:
	return (party + resting).any(func(c): return c.species_id == species)


## A new friend joins the party, or rests if it's full. True if they joined.
func welcome(friend: Creature) -> bool:
	var room := party.size() < DlgRunner.PARTY_MAX
	(party if room else resting).append(friend)
	return room


## Wick goes where Rook goes.
func can_rest(index: int) -> bool:
	return index >= 0 and index < party.size() and party[index].species_id != "wick"


## Friends who aren't travelling live at Ada's. They can trade places there, or
## anywhere Rook can rest.
func can_trade() -> bool:
	return map in ["cottage", "bedroom", "inn", "inn_room", "cannery", "kennels"]


func swap(index: int, rested: int) -> bool:
	if not can_rest(index) or rested < 0 or rested >= resting.size():
		return false
	var out: Creature = party[index]
	party[index] = resting[rested]
	resting[rested] = out
	return true


func chapter() -> int:
	if has_flag("light_started"):
		return 8
	if has_flag("cost_started"):
		return 7
	if has_flag("knew_started"):
		return 6
	if has_flag("trust_callback"):
		return 5
	if has_flag("fire_started"):
		return 4
	if has_flag("missing_started"):
		return 3
	return 2 if has_flag("chapter1_complete") else 1


## Repeat wild fights remain available for friendship and practice.
func encounter_reward(id: String) -> PackedStringArray:
	var battle := GameData.battle(id)
	if battle.get("wild", false):
		var paid := "reward_" + id
		if has_flag(paid):
			return PackedStringArray()
		set_flag(paid)
	return reward(BattleRules.reward(battle))


func reward(amount: int) -> PackedStringArray:
	var lines := PackedStringArray(["%s %d experience." % [party[0].own_name() + " gains" if party.size() == 1 else "Everyone gains", amount]])
	var choose := false
	for c: Creature in party:
		var name: String = c.own_name()
		var knew := c.known.duplicate()
		var was := c.stats()
		if not c.gain_xp(amount).is_empty():
			lines.append("%s reaches level %d." % [name, c.level])
			if c.gains_since(was) != "":
				lines.append(c.gains_since(was))
		for id in c.known:
			if not id in knew:
				lines.append("%s learns %s." % [name, GameData.move(id).name])
				choose = choose or id in c.unseen
	if choose and not has_flag("moves_lesson"):
		set_flag("moves_lesson")
		lines.append("Choose which moves to bring on the Party page.")
	var grew := false
	for c: Creature in resting:
		grew = not c.gain_xp(amount).is_empty() or grew
	if grew:
		lines.append("Word gets back to Ada's. Everyone there is keeping up.")
	return lines


## Every friend of `species`, travelling or resting, learns `move`. What to
## tell the player, nothing if they all knew it.
func teach(species: String, move: String) -> PackedStringArray:
	var lines := PackedStringArray()
	for c: Creature in party + resting:
		if c.species_id == species and c.teach(move):
			lines.append("%s learns %s." % [c.own_name(), GameData.move(move).name])
	return lines


## Saves made after a scene that teaches a move, from before it did.
func catch_up_story_moves() -> void:
	for c: Creature in party + resting:
		for row in GameData.species(c.species_id).get("taught", []):
			if has_flag(str(row[0])):
				c.teach(str(row[1]))


func heal_everyone() -> void:
	for c: Creature in party + resting:
		c.heal_full()


func remember(kind: String, text := "", who := "") -> void:
	if kind == "break" and not log.is_empty() and log[-1].kind == "break":
		return
	log.append({"kind": kind, "who": who, "text": text})
	if log.size() > LOG_MAX:
		log = log.slice(-LOG_MAX)


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"flags": flags.keys(),
		"party": party.map(func(c): return c.to_dict()),
		"resting": resting.map(func(c): return c.to_dict()),
		"case_file": case_file.to_dict(),
		"guide": guide.to_dict(),
		"visited": visited.keys(),
		"map_pin": map_pin,
		"map": map,
		"position": [position.x, position.y, position.z] if has_position() else null,
		"facing": [facing.x, facing.y],
		"looked": looked.duplicate(),
		"notes_read": notes_read.keys(),
		"log": log.duplicate(true),
	}


## Records a deduction and its flag. True the first time.
func award(id: String) -> bool:
	if not case_file.award(id):
		return false
	note_deduction(id)
	return true


func note_deduction(id: String) -> void:
	for d in GameData.deductions():
		if d.id == id and d.get("sets_flag", "") != "":
			set_flag(d.sets_flag)


static func from_dict(d: Dictionary) -> GameStateData:
	var s := GameStateData.new()
	var fl = d.get("flags", [])
	for f in (fl if fl is Array else []):
		if f is String:
			s.flags[f] = true
	for list in ["party", "resting"]:
		var pa = d.get(list, [])
		for cd in (pa if pa is Array else []):
			if cd is Dictionary:
				var c := Creature.from_dict(cd)
				if c != null:
					s.get(list).append(c)
	s.guide.restore(d.get("guide"))
	var cf = d.get("case_file")
	if cf is Dictionary:
		s.case_file = CaseFile.from_dict(cf)
	s.case_file.restore(s.flags)
	var places = d.get("visited", [])
	if places is Array:
		for id in places:
			if id is String and id in PlaceNames.ALL:
				s.visited[id] = true
	s.map_pin = str(d.get("map_pin", ""))
	s.map = str(d.get("map", "harbour"))
	var at = d.get("position")
	if _numbers(at, 3):
		s.position = Vector3(at[0], at[1], at[2])
	var look = d.get("facing")
	if _numbers(look, 2):
		var v := Vector2(look[0], look[1])
		if v.is_finite() and v.length() > 0.001:
			s.facing = v.normalized()
	var seen = d.get("looked")
	if seen is Dictionary:
		for label in seen:
			if label is String and (seen[label] is float or seen[label] is int):
				s.looked[label] = int(seen[label])
	var turned = d.get("notes_read")
	for key in (turned if turned is Array else []):
		if key is String:
			s.notes_read[key] = true
	var said = d.get("log")
	for e in (said if said is Array else []):
		if e is Dictionary and e.get("kind") in LOG_KINDS and e.get("text", "") is String and e.get("who", "") is String:
			s.remember(e.kind, e.get("text", ""), e.get("who", ""))
	# Old follow routes missed the driver award. Only Wick and Gull are
	# guaranteed to have been present. Later recruits have no join dates.
	if s.has_flag("followed_van") and s.has_flag("pen_open") and not s.has_flag("reward_marsh_driver") and not s.has_flag("marsh_driver_won") and not s.has_flag("battle_won"):
		var amount := BattleRules.reward(GameData.battle("marsh_driver"))
		for c: Creature in s.party + s.resting:
			if c.species_id in ["wick", "gull"]:
				c.gain_xp(amount)
		s.set_flag("reward_marsh_driver")
	s.catch_up_story_moves()
	return s


static func _numbers(v, count: int) -> bool:
	return v is Array and v.size() == count and v.all(func(n): return n is float or n is int)
