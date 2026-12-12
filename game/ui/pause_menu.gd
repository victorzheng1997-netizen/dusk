class_name PauseMenu
extends CanvasLayer
## Esc menu: Party, Case File, Save, Options, Back.

signal open_case_file

const LEVELS := ["volume", "music", "ambience", "effects"]
const GRAPHICS_ROW := 6  # After text speed, four levels and window.
const OPTION_COUNT := GRAPHICS_ROW + 1

var _open := false
var _root: Control
var _menu: MenuList
var _detail: Label
var _roster := preload("res://ui/party_roster.gd").new()
var _sub := ""  # "", "party", "options"
var _opt_index := 0
var _opened_frame := -1


func _ready() -> void:
	layer = 25
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var panel := Panel.new()
	panel.position = Vector2(220, 8)
	panel.size = Vector2(92, 74)
	panel.add_theme_stylebox_override("panel", UiArt.frame("menu_frame"))
	_root.add_child(panel)
	_menu = MenuList.new()
	_menu.position = Vector2(7, 6)
	_menu.add_theme_constant_override("separation", 0)
	panel.add_child(_menu)
	_menu.chosen.connect(_on_chosen)
	var dpanel := Panel.new()
	dpanel.name = "Detail"
	dpanel.position = Vector2(8, 8)
	dpanel.size = Vector2(206, 126)
	dpanel.add_theme_stylebox_override("panel", UiArt.frame("menu_frame"))
	_root.add_child(dpanel)
	_detail = Label.new()
	_detail.position = Vector2(8, 6)
	_detail.size = dpanel.size - 2 * _detail.position
	_detail.tab_stops = PackedFloat32Array([95])
	_detail.modulate = Color(0.93, 0.9, 0.84)
	dpanel.add_child(_detail)
	_roster.position = _detail.position
	_roster.size = _detail.size
	dpanel.add_child(_roster)
	var controls := Panel.new()
	controls.name = "Controls"
	controls.position = Vector2(8, 145)
	controls.size = Vector2(304, 27)
	controls.add_theme_stylebox_override("panel", UiArt.frame("nameplate"))
	_root.add_child(controls)
	var keys := Label.new()
	keys.text = "WASD   Move      Shift   Run      Z   Interact      C   Case file      X   Back"
	if Game.state.has_flag("prologue_pending"):
		keys.text = "WASD   Move      Shift   Run      Z   Interact      X   Back"
	keys.position = Vector2(6, 7)
	keys.size = Vector2(292, 13)
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keys.modulate = Color("#F3E5CC")
	controls.add_child(keys)
	_root.visible = false


func is_open() -> bool:
	return _open


func open() -> bool:
	if _open or Game.busy:
		return false
	_open = true
	_opened_frame = Engine.get_process_frames()
	Game.busy = true
	_sub = ""
	if Game.state.has_flag("prologue_pending"):
		_menu.set_items(["Save", "Options", "Back"])
	else:
		_menu.set_items(["Party", "Case File", "Save", "Options", "Back"])
	_menu.active = true
	_root.get_node("Detail").visible = false
	_root.visible = true
	return true


func close() -> void:
	if not _open:
		return
	_open = false
	_root.visible = false
	Game.busy = false


func party_lines() -> Array[String]:
	var out: Array[String] = []
	for c in Game.state.party:
		out.append("%s  Lv %d  HP %d/%d" % [c.display_name(), c.level, c.hp, c.max_hp()])
	return out


func _on_chosen(item: String) -> void:
	_roster.visible = item == "Party"
	_detail.visible = not _roster.visible
	match item:
		"Party":
			_roster.refresh(Game.state.party, party_lines())
			_show_detail("party", "")
		"Case File":
			close()
			open_case_file.emit()
		"Save":
			var err := Game.save_now()
			_show_detail("saved", "Saved." if err == OK else "Couldn't save: %s" % error_string(err))
		"Options":
			_opt_index = 0
			_sub = "options"
			_menu.active = false
			_root.get_node("Detail").visible = true
			_draw_options()
		"Back":
			close()


func _show_detail(kind: String, text: String) -> void:
	_sub = kind
	_menu.active = false
	_detail.text = text
	_root.get_node("Detail").visible = true


func _draw_options() -> void:
	var o := Game.options
	var rows := [
		"Text speed\t< %s >" % o.text_speed.capitalize(),
		"Master\t< %d%% >" % roundi(o.volume * 100),
		"Music\t< %d%% >" % roundi(o.music * 100),
		"Ambience\t< %d%% >" % roundi(o.ambience * 100),
		"Effects\t< %d%% >" % roundi(o.effects * 100),
		"Window\t< %s >" % {"x4": "1280 x 720", "x6": "1920 x 1080", "fullscreen": "Fullscreen"}[o.window],
		"Graphics\t< %s >" % o.graphics.capitalize(),
	]
	for i in rows.size():
		rows[i] = ("> " if i == _opt_index else "  ") + rows[i]
	_detail.text = "\n".join(rows) + "\n\nX to go back"


func _change_option(d: int) -> void:
	var o := Game.options
	match _opt_index:
		0:
			var keys := Options.SPEEDS.keys()
			o.text_speed = keys[posmod(keys.find(o.text_speed) + d, keys.size())]
		5:
			o.window = Options.WINDOWS[posmod(Options.WINDOWS.find(o.window) + d, Options.WINDOWS.size())]
		GRAPHICS_ROW:
			var presets := Options.GRAPHICS
			o.graphics = presets[posmod(presets.find(o.graphics) + d, presets.size())]
			o.apply_graphics(get_parent())
		_:
			var key: String = LEVELS[_opt_index - 1]
			o.set(key, clampf(snappedf(float(o.get(key)) + d * 0.1, 0.1), 0.0, 1.0))
	if _opt_index != GRAPHICS_ROW:
		o.apply(get_tree() if _opt_index == 5 else null)
	o.save()
	_draw_options()


func _process(_d: float) -> void:
	if not _open or Engine.get_process_frames() == _opened_frame:
		return
	if _sub == "options":
		if Input.is_action_just_pressed("move_up"):
			_opt_index = posmod(_opt_index - 1, OPTION_COUNT)
			_draw_options()
		elif Input.is_action_just_pressed("move_down"):
			_opt_index = posmod(_opt_index + 1, OPTION_COUNT)
			_draw_options()
		elif Input.is_action_just_pressed("move_left"):
			_change_option(-1)
		elif Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("confirm"):
			_change_option(1)
		elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause"):
			_sub = ""
			_menu.active = true
			_root.get_node("Detail").visible = false
		return
	if _sub != "" and (Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("confirm") or Input.is_action_just_pressed("pause")):
		_sub = ""
		_menu.active = true
		_menu._built_frame = Engine.get_process_frames()
		_root.get_node("Detail").visible = false
		return
	if Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause"):
		close()

