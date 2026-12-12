extends RefCounted


func test_walking_surfaces_match_the_map():
	T.eq(HarbourSound.surface(HarbourLayout.SPAWN), "step_stone")
	T.eq(HarbourSound.surface(Vector3(4, 0, HarbourLayout.QUAY_EDGE_Z)), "step_stone")
	T.eq(HarbourSound.surface(Vector3(4, 0, 4)), "step_wood")
	T.eq(HarbourSound.surface(HarbourLayout.LANDING), "step_stone")
	T.eq(HarbourSound.surface(Vector3(0, 2, -10)), "step_stone")
	T.eq(HarbourSound.surface(Vector3(6, 2, -10)), "")


func test_story_cues_have_audio():
	var nodes: Dictionary = Game.story
	for cue in ["timber", "bus", "bell", "warning"]:
		T.ok(HarbourFoley.CLIPS.has(cue), cue)
	for label in nodes:
		for command in nodes[label]:
			if command.op == "sound":
				T.ok(command.arg in ["skyline", "bus_memory"] or HarbourFoley.CLIPS.has(command.arg), command.arg)
	for cue in HarbourFoley.CLIPS:
		for clip in HarbourFoley.CLIPS[cue]:
			T.ok(clip.get_length() > 0.0, cue)


func test_local_mix_and_ending():
	var old_state := Game.state
	var old_busy := Game.busy
	var old_path := Game.save_path
	Game.save_path = "user://test_harbour_audio.json"
	Game.new_game()
	Game.state.set_flag("intro_done")
	Game.busy = false
	var scene: Harbour = load("res://maps/harbour.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(scene)
	var sound := scene.get_node("HarbourSound") as HarbourSound
	T.ok(sound.water.playing)
	T.ok(sound.water.stream.loop)
	T.eq(sound.water.bus, &"Ambience")
	T.ok(not sound.piano.playing)
	T.eq(sound.piano.bus, &"Music")
	for voice in sound.foley.get_children():
		T.eq(voice.bus, &"Effects")
	scene.dialogue_requested.emit("doorway")
	for i in 16:
		if scene.dialogue.ending.visible:
			break
		scene.dialogue.advance()
	T.ok(scene.dialogue.ending.visible)
	T.ok(sound.piano.playing)
	T.eq(sound.piano.stream, HarbourSound.SKYLINE)
	T.ok(sound.piano.stream != null and not sound.piano.stream.loop)
	scene.dialogue.advance()
	scene.free()
	DirAccess.remove_absolute(Game.save_path)
	Game.save_path = old_path
	Game.busy = old_busy
	Game.state = old_state
