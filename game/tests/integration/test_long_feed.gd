extends RefCounted
## The five o'clock feed at the start of the default opening, and
## quitting in it or in the ticket hunt after it.

const OPENING := preload("res://tests/integration/test_opening_saves.gd")
const SAVE := "user://test_long_feed.json"
const YOUNG := "res://art/world/chars/young_rook"
const BASE := ["funeral_pending", "long_opening", "prologue_pending"]

var tree := Engine.get_main_loop() as SceneTree
var old_state := Game.state
var old_path := Game.save_path
var old_busy := Game.busy
var old_story := Game.story


func _clear_slot() -> void:
	for tail in ["", ".tmp", ".finished", ".finished.tmp"]:
		if FileAccess.file_exists(SAVE + tail):
			DirAccess.remove_absolute(SAVE + tail)


func _begin() -> void:
	# An interrupted run can leave New Game waiting on a replacement prompt.
	_clear_slot()
	Game.save_path = SAVE
	Game.busy = false
	Game.new_game()


func _end() -> void:
	LongOpening.installed = true
	for node in tree.root.get_children():
		if node is MapPassage:
			node.free()
	if tree.current_scene:
		tree.current_scene.free()
	_clear_slot()
	Game.state = old_state
	Game.save_path = old_path
	Game.busy = old_busy
	Game.story = old_story


## Start the game again and choose something on the real title.
func _title(item: String) -> Harbour:
	for node in tree.root.get_children():
		if node is MapPassage:
			node.free()
	Game.busy = false
	Game.state = GameStateData.new()
	T.eq(tree.change_scene_to_file("res://ui/title_screen.tscn"), OK)
	await tree.scene_changed
	tree.current_scene.choose(item)
	await tree.scene_changed
	await tree.process_frame
	return tree.current_scene as Harbour


func _continue() -> Harbour:
	return await _title("Continue")


func _first_words(h: Harbour) -> String:
	for i in 300:
		if h.dialogue.is_open():
			return h.dialogue._plain
		await tree.process_frame
	return ""


func _settled(old_id: int) -> Harbour:
	for i in 900:
		var h := tree.current_scene as Harbour
		if h and h.get_instance_id() != old_id and not tree.root.has_node("MapPassage"):
			return h
		await tree.process_frame
	T.ok(false, "the next place never opened")
	return tree.current_scene as Harbour


## Plays the feed until `until` has been said, or right through.
func _play(h: Harbour, until := "") -> Array:
	var feed := h.get_node("Feed")
	feed.auto = true
	feed.fast = true
	var heard := []
	h.dialogue.closed.connect(func(label):
		heard.append(label)
		if label == "d1_quay_map":
			var staff: Node3D = feed.memories.stage.get_node("World/Staff")
			T.ok(h.rook.position.distance_to(staff.global_position) < 2.5, "Grace's map starts at the marsh gauge")
			T.eq(h.get_node("HarbourSound").water.stream.resource_name, "marsh")
		elif label == "d1_dusk":
			T.eq(h.get_node("HarbourSound").water.stream.resource_name, "quay")
	)
	for i in 9000:
		if not is_instance_valid(h) or tree.current_scene != h or (until != "" and until in heard):
			return heard
		await tree.process_frame
	T.ok(false, "the feed never ended, after %s" % [heard])
	return heard


func _read(h: Harbour) -> void:
	for i in 80:
		if not h.dialogue.is_open():
			return
		if h.dialogue.choice_pending():
			h.dialogue.choose(0)
		else:
			h.dialogue.advance()
	T.ok(false, "an unclosed conversation")


func _saved_flags() -> Array:
	var flags := SaveSystem.load_state(SAVE).flags.keys()
	flags.sort()
	return flags


func _sorted(flags: Array) -> Array:
	flags.sort()
	return flags


func _check_feed(h: Harbour, msg: String) -> void:
	T.eq(h.map_id, "cottage", msg)
	T.ok(h.has_node("Feed") and h.has_node("Prologue"), msg)
	T.eq(await _first_words(h), "Greyhallow. Rook is six. It's been a year since they came to live with Aunt Ada.", msg)
	var rain: AudioStreamPlayer = h.get_node("Feed").memories.rain
	T.ok(rain.playing and rain.stream.loop and rain.stream != HarbourSound.RAIN, msg + ": storm rain loops privately")
	T.ok(h.get_node("HarbourSound").score.bed.playing, msg + ": music under the storm")
	T.ok(h.rook.position.distance_to(Vector3(3.2, 0, 1.6)) < 0.05, msg + ": on the mark")
	T.eq([h.rook.frames_dir, h.wick.visible], ["res://art/world/chars/child_rook", false], msg)
	T.eq(h.dialogue._find_portrait("young_rook", "neutral"), "res://art/busts/child_rook_neutral.png")
	T.ok(h.get_node("World/Boots").visible, msg + ": Ada's boots are by the door")
	T.ok(not MapPassage.available("morning_bus") and h.triggers().is_empty(), msg + ": no leaving yet")
	T.eq(_saved_flags(), BASE, msg)
	T.ok(not h.case_ui.open(), msg)


func _check_hunt(h: Harbour, msg: String) -> void:
	T.eq(h.map_id, "cottage", msg)
	T.ok(not h.has_node("Feed") and h.has_node("Prologue"), msg)
	T.eq([h.rook.frames_dir, h.wick.visible], [YOUNG, false], msg)
	T.ok(not h.get_node("World/Boots").visible, msg + ": Rook is wearing them")
	T.ok(h.has_node("Case"), msg + ": the suitcase is where it was")
	T.ok(h.triggers().any(func(t): return t.dlg_label == "morning_ada_tea"), msg)
	for flag: String in Game.state.flags:
		T.ok(not flag.begins_with("d_"), "%s: left %s behind" % [msg, flag])


## The whole rehearsal script can be active in the kitchen without a line of
## the feed or the hunt going missing or pointing nowhere.
func test_the_whole_rehearsal_script_fits_round_the_feed_and_the_hunt():
	_begin()
	var h := await _title("New Game")
	var words: Dictionary = DlgParser.parse(FileAccess.get_file_as_string(LongOpening.WORDS)).nodes
	T.ok(not is_same(Game.story, old_story))
	for label: String in words:
		if label.begins_with("d1_") or label in ["before_we_left", "morning_ada_cups"]:
			T.eq(Game.story.get(label), words[label], label)
	Game.story.merge(words, true)
	var id := h.get_instance_id()
	await _play(h)
	h = await _settled(id)
	T.eq(await _first_words(h), "Eight o'clock. Rook's bus to the city leaves in half an hour.")
	_read(h)
	for spot in h.triggers():
		if MapPassage.DOORS.has(spot.dlg_label):
			continue
		h.dialogue_requested.emit(spot.dlg_label)
		T.ok(h.dialogue.is_open(), spot.dlg_label)
		if spot.dlg_label == "morning_ada_cups":
			T.eq(h.dialogue._plain, "This morning's bottles, upside down to dry. One has teeth marks.")
		_read(h)
	T.ok(Game.state.has_flag("packed_ticket") and MapPassage.available("morning_bus"))
	T.eq(h.triggers().filter(func(t): return t.dlg_label.begins_with("morning_")).size(), h.triggers().size())
	_end()


func test_new_game_plays_the_feed_then_the_ticket_hunt():
	_begin()
	var h := await _title("New Game")
	await _check_feed(h, "new game")
	var id := h.get_instance_id()
	var heard := await _play(h)
	T.eq(heard.slice(0, 13), ["d1_storm", "d1_string", "d1_summer", "d1_bryony", "d1_kit", "d1_home", "d1_supper", "d1_search", "d1_names", "d1_quay_map", "d1_dusk", "d1_posters", "d1_evening"])
	T.eq(heard.slice(12, 22), ["d1_evening", "d1_chair", "d1_basket", "d1_coat", "d1_lease", "d1_packing", "d1_tea", "d1_start", "d1_bottles", "d1_count"])
	T.eq(heard.slice(-2), ["d1_asleep", "d1_boots"])
	h = await _settled(id)
	T.eq(_saved_flags(), _sorted(BASE + ["fed_litter"]))
	_check_hunt(h, "after the feed")
	T.eq(await _first_words(h), "Eight o'clock. Rook's bus to the city leaves in half an hour.")
	T.ok(h.rook.position.distance_to(Vector3(0, 0, 0.25)) < 0.05, "Prologue's own opening mark")
	T.ok(Game.state.party.size() == 1 and Game.state.case_file.clues.is_empty())
	_end()


func test_quitting_in_the_feed_starts_it_again():
	for until in ["", "d1_bryony", "d1_names", "d1_lease", "d1_tea", "d1_start", "d1_bottles", "d1_count", "d1_table", "d1_asleep"]:
		var msg: String = "quit after " + until
		_begin()
		var h := await _title("New Game")
		if until != "":
			await _play(h, until)
			# Its own save comes a moment after the last line.
			for i in 3:
				await tree.process_frame
		h = await _continue()
		for flag: String in Game.state.flags:
			T.ok(not flag.begins_with("d_"), "%s: kept %s" % [msg, flag])
		var restart := "d1_evening"
		match until:
			"": restart = "d1_storm"
			"d1_bryony": restart = "d1_summer"
			"d1_names": restart = "d1_search"
		await _first_words(h)
		T.eq(h.dialogue._label, restart, msg)
		T.ok(h.has_node("Feed"), msg)
		if restart in ["d1_summer", "d1_search"]:
			var rain: AudioStreamPlayer = h.get_node("Feed").memories.rain
			T.eq(rain.playing, restart == "d1_search", msg + ": weather on Continue")
		if restart == "d1_summer":
			T.eq(h.rook.frames_dir, YOUNG)
			for mood in ["neutral", "guarded", "worried", "delighted", "sheepish"]:
				T.eq(h.dialogue._find_portrait("kit", mood), "res://art/busts/young_kit_%s.png" % mood)
		elif restart == "d1_search":
			T.ok(h.dialogue.portrait_cast.is_empty())
		# And it can still be finished.
		var id := h.get_instance_id()
		await _play(h)
		h = await _settled(id)
		_check_hunt(h, msg)
		_end()


func test_quitting_in_the_ticket_hunt_never_goes_back_to_the_feed():
	for stage in ["first line", "searching", "both tickets"]:
		_begin()
		var h := await _title("New Game")
		var id := h.get_instance_id()
		await _play(h)
		h = await _settled(id)
		if stage != "first line":
			await _first_words(h)
			_read(h)
		if stage == "both tickets":
			h.dialogue_requested.emit("morning_ada_tea")
			_read(h)
		await tree.process_frame
		h = await _continue()
		_check_hunt(h, stage)
		if stage == "first line":
			T.eq(await _first_words(h), "Eight o'clock. Rook's bus to the city leaves in half an hour.")
		else:
			T.ok(not h.dialogue.is_open() and not Game.busy, stage + ": Rook can walk")
		T.eq(MapPassage.available("morning_bus"), stage == "both tickets", stage)
		_end()


## Longer saves from before the feed existed are already looking for tickets.
func test_a_longer_save_without_a_feed_is_not_sent_back_to_one():
	for began in [["morning_began"], ["morning_began", "packed_ticket"]]:
		_begin()
		var state := GameStateData.new()
		state.party.append(Creature.create("wick", 12))
		state.map = "cottage"
		state.position = Vector3(-1.95, 0, -1.6)
		for flag in BASE + began:
			state.set_flag(flag)
		T.eq(SaveSystem.save(state, SAVE), OK)
		var h := await _continue()
		T.ok(not h.has_node("Feed") and not h.has_node("Case") and not Game.busy)
		T.ok(h.rook.position.distance_to(Vector3(-1.95, 0, -1.6)) < 0.1)
		_end()


func test_legacy_saves_and_incomplete_builds_have_no_feed():
	_begin()
	LongOpening.installed = false
	var h := await _title("New Game")
	T.ok(not h.has_node("Feed") and not h.has_node("Case") and h.get_node("World/Boots").visible)
	T.eq(h.dialogue._plain, "Greyhallow, nine years ago. The morning Rook left for the city.")
	T.eq(_saved_flags(), ["funeral_pending", "prologue_pending"])
	T.ok(is_same(Game.story, old_story))
	_end()
	for stage in ["first line", "looking for the ticket", "both tickets"]:
		_begin()
		var f := FileAccess.open(SAVE, FileAccess.WRITE)
		f.store_string(OPENING.OPENING[stage] % OPENING.REST)
		f.close()
		h = await _title("Continue")
		T.ok(not h.has_node("Feed") and not h.has_node("Case"), stage)
		T.ok(is_same(Game.story, old_story), stage)
		_end()
	# A longer save without the city maps gets the short morning.
	_begin()
	h = await _title("New Game")
	LongOpening.installed = false
	Game.story = old_story
	h = await _continue()
	T.ok(not h.has_node("Feed"))
	T.eq(h.dialogue._plain, "Greyhallow, nine years ago. The morning Rook left for the city.")
	_end()


func test_quitting_as_the_boots_go_on_keeps_the_feed_finished():
	_begin()
	var h := await _title("New Game")
	await _play(h, "d1_boots")
	await tree.process_frame
	T.eq(_saved_flags(), _sorted(BASE + ["fed_litter"]))
	h = await _continue()
	_check_hunt(h, "before the fade")
	T.eq(await _first_words(h), "Eight o'clock. Rook's bus to the city leaves in half an hour.")
	T.ok(h.rook.position.distance_to(Vector3(0, 0, 0.25)) < 0.05)
	_end()
