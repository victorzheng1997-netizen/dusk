class_name SaveSystem
extends RefCounted
## One save slot as JSON. Loading never crashes: any missing, corrupt or
## newer-version file gives null. Version 1 still loads (see _upgrade).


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
	return DirAccess.rename_absolute(tmp, path)


static func load_state(path := "user://save.json") -> GameStateData:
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
	return s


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
