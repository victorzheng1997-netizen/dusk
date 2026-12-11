class_name GameStateData
extends RefCounted
## Everything that goes in a save: flags, party, case file and position.

const SAVE_VERSION := 1

var flags := {}
var party: Array = []  # of Creature
var case_file := CaseFile.new()
var map := "harbour"
var cell := Vector2i(-1, -1)
var facing := Vector2i(0, 1)


func set_flag(f: String, v := true) -> void:
	if v:
		flags[f] = true
	else:
		flags.erase(f)


func has_flag(f: String) -> bool:
	return flags.get(f, false) == true


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"flags": flags.keys(),
		"party": party.map(func(c): return c.to_dict()),
		"case_file": case_file.to_dict(),
		"map": map,
		"cell": [cell.x, cell.y],
		"facing": [facing.x, facing.y],
	}


static func from_dict(d: Dictionary) -> GameStateData:
	var s := GameStateData.new()
	var fl = d.get("flags", [])
	for f in (fl if fl is Array else []):
		if f is String:
			s.flags[f] = true
	var pa = d.get("party", [])
	for cd in (pa if pa is Array else []):
		if cd is Dictionary:
			var c := Creature.from_dict(cd)
			if c != null:
				s.party.append(c)
	var cf = d.get("case_file", {})
	if cf is Dictionary:
		s.case_file = CaseFile.from_dict(cf)
	s.map = str(d.get("map", "harbour"))
	s.cell = _vec(d.get("cell"), Vector2i(-1, -1))
	s.facing = _vec(d.get("facing"), Vector2i(0, 1))
	return s


static func _vec(v, fallback: Vector2i) -> Vector2i:
	if v is Array and v.size() == 2 and (v[0] is float or v[0] is int) and (v[1] is float or v[1] is int):
		return Vector2i(int(v[0]), int(v[1]))
	return fallback
