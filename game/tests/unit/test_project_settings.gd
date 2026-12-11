extends RefCounted

func test_display():
	T.eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 320)
	T.eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 180)
	T.eq(ProjectSettings.get_setting("display/window/stretch/mode"), "canvas_items")
	T.eq(ProjectSettings.get_setting("display/window/stretch/scale_mode"), "integer")
	T.eq(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter"), 0)

func test_input_actions():
	for a in ["move_up", "move_down", "move_left", "move_right", "confirm", "cancel", "pause", "case_file", "run"]:
		T.ok(InputMap.has_action(a), a)
