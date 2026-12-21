extends RefCounted
## Three saves side by side, and the title menus that pick between them.

const SLOTS: Array[String] = ["user://test_slot_1.json", "user://test_slot_2.json", "user://test_slot_3.json"]


## The title, without the walk into the game.
class Still extends "res://ui/title_screen.gd":
	func _depart(_map: String, _opening := false) -> void:
		_departing = true
		_menu.active = false


var tree := Engine.get_main_loop() as SceneTree
var old := [Game.save_path, Game.slots, Game.state]


func _start() -> void:
	_clean()
	Game.slots = SLOTS
	Game.save_path = SLOTS[0]


func _finish() -> void:
	_clean()
	Game.save_path = old[0]
	Game.slots = old[1]
	Game.state = old[2]
	Game.busy = false


func _clean() -> void:
	for path in SLOTS:
		for tail in ["", ".tmp", ".finished", ".v1", ".v%d" % (GameStateData.SAVE_VERSION + 1), ".unreadable", SaveSystem.PREV]:
			if FileAccess.file_exists(path + tail):
				DirAccess.remove_absolute(path + tail)


## A save in a slot, last played `age` seconds ago.
func _write(slot: int, map := "harbour", flags := [], age := 0) -> void:
	var s := GameStateData.new()
	s.party.append(Creature.create("wick", 12))
	s.map = map
	for f in flags:
		s.set_flag(f)
	T.eq(SaveSystem.save(s, SLOTS[slot]), OK)
	if age:
		var stamp := Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_system()) - age)
		T.eq(OS.execute("touch", ["-d", stamp + "Z", ProjectSettings.globalize_path(SLOTS[slot])]), 0)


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


func test_the_first_slot_is_the_save_everyone_already_has():
	var game = load("res://autoload/game.gd").new()
	T.eq(game.slots.size(), 3)
	T.eq(game.slots[0], "user://save.json")
	T.eq(game.save_path, "user://save.json")
	game.free()


func test_latest_is_the_one_played_last():
	_start()
	T.eq(SaveSlots.latest(), "")
	_write(0, "harbour", [], 600)
	_write(2, "marsh", [], 60)
	_write(1, "inn", [], 6000)
	T.eq(SaveSlots.latest(), SLOTS[2])
	# A damaged file is never the one to continue.
	var f := FileAccess.open(SLOTS[1], FileAccess.WRITE)
	f.store_string("{broken")
	f.close()
	T.eq(SaveSlots.latest(), SLOTS[2])
	_finish()


func test_a_save_outside_the_slots_stays_on_its_own():
	_start()
	_write(0)
	Game.save_path = "user://test_lone_save.json"
	T.eq(SaveSlots.paths(), ["user://test_lone_save.json"] as Array[String])
	T.eq(SaveSlots.latest(), "")
	_finish()


func test_describes_where_each_one_is_up_to():
	_start()
	_write(0, "laundry_row", ["prologue_pending"])
	_write(1, "marsh")
	T.eq(SaveSlots.describe(SLOTS[0]).place, "Laundry Row")
	T.eq(SaveSlots.describe(SLOTS[0]).part, "Prologue")
	T.eq(SaveSlots.describe(SLOTS[1]).part, "Chapter 1")
	T.ok(SaveSlots.describe(SLOTS[1]).when != "")
	_write(1, "office", ["chapter1_complete"])
	T.eq(SaveSlots.describe(SLOTS[1]).part, "Chapter 1 finished")
	# Chapter 2 starts when Harrow signs the request, on any of its maps.
	_write(1, "cottage", ["chapter1_complete", "fund_request"])
	T.eq(SaveSlots.describe(SLOTS[1]).part, "Chapter 2")
	_write(1, "marsh_road", ["chapter1_complete", "fund_request", "paper_morning", "marsh_lead"])
	T.eq(SaveSlots.describe(SLOTS[1]).part, "Chapter 2")
	_write(1, "office", ["chapter1_complete", "paper_morning", "chapter_two_done"])
	T.eq(SaveSlots.describe(SLOTS[1]).part, "Chapter 2 finished")
	T.ok(SaveSlots.describe(SLOTS[2]).empty)
	for map in Game.MAPS.keys() + LongOpening.MAPS.keys():
		T.ok(SaveSlots.PLACES.has(map), map)
	_finish()


func test_a_first_game_asks_nothing():
	_start()
	var t := _title()
	T.eq(t.selected_item(), "New Game")
	T.ok(t._menu.is_disabled(t._menu.items.find("Continue")) and t._menu.is_disabled(t._menu.items.find("Load")))
	t.choose("New Game")
	T.eq(Game.save_path, SLOTS[0])
	T.ok(t._departing)
	t.free()
	_finish()


func test_continue_opens_the_latest():
	_start()
	_write(0, "harbour", [], 600)
	_write(1, "marsh")
	var t := _title()
	T.eq(t.selected_item(), "Continue")
	t.choose("Continue")
	T.eq(Game.save_path, SLOTS[1])
	T.eq(Game.state.map, "marsh")
	t.free()
	_finish()


func test_load_opens_the_one_picked_and_skips_empty_slots():
	_start()
	_write(0, "harbour", [], 600)
	_write(2, "marsh")
	var t := _title()
	t.choose("Load")
	T.eq(t.selected_item(), "Slot 3", "starts on the latest")
	T.ok(t._menu.is_disabled(1))
	await _press("move_up")
	T.eq(t.selected_item(), "Slot 1")
	await _press("confirm")
	T.eq(Game.save_path, SLOTS[0])
	T.eq(Game.state.map, "harbour")
	t.free()
	_finish()


func test_new_game_starts_in_a_free_slot_and_leaves_the_others_alone():
	_start()
	_write(0)
	var before := FileAccess.get_file_as_string(SLOTS[0])
	var t := _title()
	t.choose("New Game")
	T.eq(t.selected_item(), "Slot 2", "starts on a free one")
	T.ok(not t._departing)
	await _press("confirm")
	T.ok(t._departing)
	T.eq(Game.save_path, SLOTS[1])
	T.eq(FileAccess.get_file_as_string(SLOTS[0]), before)
	t.free()
	_finish()


func test_replacing_a_save_asks_first():
	_start()
	for i in 3:
		_write(i)
	var t := _title()
	t.choose("New Game")
	t.choose("Slot 2")
	T.ok(t.confirming() and not t._departing)
	T.eq(t.selected_item(), "No")
	await _press("cancel")
	T.ok(not t.confirming())
	T.eq(t.selected_item(), "Slot 2", "back to the slots, not the front page")
	await _press("cancel")
	T.eq(t.selected_item(), "Continue")
	T.eq(Game.save_path, SLOTS[0], "backing out changes nothing")
	t.choose("New Game")
	t.choose("Slot 2")
	t.choose("Yes")
	T.ok(t._departing)
	T.eq(Game.save_path, SLOTS[1])
	t.free()
	_finish()


func test_a_damaged_save_is_never_replaced_without_asking():
	_start()
	_write(0)
	var f := FileAccess.open(SLOTS[1], FileAccess.WRITE)
	f.store_string("{broken")
	f.close()
	var t := _title()
	t.choose("Load")
	T.ok(t._menu.is_disabled(1), "nothing to load")
	t.choose("Back")
	t.choose("New Game")
	T.eq(t.selected_item(), "Slot 3")
	t.choose("Slot 2")
	T.ok(t.confirming())
	t.free()
	_finish()


## A slot made by a newer Dusk says so, can't be loaded, and is only
## replaced after asking.
func _write_newer(slot: int) -> void:
	var s := GameStateData.new()
	s.party.append(Creature.create("wick", 12))
	var data := s.to_dict()
	data.version = GameStateData.SAVE_VERSION + 1
	var f := FileAccess.open(SLOTS[slot], FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()


func test_a_save_from_a_newer_dusk_says_so():
	_start()
	_write(0)
	_write_newer(1)
	var note := SaveSlots.describe(SLOTS[1])
	T.ok(note.broken and note.newer)
	T.eq(note.place, "Needs a newer Dusk")
	T.ok(not SaveSlots.describe(SLOTS[0]).newer)
	var t := _title()
	t.choose("Load")
	T.ok(t._menu.is_disabled(1), "it can't be loaded")
	t.choose("Back")
	t.choose("New Game")
	t.choose("Slot 2")
	T.ok(t.confirming(), "asks before replacing it")
	T.ok("Needs a newer Dusk" in t._prompt.text)
	t.free()
	_finish()


## With nothing else to continue, the title says why Continue is off.
func test_a_lone_newer_save_explains_itself_on_the_title():
	_start()
	_write_newer(0)
	var t := _title()
	T.ok(t._menu.is_disabled(t._menu.items.find("Continue")))
	T.eq(t.selected_item(), "New Game")
	T.eq(t._prompt.text, "Your saved game needs a newer version of Dusk.")
	t.free()
	var one: Array[String] = [SLOTS[0]]
	Game.slots = one
	t = _title()
	t.choose("New Game")
	T.ok(t.confirming(), "a single slot asks before replacing it too")
	T.ok(not t._departing)
	t.free()
	_finish()


func test_the_slot_list_fits_the_title():
	_start()
	_write(0, "inn_room", ["chapter1_complete"])
	_write(1, "churchyard")
	var t := _title()
	t.choose("New Game")
	await tree.process_frame
	await tree.process_frame
	var area := Rect2(336, 170, 288, 142)
	T.ok(area.encloses(t._menu.get_global_rect()), str(t._menu.get_global_rect()))
	for device in [Controls.PLAYSTATION, Controls.KEYS]:
		Controls.use(device)
		var k: Label = t._keys
		T.ok(k.text.contains("Back"))
		T.ok(k.get_theme_font("font").get_string_size(k.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x <= k.size.x, k.text)
	for row in t._menu.get_children():
		for l in [row] + row.find_children("*", "Label", true, false):
			var wide: float = l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
			T.ok(wide <= l.size.x, "%s %s" % [l.text, wide])
	t.free()
	_finish()


func test_finishing_in_one_slot_offers_the_skip_in_another():
	_start()
	_write(0, "marsh", ["prologue_done", "heard_pike", "miss_pups"])
	Game.save_path = SLOTS[1]
	T.eq(preload("res://prologue/replay.gd").recall(SaveSlots.finished()).get("goodbye"), 1)
	# The short opening doesn't count. Those players haven't seen this one.
	_write(0, "marsh", ["prologue_done"])
	T.ok(SaveSlots.finished().is_empty())
	# Nor does a save that has since been replaced, unless it left a note.
	_write(0, "cottage", ["prologue_pending"])
	T.ok(SaveSlots.finished().is_empty())
	_write(2, "harbour", ["prologue_done", "miss_ada"])
	DirAccess.rename_absolute(SLOTS[2], SLOTS[0] + ".finished")
	T.eq(SaveSlots.finished(), [SLOTS[0] + ".finished"] as Array[String])
	_finish()


func test_title_options_return_to_same_row_without_touching_save():
	_start()
	_write(0, "inn", ["chapter1_complete"])
	var before := FileAccess.get_file_as_string(SLOTS[0])
	var t := _title()
	T.eq(t._prompt.text, "Slot 1     /     The Drowned Lantern")
	T.ok(t._prompt.get_minimum_size().x <= 288)
	await _press("move_down")
	await _press("move_down")
	T.eq(t.selected_item(), "Options")
	await _press("confirm")
	T.ok(t._settings.is_open() and not t._menu.active)
	for first in PauseMenu.STARTS.slice(1) + [0]:
		await _press("case_file")
		T.eq(t._settings._opt_index, first)
		T.ok(t._settings._rows[first].is_visible_in_tree())
		T.ok(not t._settings._rows[first - 1].is_visible_in_tree())
	await _press("cancel")
	T.ok(not t._settings.is_open() and t._menu.active)
	T.eq(t.selected_item(), "Options")
	T.eq(FileAccess.get_file_as_string(SLOTS[0]), before)
	t.free()
	_finish()


## A recording that opened a map directly once saved over slot 1.
func test_developer_launches_never_start_on_the_players_save() -> void:
	T.eq(Game.first_save(["--dev-flags=intro_done"], true), Game.DEV_SAVE)
	T.ok(not Game.DEV_SAVE in Game.slots)
	T.eq(Game.first_save([], true), Game.slots[0])
	T.eq(Game.first_save(["--dev-flags=intro_done"], false), Game.slots[0], "release builds ignore them")
