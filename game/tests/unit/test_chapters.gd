extends RefCounted
## Chapter select: when it opens, where each chapter starts and whose game
## it starts from.

const Chapters := preload("res://core/chapters.gd")
const NextStep := preload("res://core/next_step.gd")
const RecapNote := preload("res://ui/recap_note.gd")
const SLOTS: Array[String] = ["user://test_chapter_1.json", "user://test_chapter_2.json", "user://test_chapter_3.json"]


class Still extends "res://ui/title_screen.gd":
	func _depart(_map: String, _opening := false) -> void:
		_departing = true
		_menu.active = false


var tree := Engine.get_main_loop() as SceneTree
var old := [Game.save_path, Game.slots, Game.state]


func _start() -> void:
	Game.slots = SLOTS
	Game.save_path = SLOTS[0]
	_clean()


func _finish() -> void:
	_clean()
	Game.save_path = old[0]
	Game.slots = old[1]
	Game.state = old[2]
	Game.recap_due = false
	Game.busy = false


func _clean() -> void:
	Chapters.forget()
	for path in SLOTS:
		for tail in ["", SaveSystem.PREV]:
			if FileAccess.file_exists(path + tail):
				DirAccess.remove_absolute(path + tail)


func _state(flags := [], map := "harbour", level := 12) -> GameStateData:
	var s := GameStateData.new()
	s.party.append(Creature.create("wick", level))
	s.map = map
	for f in flags:
		s.set_flag(f)
	return s


func _title() -> Node:
	var t: Node = load("res://ui/title_screen.tscn").instantiate()
	t.set_script(Still)
	tree.root.add_child(t)
	return t


func _press(action: String) -> void:
	await tree.process_frame
	Input.action_press(action)
	await tree.process_frame
	Input.action_release(action)
	await tree.process_frame


func test_reached_follows_the_story():
	T.eq(Chapters.reached(_state(["prologue_pending"])), 0)
	T.eq(Chapters.reached(_state()), 1)
	T.eq(Chapters.reached(_state(["chapter1_complete"])), 2)
	T.eq(Chapters.reached(_state(["chapter1_complete", "chapter_two_done", "chapter_three_done"])), 4)
	T.eq(Chapters.reached(_state(["chapter_seven_done"])), 8)
	T.eq(Chapters.reached(_state(["chapter_eight_done"])), 9)
	T.eq(Chapters.TITLES.size(), Chapters.MARKS.size())


## Every chapter can be started without a game of the player's own.
func test_every_chapter_has_a_ready_made_start():
	_start()
	for n in range(1, Chapters.TITLES.size() + 1):
		var s: GameStateData = Chapters.start(n)
		T.ok(s != null, "chapter %d" % n)
		if s == null:
			continue
		T.eq(Chapters.reached(s), n, "it starts at the beginning of chapter %d" % n)
		T.ok(Game.has_map(s.map), s.map)
		T.ok(s.party.any(func(c): return c.species_id == "wick"))
		for c in s.party + s.resting:
			T.eq(c.hp, c.max_hp(), "chapter %d starts rested: %s" % [n, c.species_id])
		T.ok(s.log.is_empty(), "nobody has said anything yet")
		T.ok(not NextStep.of(s).is_empty(), "chapter %d says where to go" % n)
		T.ok(not RecapNote.words(s).is_empty(), "chapter %d has a note on loading" % n)
		T.eq(Chapters.kept(n), "", "ready-made")
	_finish()


func test_a_new_chapter_is_kept_once_as_it_began():
	_start()
	Game.new_game()
	Game.state.set_flag("prologue_pending")
	Game.save_now()
	T.eq(Chapters.kept(1), "", "the prologue isn't a chapter start")
	Game.state.set_flag("prologue_pending", false)
	Game.save_now()
	T.ok(Chapters.kept(1) != "")
	Game.state.set_flag("chapter1_complete")
	Game.state.map = "office"
	Game.save_now()
	Game.state.map = "marsh"
	Game.save_now()
	T.eq(Chapters.start(2).map, "office", "where the chapter began, not the latest save")
	T.eq(Chapters.kept(3), "")
	# Loading a save partway through a chapter isn't reaching it.
	SaveSystem.save(_state(["chapter1_complete", "chapter_two_done"]), SLOTS[1])
	Game.save_path = SLOTS[1]
	T.ok(Game.continue_game())
	Game.save_now()
	T.eq(Chapters.kept(3), "")
	Game.state.set_flag("chapter_three_done")
	Game.save_now()
	T.ok(Chapters.kept(4) != "")
	_finish()


func test_recordings_and_rehearsals_keep_nothing():
	_start()
	Game.save_path = "user://test_chapter_dev.json"
	Game.new_game()
	Game.save_now()
	T.eq(Chapters.kept(1), "")
	for tail in ["", SaveSystem.PREV]:
		DirAccess.remove_absolute(Game.save_path + tail)
	_finish()


func test_a_damaged_copy_gives_the_ready_made_start():
	_start()
	Chapters.keep(3, _state(["chapter1_complete", "chapter_two_done"], "marsh_road", 33))
	T.eq(Chapters.start(3).party[0].level, 33)
	var f := FileAccess.open(Chapters.path_for(3), FileAccess.WRITE)
	f.store_string("{broken")
	f.close()
	T.eq(Chapters.kept(3), "")
	T.ok(Chapters.start(3) != null and Chapters.start(3).party[0].level != 33)
	_finish()


func test_hidden_until_the_story_is_finished_then_stays():
	_start()
	SaveSystem.save(_state(["chapter_eight_done"]), SLOTS[0])
	var t := _title()
	T.ok(not "Chapters" in t._menu.items, "no spoilers before the end")
	t.free()
	SaveSystem.save(_state(["chapter_eight_done", "home_done"]), SLOTS[0])
	t = _title()
	T.ok("Chapters" in t._menu.items)
	await tree.process_frame
	T.ok(t._menu.get_global_rect().end.y <= t._keys.position.y, str(t._menu.get_global_rect()))
	T.ok(t._menu.position.y >= t._prompt.position.y + t._prompt.get_minimum_size().y, "clear of the hint")
	t.free()
	SaveSystem.save(_state(), SLOTS[0])
	t = _title()
	T.ok("Chapters" in t._menu.items, "replacing the finished game doesn't take it away")
	t.free()
	_finish()


func test_picking_a_chapter_and_a_slot():
	_start()
	SaveSystem.save(_state(["chapter_eight_done", "home_done"]), SLOTS[0])
	Chapters.keep(7, _state(["chapter_five_done", "chapter_six_done"], "cannery", 31))
	var before := FileAccess.get_file_as_string(SLOTS[0])
	var t := _title()
	t.choose("Chapters")
	T.eq(t._menu.items.size(), Chapters.TITLES.size())
	T.ok("ready-made" in t._prompt.text, t._prompt.text)
	await tree.process_frame
	await tree.process_frame
	T.ok(t._menu.get_global_rect().end.y <= t._keys.position.y, str(t._menu.get_global_rect()))
	T.ok(t._menu.position.y >= t._prompt.position.y + t._prompt.get_minimum_size().y)
	for row: Label in t._menu.get_children():
		var title: Label = row.get_children().filter(func(c): return c is Label)[0]
		T.eq(title.size.y, row.size.y, "level with its number")
	for i in 6:
		await _press("move_down")
	T.eq(t.selected_item(), "The Cost of Truth")
	T.ok("your own game" in t._prompt.text, t._prompt.text)
	T.ok(t._prompt.get_minimum_size().x <= t._prompt.size.x)
	await _press("confirm")
	T.eq(t.selected_item(), "Slot 2", "a free slot first")
	await _press("cancel")
	T.eq(t.selected_item(), "The Cost of Truth", "back to the chapters")
	await _press("confirm")
	t.choose("Slot 1")
	T.ok(t.confirming() and not t._departing, "asks before replacing a game")
	await _press("cancel")
	T.eq(t.selected_item(), "Slot 1")
	T.eq(FileAccess.get_file_as_string(SLOTS[0]), before)
	t.choose("Slot 2")
	T.ok(t._departing)
	T.eq(Game.save_path, SLOTS[1])
	T.eq(Game.state.map, "cannery")
	T.eq(Game.state.party[0].level, 31)
	T.ok(Game.recap_due, "the note says where to go")
	T.eq(FileAccess.get_file_as_string(SLOTS[0]), before, "the other game is untouched")
	T.ok(SaveSystem.load_state(SLOTS[1]) != null, "saved straight away")
	t.free()
	_finish()


func test_replacing_a_game_with_a_chapter():
	_start()
	for slot in SLOTS:
		SaveSystem.save(_state(["chapter_eight_done", "home_done"]), slot)
	var t := _title()
	t.choose("Chapters")
	t.choose("The Missing")
	t.choose("Slot 3")
	T.ok(t.confirming())
	t.choose("Yes")
	T.ok(t._departing)
	T.eq(Game.save_path, SLOTS[2])
	T.eq(Chapters.reached(Game.state), 3)
	T.eq(Chapters.reached(SaveSystem.load_state(SLOTS[0])), 9)
	t.free()
	_finish()


func test_your_own_copy_keeps_its_wounds():
	_start()
	var mine := _state(["chapter1_complete"])
	mine.party[0].hp = 3
	Chapters.keep(2, mine)
	T.eq(Chapters.start(2).party[0].hp, 3)
	_finish()


func test_title_prompts_grow_with_tv_mode():
	_start()
	var tv: bool = Game.options.tv_mode
	Game.options.tv_mode = false
	var t := _title()
	await tree.process_frame
	var menu := PauseMenu.new()
	tree.root.add_child(menu)
	var other := Label.new()
	other.size = Vector2(600, 30)
	tree.root.add_child(other)
	Controls.prompt(other, "{confirm}   Select        {cancel}   Back")
	var size := func(): return other.get_node("Keys").get_child(0).get_theme_font_size("font_size")
	var small: int = size.call()
	menu._opt_index = menu.SETTINGS.find("tv_mode")
	menu._change_option(1)
	T.ok(Game.options.tv_mode)
	T.ok(size.call() > small, "every prompt on screen, not only the menu's own")
	other.free()
	menu.free()
	t.free()
	Game.options.tv_mode = tv
	_finish()
