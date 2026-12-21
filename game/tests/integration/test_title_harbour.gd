extends RefCounted

const SAVE := "user://test_title_stage.json"


func test_pier_is_live_without_touching_the_save_or_the_playable_harbour():
	var old := Game.save_path
	var old_state := Game.state
	Game.save_path = SAVE
	Game.new_game()
	Game.state.position = Vector3(6.25, 0, 1)
	Game.save_now()
	var before := FileAccess.get_file_as_string(SAVE)
	var tree := Engine.get_main_loop() as SceneTree
	var title: Node = load("res://ui/title_screen.tscn").instantiate()
	tree.root.add_child(title)
	var stage: Node = title.get_node("TitleHarbour")
	var h: Harbour = stage.harbour
	T.ok(not h.run_dialogue and h.dialogue == null)
	T.ok(not h.rook.is_physics_processing() and not h.wick.is_physics_processing())
	T.eq(h.rook.pose, "sit")
	T.eq(h.wick.pose, "sit")
	T.eq(stage._voice.bus, &"Music")
	T.eq(stage._tide.bus, &"Ambience")
	T.ok(stage._tide.stream.loop and stage._voice.stream.loop)
	var flame: Vector3 = stage._flame.global_position
	for beat in [[1.6, "sit_breathe"], [2.4, "sit"], [3.35, "sit_blink"], [3.6, "sit"]]:
		stage._clock = beat[0]
		stage._process(0)
		T.eq(h.wick.pose, beat[1])
		T.ok(stage._flame.global_position.is_equal_approx(flame))
	var map: Harbour = load("res://maps/harbour.tscn").instantiate()
	var water: MeshInstance3D = map.get_node("World/Water")
	T.ok(is_equal_approx(water.position.y, HarbourLayout.WATER_Y))
	T.ok(water.material_override != stage._water)
	T.ok(water.material_override.shader != stage._water.shader)
	T.eq(stage._water.get_shader_parameter("normal_a"), water.material_override.get_shader_parameter("normal_a"))
	map.free()
	title.choose("New Game")
	T.ok(title.confirming())
	await tree.process_frame
	Input.action_press("cancel")
	await tree.process_frame
	Input.action_release("cancel")
	T.ok(not title.confirming())
	T.eq(title.selected_item(), "Continue")
	T.eq(FileAccess.get_file_as_string(SAVE), before)
	T.eq(Game.state.position, Vector3(6.25, 0, 1))
	title.free()
	DirAccess.remove_absolute(SAVE)
	Game.save_path = old
	Game.state = old_state


func test_title_atmosphere_honors_presets_and_stays_private():
	var old_graphics := Game.options.graphics
	var tree := Engine.get_main_loop() as SceneTree
	Game.options.graphics = "high"
	var title: Node = load("res://ui/title_screen.tscn").instantiate()
	tree.root.add_child(title)
	var stage: Node = title.get_node("TitleHarbour")
	var h: Harbour = stage.harbour

	# Title-private Environment, Grade, LighthouseBeam and TitleFx never mutate harbour.tscn.
	var map: Harbour = load("res://maps/harbour.tscn").instantiate()
	var map_env: WorldEnvironment = map.get_node("Environment")
	var title_env: WorldEnvironment = h.get_node("Environment")
	T.ok(title_env.environment != map_env.environment)
	T.ok(h.get_node("Grade/Rect").material != map.get_node("Grade/Rect").material)
	T.ok(map.get_node_or_null("CameraRig/Camera/Sky/Lighthouse/LighthouseBeam") == null)
	T.ok(map.get_node_or_null("TitleFx") == null)
	map.free()

	var beam: MeshInstance3D = h.get_node("CameraRig/Camera/Sky/Lighthouse/LighthouseBeam")
	var sea_fog: FogVolume = h.get_node("TitleFx/SeaFog")
	var rock_mist: GPUParticles3D = h.get_node("TitleFx/RockMist")
	var flame_motes: GPUParticles3D = h.get_node("TitleFx/FlameMotes")
	T.ok(beam.material_override is ShaderMaterial)
	T.ok(flame_motes.position.distance_to(stage._flame.global_position) < 0.2)

	for preset in ["max", "high", "balanced", "low", "balanced", "high"]:
		Game.options.graphics = preset
		stage.apply_graphics()
		T.eq(title_env.environment.volumetric_fog_enabled, preset in ["high", "max"])
		T.eq(sea_fog.visible, preset in ["high", "max"])
		T.eq(rock_mist.visible, preset != "low")
		T.ok(stage._flame.light_volumetric_fog_energy > 0.0 if preset in ["high", "max"] else is_zero_approx(stage._flame.light_volumetric_fog_energy))
		var attrs := h.get_node("CameraRig/Camera").attributes as CameraAttributesPractical
		T.eq(attrs.dof_blur_far_enabled, preset != "low")

	# last_light hides title-only atmospheric extras cleanly.
	stage.last_light()
	T.ok(not h.get_node("TitleFx").visible)
	T.ok(not h.get_node("CameraRig/Camera/Sky").visible)
	T.ok(is_zero_approx(float(stage._water.get_shader_parameter("menu_calm"))))

	stage.stop_audio()
	title.free()
	Game.options.graphics = old_graphics
