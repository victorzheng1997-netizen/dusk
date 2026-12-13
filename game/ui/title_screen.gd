extends Control
## Title: Continue (the game played last), New Game (asks for a slot, and
## before replacing a save), Load and Quit.

const HARBOUR := "res://maps/harbour.tscn"  # rebuilt in 2.5D on branch hd2d
const MAIN_ITEMS := ["New Game", "Continue", "Load", "Quit"]
const SLOT := "Slot "

const TitleHarbour := preload("res://ui/title_harbour.gd")
var _pier: TitleHarbour
var _departing := false
## The list in use: the main one, or the slots.
var _menu: MenuList
var _main_list: MenuList
var _prompt: Label
var _keys: Label
var _slot_list: SlotList
var _confirming := false
## What the slot list is for: "", "New Game" or "Load".
var _picking := ""
## The slot a new game would go in.
var _target := ""


## One row a save: where Rook is, then how far along and when.
class SlotList extends MenuList:
	var notes: Array[Dictionary] = []

	func _redraw() -> void:
		super._redraw()
		for i in get_child_count():
			var row: Label = get_child(i)
			row.add_theme_color_override("font_shadow_color", Color("#121424"))
			row.add_theme_constant_override("shadow_offset_x", 1)
			row.add_theme_constant_override("shadow_offset_y", 1)
			row.custom_minimum_size = Vector2(240, 37 if i < notes.size() else 23)
			row.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			if i >= notes.size():
				continue
			var note := notes[i]
			row.text = str(i + 1)
			_note(row, note.place, 0, 20, Color.WHITE)
			_note(row, "     ".join([note.part, note.when].filter(func(t): return t != "")), 17, 16, Color("#B9BDCC"))

	func _note(row: Label, words: String, y: int, points: int, ink: Color) -> void:
		var label := Label.new()
		label.text = words
		label.position = Vector2(33, y)
		label.size = Vector2(205, points + 2)
		label.add_theme_font_size_override("font_size", points)
		label.add_theme_color_override("font_color", ink)
		label.add_theme_color_override("font_shadow_color", Color("#121424"))
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 1)
		row.add_child(label)


class TitleMenu extends MenuList:
	func _redraw() -> void:
		super._redraw()
		for row in get_children():
			row.add_theme_font_size_override("font_size", 26)
			row.add_theme_color_override("font_shadow_color", Color("#121424"))
			row.add_theme_constant_override("shadow_offset_y", 1)
			row.add_theme_constant_override("shadow_offset_x", 1)
			row.custom_minimum_size.x = 172
			row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var cursor := row.get_node_or_null("Cursor") as TextureRect
			if cursor:
				var font: Font = row.get_theme_font("font")
				var width := font.get_string_size(row.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
				cursor.position = Vector2(floorf(72 - width / 2), 10)


func _ready() -> void:
	# Benchmark, in any build: Dusk --bench[=quick|full]. See bench_runner.gd.
	if Array(OS.get_cmdline_user_args()).any(func(a): return a == "--bench" or a.begins_with("--bench=")):
		_start_bench.call_deferred()
		return
	Game.options.apply(get_tree())
	if OS.is_debug_build() and Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--dev-")):
		Game.save_path = "user://dev_save.json"  # never touch the player's save
		Game.new_game()
		if "--dev-prologue" in OS.get_cmdline_user_args():
			Game.state.set_flag("prologue_pending")
			Game.state.set_flag("funeral_pending")
			Game.state.map = "cottage"
			get_tree().change_scene_to_file.call_deferred(Game.map_path("cottage"))
		elif "--dev-funeral" in OS.get_cmdline_user_args():
			Game.state.set_flag("funeral_pending")
			get_tree().change_scene_to_file.call_deferred(Game.map_path("churchyard"))
		else:
			get_tree().change_scene_to_file.call_deferred(HARBOUR)
		return
	LongOpening.select_slot(OS.get_cmdline_user_args())
	# capture.sh places this rehearsal's save beside the temporary movie.
	if OS.is_debug_build() and "--title-tour" in OS.get_cmdline_user_args() and OS.has_environment("DUSK_TITLE_DIR"):
		Game.save_path = OS.get_environment("DUSK_TITLE_DIR").path_join("title_tour.json")
		get_tree().create_timer(8.0).timeout.connect(choose.bind("New Game"))
	_pier = TitleHarbour.new()
	_pier.name = "TitleHarbour"
	add_child(_pier)
	# The working title stays separate from the illustration and the save path.
	var title := _label(ProjectSettings.get_setting("application/config/name").to_upper(), 30, 96, Color("#F3E5CC"))
	var lettering := FontVariation.new()
	lettering.base_font = title.get_theme_font("font")
	lettering.spacing_glyph = 6
	title.add_theme_font_override("font", lettering)
	title.position.x += 2
	for x in [362, 564]:
		var rule := ColorRect.new()
		rule.color = Color("#DBB795")
		rule.position = Vector2(x, 134)
		rule.size = Vector2(34, 1)
		add_child(rule)
	_label("Greyhallow Harbour", 122, 22, Color("#F8C786"))
	_prompt = _label("", 154, 20, Color("#F8C786"))
	_keys = _label("", 312, 18, Color("#B9BDCC"))
	_menu = TitleMenu.new()
	_menu.position = Vector2(394, 178)
	_menu.add_theme_constant_override("separation", 4)
	add_child(_menu)
	_menu.chosen.connect(choose)
	_slot_list = SlotList.new()
	_slot_list.position = Vector2(360, 176)
	_slot_list.add_theme_constant_override("separation", 0)
	add_child(_slot_list)
	_slot_list.chosen.connect(choose)
	_main_list = _menu
	_show_main()


func _label(text: String, y: float, points: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = Vector2(336, y)
	label.size = Vector2(288, points)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", tint)
	label.add_theme_color_override("font_shadow_color", Color("#151826"))
	label.add_theme_constant_override("shadow_offset_y", 4 if points > 40 else 2)
	add_child(label)
	return label


func _process(_delta: float) -> void:
	if (_confirming or _picking != "") and not _departing and (Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause")):
		_back()


func _use_list(list: MenuList) -> void:
	for l: MenuList in [_main_list, _slot_list]:
		l.visible = l == list
		l.active = l == list
	_menu = list
	var back := "" if not _confirming and _picking == "" else "     {cancel}   Back"
	Controls.prompt(_keys, ("{up_down}   Move       {confirm}   Select" if back == "" else "{up_down}   Move     {confirm}   Select") + back)


func _back() -> void:
	if _confirming and _picking != "":
		_show_slots(_picking, SLOT + str(SaveSlots.paths().find(_target) + 1))
	else:
		_show_main()


func _show_slots(purpose: String, start := "") -> void:
	_confirming = false
	_picking = purpose
	_prompt.text = "Start in which slot?" if purpose == "New Game" else "Load which game?"
	_use_list(_slot_list)
	var paths := SaveSlots.paths()
	var items := []
	var unusable := []
	var free := ""
	_slot_list.notes.clear()
	for i in paths.size():
		var note := SaveSlots.describe(paths[i])
		_slot_list.notes.append(note)
		items.append(SLOT + str(i + 1))
		if purpose == "Load" and (note.empty or note.broken):
			unusable.append(items[-1])
		if note.empty and free == "":
			free = items[-1]
	if start == "":
		start = free if purpose == "New Game" and free != "" else SLOT + str(maxi(paths.find(SaveSlots.latest()), 0) + 1)
	_slot_list.set_items(items + ["Back"], unusable, start)


func _ask_to_replace(path: String) -> void:
	_target = path
	_confirming = true
	var paths := SaveSlots.paths()
	_prompt.text = "Replace your saved game?" if paths.size() == 1 else "Replace the game in slot %d?" % (paths.find(path) + 1)
	_use_list(_main_list)
	_menu.position.y = 192
	_menu.set_items(["No", "Yes"], [], "No")


func _pick(path: String) -> void:
	if _picking == "Load":
		_continue(path)
	elif FileAccess.file_exists(path):
		_ask_to_replace(path)
	else:
		_target = path
		_start_new()


func _continue(path: String) -> void:
	var before := Game.save_path
	if path != "":
		Game.save_path = path
	if path != "" and Game.continue_game():
		_depart(Game.map_path(Game.state.map))
	else:
		Game.save_path = before
		_show_main()  # the save went away while the title was up


func _show_main() -> void:
	_confirming = false
	_picking = ""
	_prompt.text = ""
	_use_list(_main_list)
	var has_save := SaveSlots.latest() != ""
	var items := MAIN_ITEMS.duplicate()
	if SaveSlots.paths().size() == 1:
		items.erase("Load")
	_menu.position.y = 178 if items.size() < 4 else 174
	_menu.set_items(items, [] if has_save else ["Continue", "Load"], "Continue" if has_save else "New Game")


func continue_enabled() -> bool:
	return not _menu.is_disabled(1) and not _confirming and _picking == ""


func selected_item() -> String:
	return _menu.selected()


func confirming() -> bool:
	return _confirming


## Menu seam (keyboard and tests).
func choose(item: String) -> void:
	if _departing:
		return
	match item:
		"New Game":
			var paths := SaveSlots.paths()
			_target = paths[0]
			if not paths.any(func(p): return FileAccess.file_exists(p)):
				_start_new()
			elif paths.size() > 1:
				_show_slots("New Game")
			elif SaveSlots.latest() != "":
				_ask_to_replace(paths[0])
			else:
				_start_new()
		"Load":
			_show_slots("Load")
		"Yes":
			if _confirming:
				_start_new()
		"No", "Back":
			_back()
		"Continue":
			_continue(SaveSlots.latest())
		"Quit":
			_departing = true
			_menu.active = false
			var tree := get_tree()
			_pier.fade_out(0.16)
			await tree.create_timer(0.16).timeout
			_pier.stop_audio()
			# Allow the mixer to release both Ogg decoders before teardown.
			await tree.create_timer(0.10).timeout
			tree.quit()
		_:
			if item.begins_with(SLOT):
				_pick(SaveSlots.paths()[int(item.trim_prefix(SLOT)) - 1])


func _start_new() -> void:
	Game.save_path = _target
	Game.new_game()
	Game.state.set_flag("funeral_pending")
	Game.state.set_flag("prologue_pending")
	if LongOpening.installed:
		Game.state.set_flag(LongOpening.FLAG)
	Game.state.map = "cottage"
	_depart(Game.map_path(Game.state.map), true)


func _depart(map: String, opening := false) -> void:
	_departing = true
	_menu.active = false
	var tree := get_tree()
	if DisplayServer.get_name() == "headless":
		tree.change_scene_to_file(map)
		return
	# Carry the curtain across the scene switch so no empty frame shows.
	var curtain := CanvasLayer.new()
	curtain.layer = 100
	tree.root.add_child(curtain)
	var cover := ColorRect.new()
	cover.color = Color("#121424")
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	curtain.add_child(cover)
	cover.modulate.a = 0.0
	_pier.fade_out(0.48)
	var fade := curtain.create_tween().set_trans(Tween.TRANS_SINE)
	fade.tween_property(cover, "modulate:a", 1.0, 0.48)
	if opening:
		fade.tween_callback(_begin_prologue)
		fade.tween_property(cover, "modulate:a", 0.0, 0.6)
		fade.tween_interval(4.6)
		fade.tween_property(cover, "modulate:a", 1.0, 0.5)
	fade.tween_callback(tree.change_scene_to_file.bind(map))
	fade.tween_interval(0.08)
	fade.tween_property(cover, "modulate:a", 0.0, 0.48)
	fade.tween_callback(curtain.queue_free)


func _begin_prologue() -> void:
	# Only the pier is retained. All menu controls remain inactive.
	for child in get_children():
		if child is CanvasItem:
			child.hide()
	_pier.last_light()


func _start_bench() -> void:
	var tree := get_tree()
	tree.root.add_child(BenchRunner.new())
	queue_free()
