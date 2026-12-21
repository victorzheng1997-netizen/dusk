extends RefCounted

const OPTS := "user://test_graphics_options.cfg"


## Exercise the real pause menu without writing the player's options.
class MenuOptions extends Options:
	func save(_path := Options.PATH) -> Error:
		return super.save(OPTS)


func test_graphics_persistence_and_fallback():
	var o := Options.new()
	T.eq(o.graphics, "high")
	for preset in ["max", "high", "balanced", "low"]:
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
		T.eq(back.window, "windowed")
		T.eq(back.resolution, "1080p")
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
	var splashes := h.get_node("CameraRig/Weather/Splashes") as GPUParticles3D
	var base_count := splashes.amount
	var sparks := h.get_node("Wick/Embers") as GPUParticles3D
	var base_sparks := sparks.amount
	for preset in ["max", "high", "balanced", "low", "low", "balanced", "low", "high"]:
		Game.options.graphics = preset
		Game.options.apply_graphics(h)
		T.ok(original.volumetric_fog_enabled, "packed environment stays intact")
		T.eq(world.environment.volumetric_fog_enabled, preset in ["high", "max"])
		T.eq(world.environment.ssao_enabled, preset != "low")
		T.ok(world.environment.fog_enabled and world.environment.glow_enabled)
		T.eq(h.get_viewport().scaling_3d_scale, scale)
		T.ok(is_equal_approx(h.get_node("Fx/QuayMist").get_instance_shader_parameter("mist_weight"), 0.22 if preset == "max" else 1.0))
		T.eq(h.get_node("World/Water").get_instance_shader_parameter("fine_swell"), preset == "max")
		T.eq(h.get_node("World/QuaySlab").get_instance_shader_parameter("pools"), preset == "max")
		T.eq(h.get_node("World/Drift").visible, preset == "max")
		T.eq(splashes.amount, base_count * (3 if preset == "max" else 1))
		T.ok(not splashes.emitting)
		T.eq(sparks.amount, base_sparks * (3 if preset == "max" else 1))
		T.eq(h.get_viewport().positional_shadow_atlas_size, 4096 if preset == "max" else 2048)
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


func test_max_channel_across_map_and_preset_changes():
	var old := Game.options
	Game.options = Options.new()
	Game.options.graphics = "max"
	var road: Harbour = load(Game.map_path("marsh_road")).instantiate()
	road.run_dialogue = false
	(Engine.get_main_loop() as SceneTree).root.add_child(road)
	var channel := road.get_node("World/PaperScenery/Channel") as MeshInstance3D
	T.eq(channel.get_instance_shader_parameter("fine_swell"), true)
	for tier in ["low", "max", "max", "balanced", "high"]:
		Game.options.graphics = tier
		Game.options.apply_graphics(road)
		T.eq(channel.get_instance_shader_parameter("fine_swell"), tier == "max")
	road.free()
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
	for i in 3:
		await _press("move_up")
	await _press("confirm")
	T.eq(menu._sub, "credits")
	T.ok(menu._detail.text.contains("Scott Buckley"))
	T.ok(Rect2(Vector2.ZERO, menu._detail.get_parent().size).encloses(menu._detail.get_rect()))
	await _press("cancel")
	await _press("move_up")
	await _press("confirm")
	# The sections come first: moving through them never changes a setting.
	T.ok(menu._groups[0].has_node("Cursor") and not menu._rows[0].has_node("Cursor"))
	await _press("move_right")
	T.ok(menu._rows[0].visible and not menu._in_section)
	await _press("move_up")
	T.ok(menu._groups[-1].has_node("Cursor") and menu._rows[-1].visible and not menu._rows[0].visible)
	await _press("confirm")
	await _press("move_up")
	T.ok(menu._rows[-1].has_node("Cursor"))
	await _press("move_right")
	T.eq(Game.options.graphics, "balanced")
	T.ok(not h.get_node("Environment").environment.volumetric_fog_enabled)
	var panel := menu._settings
	T.ok(menu._values[-1].text.contains("Balanced") and menu._keys.text.contains("K   Sections"))
	T.ok(Rect2(Vector2.ZERO, Options.GRID).encloses(panel.get_rect()))
	T.ok(menu._readout.get_visible_line_count() == 4)
	await _press("confirm")
	T.eq(Game.options.graphics, "low")
	T.ok(not h.get_node("Lights/LampWestLight").shadow_enabled)
	await _press("move_right")
	T.eq(Game.options.graphics, "max")
	T.ok(menu._values[-1].text.contains("Max"))
	T.eq(h.get_viewport().positional_shadow_atlas_size, 4096)
	await _press("move_right")
	T.eq(Game.options.graphics, "high")
	T.ok(h.get_node("Lights/LampWestLight").shadow_enabled)
	await _press("move_left")
	T.eq(Game.options.graphics, "max")
	await _press("move_left")
	T.eq(Game.options.graphics, "low")
	await _press("cancel")
	T.ok(not menu._in_section and panel.visible, "Back goes to the sections first")
	for i in PauseMenu.SETTINGS.size():
		if i in PauseMenu.STARTS:
			# Down from the last row stays in this section.
			if i:
				await _press("move_down")
				T.ok(not menu._rows[i].visible)
				await _press("cancel")
			await _press("move_down")
			await _press("confirm")
		else:
			await _press("move_down")
		var row := menu._rows[i]
		T.ok(row.has_node("Cursor"), row.text)
		T.ok(Rect2(Vector2.ZERO, panel.size).encloses(row.get_rect()), row.text)
		T.ok(Rect2(Vector2.ZERO, row.size).encloses(menu._values[i].get_rect()), row.text)
		if i:
			T.ok(not row.get_rect().intersects(menu._rows[i - 1].get_rect()), row.text)
	await _press("cancel")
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


func test_legacy_resolution_and_malformed_display_options():
	var cfg := ConfigFile.new()
	for pair in [["x4", "720p"], ["x6", "1080p"], ["fullscreen", "Native"]]:
		cfg.set_value("display", "window", pair[0])
		T.eq(cfg.save(OPTS), OK)
		var o := Options.load_from(OPTS)
		T.eq(o.resolution, pair[1])
		T.eq(o.window, "fullscreen" if pair[0] == "fullscreen" else "windowed")
	cfg.set_value("display", "window", 4)
	cfg.set_value("display", "resolution", "8K")
	cfg.set_value("display", "render_percent", 0)
	cfg.set_value("display", "fps_limit", -1)
	cfg.set_value("display", "vsync", "false")
	T.eq(cfg.save(OPTS), OK)
	var back := Options.load_from(OPTS)
	T.eq(back.window, "windowed")
	T.eq(back.resolution, "1080p")
	T.eq(back.render_percent, 100)
	T.eq(back.fps_limit, 0)
	T.ok(back.vsync)
	DirAccess.remove_absolute(OPTS)


func test_window_fit_supersampling_and_integer_grid():
	var o := Options.new()
	for pair in [["720p", 2], ["1080p", 3], ["1440p", 4], ["4K", 6]]:
		o.resolution = pair[0]
		var size := o.window_size(Vector2i(3840, 2160))
		T.eq(size, Vector2i(640, 360) * int(pair[1]))
		T.eq(o.world_scale(size.x), 1.0)
	var laptop := Vector2i(3024, 1664)
	T.eq(o.window_size(laptop), Vector2i(2560, 1440))
	T.eq(o.world_scale(2560), 1.5)
	T.eq(o.world_scale(1280), 2.0)
	o.render_percent = 75
	T.eq(o.world_scale(2560), 1.125)
	o.resolution = "Native"
	T.eq(o.window_size(laptop), Vector2i(2944, 1656))
	T.eq(o.world_scale(2944), 0.75)
	T.eq(Options.fit_size(Vector2i(3024, 1964), true), Vector2i(3024, 1701))
	T.eq(Options.fit_size(Vector2i(3024, 1964), false), Vector2i(2560, 1440))


func test_keyboard_display_settings_survive_restart():
	var old := Game.options
	var busy := Game.busy
	Game.options = MenuOptions.new()
	Game.busy = false
	var menu := PauseMenu.new()
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(menu)
	T.ok(menu.open())
	menu._on_chosen("Options")
	for i in PauseMenu.GROUPS.find("Display"):
		await _press("move_down")
	await _press("confirm")
	await _press("move_right")
	await _press("move_down")
	for res in ["1440p", "4K", "Native", "720p", "1080p", "1440p"]:
		await _press("move_right")
		T.eq(Options.load_from(OPTS).resolution, res)
		T.ok(menu._values[PauseMenu.SETTINGS.find("resolution")].text.contains(res))
	for i in 3:
		await _press("move_down")
		await _press("move_left")
	var back := Options.load_from(OPTS)
	T.eq(back.window, "fullscreen")
	T.eq(back.render_percent, 75)
	T.eq(back.fps_limit, 120)
	T.ok(not back.vsync)
	menu.close()
	menu.free()
	tree.root.scaling_3d_scale = 1.0
	DirAccess.remove_absolute(OPTS)
	Game.options = old
	Game.busy = busy
