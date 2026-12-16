class_name SaveSystem
extends RefCounted
## One save slot as JSON. Loading never crashes: any missing, corrupt or
## newer-version file gives null. Version 1 still loads (see _upgrade).
## Each save keeps the previous good one beside it (save.json.prev), and a
## damaged save opens that instead.

const PREV := ".prev"


static func save(state: GameStateData, path := "user://save.json") -> Error:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	var written := f.store_string(JSON.stringify(state.to_dict(), "  "))
	f.close()
	if not written:
		DirAccess.remove_absolute(tmp)
		return ERR_FILE_CANT_WRITE
	_keep_old_copy(path)
	# Copy, not move, so the save itself is never missing for a moment.
	if _load_one(path) != null and DirAccess.copy_absolute(path, path + PREV) != OK:
		push_warning("couldn't keep the previous save")
	return DirAccess.rename_absolute(tmp, path)


## The saved game, or the one before it if the save is there but damaged.
## A save the player deleted stays deleted, and a save from a newer Dusk
## opens nothing: the one before it would quietly lose the newer progress.
static func load_state(path := "user://save.json") -> GameStateData:
	var s := _load_one(path)
	if s == null and FileAccess.file_exists(path) and not newer(path):
		s = _load_one(path + PREV)
	return s


## True when a newer Dusk wrote this save, so this one can't open it.
static func newer(path: String) -> bool:
	return _version(_read(path)) > GameStateData.SAVE_VERSION


## True when the save is damaged and load_state would open the one before.
static func recovered(path: String) -> bool:
	return FileAccess.file_exists(path) and _load_one(path) == null and not newer(path) and _load_one(path + PREV) != null


static func _load_one(path: String) -> GameStateData:
	var data := _read(path)
	var version := _version(data)
	if version < 1 or version > GameStateData.SAVE_VERSION:
		return null
	if version < GameStateData.SAVE_VERSION:
		_upgrade(data)
	if not data.get("flags") is Array or not data.get("party") is Array or not data.get("case_file") is Dictionary:
		return null
	var s := GameStateData.from_dict(data)
	if s.party.is_empty():
		return null
	_tidy(s)
	return s


## A damaged save can hold a party the game never makes. Each friend once,
## Wick travelling at the front, and no more than four on the road; the rest
## stay at Ada's.
static func _tidy(s: GameStateData) -> void:
	var seen := {}
	for list: Array in [s.party, s.resting]:
		for c: Creature in list.duplicate():
			if seen.has(c.species_id):
				list.erase(c)
			seen[c.species_id] = true
	var wick := -1
	for i in s.resting.size():
		if s.resting[i].species_id == "wick":
			wick = i
	if wick >= 0:
		s.party.push_front(s.resting.pop_at(wick))
	elif not seen.has("wick"):
		var level := 12
		for c: Creature in s.party:
			level = maxi(level, c.level)
		s.party.push_front(Creature.create("wick", level))
	while s.party.size() > DlgRunner.PARTY_MAX:
		var extra: Creature = s.party.pop_back()
		if extra.species_id == "wick":
			s.party.push_front(extra)
		else:
			s.resting.push_front(extra)


## The file as a Dictionary, or an empty one if it isn't a save.
static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	return json.data


## A whole version number, or 0 when there isn't one.
static func _version(data: Dictionary) -> int:
	var v = data.get("version")
	return int(v) if (v is float or v is int) and float(v) == floorf(v) else 0


## Version 1 kept a cell on the 2D map. The 2.5D quay is laid out
## differently, so the story carries over and Rook starts at the spawn.
static func _upgrade(data: Dictionary) -> void:
	for key in ["cell", "position", "facing"]:
		data.erase(key)


## A save this build didn't write is about to be replaced: keep it beside
## the new one (save.json.v1), so an older or newer build can still use it.
static func _keep_old_copy(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var version := _version(_read(path))
	if version == GameStateData.SAVE_VERSION:
		return
	var tail := ".v%d" % version if version > 0 else ".unreadable"
	if DirAccess.copy_absolute(path, path + tail) != OK:
		push_warning("couldn't keep a copy of the old save")
