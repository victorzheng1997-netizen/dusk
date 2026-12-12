extends RefCounted

const OPTS := "user://test_graphics_options.cfg"


## Exercise the real pause menu without writing the player's options.
class MenuOptions extends Options:
	func save(_path := Options.PATH) -> Error:
		return super.save(OPTS)


func test_graphics_persistence_and_fallback():
	var o := Options.new()
	T.eq(o.graphics, "high")
	for preset in ["high", "balanced", "low"]:
		o.graphics = preset
		T.eq(o.save(OPTS), OK)
		T.eq(Options.load_from(OPTS).graphics, preset)
	var cfg := ConfigFile.new()
	cfg.set_value("display", "window", "x6")
	for bad in ["ultra", 1, null]:
		cfg.set_value("display", "graphics", bad)  # null removes the key (legacy file)
		T.eq(cfg.save(OPTS), OK)
		var back := Options.load_from(OPTS)
		T.eq(back.graphics, "high")
		T.eq(back.window, "x6")
	DirAccess.remove_absolute(OPTS)


func _harbour() -> Harbour:
	var h: Harbour = load("res://maps/harbour.tscn").instantiate()
	h.run_dialogue = false
	(Engine.get_main_loop() as SceneTree).root.add_child(h)
	return h


func test_graphics_reversible_on_live_harbour():
	var old := Game.options
	Game.options = Options.new()
	var h := _harbour()
	var world := h.get_node("Environment") as WorldEnvironment
	var original := world.environment
	var attrs: CameraAttributesPractical = h.get_node("CameraRig/Camera").attributes
	var focus := attrs.dof_blur_far_distance
	var scale := h.get_viewport().scaling_3d_scale
	for preset in ["high", "balanced", "low", "low", "balanced", "low", "high"]:
		Game.options.graphics = preset
		Game.options.apply_graphics(h)
		T.ok(original.volumetric_fog_enabled, "packed environment stays intact")
		T.eq(world.environment.volumetric_fog_enabled, preset == "high")
		T.ok(world.environment.fog_enabled and world.environment.glow_enabled)
		T.eq(h.get_viewport().scaling_3d_scale, scale)
		T.eq(attrs.dof_blur_near_enabled, preset != "low")
		T.eq(attrs.dof_blur_far_enabled, preset != "low")
		T.eq(attrs.dof_blur_far_distance, focus)
		for lamp in ["Lights/LampWestLight", "Lights/LampEastLight"]:
			T.eq(h.get_node(lamp).shadow_enabled, preset != "low")
			T.ok(h.get_node(lamp).visible and h.get_node(lamp).light_energy > 0)
		T.ok(h.get_node("Lights/Moon").shadow_enabled)
		T.ok(not h.get_node("Lights/LandingLight").shadow_enabled)
		T.ok(h.get_node("Wick/Flame").light_energy > 0)
	T.eq(world.environment, original)
	h.free()
	Game.options = old


func _press(action: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	await tree.process_frame
	Input.action_press(action)
	await tree.process_frame
	Input.action_release(action)
	await tree.process_frame


func test_pause_graphics_keyboard_layout_and_reload():
	var old := Game.options
	var busy := Game.busy
	Game.options = MenuOptions.new()
	Game.options.window = "fullscreen"
	Game.busy = false
	var h := _harbour()
	var menu := PauseMenu.new()
	h.add_child(menu)
	T.ok(menu.open())
	await (Engine.get_main_loop() as SceneTree).process_frame
	await _press("move_up")
	await _press("move_up")
	await _press("confirm")
	T.ok(menu._detail.text.begins_with("> Text speed"))
	await _press("move_up")
	T.ok(menu._detail.text.contains("> Graphics"))
	await _press("move_right")
	T.eq(Game.options.graphics, "balanced")
	T.ok(not h.get_node("Environment").environment.volumetric_fog_enabled)
	var label := menu._detail
	var panel := label.get_parent() as Panel
	T.ok(label.text.contains("Balanced") and label.text.contains("X to go back"))
	T.eq(label.get_visible_line_count(), label.get_line_count())
	T.ok(label.get_rect().end.x <= panel.size.x - 6)
	T.ok(label.get_rect().end.y <= panel.size.y - 6)
	T.ok(panel.get_rect().end.y <= 180)
	await _press("confirm")
	T.eq(Game.options.graphics, "low")
	T.ok(not h.get_node("Lights/LampWestLight").shadow_enabled)
	await _press("move_right")
	T.eq(Game.options.graphics, "high")
	T.ok(h.get_node("Lights/LampWestLight").shadow_enabled)
	await _press("move_left")
	T.eq(Game.options.graphics, "low")
	for row in ["Text speed", "Master", "Music", "Ambience", "Effects", "Window", "Graphics"]:
		await _press("move_down")
		T.ok(label.text.contains("> " + row), row)
	await _press("cancel")
	T.ok(menu.is_open() and menu._menu.active and not panel.visible)
	T.eq(menu._menu.selected(), "Options")
	await _press("pause")
	T.ok(not menu.is_open() and not Game.busy)
	h.free()

	Game.options = Options.load_from(OPTS)
	T.eq(Game.options.graphics, "low")
	T.eq(Game.options.window, "fullscreen")
	h = _harbour()
	T.ok(not h.get_node("Lights/LampEastLight").shadow_enabled)
	T.ok(not h.get_node("Environment").environment.volumetric_fog_enabled)
	h.free()
	DirAccess.remove_absolute(OPTS)
	Game.options = old
	Game.busy = busy
