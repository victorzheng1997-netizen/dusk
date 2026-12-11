class_name SaveSystem
extends RefCounted
## One save slot as JSON. Loading never crashes: any missing, corrupt or
## wrong-version file gives null.


static func save(state: GameStateData, path := "user://save.json") -> Error:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(state.to_dict(), "  "))
	f.close()
	return DirAccess.rename_absolute(tmp, path)


static func load_state(path := "user://save.json") -> GameStateData:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	var data = json.data
	if not data is Dictionary:
		return null
	var v = data.get("version")
	if not (v is float or v is int) or float(v) != float(GameStateData.SAVE_VERSION):
		return null
	if not data.get("flags") is Array or not data.get("party") is Array or not data.get("case_file") is Dictionary:
		return null
	var s := GameStateData.from_dict(data)
	if s.party.is_empty():
		return null
	return s
