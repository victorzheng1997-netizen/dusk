extends RefCounted

const SAVE := "user://test_menu_save.json"
const OPTS := "user://test_options.cfg"


func _rm(p: String) -> void:
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)


func _add(n: Node) -> Node:
	(Engine.get_main_loop() as SceneTree).root.add_child(n)
	return n


func test_continue_disabled_without_save():
	var old := Game.save_path
	Game.save_path = SAVE
	_rm(SAVE)
	var t: Node = _add(load("res://ui/title_screen.tscn").instantiate())
	T.ok(not t.continue_enabled())
	T.eq(t.selected_item(), "New Game", "cursor skips the greyed item")
	t.free()
	Game.new_game()
	Game.save_now()
	t = _add(load("res://ui/title_screen.tscn").instantiate())
	T.ok(t.continue_enabled())
	t.free()
	_rm(SAVE)
	Game.save_path = old


func test_options_persist():
	_rm(OPTS)
	var o := Options.new()
	o.text_speed = "fast"
	o.volume = 0.4
	o.music = 0.0
	o.ambience = 0.6
	o.effects = 0.9
	o.voices = 0.3
	o.window = "fullscreen"
	o.resolution = "4K"
	o.render_percent = 75
	o.fps_limit = 120
	o.vsync = false
	for key in Options.IN_BATTLE:
		o.set(key, false)
	T.eq(o.save(OPTS), OK)
	var back := Options.load_from(OPTS)
	T.eq(back.text_speed, "fast")
	T.eq(back.volume, 0.4)
	T.eq(back.music, 0.0)
	T.eq(back.ambience, 0.6)
	T.eq(back.effects, 0.9)
	T.eq(back.voices, 0.3)
	T.eq(back.window, "fullscreen")
	T.eq(back.resolution, "4K")
	T.eq(back.render_percent, 75)
	T.eq(back.fps_limit, 120)
	T.ok(not back.vsync)
	for key in Options.IN_BATTLE:
		T.ok(not back.get(key), key)
	T.eq(back.text_cps(), Options.SPEEDS.fast)
	_rm(OPTS)


func test_bad_options_fall_back_to_defaults():
	var f := FileAccess.open(OPTS, FileAccess.WRITE)
	f.store_string("[display]\nwindow=\"x99\"\n[text]\nspeed=7\n")
	f.close()
	var o := Options.load_from(OPTS)
	T.eq(o.window, "windowed")
	T.eq(o.resolution, "1080p")
	T.eq(o.text_speed, "normal")
	T.eq(Options.load_from("user://nope.cfg").resolution, "1080p")
	_rm(OPTS)


func test_legacy_volume_and_independent_mutes():
	var f := FileAccess.open(OPTS, FileAccess.WRITE)
	f.store_string("[audio]\nvolume=0.3\n")
	f.close()
	var o := Options.load_from(OPTS)
	T.eq(o.volume, 0.3)
	T.eq(o.music, 1.0)
	T.eq(o.effects, 1.0)
	T.eq(o.ambience, 1.0)
	T.eq(o.voices, 1.0, "older options files have no Voices level")
	o.music = 0.0
	o.apply(null)
	for bus in ["Music", "Effects", "Ambience", "Voices", "Master"]:
		var index := AudioServer.get_bus_index(bus)
		T.ok(index >= 0, bus)
		if index >= 0:
			T.eq(AudioServer.is_bus_mute(index), bus == "Music", bus)
	Game.options.apply(null)
	_rm(OPTS)


func test_pause_cannot_open_while_busy():
	var p: Node = _add(load("res://ui/pause_menu.tscn").instantiate())
	Game.busy = true
	T.ok(not p.open())
	Game.busy = false
	T.ok(p.open())
	T.ok(Game.busy)
	T.ok(not p.open(), "no stacked menus")
	p.close()
	T.ok(not Game.busy)
	p.free()


func test_party_lines():
	Game.new_game()
	var p: Node = _add(load("res://ui/pause_menu.tscn").instantiate())
	T.eq(p.party_lines(), ["Wick  Lv 12  HP 35/35"])
	p.free()


func test_full_party_health_and_back():
	Game.new_game()
	Game.busy = false
	for id in ["gull", "tinclaw", "haarmoth"]:
		Game.state.party.append(Creature.create(id, 100))
	Game.state.party[1].hp = 0
	var p: PauseMenu = _add(load("res://ui/pause_menu.tscn").instantiate())
	T.ok(p.open())
	p._on_chosen("Party")
	await p.get_tree().process_frame
	T.eq(p._roster.get_child_count(), 4)
	for row in p._roster.get_children():
		T.ok(Rect2(Vector2.ZERO, p._roster.size).encloses(row.get_rect()))
		T.ok(row.get_child(0).texture != null)
		for item in row.get_children():
			T.ok(Rect2(Vector2.ZERO, row.size).encloses(item.get_rect()))
	T.eq(p._roster.get_child(1).get_child(-1).text, "Fainted")
	p._on_chosen("Options")
	T.ok(not p._roster.visible and p._settings.visible)
	p.close()
	p.free()


# Captures asked for 1920x1080 but the x4 window option resized them to
# 1280x720, so every clip was upscaled and soft.
func test_capture_size_beats_the_window_option():
	T.ok(Options.size_fixed_by_capture("/tmp/m.avi"))
	T.ok(not Options.size_fixed_by_capture(""))


func test_pause_previews_fit_and_only_show_known_information():
	var old := Game.state
	Game.new_game()
	Game.state.map = "inn"
	Game.state.log.append({"kind": "line", "who": "Rook", "text": "A long line. ".repeat(40)})
	var p: PauseMenu = _add(PauseMenu.new())
	Game.busy = false
	T.ok(p.open())
	p._menu.move(2)
	T.eq(p._preview.get_child(0).text, "0 clues       0 deductions")
	Game.state.case_file.add_clue("sawn_planks")
	p._menu.move(-1)
	p._menu.move(1)
	T.eq(p._preview.get_child(0).text, "1 clue       0 deductions")
	T.eq(p._preview.get_child(-1).text, GameData.clue("sawn_planks").text)
	for item in ["Case File", "Map", "Conversation log", "Save", "Options", "Music credits", "Quit game", "Back", "Party"]:
		await p.get_tree().process_frame
		T.eq(p._menu.selected(), item)
		for child in p._preview.get_children():
			T.ok(Rect2(Vector2.ZERO, p._preview.size).encloses(child.get_rect()), item + str(child.get_rect()))
		p._menu.move(1)
	p.close()
	Game.state.set_flag("prologue_pending")
	T.ok(p.open())
	T.eq(p._menu.selected(), "Conversation log")
	T.ok(not "Case File" in p._menu.items and not "Party" in p._menu.items)
	p.close()
	p.free()
	Game.state = old


func test_battle_speed_and_holding_run():
	var o := Options.new()
	T.eq(o.battle_speed, "normal")
	T.ok(o.hold_speed, "holding Run speeds fights up unless turned off")
	T.eq(o.battle_scale(false), 1.0)
	T.eq(o.battle_scale(true), 3.0)
	o.battle_speed = "fast"
	T.eq(o.battle_scale(false), 1.5)
	o.hold_speed = false
	T.eq(o.battle_scale(true), 1.5, "turned off, Run changes nothing")
	T.eq(o.save(OPTS), OK)
	var back := Options.load_from(OPTS)
	T.eq(back.battle_speed, "fast")
	T.ok(not back.hold_speed)
	var f := FileAccess.open(OPTS, FileAccess.WRITE)
	f.store_string("[battle]\nbattle_speed=\"ludicrous\"\n")
	f.close()
	T.eq(Options.load_from(OPTS).battle_speed, "normal")
	_rm(OPTS)


func test_greyhallow_map_return_routes_and_pin():
	var old := Game.state
	Game.new_game()
	Game.busy = false
	var s := Game.state
	var p: PauseMenu = _add(PauseMenu.new())
	s.set_flag("prologue_pending")
	for id in ["cottage", "churchyard"] + LongOpening.MAPS.keys():
		s.map = id
		p.open_map()
		T.ok(not p.is_open())
		T.ok(p.open())
		T.ok(not "Map" in p._menu.items)
		p.close()
	s.set_flag("prologue_pending", false)
	s.map = "churchyard"
	s.set_flag("funeral_pending")
	p.open_map()
	T.ok(p.is_open() and p._map.visible)
	T.eq(p._map.selected, "chapel", "opens on the next stop")
	T.ok(not "marsh_pen" in p._map.places)
	T.ok(not p._map._open_path(p._map.route("churchyard", "harbour")))
	s.set_flag("farewell")
	T.ok(p._map._open_path(p._map.route("churchyard", "harbour")))
	p.close()
	for id in Game.MAPS:
		T.ok(id in p._map.PLACES, id)
		s.visited[id] = true
		if id != "harbour":
			var row: Array = p._map.PLACES[id]
			T.eq(MapPassage.DOORS[row[3]][0], id)
			T.eq(MapPassage.DOORS[row[4]][0], row[2])
	s.map = "inn_room"
	s.map_pin = "feed_room"
	Game.state = GameStateData.from_dict(s.to_dict())
	p.open_map()
	T.eq(p._map.selected, "feed_room")
	T.eq(p._map.find_children("Place_*", "Label", false, false).size(), 1)
	T.ok(p._map.has_node("Place_feed_room"))
	p._map.all_names = true
	p._map._refresh()
	T.eq(p._map.find_children("Place_*", "Label", false, false).size(), Game.MAPS.size())
	T.eq(Game.state.map_pin, "feed_room")
	T.eq(p._map.route("inn_room", "feed_room"), ["inn_room", "inn", "harbour", "marsh", "marsh_road", "marsh_pen", "feed_room"])
	T.eq(p._map.route("marsh_pen", "marsh_road"), ["marsh_pen", "marsh_road"])
	var count := p._map.get_child_count()
	p._map._refresh()
	T.eq(p._map.get_child_count(), count)
	p.close()
	p.free()
	Game.state = old


func test_town_views_cover_the_map():
	var map := preload("res://ui/town_map.gd")
	T.eq(map.TOWN.size(), map.Light.size())
	for plate in map.TOWN:
		T.eq(plate.get_size(), Vector2(2006, 784))
	for id in Game.MAPS:
		T.ok(map.ANCHORS.has(id) and Rect2(0, 24, 640, 216).has_point(map.ANCHORS[id]), id)


func test_field_map_uses_known_notes_and_preserves_pin():
	var old := Game.state
	Game.new_game()
	var s := Game.state
	s.map = "harbour"
	s.map_pin = "cottage"
	s.visited.cottage = true
	s.set_flag("homecoming")
	var town := preload("res://ui/town_map.gd").new()
	_add(town)
	var prompt := Label.new()
	town.open(prompt)
	town.selected = "harbour"
	var entries := preload("res://case/case_pages.gd").places(s)
	entries.append({"id": "fire_room", "text": "Off the map"})
	town.open_field(entries, "cottage", prompt)
	T.ok(town.field and town.selected == "cottage")
	T.ok(not "fire_room" in town.places and not "marsh_pen" in town.places)
	T.ok(not town.notes.cottage.is_empty() and town.stops.is_empty())
	town.open(prompt, true)
	T.ok(not town.field and town.selected == "harbour")
	T.eq(s.map_pin, "cottage")
	T.eq(town.phase(s), town.Light.DUSK)
	s.set_flag("fund_request")
	T.eq(town.phase(s), town.Light.NIGHT)
	s.set_flag("paper_morning")
	T.eq(town.phase(s), town.Light.MORNING)
	s.set_flag("fire_started")
	s.set_flag("missing_started")
	T.eq(town.phase(s), town.Light.DAY)
	town.free()
	prompt.free()
	Game.state = old
