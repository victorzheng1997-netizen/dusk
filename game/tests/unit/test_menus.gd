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
	o.window = "x6"
	T.eq(o.save(OPTS), OK)
	var back := Options.load_from(OPTS)
	T.eq(back.text_speed, "fast")
	T.eq(back.volume, 0.4)
	T.eq(back.window, "x6")
	T.eq(back.text_cps(), Options.SPEEDS.fast)
	_rm(OPTS)


func test_bad_options_fall_back_to_defaults():
	var f := FileAccess.open(OPTS, FileAccess.WRITE)
	f.store_string("[display]\nwindow=\"x99\"\n[text]\nspeed=7\n")
	f.close()
	var o := Options.load_from(OPTS)
	T.eq(o.window, "x4")
	T.eq(o.text_speed, "normal")
	T.eq(Options.load_from("user://nope.cfg").window, "x4")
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


# Captures asked for 1920x1080 but the x4 window option resized them to
# 1280x720, so every clip was upscaled and soft.
func test_capture_size_beats_the_window_option():
	T.ok(Options.size_fixed_by_capture("/tmp/m.avi"))
	T.ok(not Options.size_fixed_by_capture(""))
