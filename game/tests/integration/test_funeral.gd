extends RefCounted
## The funeral is opt-in at New Game. Older saves can visit freely.

const SAVE := "user://test_funeral.json"
var tree := Engine.get_main_loop() as SceneTree
var old_state := Game.state
var old_path := Game.save_path
var old_busy := Game.busy


func _start() -> void:
	Game.busy = false
	Game.save_path = SAVE
	Game.new_game()


func _end() -> void:
	if tree.current_scene:
		tree.current_scene.free()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	Game.save_path = old_path
	Game.state = old_state
	Game.busy = old_busy


func _route(data: Dictionary) -> void:
	var director := ShotDirector.new()
	director.shot_data = data
	director.quit_on_finish = false
	tree.current_scene.add_child(director)
	var report: Dictionary = await director.finished
	T.eq(report.stuck, [])
	T.eq(report.timed_out, [])
	director.queue_free()
	await tree.process_frame


func test_playable_funeral_shot_and_mourners():
	_start()
	Game.state.set_flag("funeral_pending")
	T.eq(Game.travel("churchyard", Vector3.INF, Vector2.DOWN), OK)
	await tree.scene_changed
	var data: Dictionary = ShotDirector.load_shot_file("tools/shots/funeral.json").shots[0]
	for step in data.steps:
		for op in ["teleport","set_flags","clear_flags","dialogue","add_clues"]:
			T.ok(not step.has(op), "play it on foot")
		step.beat = 0.01
	await _route(data)
	for flag in ["bus_arrived", "service_done", "spoke_harrow", "spoke_grace", "farewell", "told_ada", "intro_done"]:
		T.ok(Game.state.has_flag(flag), flag)
	T.eq(Game.state.map,"harbour")
	T.eq(Game.state.case_file.clues, [])
	T.ok(not Game.state.has_flag("funeral_pending") and not Game.busy)
	_end()


func test_legacy_save_can_walk_up_and_back_without_a_second_funeral():
	_start()
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(preload("res://tests/integration/test_map_travel.gd").OLD_V2 % '"map":"harbour",')
	f.close()
	T.ok(Game.continue_game())
	T.eq(tree.change_scene_to_file(Game.map_path("harbour")),OK)
	await tree.scene_changed
	await _route({"beat":0.01, "steps":[
		{"walk_to":[0,0.96],"run":true},{"walk_to":[0,-19.02],"run":true},
		{"face":"hill_road"},{"door":"churchyard"}]})
	var h := tree.current_scene as Harbour
	T.eq(h.map_id,"churchyard")
	T.ok(not Game.busy and not h.get_node("World/Bus").visible)
	T.ok(h.npcs().all(func(n): return not n.visible))
	await _route({"steps":[{"walk_to":[0,-4.44]},{"face":"chapel_door"},{"door":"chapel"}]})
	h = tree.current_scene
	T.eq(h.map_id,"chapel")
	T.ok(not Game.busy and h.npcs().all(func(n): return not n.visible))
	await _route({"steps":[{"walk_to":[0,5.2]},{"face":"chapel_out"},{"door":"churchyard"},
		{"walk_to":[0,6.19]},{"face":"quay_road"},{"door":"harbour"}]})
	h = tree.current_scene
	T.eq(h.map_id,"harbour")
	T.ok(not Game.busy and not Game.state.has_flag("service_done"))
	T.ok(h.rook.position.distance_to(Vector3(0,4,-18.5)) < 0.1)
	var saved := SaveSystem.load_state(SAVE)
	T.ok(saved.has_flag("slice_complete"))
	T.eq(saved.case_file.deductions, ["d_sabotage"])
	T.eq(saved.party[1].species_id, "gull")
	T.eq(saved.party[0].hp, 21)
	_end()


func test_interrupted_service_restarts_and_locks_the_road_until_farewell():
	_start()
	Game.state.set_flag("funeral_pending")
	Game.state.set_flag("bus_arrived")
	T.eq(Game.travel("chapel",Vector3(-0.65,0,-0.48),Vector2.UP),OK)
	await tree.scene_changed
	var h := tree.current_scene as Harbour
	T.ok(h.dialogue.is_open() and Game.busy)
	h.dialogue.advance()
	h.free()
	Game.busy = false
	T.ok(Game.continue_game())
	T.eq(tree.change_scene_to_file(Game.map_path(Game.state.map)),OK)
	await tree.scene_changed
	h = tree.current_scene
	T.ok(h.dialogue.is_open() and not MapPassage.available("quay_road"))
	var sound: Array[String] = []
	h.dialogue.request_sound.connect(func(cue): sound.append(cue))
	var mayor := h.actor_named("harrow")
	var beats := 0
	for i in 55:
		if h.dialogue.in_beat():
			beats += 1
			T.eq(mayor.pose, "open")
			h.dialogue.advance()
			if beats == 2:
				T.eq(mayor.pose, "")
				T.eq(h.wick.pose, "growl")
		elif h.dialogue.is_open():
			h.dialogue.advance()
	T.eq(beats, 2)
	T.eq(sound.count("warning"),1)
	T.ok(Game.state.has_flag("service_done") and not Game.busy)
	T.ok(not MapPassage.available("quay_road"))
	T.eq(h.wick.pose,"")
	T.eq(h.wick.input_override,null)
	T.ok(SaveSystem.load_state(SAVE).has_flag("service_done"))
	_end()
