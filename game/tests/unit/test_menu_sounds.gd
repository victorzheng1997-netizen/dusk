extends RefCounted
## Menus answer presses with sounds, and fights keep their sounds at any speed.

var heard: Array = []


func _note(kind: String) -> void:
	heard.append(kind)


func _press(action: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	await tree.process_frame
	Input.action_press(action)
	await tree.process_frame
	Input.action_release(action)
	await tree.process_frame


func test_every_click_has_a_short_sound_on_the_effects_level():
	for kind: String in Controls.CLICKS:
		var clip: AudioStream = Controls.CLICKS[kind]
		T.ok(clip.get_length() > 0.0 and clip.get_length() < 0.3, kind)
		T.eq((Controls._clicks[kind] as AudioStreamPlayer).bus, &"Effects", kind)
		T.eq((Controls._clicks[kind] as AudioStreamPlayer).process_mode, Node.PROCESS_MODE_INHERIT, kind)
	T.eq(Controls.process_mode, Node.PROCESS_MODE_ALWAYS, "clicks play over a paused world")


func test_a_list_ticks_on_moves_and_chooses_on_confirm():
	heard = []
	Controls.clicked.connect(_note)
	var list := MenuList.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(list)
	list.set_items(["One", "Two", "Three"], ["Two"])
	await _press("move_down")
	T.eq(list.selected(), "Three")
	await _press("confirm")
	T.eq(heard, ["move", "choose"])
	list.set_items(["One", "Two"], ["One", "Two"])
	await _press("confirm")
	T.eq(heard.size(), 2, "nothing to choose, no sound")
	list.free()
	Controls.clicked.disconnect(_note)


func test_a_refused_fight_order_knocks():
	heard = []
	Controls.clicked.connect(_note)
	var hud := BattleHud.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(hud)
	hud._refuse("Needs 2 effort.")
	T.eq(heard, ["refuse"])
	hud.free()
	Controls.clicked.disconnect(_note)


func test_voices_have_their_own_level():
	var old := Game.options
	Game.options = Options.new()
	Game.options.voices = 0.0
	Game.options.apply(null)
	var voices := AudioServer.get_bus_index(&"Voices")
	T.ok(voices >= 0)
	T.ok(AudioServer.is_bus_mute(voices))
	T.ok(not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Effects")), "fights and footsteps carry on")
	Game.options = old
	Game.options.apply(null)


func test_fight_sounds_are_never_dropped():
	var foley := BattleFoley.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(foley)
	for i in BattleFoley.VOICES:
		foley.play_cue("toll")
	foley.play_cue("impact")
	var cues: Array = foley._players.map(func(p): return foley._cue[p])
	T.ok("impact" in cues, "a hit takes the place of the oldest sound")
	T.ok(foley._players.all(func(p): return p.playing))
	foley.free()


func test_faster_fights_clear_the_last_move_but_not_its_hits():
	var foley := BattleFoley.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(foley)
	foley.play_cue("toll")
	foley.play_cue("impact")
	var toll: AudioStreamPlayer = foley._players[0]
	var impact: AudioStreamPlayer = foley._players[1]
	foley.play_cue("gust")
	T.ok(foley._clearing.is_empty(), "at normal speed every tail rings out")
	Engine.time_scale = 3.0
	foley.play_cue("lunge")
	T.ok(foley._clearing.has(toll) and foley._clearing.has(foley._players[2]))
	T.ok(not foley._clearing.has(impact), "hits play to the end")
	# A tenth of a real second at 3x is a thirtieth of game time per frame.
	for i in 12:
		foley._process(0.1 / 10.0 * 3.0)
	T.ok(not toll.playing and toll.volume_db == BattleFoley.LEVEL, "cleared and ready again")
	T.ok(impact.playing)
	Engine.time_scale = 1.0
	foley.free()
