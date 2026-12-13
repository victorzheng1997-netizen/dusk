extends SceneTree
## THROWAWAY. Stand-in rooms for the longer prologue, made from plain boxes
## and art the game already has. tools/play_prologue_draft.sh runs this.

const OUT := "res://tools/draft/%s.tscn"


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
	var ok := true
	var stub: GDScript
	# The launcher passes a room name so rebuilding one set doesn't replace
	# the generated node IDs in both unrelated scenes. No arguments builds all.
	var requested := OS.get_cmdline_user_args()
	for id in ["laundry", "city", "flat"]:
		if not requested.is_empty() and id not in requested:
			continue
		var b = parts.new()
		var root := Node3D.new()
		root.name = id.to_pascal_case()
		root.set_meta("map_id", "bedroom")  # Runs on the simplest existing place.
		b._root = root
		b._stub = stub
		b._extend(root, true)
		b._build_environment()
		load("res://tools/draft/build_%s.gd" % id).new().build(b, root)
		ok = b._save_map(OUT % id) and ok
		stub = b._stub
	quit(0 if ok else 1)
