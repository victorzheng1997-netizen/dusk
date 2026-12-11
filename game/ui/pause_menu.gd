class_name PauseMenu
extends CanvasLayer
## Esc menu: Party, Case File, Save, Options, Back.

signal open_case_file

var _open := false
var _root: Control
var _menu: MenuList
var _detail: Label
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
	panel.add_theme_stylebox_override("panel", _style())
	_root.add_child(panel)
	_menu = MenuList.new()
	_menu.position = Vector2(6, 4)
	_menu.add_theme_constant_override("separation", 0)
	panel.add_child(_menu)
	_menu.chosen.connect(_on_chosen)
	var dpanel := Panel.new()
	dpanel.name = "Detail"
	dpanel.position = Vector2(8, 8)
	dpanel.size = Vector2(206, 74)
	dpanel.add_theme_stylebox_override("panel", _style())
	_root.add_child(dpanel)
	_detail = Label.new()
	_detail.position = Vector2(6, 4)
	_detail.size = Vector2(194, 66)
	_detail.modulate = Color(0.93, 0.9, 0.84)
	dpanel.add_child(_detail)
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
	match item:
		"Party":
			_show_detail("party", "\n".join(party_lines()))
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
	_detail.text = text
	_root.get_node("Detail").visible = true


func _draw_options() -> void:
	var o := Game.options
	var rows := [
		"Text speed   < %s >" % o.text_speed,
		"Volume       < %d%% >" % roundi(o.volume * 100),
		"Window       < %s >" % o.window,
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
		1:
			o.volume = clampf(snappedf(o.volume + d * 0.1, 0.1), 0.0, 1.0)
		2:
			o.window = Options.WINDOWS[posmod(Options.WINDOWS.find(o.window) + d, Options.WINDOWS.size())]
	o.apply(get_tree())
	o.save()
	_draw_options()


func _process(_d: float) -> void:
	if not _open or Engine.get_process_frames() == _opened_frame:
		return
	if _sub == "options":
		if Input.is_action_just_pressed("move_up"):
			_opt_index = posmod(_opt_index - 1, 3)
			_draw_options()
		elif Input.is_action_just_pressed("move_down"):
			_opt_index = posmod(_opt_index + 1, 3)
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
	if _sub != "" and (Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("confirm")):
		_sub = ""
		_root.get_node("Detail").visible = false
		return
	if Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause"):
		close()


func _style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#1c1b26f0")
	s.border_color = Color("#b8a88a")
	s.set_border_width_all(1)
	return s
