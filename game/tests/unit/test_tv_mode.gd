extends RefCounted
## TV mode: larger text everywhere, and nothing runs into anything else.

const PATH := "user://test_tv_mode.cfg"


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _frames(n := 3) -> void:
	for i in n:
		await _tree().process_frame


func _all_nodes() -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at("res://story"):
		if f.ends_with(".dlg"):
			out.merge(DlgParser.parse(FileAccess.get_file_as_string("res://story/" + f)).nodes)
	return out


func test_the_option_is_kept():
	var o := Options.new()
	T.ok(not o.tv_mode, "off to begin with")
	o.tv_mode = true
	o.save(PATH)
	T.ok(Options.load_from(PATH).tv_mode)
	DirAccess.remove_absolute(PATH)


func test_every_line_and_menu_in_the_story_fits():
	Game.options.tv_mode = true
	var box := DialogueBox.new()
	_tree().root.add_child(box)
	var nodes := _all_nodes()
	for label in nodes:
		for c in nodes[label]:
			if c.op == "line" or c.op == "narr":
				box._place("" if c.op == "narr" else c.speaker, true, c.text)
				T.ok(box._words_end() <= DialogueLayout.FLOOR, "%s: %s" % [label, c.text])
				T.ok(box._text.position.y >= 180, "%s climbs too high: %s" % [label, c.text])
				T.ok(box._points > DialogueBox.FONT_SIZE, "%s stays small: %s" % [label, c.text])
			elif c.op == "choice":
				box._spoken = false
				box._show_choices(c.options)
				T.ok(box._choices.get_combined_minimum_size().x <= DialogueLayout.COLUMN, label)
				T.ok(box._choices.position.y + box._choices.size.y <= DialogueLayout.FLOOR, label)
				T.eq(box._choices.size.y, box._choices_height(c.options), "%s: rows take the room planned for them" % label)
	box.free()
	Game.options.tv_mode = false


## Labels that overlap now but didn't at their usual sizes.
func _collisions(page: Control) -> Array:
	var out := []
	var labels := page.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree() and l.has_meta(GrowText.GIVEN))
	for i in labels.size():
		for j in range(i + 1, labels.size()):
			var a: Label = labels[i]
			var b: Label = labels[j]
			if GrowText._ink(a, a.get_meta(GrowText.GIVEN)).intersects(GrowText._ink(b, b.get_meta(GrowText.GIVEN))) \
					and not GrowText._ink(a, a.get_meta(GrowText.BASE)).intersects(GrowText._ink(b, b.get_meta(GrowText.BASE))):
				out.append(a.text + " / " + b.text)
	return out


func _sizes(page: Control) -> Array:
	return page.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree()).map(
			func(l): return [l.text, l.get_theme_font_size("font_size"), l.position, l.size])


func test_menus_grow_and_go_back():
	Game.new_game()
	Game.busy = false
	var menu := PauseMenu.new()
	_tree().root.add_child(menu)
	menu.open()
	for item in ["", "Party", "Field Guide", "Options"]:
		if item != "":
			menu._on_chosen(item)
		await _frames()
		var before := _sizes(menu._root)
		Game.options.tv_mode = true
		await _frames()
		var grown := _sizes(menu._root)
		T.eq(_collisions(menu._root), [], item)
		T.ok(range(before.size()).any(func(i): return grown[i][1] > before[i][1]), "larger: " + item)
		T.ok(not range(before.size()).any(func(i): return grown[i][1] < before[i][1]), "never smaller: " + item)
		Game.options.tv_mode = false
		await _frames()
		var after := _sizes(menu._root)
		for i in before.size():
			T.eq(after[i], before[i], "just as it was: " + item)
		menu.close()
		Game.busy = false
		menu.open()
	menu.close()
	menu.free()
	Game.new_game()


func test_prompts_fit_after_changing_controller():
	Game.options.tv_mode = true
	Game.new_game()
	Game.busy = false
	var menu := PauseMenu.new()
	_tree().root.add_child(menu)
	menu.open()
	for device in [Controls.PLAYSTATION, Controls.GAMEPAD, Controls.KEYS, Controls.PLAYSTATION]:
		Controls.use(device)
		T.ok(Controls.width(menu._keys) <= menu._keys.size.x, "%d: %s" % [Controls.width(menu._keys), menu._keys.text])
	menu.close()
	menu.free()
	Controls.use(Controls.KEYS)
	Game.options.tv_mode = false
	Game.new_game()


func test_changing_it_in_options_shows_at_once():
	Game.new_game()
	Game.busy = false
	var menu := PauseMenu.new()
	_tree().root.add_child(menu)
	menu.open()
	menu._on_chosen("Options")
	await _frames()
	var row: KeyRow = menu._keys.get_node("Keys")
	var small: int = row.get_child(0).get_theme_font_size("font_size")
	menu._enter_section(true)
	menu._move_option(1)
	menu._change_option(1)
	T.ok(Game.options.tv_mode, "second in Gameplay")
	T.ok(row.get_child(0).get_theme_font_size("font_size") > small, "the prompts grow too")
	menu._change_option(1)
	T.ok(not Game.options.tv_mode)
	T.eq(row.get_child(0).get_theme_font_size("font_size"), small)
	menu.close()
	menu.free()
	Game.options.tv_mode = false
	Game.new_game()
