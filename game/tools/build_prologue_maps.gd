extends SceneTree
## The long opening's rooms (Laundry Row, the city street, Rook's flat), made
## from plain boxes and art the game already has. tools/prologue_maps.sh runs this.

const OUT := "res://prologue/%s.tscn"
const ROOMS := ["laundry", "city", "flat"]


func _init() -> void:
	# The real builder runs everything from _init. Borrow its parts only.
	var code := FileAccess.get_file_as_string("res://tools/build_harbour.gd")
	code = code.replace("extends SceneTree", "extends RefCounted").replace("func _init() -> void:", "func build_all() -> void:")
	code = code.replace("quit(0 if ok else 1)", "pass")
	var parts := GDScript.new()
	parts.source_code = code
	if parts.reload() != OK:
		quit(1)
		return
	var requested := OS.get_cmdline_user_args()
	for arg in requested:
		if arg not in ROOMS:
			push_error("build_prologue_maps.gd: unknown room '%s'" % arg)
			quit(1)
			return
	var dir_err := DirAccess.make_dir_recursive_absolute("res://prologue")
	if dir_err != OK and dir_err != ERR_ALREADY_EXISTS:
		push_error("build_prologue_maps.gd: could not create res://prologue: %s" % error_string(dir_err))
		quit(1)
		return
	var ok := true
	var stand_ins := {}
	# Callers pass room names so rebuilding one set does not replace
	# the generated node IDs in unrelated scenes. No arguments builds all.
	for id in ROOMS:
		if not requested.is_empty() and id not in requested:
			continue
		var b = parts.new()
		var root := Node3D.new()
		root.name = id.to_pascal_case()
		root.set_meta("map_id", "bedroom")  # Runs on the simplest existing place.
		b._root = root
		b._stand_ins = stand_ins
		b._extend(root, true)
		b._build_environment()
		load("res://tools/build_%s.gd" % id).new().build(b, root)
		ok = b._save_map(OUT % id) and ok
	quit(0 if ok else 1)
