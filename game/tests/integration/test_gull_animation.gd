extends RefCounted
## Drive just the story cues, with real sprites and physics tweens but no
## dialogue or autosaves. The party tests cover the actual choices.


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _spawn() -> GullScene:
	var h: Harbour = load("res://maps/harbour.tscn").instantiate()
	h.run_dialogue = false
	_tree().root.add_child(h)
	var scene := GullScene.new()
	h.add_child(scene)
	return scene


func _observe(bird: Walker, ticks: int) -> Array[String]:
	var seen: Array[String] = []
	for i in ticks:
		await _tree().physics_frame
		var frame := bird._sprite.texture.resource_path.get_file().get_basename()
		if seen.is_empty() or seen[-1] != frame:
			seen.append(frame)
	return seen


func test_gull_flight_return_and_quick_retry():
	var old := Game.state
	Game.state = GameStateData.new()
	var scene := _spawn()
	var bird := scene._bird
	scene.cue("watch")
	scene.cue("flee")
	await _observe(bird, 62)
	var hover := await _observe(bird, 48)
	for frame in ["pose_wings_up", "pose_wings_out", "pose_wings_down"]:
		T.ok(hover.count(frame) >= 2, "wing beats continue while reading: %s" % [hover])
	scene.cue("return")
	T.ok(bird._sprite.flip_h, "Gull turns back")
	var returning := await _observe(bird, 65)
	T.ok(returning.has("pose_land"))
	T.eq(returning[-1], "pose_perch")
	scene.finish()
	scene.cue("watch")
	scene.cue("flee")
	scene.cue("return")
	scene.finish()
	T.ok(not bird.visible and scene._npc._sprite.is_visible_in_tree())
	T.eq(scene._npc.pose, "perch")
	scene.get_parent().free()
	Game.state = old


func test_gull_hop_and_look_back():
	var old := Game.state
	Game.state = GameStateData.new()
	var scene := _spawn()
	scene.cue("watch")
	scene.cue("hop")
	var hop := await _observe(scene._bird, 44)
	T.eq(hop[0], "pose_crouch")
	T.ok(hop.has("pose_wings_up") and hop.has("pose_land"))
	T.eq(hop[-1], "pose_perch")
	scene.cue("lead")
	await _observe(scene._bird, 58)
	T.ok(scene._bird._sprite.flip_h)
	Game.state.set_flag("gull_befriended")
	scene.finish()
	T.ok(scene._bird.visible)
	T.eq(scene._bird.global_position, GullScene.WAIT)
	scene.get_parent().free()
	Game.state = old


func test_gull_pulls_boards_during_retrieval():
	var old := Game.state
	Game.state = GameStateData.new()
	Game.state.set_flag("gull_befriended")
	var scene := _spawn()
	scene.cue("search")
	var search := await _observe(scene._bird, 90)
	T.ok(search.has("pose_search") and search.has("pose_peck"))
	scene.cue("retrieve")
	var start := scene._boards.position.z
	await _observe(scene._bird, 18)
	T.ok(scene._boards.position.z > 0 and scene._boards.position.z < start)
	T.ok(scene._bird.global_position.x < GullScene.BELOW.x)
	Game.state.set_flag("quay_steps_searched")
	scene.finish()
	await _observe(scene._bird, 8)
	T.ok(scene._boards.visible and not scene._bird.visible)
	T.eq(scene._boards.position, Vector3.ZERO)
	scene.get_parent().free()
	Game.state = old
