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
	var foley := HarbourFoley.new()
	for cue in ["timber", "bus", "bell", "warning"]:
		T.ok(HarbourFoley.CLIPS.has(cue), cue)
	for label in nodes:
		for command in nodes[label]:
			if command.op == "sound":
				if command.arg not in ["skyline", "bus_memory"]:
					var clips := foley.clips_for(command.arg)
					T.ok(not clips.is_empty() and clips[0].get_length() > 0.0, command.arg)
	foley.free()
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
	sound._process(4.0)
	var open_air := sound.water.volume_db
	Game.busy = true
	sound._process(4.0)
	T.ok(absf(sound.water.volume_db - (open_air - 4.0)) < 0.01, "the quay draws back while Rook talks")
	Game.busy = false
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


func test_music_follows_the_story_and_yields_to_cues():
	var old_state := Game.state
	var old_busy := Game.busy
	var old_path := Game.save_path
	Game.save_path = "user://test_score.json"
	Game.new_game()
	Game.state.set_flag("intro_done")
	var room: Harbour = load("res://maps/harbour.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(room)
	var mix := room.get_node("HarbourSound") as HarbourSound
	var music := mix.score
	music._process(1.0)
	T.ok(music.bed.playing and music.bed.stream.loop)
	T.eq(music.bed.bus, &"Music")
	T.ok(music.bed.volume_linear > 0.25)
	var map_track := music.bed.stream
	music.in_battle = true
	music._process(1.0)
	T.ok(music.fight.playing and music.fight.stream.loop)
	T.eq(music.fight.bus, &"Music")
	T.ok(music.bed.volume_linear < 0.001)
	music.settle("win")
	music._process(1.0)
	T.ok(music.ending.playing and not music.ending.stream.loop and not music.fight.playing, "a win has its own music")
	T.ok(music.bed.volume_linear < 0.001)
	music.in_battle = false
	music.ending.stop()
	music.in_battle = true
	music._process(1.0)
	T.ok(music.fight.playing, "the next fight starts as usual")
	music.in_battle = false
	music._process(0.1)
	music.fight_music = "tide"
	music.in_battle = true
	music._process(1.0)
	T.eq(music._fighting, Score.FIGHTS.tide, "a new fight drops the last one's fading tune")
	T.ok(music.fight.playing and music.fight.stream.loop and music.fight.volume_linear > 0.5)
	music.fight_music = ""
	music.settle("")
	music._process(1.0)
	T.ok(not music.ending.playing and not music.fight.playing, "a quiet end")
	music.in_battle = false
	music._process(1.0)
	T.eq(music.bed.stream, map_track)
	T.ok(not music.fight.playing and music.bed.volume_linear > 0.25)
	mix.play_cue("bus_memory")
	music._process(0.3)
	T.ok(mix.piano.playing and music.bed.volume_linear < 0.001)
	mix.piano.stop()
	for event in ["d1_bottles", "d1_asleep", "d4_lean", "d6_call", "d6_saturday"]:
		music._after(event)
		music._process(1.0)
		music._process(1.0)
		T.eq(music.bed.playing, event not in ["d1_asleep", "d6_call"], event)
	music.leaving = true
	music._process(0.28)
	T.ok(music.bed.volume_linear < 0.001)
	room.free()
	DirAccess.remove_absolute(Game.save_path)
	Game.save_path = old_path
	Game.busy = old_busy
	Game.state = old_state


const Score := preload("res://audio/score.gd")


func test_all_arrangements_are_long_form_and_loop_privately():
	for piece in [Score.TITLE, Score.ADA, Score.WICK, Score.FAREWELL, Score.CITY,
			Score.HARBOUR, Score.INQUIRY, Score.DEEP, Score.BATTLE, Score.FIGHTS.gate, Score.FIGHTS.tide]:
		T.ok(piece.get_length() > 60.0 and not piece.loop, piece.resource_path)
	# Catch placeholders, clipped downloads and the full taproom track instead of the loop.
	for entry in [[Score.HOME, 266.17], [Score.CANNERY, 583.82], [Score.OFFICE, 180.44], [Score.TAPROOM, 57.73]]:
		var piece: AudioStreamOggVorbis = entry[0]
		T.ok(absf(piece.get_length() - entry[1]) < 0.1 and not piece.loop, piece.resource_path)


func _with(flags: Array) -> GameStateData:
	var state := GameStateData.new()
	state.party.append(Creature.create("wick", 12))
	for flag in flags:
		state.set_flag(flag)
	return state


## The handlers' fight leads into the finale on either route, so the two differ.
func test_serious_fights_have_their_own_music():
	var named := {}
	for id: String in GameData._table("battles"):
		var piece: String = GameData.battle(id).get("music", "")
		if piece != "":
			T.ok(Score.FIGHTS.has(piece), id)
			named[id] = piece
	T.eq(named, {"pike": "gate", "marsh_driver": "gate", "cost_crew": "gate", "cost_van": "gate",
		"cost_foreman": "tide", "cost_coyle": "tide"})


func test_every_approved_piece_has_a_place():
	var opening := ["prologue_pending"]
	var later := ["homecoming", "marsh_arrived"]
	var places := [
		["cottage", opening, Score.ADA], ["churchyard", opening, Score.TITLE],
		["laundry_row", opening, null], ["city_walk", opening, Score.CITY],
		["city_flat", opening, Score.ADA], ["last_bus", opening, Score.FAREWELL],
		["churchyard", [], Score.FAREWELL], ["chapel", [], Score.FAREWELL],
		["harbour", [], Score.HARBOUR],
		["harbour", later + ["chapter_four_done", "light_started"], Score.DEEP],
		["records", later + ["chapter_four_done"], Score.DEEP],
		["practice", later, Score.INQUIRY],
		["harbour", later + ["light_started", "light_vote"], Score.HARBOUR],
		["harbour", later + ["light_started", "light_vote", "home_kit"], Score.FAREWELL],
		["harbour", later + ["light_started", "light_vote", "home_kit", "home_memorial"], Score.HARBOUR],
		["harbour", later + ["light_started", "light_vote", "home_kit", "home_memorial", "home_walk"], Score.HOME],
		["harbour", later + ["light_started", "light_vote", "home_kit", "home_memorial", "home_walk", "home_done"], Score.HARBOUR],
		["inn", [], Score.TAPROOM], ["inn_room", [], null],
		["cottage", [], null], ["cottage", ["homecoming"], Score.HOME],
		["bedroom", ["homecoming"], Score.HOME],
		["cottage", later, Score.ADA], ["bedroom", later, Score.ADA],
		["marsh", later, Score.INQUIRY], ["cannery", later, Score.CANNERY],
		["office", later, Score.OFFICE],
		["fire_city", later, Score.CITY], ["fire_room", later, null],
		["fire_flat", later, Score.ADA], ["vale_home", later, Score.HOME],
		["grace_home", later, null],
	]
	# These two follow a story beat or a fight instead of a room.
	var used := [Score.WICK, Score.BATTLE]
	for place in places:
		T.eq(Score.theme(place[0], _with(place[1])), place[2], "%s %s" % [place[0], place[1]])
		used.append(place[2])
	for piece in [Score.TITLE, Score.ADA, Score.WICK, Score.FAREWELL, Score.CITY,
			Score.HARBOUR, Score.INQUIRY, Score.DEEP, Score.BATTLE, Score.HOME, Score.CANNERY,
			Score.OFFICE, Score.TAPROOM]:
		T.ok(piece in used, piece.resource_path)


## Home plays through the last walk and its card, then leaves only the water.
func test_the_last_walk_keeps_its_tune_and_then_goes_quiet():
	var old_state := Game.state
	var old_busy := Game.busy
	var old_path := Game.save_path
	Game.save_path = "user://test_score_home.json"
	Game.state = _with(["intro_done", "homecoming", "marsh_arrived", "chapter_seven_done", "light_started", "light_vote",
		"chapter_eight_done", "home_kit", "home_memorial", "home_walk"])
	Game.state.map = "harbour"
	Game.busy = false
	var room: Harbour = load(Game.map_path("harbour")).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(room)
	var music := (room.get_node("HarbourSound") as HarbourSound).score
	for i in 4:
		music._process(1.0)
	T.eq(music._current, Score.HOME)
	Game.state.set_flag("home_done")
	room.dialogue.ending.visible = true
	for i in 4:
		music._process(1.0)
	T.ok(music.bed.volume_linear > 0.25, "the tune carries on under the card")
	room.dialogue.ending.visible = false
	room.dialogue.closed.emit("light_finish")
	music._process(1.0)
	T.ok(music.bed.volume_linear > 0.2, "and leaves slowly")
	for i in 8:
		music._process(1.0)
	T.ok(not music.bed.playing, "only the water after Home")
	Game.state.set_flag("home_done", false)
	room.dialogue.closed.emit("light_after")
	for i in 4:
		music._process(1.0)
	T.ok(music.bed.playing and music._current == Score.HOME, "another walk brings it back")
	# Any other card eases the tune out over about half a second.
	Game.state.set_flag("home_walk", false)
	room.dialogue.ending.visible = true
	music.bed.volume_linear = 0.29
	music._process(0.1)
	T.ok(music.bed.volume_linear > 0.2, "a card is not a cut")
	for i in 2:
		music._process(1.0)
	T.ok(music.bed.volume_linear < 0.001)
	room.free()
	DirAccess.remove_absolute(Game.save_path)
	Game.save_path = old_path
	Game.busy = old_busy
	Game.state = old_state


## Every cue a scene asks for has to exist. A missing one plays nothing.
func test_every_scripted_sound_has_a_clip():
	var foley := HarbourFoley.new()
	for file in DirAccess.get_files_at("res://story"):
		if not file.ends_with(".dlg"):
			continue
		for line in FileAccess.get_file_as_string("res://story/" + file).split("\n"):
			if line.begins_with("@sound "):
				var cue := line.trim_prefix("@sound ").strip_edges()
				if cue in ["bus_memory", "skyline"]:
					continue
				T.ok(not foley.clips_for(cue).is_empty(), "%s: %s" % [file, cue])
	foley.free()


func test_continue_brings_back_the_rooms_music_after_fights_and_silences():
	var old_state := Game.state
	var old_busy := Game.busy
	var old_path := Game.save_path
	Game.save_path = "user://test_score_rooms.json"
	var tree := Engine.get_main_loop() as SceneTree
	var works := ["ada_key", "homecoming", "read_ada_note", "marsh_arrived", "gate_open", "intro_done"]
	for stop in [["inn", [], Score.TAPROOM], ["cannery", works, Score.CANNERY],
			["office", works + ["ring_won"], Score.OFFICE],
			["bedroom", ["ada_key", "homecoming"], Score.HOME],
			["cottage", ["ada_key", "homecoming"], Score.HOME], ["cottage", works, Score.ADA],
			["cottage", ["ada_key"], null]]:
		var state := _with(stop[1])
		state.map = stop[0]
		T.eq(SaveSystem.save(state, Game.save_path), OK)
		Game.busy = false
		T.ok(Game.continue_game())
		var room: Harbour = load(Game.map_path(Game.state.map)).instantiate()
		tree.root.add_child(room)
		var mix := room.get_node("HarbourSound") as HarbourSound
		var music := mix.score
		for i in 4:
			music._process(1.0)
		var msg: String = "%s %s" % [stop[0], stop[1]]
		if stop[2] == null:
			T.ok(not music.bed.playing, msg + ": Wick searches a quiet house")
			Game.state.set_flag("homecoming")
			room.dialogue.closed.emit("ada_homecoming")
			for i in 4:
				music._process(1.0)
			T.eq(music._current, Score.HOME, msg + ": then they are home")
			T.eq(Score.theme("cottage", Game.state), Score.HOME, msg + ": and still are on Continue")
		else:
			T.eq(music._current, stop[2], msg)
		T.ok(music.bed.playing and music.bed.stream.loop and music.bed.volume_linear > 0.25, msg)
		var piece := music._current
		music.in_battle = true
		music._process(1.0)
		T.ok(music.fight.playing and music.bed.volume_linear < 0.001, msg + ": a fight takes over")
		music.in_battle = false
		for i in 2:
			music._process(1.0)
		T.ok(music._current == piece and music.bed.volume_linear > 0.25 and not music.fight.playing, msg + ": and hands back")
		if stop[0] == "office":
			# The card can stay up for longer than the phrase that came with it.
			room.dialogue.ending.visible = true
			for i in 3:
				music._process(1.0)
			T.ok(not mix.piano.playing and music.bed.volume_linear < 0.001, "nothing creeps in under the last card")
			room.dialogue.ending.visible = false
			for i in 2:
				music._process(1.0)
			T.ok(music.bed.volume_linear > 0.25, "the office returns with control")
		room.free()
	for tail in ["", ".tmp"]:
		if FileAccess.file_exists(Game.save_path + tail):
			DirAccess.remove_absolute(Game.save_path + tail)
	Game.save_path = old_path
	Game.busy = old_busy
	Game.state = old_state


## A mixer with only the given flags, in the tree so its players can play.
func _mixer(flags := {}) -> HarbourSound:
	var sound := HarbourSound.new()
	for key in flags:
		sound.set(key, flags[key])
	(Engine.get_main_loop() as SceneTree).root.add_child(sound)
	sound.set_process(false)
	sound.dress_streams()
	return sound


func _tuned(place: String) -> HarbourSound:
	var sound := HarbourSound.new()
	load("res://world/places/%s.gd" % place).new(null).tune(sound)
	return sound


func test_laundry_row_rains_on_the_glass_once():
	var tuned := _tuned("laundry_row")
	T.ok(tuned.rain and tuned.indoors, "Laundry Row asks for rain")
	tuned.free()
	var sound := _mixer({"indoors": true, "rain": true})
	sound.dress_streams()
	T.eq(sound.air.stream.resource_name, "rain_window")
	T.ok(sound.air.stream.loop and sound.air.playing, "the rain loops")
	T.eq(sound.air.bus, &"Ambience")
	T.ok(not sound.water.playing, "no sea under a city window")
	var players := sound.get_children().filter(func(n): return n is AudioStreamPlayer and n.stream and n.stream.resource_name == "rain_window")
	T.eq(players.size(), 1, "a restarted night does not stack a second rain")
	sound.free()


func test_the_city_street_sounds_like_a_city():
	var sound := _mixer({"city_street": true})
	T.eq(sound.water.stream.resource_name, "city_street")
	T.ok(sound.water.stream.loop)
	T.ok(not sound.air.playing, "no wind or rain in the city")
	sound.free()


func test_the_quay_and_the_hill_have_wind_and_gulls():
	for place in ["quay", "churchyard"]:
		var tuned := _tuned(place)
		T.ok(tuned.windy and tuned.gulls, "%s is windy with gulls" % place)
		tuned.free()
	var sound := _mixer({"windy": true, "gulls": true})
	T.eq(sound.water.stream.resource_name, "quay", "the sea stays under the wind")
	T.eq(sound.air.stream.resource_name, "wind")
	T.ok(sound.air.playing)
	sound.free()


func test_air_draws_back_under_talk_and_stops_on_exit():
	var old_busy := Game.busy
	var sound := _mixer({"windy": true})
	Game.busy = false
	var open := sound.air_target()
	Game.busy = true
	T.ok(sound.air_target() <= open - 4.0, "the wind draws back while Rook talks")
	sound._exit_tree()
	T.ok(not sound.air.playing, "leaving the map stops the wind")
	Game.busy = old_busy
	sound.free()


func test_gulls_call_only_when_nobody_is_talking():
	var old_busy := Game.busy
	var sound := _mixer({"gulls": true})
	Game.busy = true
	sound.tick_gulls(60.0)
	T.ok(not sound.gull.playing, "no gull over a line")
	Game.busy = false
	sound.tick_gulls(60.0)
	T.ok(sound.gull.playing, "a gull once it's quiet")
	T.ok(sound.gull.volume_db <= -20.0, "and a distant one")
	Game.busy = old_busy
	sound.free()


func test_interview_room_clock_ticks_without_cottage_clock_flag():
	var old_state := Game.state
	var old_path := Game.save_path
	Game.save_path = "user://test_fire_clock.json"
	Game.new_game()
	Game.state.set_flag("fire_started")
	T.ok(not Game.state.has_flag("clock_wound"))
	var room: Harbour = load(Game.map_path("fire_room")).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(room)
	var sound := room.get_node("HarbourSound") as HarbourSound
	T.ok(sound.has_clock and sound.terrain == "fire_room")
	sound._process(0.1)
	T.ok(sound.clock.playing, "Interview room wall clock ticks even if Ada's clock was never wound")
	room.free()
	DirAccess.remove_absolute(Game.save_path)
	Game.save_path = old_path
	Game.state = old_state
