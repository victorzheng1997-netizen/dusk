extends Control
## Title: Continue (the game played last), New Game (asks for a slot, and
## before replacing a save), Load, Chapters (once the story is finished) and
## Quit.

const HARBOUR := "res://maps/harbour.tscn"  # rebuilt in 2.5D on branch hd2d
const MAIN_ITEMS := ["New Game", "Continue", "Load", "Options", "Quit"]
const NEEDS_NEWER := "Your saved game needs a newer version of Dusk."
const Style := preload("res://ui/menu_style.gd")
const Chapters := preload("res://core/chapters.gd")
const CHAPTER_FAILED := "Couldn't start the chapter. Your disk may be full."
var _settings: PauseMenu
## Made in _ready, not here: a node made by a member line is left behind
## when the script is swapped (the save slot tests do) or never shown.
var _front: Control
var _resume_note := ""
## Nothing to continue, but a newer Dusk left a save here.
var _newer_only := false
const SLOT := "Slot "

const TitleHarbour := preload("res://ui/title_harbour.gd")
var _pier: TitleHarbour
var _departing := false
## The list in use: the main one, the slots or the chapters.
var _menu: MenuList
var _main_list: MenuList
var _prompt: Label
var _keys: Label
var _slot_list: SlotList
var _chapter_list: ChapterList
var _confirming := false
## What the slot list is for: "", "New Game", "Load" or "Chapter". "Chapters"
## while choosing one of those.
var _picking := ""
## The chapter to start, from 1.
var _chapter := 0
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
			Style.row(row, i == index, is_disabled(i), Vector2(264, 38 if i < notes.size() else 23), 15)
			if i >= notes.size():
				continue
			var note := notes[i]
			row.text = str(i + 1)
			_note(row, note.place, 0 if not note.empty else 8, 20, Color("#90808A") if is_disabled(i) else Style.PAPER)
			_note(row, "     ".join([note.part, note.when].filter(func(t): return t != "")), 17, 16, Color("#B9BDCC"))

	func _note(row: Label, words: String, y: int, points: int, ink: Color) -> void:
		var label := Label.new()
		label.text = words
		label.position = Vector2(43, y)
		label.size = Vector2(216, points + 2)
		Style.print_type(label, 15 if points == 20 else 12)
		label.set_meta(GrowText.WITH, "slots")
		label.add_theme_color_override("font_color", ink)
		label.add_theme_color_override("font_shadow_color", Color("#121424"))
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 1)
		row.add_child(label)


class ChapterList extends MenuList:
	func _redraw() -> void:
		super._redraw()
		for row: Label in get_children():
			var at := row.get_index()
			# Home is an epilogue, so it has no number.
			row.text = str(at + 1) if items[at] != "Home" else ""
			Style.row(row, at == index, false, Vector2(228, 17), 14)
			var title := Label.new()
			title.text = items[at]
			title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			Style.print_type(title, 14)
			# Pinned to the row, so it stays level with the number.
			title.set_anchors_preset(Control.PRESET_FULL_RECT)
			title.offset_left = 46
			title.grow_vertical = GROW_DIRECTION_BOTH
			for words: Label in [row, title]:
				words.set_meta(GrowText.WITH, "chapters")
			title.add_theme_color_override("font_color", Style.GOLD if at == index else Style.PAPER)
			row.add_child(title)
			for words: Label in [row, title]:
				words.add_theme_color_override("font_shadow_color", Color("#121424"))
				words.add_theme_constant_override("shadow_offset_y", 1)


class TitleMenu extends MenuList:
	func _redraw() -> void:
		super._redraw()
		var tall := 28 if items.size() < 6 else 25
		for row in get_children():
			Style.row(row, row.get_index() == index, is_disabled(row.get_index()), Vector2(216, tall), 17)
			row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			row.get_theme_stylebox("normal").content_margin_right = 21


func _ready() -> void:
	# Benchmark, in any build: Dusk --bench[=quick|full]. See bench_runner.gd.
	if Array(OS.get_cmdline_user_args()).any(func(a): return a == "--bench" or a.begins_with("--bench=")):
		_start_bench.call_deferred()
		return
	Game.options.apply(get_tree())
	if OS.is_debug_build() and Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--dev-")):
		Game.save_path = Game.DEV_SAVE  # never touch the player's save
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
	_front = Control.new()
	add_child(_front)
	_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := TextureRect.new()
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.47, 0.8, 1.0])
	fade.gradient.colors = PackedColorArray([Color(Style.INK, 0), Color(Style.INK, 0.46), Color(Style.INK, 0.82), Color(Style.INK, 0.88)])
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.position = Vector2(224, 0)
	shade.size = Vector2(416, 360)
	_front.add_child(shade)
	# The working title stays separate from the illustration and the save path.
	var title := _label(ProjectSettings.get_setting("application/config/name").to_upper(), 18, 90, Color("#F3E5CC"))
	var lettering := FontVariation.new()
	lettering.base_font = title.get_theme_font("font")
	lettering.spacing_glyph = 6
	title.add_theme_font_override("font", lettering)
	title.position.x += 2
	for x in [357, 569]:
		var rule := ColorRect.new()
		rule.color = Color("#DBB795")
		rule.position = Vector2(x, 113)
		rule.size = Vector2(34, 1)
		_front.add_child(rule)
	Style.print_type(_label("Greyhallow Harbour", 101, 22, Color("#F8C786")), 17, "Baskerville")
	_prompt = _label("", 133, 19, Color("#F8C786"))
	Style.print_type(_prompt, 14)
	_keys = _label("", 319, 18, Color("#B9BDCC"))
	_menu = TitleMenu.new()
	_menu.position = Vector2(372, 161)
	_menu.add_theme_constant_override("separation", 1)
	_front.add_child(_menu)
	_menu.chosen.connect(choose)
	_menu.focused.connect(_main_hint)
	_slot_list = SlotList.new()
	_slot_list.position = Vector2(348, 171)
	_slot_list.add_theme_constant_override("separation", 0)
	_front.add_child(_slot_list)
	_slot_list.chosen.connect(choose)
	_chapter_list = ChapterList.new()
	_chapter_list.position = Vector2(366, 157)
	_chapter_list.add_theme_constant_override("separation", 0)
	_front.add_child(_chapter_list)
	_chapter_list.chosen.connect(choose)
	_chapter_list.focused.connect(_chapter_hint)
	_main_list = _menu
	GrowText.new(_front)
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
	_front.add_child(label)
	return label


func _process(_delta: float) -> void:
	if (_confirming or _picking != "") and not _departing and (Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause")):
		Controls.click("back")
		_back()


func _use_list(list: MenuList) -> void:
	for l: MenuList in [_main_list, _slot_list, _chapter_list]:
		l.visible = l == list
		l.active = l == list
	_menu = list
	var back := "" if not _confirming and _picking == "" else "     {cancel}   Back"
	Controls.prompt(_keys, ("{up_down}   Move       {confirm}   Select" if back == "" else "{up_down}   Move     {confirm}   Select") + back)


func _back() -> void:
	if _confirming and _picking != "":
		_show_slots(_picking, SLOT + str(SaveSlots.paths().find(_target) + 1))
	elif _picking == "Chapter":
		_show_chapters(Chapters.TITLES[_chapter - 1])
	else:
		_show_main()


func _show_chapters(start := "") -> void:
	_confirming = false
	_picking = "Chapters"
	_use_list(_chapter_list)
	_chapter_list.set_items(Chapters.TITLES, [], start)


func _chapter_hint(title: String) -> void:
	var day := Chapters.kept(Chapters.TITLES.find(title) + 1)
	_prompt.text = "Starts from a ready-made game" if day == "" else "Starts from your own game, %s" % day


func _show_slots(purpose: String, start := "") -> void:
	_confirming = false
	_picking = purpose
	_prompt.text = "Load which game?" if purpose == "Load" else "Start in which slot?"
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
		start = free if purpose != "Load" and free != "" else SLOT + str(maxi(paths.find(SaveSlots.latest()), 0) + 1)
	_slot_list.set_items(items + ["Back"], unusable, start)


func _ask_to_replace(path: String) -> void:
	_target = path
	_confirming = true
	var paths := SaveSlots.paths()
	_prompt.text = "Replace your saved game?" if paths.size() == 1 else "Replace the game in slot %d?" % (paths.find(path) + 1)
	_use_list(_main_list)
	var note := SaveSlots.describe(path)
	_prompt.text += "\n%s     %s" % [note.place, note.when]
	_menu.position.y = 200
	_menu.set_items(["No", "Yes"], [], "No")


func _pick(path: String) -> void:
	if _picking == "Load":
		_continue(path)
	elif FileAccess.file_exists(path):
		_ask_to_replace(path)
	else:
		_target = path
		_begin()


## A new game, or the chapter that was picked, in the slot that was picked.
func _begin() -> void:
	if _picking != "Chapter":
		_start_new()
	elif SaveSystem.save(Chapters.start(_chapter), _target) == OK:
		_continue(_target)
	else:
		_show_main()
		_prompt.text = CHAPTER_FAILED


func _continue(path: String) -> void:
	var before := Game.save_path
	if path != "":
		Game.save_path = path
	if path != "" and Game.continue_game():
		_depart(Game.map_path(Game.state.map))
	else:
		Game.save_path = before
		_show_main()  # the save went away while the title was up


func _main_hint(item: String) -> void:
	if _confirming:
		return
	match item:
		"Continue": _prompt.text = _resume_note
		"Load": _prompt.text = "Choose a saved game"
		"Chapters": _prompt.text = "Play a chapter again"
		"Options": _prompt.text = "Gameplay, audio and display"
		"Quit": _prompt.text = "Close Dusk"
		_: _prompt.text = NEEDS_NEWER if _newer_only else "Start a new game"


func _show_main() -> void:
	_confirming = false
	_picking = ""
	_prompt.text = ""
	_use_list(_main_list)
	var latest := SaveSlots.latest()
	var has_save := latest != ""
	_newer_only = not has_save and SaveSlots.any_newer()
	if has_save:
		var note := SaveSlots.describe(latest)
		var paths := SaveSlots.paths()
		_resume_note = note.place if paths.size() == 1 else "Slot %d     /     %s" % [paths.find(latest) + 1, note.place]
	var items := MAIN_ITEMS.duplicate()
	if SaveSlots.paths().size() == 1:
		items.erase("Load")
	if Chapters.unlocked():
		items.insert(items.find("Options"), "Chapters")
	_menu.position.y = {4: 172, 5: 161}.get(items.size(), 157)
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
			elif SaveSlots.latest() != "" or SaveSystem.newer(paths[0]):
				_ask_to_replace(paths[0])
			else:
				_start_new()
		"Load":
			_show_slots("Load")
		"Chapters":
			_show_chapters()
		"Yes":
			if _confirming:
				_begin()
		"No", "Back":
			_back()
		"Continue":
			_continue(SaveSlots.latest())
		"Options":
			if not _settings:
				_settings = PauseMenu.new()
				add_child(_settings)
				_settings.title_graphics_changed.connect(_pier.apply_graphics)
				_settings.settings_closed.connect(_return_from_options)
			_menu.active = false
			_front.hide()
			_settings.open_title_options()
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
			if item in Chapters.TITLES:
				_chapter = Chapters.TITLES.find(item) + 1
				_show_slots("Chapter")
			elif item.begins_with(SLOT):
				_pick(SaveSlots.paths()[int(item.trim_prefix(SLOT)) - 1])


func _return_from_options() -> void:
	_front.show()
	_menu.active = true
	_menu._built_frame = Engine.get_process_frames()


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
