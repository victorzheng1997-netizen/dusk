extends RefCounted
## Continue puts Rook back where the save left them, or at the spawn when
## that place is no longer somewhere they could stand.

const HARBOUR := "res://maps/harbour.tscn"
const SAVE := "user://test_continue.json"
const V1 := '{"version":1,"flags":["intro_done","lad_gone"],"party":[{"species_id":"wick","level":12}],"case_file":{"clues":["keepers_lamp"],"deductions":[]},"map":"harbour","cell":[43,7],"facing":[0,-1]}'

var _old_save := Game.save_path
var _old_state := Game.state


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _ticks(n: int) -> void:
	for i in n:
		await _tree().physics_frame


func _begin(flags := ["intro_done"]) -> void:
	Game.save_path = SAVE
	Game.new_game()
	Game.busy = false
	for f in flags:
		Game.state.set_flag(f)


func _load_map() -> Harbour:
	var h: Harbour = load(HARBOUR).instantiate()
	_tree().root.add_child(h)
	return h


## Quit and Continue: a fresh state from disk and a fresh map.
func _reload(h: Harbour) -> Harbour:
	h.free()
	Game.busy = false
	Game.state = GameStateData.new()
	T.ok(Game.continue_game(), "save loads")
	return _load_map()


func _done(h: Harbour) -> void:
	if h:
		h.free()
	Game.busy = false
	Game.state = _old_state
	Game.save_path = _old_save
	for tail in ["", ".tmp", ".v1", SaveSystem.PREV]:
		if FileAccess.file_exists(SAVE + tail):
			DirAccess.remove_absolute(SAVE + tail)


func _stand(h: Harbour, at: Vector3, look: Vector3) -> void:
	h.rook.global_position = at
	h.rook.velocity = Vector3.ZERO
	h.rook.reset_physics_interpolation()
	await _ticks(20)
	h.rook.face_toward(h.rook.global_position + look)


func _near(a: Vector3, b: Vector3, msg: String, tolerance := 0.06) -> void:
	T.ok(a.distance_to(b) <= tolerance, "%s: %s vs %s" % [msg, a, b])


func test_continue_restores_every_kind_of_ground():
	var spots := {
		"quay": Vector3(-11, 0.05, 1.2), "pier end": Vector3(3.5, 0.05, 13.2),
		"stairs": Vector3(0.5, 1.2, -7.3), "hilltop": Vector3(-12, 4.05, -18.5),
		"by Tobias": Vector3(6.2, 0.05, 1.0), "quay edge": Vector3(-20, 0.05, 2.25),
		"cottage door": Vector3(8.5, 0.05, -4.1), "terrace lip": Vector3(-8, 2.05, -9.05),
	}
	_begin()
	var h := _load_map()
	for spot in spots:
		await _stand(h, spots[spot], Vector3(1, 0, -1))
		var at := h.rook.global_position
		T.eq(Game.save_now(), OK)
		h = _reload(h)
		_near(h.rook.global_position, at, spot)
		T.ok(h.rook.facing_vec.is_equal_approx(Vector2(1, -1).normalized()), "%s facing %s" % [spot, h.rook.facing_vec])
		T.ok(h.wick.global_position.distance_to(at) < 1.5, "%s: Wick at %s" % [spot, h.wick.global_position])
		var rig: CameraRig = h.get_node("CameraRig")
		_near(rig.global_position, rig._goal(), "%s: camera already framed" % spot)
		await _ticks(40)
		_near(h.rook.global_position, at, "%s after settling" % spot)
		T.ok(absf(h.wick.global_position.y - h.rook.global_position.y) < 1.0, "%s: Wick on the same level" % spot)
	_done(h)


func test_continue_keeps_party_clues_and_the_open_gate():
	_begin(["intro_done", "met_keeper", "lad_quay_won", "lad_gone", "gull_befriended", "quay_steps_searched"])
	Game.state.party.append(Creature.create("gull", 10))
	Game.state.party[0].hp = 9
	for c in ["keepers_lamp", "new_boards", "sawn_planks"]:
		Game.state.case_file.add_clue(c)
	var h := _load_map()
	# The middle of the gate the lad used to fill.
	await _stand(h, Vector3(17, 0.05, 1.7), Vector3.RIGHT)
	var at := h.rook.global_position
	Game.save_now()
	h = _reload(h)
	_near(h.rook.global_position, at, "in the open gate")
	T.eq(Game.state.party.size(), 2)
	T.eq(Game.state.party[0].hp, 9)
	T.eq(Game.state.party[1].species_id, "gull")
	T.eq(Game.state.case_file.clues, ["keepers_lamp", "new_boards", "sawn_planks"])
	T.ok(not h.find_npc("lad").visible and not h.find_npc("gull").visible)
	T.ok(h.get_node("World/Landing/PlankEnds").visible)
	T.ok(not h.dialogue.is_open(), "no intro, no repeat scene")
	_done(h)


func test_impossible_places_fall_back_to_the_spawn():
	for at in [Vector3(0, 0, 30), Vector3(30, 0, 0), Vector3(-9, 0, -6), Vector3(17, 0, -2),
			Vector3(0, -40, 1), Vector3(0, 900, 1), Vector3(-9, 6.05, -6), Vector3(7.2, 0, 1.0)]:
		_begin()
		Game.state.position = at
		Game.state.facing = Vector2.LEFT
		var h := _load_map()
		_near(h.rook.global_position, HarbourLayout.SPAWN, "from %s" % at, 0.01)
		T.eq(h.rook.facing, "down", "spawn keeps its own facing")
		_near(Game.state.position, HarbourLayout.SPAWN, "the next save is good again", 0.01)
		_done(h)


func test_saved_mid_fall_lands_below():
	_begin()
	Game.state.position = Vector3(-8, 1.3, -8.5)
	var h := _load_map()
	T.ok(h.rook.global_position.y < 0.1, "on the lawn: %s" % h.rook.global_position)
	_done(h)


func test_wick_never_lands_in_a_wall_or_the_water():
	_begin()
	for at in [Vector3(-23.6, 0, 0), Vector3(3.35, -0.05, 10), Vector3(4.6, -0.05, 13.6), Vector3(16.05, 0, -2)]:
		Game.state.position = at
		var h := _load_map()
		_near(h.rook.global_position, at, "Rook")
		var w := h.wick.global_position
		T.ok(h.wick.footing(w).distance_to(w) < 0.06, "Wick stands at %s" % w)
		T.ok(w.x > -24.0 and w.x < 16.4, "this side of the wall: %s" % w)
		h.free()
	_done(null)


func test_v1_save_continues_from_the_spawn():
	Game.save_path = SAVE
	Game.busy = false
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(V1)
	f.close()
	T.ok(Game.continue_game())
	var h := _load_map()
	_near(h.rook.global_position, HarbourLayout.SPAWN, "v1", 0.01)
	T.ok(not h.dialogue.is_open() and not h.find_npc("lad").visible, "story kept")
	T.eq(FileAccess.get_file_as_string(SAVE + ".v1"), V1, "the entry autosave kept the v1 file")
	_done(h)


func test_save_from_the_pause_menu_records_rook():
	_begin()
	var h := _load_map()
	await _stand(h, Vector3(-5, 0.05, 0.5), Vector3.LEFT)
	T.ok(h.pause_menu.open())
	h.pause_menu._on_chosen("Save")
	h.pause_menu.close()
	var saved := SaveSystem.load_state(SAVE)
	_near(saved.position, h.rook.global_position, "pause save")
	T.eq(saved.facing, Vector2.LEFT)
	_done(h)


## Quitting between Gull joining and the search must not strand the scene:
## Rook reloads already standing on the landing.
func test_continue_on_the_landing_resumes_the_search():
	_begin(["intro_done", "lad_gone", "gull_befriended"])
	Game.state.position = HarbourLayout.LANDING
	var h := _load_map()
	for i in 10:
		await _tree().physics_frame
		if h.dialogue.is_open():
			break
	T.ok(h.dialogue.is_open(), "Gull searches the steps")
	T.eq(h.dialogue._label, "quay_steps")
	_done(h)


func test_dev_position_beats_the_saved_one():
	_begin()
	Game.state.position = Vector3(-11, 0, 1)
	var h: Harbour = load(HARBOUR).instantiate()
	h.dev_args = PackedStringArray(["--dev-pos=4,8"])
	_tree().root.add_child(h)
	T.ok(absf(h.rook.global_position.x - 4) < 0.01 and absf(h.rook.global_position.z - 8) < 0.01)
	_done(h)


## The real menu and scene change, not just the pieces.
func test_title_continue_opens_the_harbour_at_the_save():
	_begin()
	Game.state.position = Vector3(-11, 0, 1)
	Game.state.facing = Vector2.LEFT
	Game.save_now()
	Game.new_game()
	var title: Node = load("res://ui/title_screen.tscn").instantiate()
	_tree().root.add_child(title)
	T.eq(title.selected_item(), "Continue")
	title.choose("Continue")
	for i in 10:
		await _tree().process_frame
		if _tree().current_scene is Harbour:
			break
	title.free()
	var h := _tree().current_scene as Harbour
	T.ok(h != null, "harbour opened")
	if h:
		_near(h.rook.global_position, Vector3(-11, 0, 1), "title Continue")
		T.eq(h.rook.facing, "left")
	_done(h)


func test_title_stays_usable_when_the_save_vanishes():
	_begin()
	Game.save_now()
	var title: Node = load("res://ui/title_screen.tscn").instantiate()
	_tree().root.add_child(title)
	DirAccess.remove_absolute(SAVE)
	title.choose("Continue")
	T.ok(not title.continue_enabled(), "Continue greys out")
	T.eq(title.selected_item(), "New Game")
	title.free()
	_done(null)


func test_pause_save_failure_reads_plainly():
	_begin()
	var h := _load_map()
	Game.save_path = "user://no_such_folder/test_continue.json"
	T.ok(h.pause_menu.open())
	h.pause_menu._on_chosen("Save")
	T.eq(h.pause_menu._detail.text, Game.SAVE_FAILED)
	h.pause_menu.close()
	Game.save_path = SAVE
	Game.take_notice()
	_done(h)


## A notice waiting when the map opens, or posted while it's open, shows once.
func test_the_map_shows_notices_as_a_toast():
	_begin()
	Game.post_notice(Game.RECOVERED)
	var h := _load_map()
	T.ok(h.dialogue._toast.visible and h.dialogue._toast.text.contains("damaged"), "shown on arrival")
	T.eq(Game.take_notice(), "", "and taken")
	Game.post_notice(Game.SAVE_FAILED)
	T.ok(h.dialogue._toast.text.contains("disk"), "shown while playing")
	T.eq(Game.take_notice(), "")
	_done(h)

func test_quitting_from_the_pause_menu_asks_then_saves():
	_begin()
	var h := _load_map()
	var p := h.pause_menu
	# Watch for the signal without closing the test run.
	p.quitting.disconnect(h._quit)
	var left := [0]
	p.quitting.connect(func(): left[0] += 1)
	T.ok(p.open())
	p._on_chosen("Quit game")
	T.eq(p._menu.selected(), "Keep playing", "a stray press never quits")
	p._on_chosen("Keep playing")
	T.eq(p._menu.selected(), "Quit game")
	T.ok(p.is_open() and left[0] == 0)
	p._on_chosen("Quit game")
	DirAccess.remove_absolute(SAVE)
	p._on_chosen("Save and quit")
	T.ok(FileAccess.file_exists(SAVE), "saved on the way out")
	T.eq(left[0], 1)
	p.close()
	# A full disk mustn't trap anyone, or lose their progress without a word.
	Game.save_path = "user://no_such_folder/test_continue.json"
	T.ok(p.open())
	p._on_chosen("Quit game")
	p._on_chosen("Save and quit")
	T.eq(left[0], 1)
	T.eq(p._menu.items, ["Keep playing", "Quit anyway"] as Array[String])
	T.eq(p._preview.get_child(0).text, "Quit the game?")
	p._menu.move(1)
	T.eq(p._preview.get_child(-1).text, Game.SAVE_FAILED)
	p._on_chosen("Quit anyway")
	T.eq(left[0], 2)
	p.close()
	Game.save_path = SAVE
	Game.take_notice()
	_done(h)


func test_running_is_mentioned_once_to_someone_walking_a_while():
	_begin()
	var h := _load_map()
	h.dialogue.dismiss_toast()
	var walk := func(seconds: float, running := false):
		h.rook.velocity = Vector3(h.rook.walk_speed, 0, 0)
		h.rook.running = running
		h._teach_running(seconds)
	walk.call(1.5)
	h.rook.velocity = Vector3.ZERO
	h._teach_running(0.1)
	walk.call(1.5)
	T.ok(not h.dialogue.toast_visible(), "stopping starts the count again")
	walk.call(1.0)
	T.eq(h.dialogue._toast.text, "Hold Shift to run")
	h.dialogue.dismiss_toast()
	walk.call(5.0)
	T.ok(not h.dialogue.toast_visible(), "only once")
	Game.state.set_flag("run_hint_seen", false)
	walk.call(0.1, true)
	walk.call(5.0)
	T.ok(not h.dialogue.toast_visible(), "not to someone who already runs")
	_done(h)


func test_a_loaded_game_says_where_things_stand_once():
	_begin(["intro_done", "service_done", "farewell"])
	var h := _load_map()
	var notes := func(room): return room.get_children().filter(func(c): return c is Harbour.RecapNote).size()
	T.eq(notes.call(h), 0, "not on walking in")
	Game.save_now()
	h = _reload(h)
	T.eq(notes.call(h), 1)
	T.ok(not Game.busy, "Rook can walk on")
	T.ok(not Game.recap_due)
	_done(h)
	_begin(["funeral_pending"])
	Game.save_now()
	Game.continue_game()
	h = _load_map()
	T.eq(notes.call(h), 0, "a scene that starts by itself comes first")
	_done(h)
