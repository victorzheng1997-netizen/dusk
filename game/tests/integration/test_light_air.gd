extends RefCounted


func _room(id: String) -> Harbour:
	var room: Harbour = load(Game.map_path(id)).instantiate()
	room.run_dialogue = false
	(Engine.get_main_loop() as SceneTree).root.add_child(room)
	return room


func test_source_lighting_across_world():
	var fixtures := {
		"harbour": 5, "churchyard": 3, "chapel": 3, "cottage": 2,
		"bedroom": 2, "inn": 1, "inn_room": 1, "marsh": 7,
		"cannery": 4, "office": 2, "city_walk": 5, "city_flat": 1,
		"last_bus": 3, "laundry_row": 1,
	}
	for id in fixtures:
		var room := _room(id)
		var beams := room.find_children("LightAir", "MeshInstance3D", true, false)
		T.eq(beams.size(), fixtures[id], id)
		for beam in beams:
			var lamp := beam.get_parent() as OmniLight3D
			T.ok(lamp != null and lamp.get_parent() == room.get_node("Lights"), id)
			lamp.hide()
			T.ok(not beam.is_visible_in_tree(), id)
		room.free()


func test_window_dawn_and_live_presets():
	var room := _room("cottage")
	var lamp := room.get_node("Lights/EastWindow") as OmniLight3D
	var air = lamp.get_node("LightAir")
	var original := Game.options.graphics
	for preset in ["low", "balanced", "high", "max", "low", "high"]:
		Game.options.graphics = preset
		Game.options.apply_graphics(room)
		T.eq(air.visible, preset != "low")
		T.eq(air.material.get_shader_parameter("steps"), {"max": 16, "high": 8}.get(preset, 6))
		T.eq(air.bounce != null and air.bounce.visible, preset == "max")
		if preset == "max":
			T.ok(air.bounce.light_energy > 0.0)
			T.eq(air.dust.amount, 40)
		T.eq(air.is_processing(), preset != "low")
		T.eq(air.dust != null and air.dust.emitting, preset in ["high", "max"])
	lamp.light_color = Color("#FFD2A0")
	air._process(0.0)
	var dawn: Vector3 = air.material.get_shader_parameter("radiance")
	T.ok(dawn.x > dawn.z)
	lamp.light_energy = 0.0
	air._process(0.0)
	T.eq(air.material.get_shader_parameter("radiance"), Vector3.ZERO)
	T.ok(not air.dust.visible)
	Game.options.graphics = original
	room.free()
