extends Control
## Title: Continue (default when a save exists), New Game (asks before
## replacing a save), Quit.

const HARBOUR := "res://maps/harbour.tscn"  # rebuilt in 2.5D on branch hd2d
const MAIN_ITEMS := ["New Game", "Continue", "Quit"]

var _menu: MenuList
var _prompt: Label
var _confirming := false


func _ready() -> void:
	Game.options.apply(get_tree())
	# Benchmark, in any build: Dusk --bench[=quick|full]. See bench_runner.gd.
	if Array(OS.get_cmdline_user_args()).any(func(a): return a == "--bench" or a.begins_with("--bench=")):
		_start_bench.call_deferred()
		return
	if OS.is_debug_build() and Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--dev-")):
		Game.save_path = "user://dev_save.json"  # never touch the player's save
		Game.new_game()
		get_tree().change_scene_to_file.call_deferred(HARBOUR)
		return
	var bg := TextureRect.new()
	bg.texture = load("res://art/title/title.png")
	bg.size = Vector2(320, 180)
	add_child(bg)
	# The painting leaves open sky at x 95 to 225, y 18 to 61 for the logo.
	var title := Label.new()
	title.text = "DUSK"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	title.add_theme_constant_override("shadow_offset_y", 2)
	title.position = Vector2(95, 14)
	title.size = Vector2(130, 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.modulate = Color(0.95, 0.88, 0.76)
	add_child(title)
	var sub := Label.new()
	sub.text = "Greyhallow, the night after"
	sub.position = Vector2(95, 48)
	sub.size = Vector2(130, 12)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = Color(0.72, 0.7, 0.74)
	add_child(sub)
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", UiArt.frame("menu_frame"))
	panel.position = Vector2(206, 104)
	panel.size = Vector2(82, 48)
	add_child(panel)
	_prompt = Label.new()
	_prompt.position = Vector2(100, 90)
	_prompt.size = Vector2(212, 12)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_prompt.modulate = Color(0.95, 0.75, 0.45)
	add_child(_prompt)
	_menu = MenuList.new()
	_menu.position = Vector2(8, 6)
	_menu.add_theme_constant_override("separation", 0)
	panel.add_child(_menu)
	_menu.chosen.connect(choose)
	_show_main()


func _show_main() -> void:
	_confirming = false
	_prompt.text = ""
	var has_save := Game.has_save()
	_menu.set_items(MAIN_ITEMS, [] if has_save else ["Continue"], "Continue" if has_save else "New Game")


func continue_enabled() -> bool:
	return not _menu.is_disabled(1) and not _confirming


func selected_item() -> String:
	return _menu.selected()


func confirming() -> bool:
	return _confirming


## Menu seam (keyboard and tests).
func choose(item: String) -> void:
	match item:
		"New Game":
			if Game.has_save():
				_confirming = true
				_prompt.text = "Start over? Your save will be replaced."
				_menu.set_items(["No", "Yes"], [], "No")
			else:
				_start_new()
		"Yes":
			_start_new()
		"No":
			_show_main()
		"Continue":
			if Game.continue_game():
				get_tree().change_scene_to_file(HARBOUR)
		"Quit":
			get_tree().quit()


func _start_new() -> void:
	Game.new_game()
	get_tree().change_scene_to_file(HARBOUR)


func _start_bench() -> void:
	var tree := get_tree()
	tree.root.add_child(BenchRunner.new())
	queue_free()
