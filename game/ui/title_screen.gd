extends Control
## Title: New Game, Continue (greyed with no valid save), Quit.

const HARBOUR := "res://maps/harbour.tscn"

var _menu: MenuList


func _ready() -> void:
	Game.options.apply(get_tree())
	if OS.is_debug_build() and Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--dev-")):
		Game.new_game()
		get_tree().change_scene_to_file.call_deferred(HARBOUR)
		return
	var bg := ColorRect.new()
	bg.color = Color("#141621")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# Placeholder title art until Task A5.
	var glow := ColorRect.new()
	glow.color = Color("#c9933e")
	glow.position = Vector2(158, 34)
	glow.size = Vector2(4, 4)
	add_child(glow)
	var title := Label.new()
	title.text = "DUSK"
	title.add_theme_font_size_override("font_size", 32)
	title.position = Vector2(0, 40)
	title.size = Vector2(320, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.modulate = Color(0.93, 0.88, 0.8)
	add_child(title)
	var sub := Label.new()
	sub.text = "Greyhallow, the night after"
	sub.position = Vector2(0, 80)
	sub.size = Vector2(320, 12)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = Color(0.6, 0.58, 0.6)
	add_child(sub)
	_menu = MenuList.new()
	_menu.position = Vector2(124, 108)
	add_child(_menu)
	_menu.set_items(["New Game", "Continue", "Quit"], [] if Game.has_save() else ["Continue"])
	_menu.chosen.connect(_on_chosen)


func continue_enabled() -> bool:
	return not _menu.is_disabled(1)


func selected_item() -> String:
	return _menu.selected()


func _on_chosen(item: String) -> void:
	match item:
		"New Game":
			Game.new_game()
			get_tree().change_scene_to_file(HARBOUR)
		"Continue":
			if Game.continue_game():
				get_tree().change_scene_to_file(HARBOUR)
		"Quit":
			get_tree().quit()
