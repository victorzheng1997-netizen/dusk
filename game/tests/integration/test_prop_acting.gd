extends RefCounted

const SAVE := "user://test_prop_acting.json"
var tree := Engine.get_main_loop() as SceneTree
var previous := Game.state
var path := Game.save_path
var busy := Game.busy


func _enter(map: String, at: Vector3) -> Harbour:
	Game.new_game()
	Game.save_path = SAVE
	Game.state.set_flag("intro_done")
	Game.state.set_flag("service_done")
	Game.busy = false
	T.eq(Game.travel(map, at, Vector2.RIGHT), OK)
	await tree.scene_changed
	await tree.physics_frame
	Game.busy = true
	return tree.current_scene as Harbour


func _done() -> void:
	tree.current_scene.free()
	Game.save_path = path
	Game.state = previous
	Game.busy = busy
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)


func _ticks(count: int) -> void:
	for i in count:
		await tree.physics_frame


func _visible_pose(actor: Walker, pose: String) -> void:
	T.eq(actor.pose, pose)
	# Walker silently substitutes idle for an unimported pose.
	T.eq(actor._sprite.texture.resource_path, "%s/pose_%s.png" % [actor.frames_dir, pose])


func test_kit_stops_fidgeting_when_the_key_is_offered():
	var h := await _enter("harbour", Vector3(9.72, 0, -3.1))
	var kit := h.actor_named("kit")
	h.dialogue_pose("kit", "hesitate")
	h.dialogue_pose("kit", "fidget")
	await _ticks(6)
	_visible_pose(kit, "fidget")
	await _ticks(14)
	_visible_pose(kit, "hesitate")
	h.dialogue_pose("kit", "key")
	await _ticks(22)
	_visible_pose(kit, "key")
	h.dialogue_pose("kit", "handover")
	h.acting.land_beat()
	T.eq(kit.pose, "")
	T.eq(h.rook.pose, "")
	h.acting.finish()
	_done()


func test_kit_turns_to_pip_then_back_to_rook():
	for side in [-1, 1]:
		var h := await _enter("harbour", Vector3(9.72, 0, -3.1))
		var kit := h.actor_named("kit")
		h.wick.hide()
		h.rook.position = kit.position + Vector3(side * 0.85, 0, 0)
		await _ticks(55)
		h.dialogue_pose("pip", "show")
		h.dialogue_pose("kit", "watch_pip")
		T.eq(kit.facing, "right" if side < 0 else "left")
		h.dialogue_pose("pip", "rest")
		h.dialogue_pose("kit", "reset")
		T.eq(kit.facing, "left" if side < 0 else "right")
		h.acting.finish()
		_done()


func test_harrow_straightens_then_stops_on_the_condolence():
	var h := await _enter("chapel", Vector3(-0.65, 0, -0.48))
	var mayor := h.actor_named("harrow")
	h.dialogue_pose("harrow", "straighten")
	await _ticks(26)
	_visible_pose(mayor, "adjust")
	h.acting.land_beat()
	_visible_pose(mayor, "notes")
	h.dialogue_pose("harrow", "straighten")
	h.dialogue_pose("harrow", "open")
	await _ticks(48)
	_visible_pose(mayor, "open")
	h.acting.finish()
	T.eq(mayor.pose, "")
	_done()


func test_pike_refuses_the_reach_and_releases_the_report():
	var h := await _enter("cannery", Vector3(-1.65, 0, 1))
	var pike := h.actor_named("pike")
	var home := pike.position
	h.dialogue_pose("pike", "report")
	h.dialogue_pose("pike", "clutch")
	await _ticks(5)
	_visible_pose(h.rook, "reach")
	_visible_pose(pike, "report")
	await _ticks(11)
	_visible_pose(pike, "clutch")
	await _ticks(18)
	T.eq(h.rook.pose, "")
	T.eq(pike.position, home)
	h.dialogue_pose("pike", "hesitate")
	h.acting.land_beat()
	_visible_pose(pike, "lower")
	h.dialogue_pose("pike", "clutch")
	h.acting.finish()
	await _ticks(30)
	T.eq(pike.pose, "")
	T.eq(h.rook.pose, "")
	T.eq(h.rook.pose_facing, "")
	_done()


func test_gestures_are_on_the_first_visit_and_return_routes():
	for label in ["kit", "eulogy", "pike", "pike_return"]:
		var state := GameStateData.new()
		var runner := DlgRunner.new(Game.story, state)
		T.ok(runner.start(label))
		var cues := []
		for i in 48:
			if not runner.is_active():
				break
			var event := runner.next()
			if event.t == "choice":
				break
			if event.t == "pose":
				cues.append(event.actor + ":" + event.pose)
		match label:
			"kit":
				T.eq(cues, ["kit:hesitate", "kit:fidget", "kit:key"])
			"eulogy":
				T.ok(cues.has("harrow:straighten"))
				T.ok(cues.find("harrow:straighten") < cues.rfind("harrow:open"))
			_:
				T.eq(cues, ["pike:report", "pike:clutch"])
