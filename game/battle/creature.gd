class_name Creature
extends RefCounted
## One creature: species, level, current HP and moves. It never forgets one, and
## brings up to four. Conditions live and die with the fight (BattleRules).

const MAX_MOVES := 4
## Stat keys in species.json, and the names players see.
const STAT_NAMES := {"atk": "Attack", "def": "Defence", "foc": "Elemental attack", "res": "Elemental defence", "spd": "Speed"}

var species_id := ""
var level := 1
var xp := 0
var hp := 0
## The ones it brings to a fight, everything it knows, and any the player
## hasn't looked at yet.
var moves: Array[String] = []
var known: Array[String] = []
var unseen: Array[String] = []
## The habit it brings to a fight, one of the two its kind can have.
var trait_id := ""


static func create(id: String, lvl: int) -> Creature:
	if GameData.species(id).is_empty():
		return null
	var c := Creature.new()
	c.species_id = id
	c.level = clampi(lvl, 1, 100)
	c.xp = c.level * c.level * c.level
	for move in c._moves_up_to(c.level):
		c._learn(move)
	c.hp = c.max_hp()
	c.trait_id = (c.traits() + [""])[0]
	return c


func data() -> Dictionary:
	return GameData.species(species_id)


## What Rook calls this one. Everyone who travels with Rook has a name of their
## own. Strangers go by their kind.
func own_name() -> String:
	return GameData.speaker(species_id).get("name", display_name())


func display_name() -> String:
	return data().get("name", species_id.capitalize())


func types() -> Array:
	return data().get("types", []).duplicate()


func max_hp() -> int:
	return int(floor(2.0 * _base("hp") * level / 100.0)) + level + 10


func stat(key: String) -> int:
	return int(floor(2.0 * _base(key) * level / 100.0)) + 5


## Every stat as it stands, with HP, to compare after a level.
func stats() -> Dictionary:
	var out := {"hp": max_hp()}
	for key in STAT_NAMES:
		out[key] = stat(key)
	return out


## What went up since `before`, for example "HP +2, Attack +1, Speed +2."
## Each name keeps its number on the same line.
func gains_since(before: Dictionary) -> String:
	var now := stats()
	var out := []
	for key in now:
		if now[key] > before.get(key, now[key]):
			out.append(("%s +%d" % ["HP" if key == "hp" else STAT_NAMES[key], now[key] - before[key]]).replace(" ", "\u00a0"))
	return ", ".join(out) + "." if not out.is_empty() else ""


func fainted() -> bool:
	return hp <= 0


## How far along it is to the next level, 0 to 1.
func progress() -> float:
	if level >= 100:
		return 1.0
	var from := level * level * level
	return clampf(float(xp - from) / ((level + 1) * (level + 1) * (level + 1) - from), 0.0, 1.0)


## Adds experience. Returns each new level reached, in order.
func gain_xp(n: int) -> Array[int]:
	var reached: Array[int] = []
	xp += maxi(n, 0)
	while level < 100 and xp >= (level + 1) * (level + 1) * (level + 1):
		var old_max := max_hp()
		level += 1
		if hp > 0:
			hp += max_hp() - old_max
		reached.append(level)
		for entry in data().get("learnset", []):
			if int(entry[0]) == level:
				_learn(entry[1])
	return reached


## A move the story gives. True if it was new.
func teach(id: String) -> bool:
	if id in known:
		return false
	_learn(id)
	return true


## A free place is filled. Otherwise it waits for the player to choose.
func _learn(id: String) -> void:
	if id in known:
		return
	known.append(id)
	if moves.size() < MAX_MOVES:
		moves.append(id)
	else:
		unseen.append(id)


## What it knows and isn't bringing.
func spare() -> Array:
	return known.filter(func(id): return not id in moves)


## An attack that builds effort. Everyone keeps one, so nobody gets stuck.
static func builds(id: String) -> bool:
	var m := GameData.move(id)
	return int(m.get("power", 0)) > 0 and int(m.get("gain", 0)) > 0


## Brings `into` in place of `out`. Says why not, or "" once it's done.
func swap_move(out: String, into: String) -> String:
	var at := moves.find(out)
	if at < 0 or into in moves or not into in known:
		return "That can't be swapped."
	var after := moves.duplicate()
	after[at] = into
	if not after.any(builds):
		return "%s needs one attack that builds effort." % own_name()
	moves = after
	return ""


## The traits it can choose between.
func traits() -> Array:
	return data().get("traits", []).duplicate()


func choose_trait(id: String) -> bool:
	if not id in traits():
		return false
	trait_id = id
	return true


func heal_full() -> void:
	hp = max_hp()


func to_dict() -> Dictionary:
	return {"species_id": species_id, "level": level, "xp": xp, "hp": hp,
		"moves": moves.duplicate(), "known": known.duplicate(), "unseen": unseen.duplicate(), "trait": trait_id}


static func from_dict(d: Dictionary) -> Creature:
	var c := create(str(d.get("species_id", "")), _int(d, "level", 1))
	if c == null:
		return null
	c.xp = maxi(_int(d, "xp", c.xp), c.xp)
	c.hp = clampi(_int(d, "hp", c.max_hp()), 0, c.max_hp())
	var saved := _ids(d, "moves")
	saved.resize(mini(saved.size(), MAX_MOVES))
	if not saved.is_empty():
		c._catch_up(saved, _ids(d, "known"), _ids(d, "unseen"))
	c.choose_trait(str(d.get("trait", "")))
	return c


## Saves from before the battle rework: Wick swaps Hold Fast for Black Flame,
## and anyone with room learns what their level now gives them. Anything their
## level has earned since is theirs, and new to the player.
func _catch_up(saved: Array[String], knew: Array[String], fresh: Array[String]) -> void:
	if species_id == "wick" and "hold_fast" in saved and not "hold_fast" in knew:
		saved.erase("black_flame")
		saved[saved.find("hold_fast")] = "black_flame"
	for id in known:
		if saved.size() < MAX_MOVES and not id in saved:
			saved.append(id)
	if not saved.any(builds) and known.any(builds):
		saved[-1] = known.filter(builds)[0]
	# In the order the save knew them, so moves the story taught keep their place.
	var earned := known.duplicate()
	known.clear()
	for id in knew + earned + saved:
		if not id in known:
			known.append(id)
	moves = saved
	unseen.assign(fresh.filter(func(id): return id in spare()))
	unseen.append_array(spare().filter(func(id): return not id in fresh and not id in knew))


## The real moves in a list from a save, once each.
static func _ids(d: Dictionary, key: String) -> Array[String]:
	var out: Array[String] = []
	var list = d.get(key)
	for m in (list if list is Array else []):
		if m is String and not m in out and not GameData.move(m).is_empty():
			out.append(m)
	return out


## A number from a save; anything else gives the fallback.
static func _int(d: Dictionary, key: String, fallback: int) -> int:
	var v = d.get(key)
	return int(v) if v is float or v is int else fallback


func _base(key: String) -> int:
	return int(data().get("base", {}).get(key, 1))


func _moves_up_to(lvl: int) -> Array[String]:
	var out: Array[String] = []
	for entry in data().get("learnset", []):
		if int(entry[0]) <= lvl and not out.has(entry[1]):
			out.append(entry[1])
	return out
