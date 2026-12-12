class_name Creature
extends RefCounted
## One creature: species, level, current HP, moves, status and battle stages.

const STAT_KEYS := ["atk", "def", "foc", "res", "spd"]
const MAX_MOVES := 4

var species_id := ""
var level := 1
var xp := 0
var hp := 0
var moves: Array[String] = []
var status := ""
var status_turns := 0
var stages := {"atk": 0, "def": 0, "foc": 0, "res": 0, "spd": 0}


static func create(id: String, lvl: int) -> Creature:
	if GameData.species(id).is_empty():
		return null
	var c := Creature.new()
	c.species_id = id
	c.level = clampi(lvl, 1, 100)
	c.xp = c.level * c.level * c.level
	c.moves = c._moves_up_to(c.level)
	c.hp = c.max_hp()
	return c


func data() -> Dictionary:
	return GameData.species(species_id)


func display_name() -> String:
	return data().get("name", species_id.capitalize())


func types() -> Array:
	return data().get("types", []).duplicate()


func max_hp() -> int:
	return int(floor(2.0 * _base("hp") * level / 100.0)) + level + 10


## A stat with battle stages applied.
func stat(key: String) -> int:
	var raw := int(floor(2.0 * _base(key) * level / 100.0)) + 5
	return int(raw * stage_multiplier(stages.get(key, 0)))


static func stage_multiplier(s: int) -> float:
	s = clampi(s, -6, 6)
	return (2.0 + s) / 2.0 if s >= 0 else 2.0 / (2.0 - s)


func fainted() -> bool:
	return hp <= 0


## Adds experience. Returns each new level reached, in order.
func gain_xp(n: int) -> Array[int]:
	var reached: Array[int] = []
	xp += maxi(n, 0)
	while level < 100 and xp >= (level + 1) * (level + 1) * (level + 1):
		var old_max := max_hp()
		level += 1
		hp += max_hp() - old_max
		reached.append(level)
		for entry in data().get("learnset", []):
			if int(entry[0]) == level and not moves.has(entry[1]):
				moves.append(entry[1])
				if moves.size() > MAX_MOVES:
					moves.pop_front()
	return reached


func heal_full() -> void:
	hp = max_hp()
	status = ""
	status_turns = 0
	for k in STAT_KEYS:
		stages[k] = 0


func to_dict() -> Dictionary:
	return {"species_id": species_id, "level": level, "xp": xp, "hp": hp,
		"moves": moves.duplicate(), "status": status, "status_turns": status_turns}


static func from_dict(d: Dictionary) -> Creature:
	var c := create(str(d.get("species_id", "")), _int(d, "level", 1))
	if c == null:
		return null
	c.xp = maxi(_int(d, "xp", c.xp), c.xp)
	c.hp = clampi(_int(d, "hp", c.max_hp()), 0, c.max_hp())
	var saved: Array[String] = []
	var known = d.get("moves")
	for m in (known if known is Array else []):
		if m is String and not GameData.move(m).is_empty() and saved.size() < MAX_MOVES:
			saved.append(m)
	if not saved.is_empty():
		c.moves = saved
	c.status = str(d.get("status", ""))
	c.status_turns = _int(d, "status_turns", 0)
	return c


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
			if out.size() > MAX_MOVES:
				out.pop_front()
	return out
