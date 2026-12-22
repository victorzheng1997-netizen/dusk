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


## What Rook calls someone right now. A speaker with a "stranger" description
## goes by it until Rook learns their name: the flag knows_<id>, or any of the
## speaker's own "known_flags" (older saves set those before knows_ existed).
## Roles such as "Clerk" are just names.
static func speaker_name(id: String, state: GameStateData) -> String:
	var info := speaker(id)
	if is_stranger(id, state):
		return info.stranger
	return info.get("name", id.capitalize())


static func is_stranger(id: String, state: GameStateData) -> bool:
	var info := speaker(id)
	if not info.has("stranger") or state.has_flag("knows_" + id):
		return false
	return not info.get("known_flags", []).any(func(f): return state.has_flag(f))


## The same inside a sentence: "the night watchman", or just "Ferris".
static func speaker_phrase(id: String, state: GameStateData) -> String:
	var said := speaker_name(id, state)
	if is_stranger(id, state):
		return "the " + said.left(1).to_lower() + said.substr(1)
	return said


## Who a person on the map is, from their sprite folder. Usually the same id;
## a speaker whose sprite is named differently lists it as "sprite".
static func speaker_for_sprite(sprite: String) -> String:
	if sprite == "" or sprite == "rook":
		return ""
	var table := _table("speakers")
	if table.has(sprite):
		return sprite
	for id: String in table:
		if table[id].get("sprite", "") == sprite:
			return id
	return ""


## What has happened so far, for the note on loading (core/next_step.gd).
static func recap() -> Array:
	return _table("recap").get("beats", [])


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
