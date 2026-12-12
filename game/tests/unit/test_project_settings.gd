extends RefCounted

func test_display():
	T.eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 640)
	T.eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 360)
	T.eq(ProjectSettings.get_setting("display/window/stretch/mode"), "canvas_items")
	T.eq(ProjectSettings.get_setting("display/window/stretch/scale_mode"), "integer")
	T.eq(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter"), 0)

func test_input_actions():
	for a in ["move_up", "move_down", "move_left", "move_right", "confirm", "cancel", "pause", "case_file", "run"]:
		T.ok(InputMap.has_action(a), a)

func test_display_3d():
	T.eq(ProjectSettings.get_setting("display/window/stretch/aspect"), "keep")
	T.eq(ProjectSettings.get_setting("display/window/size/window_width_override"), 1920)
	T.eq(ProjectSettings.get_setting("display/window/size/window_height_override"), 1080)
	T.eq(ProjectSettings.get_setting("rendering/scaling_3d/scale"), 1.0)

func test_renderer_and_pacing():
	T.eq(ProjectSettings.get_setting("rendering/renderer/rendering_method"), "forward_plus")
	T.eq(ProjectSettings.get_setting("physics/common/physics_ticks_per_second"), 60)
	T.eq(ProjectSettings.get_setting("physics/common/physics_interpolation"), true)
	T.eq(ProjectSettings.get_setting("display/window/vsync/vsync_mode"), 1)

func test_world_art_imports_lossless():
	var pngs := _pngs("res://art/world")
	T.ok(pngs.size() > 0, "world art exists")
	for path in pngs:
		var cfg := ConfigFile.new()
		T.eq(cfg.load(path + ".import"), OK, path)
		T.eq(cfg.get_value("params", "compress/mode"), 0, path)
		T.eq(cfg.get_value("params", "detect_3d/compress_to"), 0, path)
		T.eq(cfg.get_value("params", "mipmaps/generate"), true, path)

func _pngs(dir: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".png"):
			out.append(dir + "/" + f)
	for sub in d.get_directories():
		out.append_array(_pngs(dir + "/" + sub))
	return out
