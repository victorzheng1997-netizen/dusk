extends RefCounted
## Which lines the player has read, in any of their games, so a scene seen
## before can be skipped. Kept apart from the saves: a new game or an older
## save doesn't forget. Only a hash of each line is stored.

const PATH := "user://read_lines.dat"

var path := PATH
var _seen := {}
var _changed := false


## The scene is part of it, so the same words somewhere new still count as new.
static func key(scene: String, speaker: String, text: String) -> int:
	return hash("%s|%s|%s" % [scene, speaker, text])


## Notes a line down. True if it had been read before.
func mark(line: int) -> bool:
	if _seen.has(line):
		return true
	_seen[line] = true
	_changed = true
	return false


func size() -> int:
	return _seen.size()


func load_file() -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	# A damaged file only means those scenes can't be skipped yet.
	var whole := f.get_length() / 8 * 8
	for line in f.get_buffer(whole).to_int64_array():
		_seen[line] = true


## Goes through a temporary file, like a save.
func save_file() -> void:
	if not _changed:
		return
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	var written := f.store_buffer(PackedInt64Array(_seen.keys()).to_byte_array())
	f.close()
	if written and DirAccess.rename_absolute(path + ".tmp", path) == OK:
		_changed = false
