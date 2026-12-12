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
	T.ok(stage._tide.stream.loop and not stage._voice.stream.loop)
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
