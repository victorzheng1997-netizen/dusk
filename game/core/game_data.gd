class_name GameData
extends RefCounted
## Static, cached access to the JSON content in res://data.
## Every lookup returns {} (or []) for unknown ids rather than failing.

static var _cache := {}


static func species(id: String) -> Dictionary:
	return _table("species").get(id, {})


static func move(id: String) -> Dictionary:
	return _table("moves").get(id, {})


## Whether it's what another move gets ready for, as Climb does for Dive.
static func is_second_half(id: String) -> bool:
	return _table("moves").values().any(func(m): return m.get("then", "") == id)


static func trait_of(id: String) -> Dictionary:
	return _table("traits").get(id, {})


static func clue(id: String) -> Dictionary:
	return _table("clues").get(id, {})


static func battle(id: String) -> Dictionary:
	return _table("battles").get(id, {})


static func speaker(id: String) -> Dictionary:
	return _table("speakers").get(id, {})


static func deductions() -> Array:
	var d = _load("deductions")
	return d if d is Array else []


## What Wick might say at a moment in a fight (data/wick_lines.json).
static func wick_lines(moment: String) -> Array:
	return _table("wick_lines").get(moment, [])


static func _table(name: String) -> Dictionary:
	var d = _load(name)
	return d if d is Dictionary else {}


static func _load(name: String) -> Variant:
	if not _cache.has(name):
		var path := "res://data/%s.json" % name
		var data = null
		if FileAccess.file_exists(path):
			data = JSON.parse_string(FileAccess.get_file_as_string(path))
			if data == null:
				push_error("GameData: bad JSON in " + path)
		_cache[name] = data
	return _cache[name]
