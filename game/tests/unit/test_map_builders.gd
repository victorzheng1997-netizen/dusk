extends RefCounted
## The map builders run as a --script, without the game's autoloads. A builder
## that names a class which uses one, or which names another class that does,
## prints script errors and tools/dev.sh stops.

const AUTOLOADS := "\\b(Game|Controls)\\."


## A script without its comments and strings.
func _code(path: String) -> String:
	var lines := PackedStringArray()
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if not line.strip_edges().begins_with("#"):
			lines.append(line)
	# Node names are only words in quotes.
	return RegEx.create_from_string("\"[^\"\n]*\"").sub("\n".join(lines), "", true)


func _named(code: String, classes: Dictionary) -> Array:
	return classes.keys().filter(func(c): return RegEx.create_from_string("\\b%s\\b" % c).search(code) != null)


func test_builders_only_name_classes_that_compile_without_the_game():
	var classes := {}
	for c in ProjectSettings.get_global_class_list():
		classes[str(c["class"])] = _code(c.path)
	var needs_game := {}
	var uses := RegEx.create_from_string(AUTOLOADS)
	for c in classes:
		if uses.search(classes[c]):
			needs_game[c] = true
	var grew := true
	while grew:
		grew = false
		for c in classes:
			if not needs_game.has(c) and not _named(classes[c], needs_game).is_empty():
				needs_game[c] = true
				grew = true
	T.ok(needs_game.has("BattleStage"), "the stage gets there through its effects")
	for dir in ["res://tools", "res://tools/draft"]:
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".gd") and (file.begins_with("build_") or file == "harbour_architecture.gd"):
				T.eq(_named(_code(dir.path_join(file)), needs_game), [], file)
