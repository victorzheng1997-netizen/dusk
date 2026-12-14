class_name PauseMenu
extends CanvasLayer
## Esc menu: Party, Case File, Conversation log, Save, Options, Music credits, Back.

signal open_case_file
signal open_log
signal party_changed

const LEVELS := ["volume", "music", "ambience", "effects"]
const SETTINGS := ["text_speed", "turn_zoom", "turn_arrow", "next_move", "exp_bar", "volume", "music", "ambience", "effects",
	"window", "resolution", "render_percent", "fps_limit", "vsync", "graphics"]
const TITLES := ["Text speed", "Turn zoom", "Turn arrow", "Enemy next move", "EXP in fights", "Master", "Music", "Ambience", "Effects",
	"Display mode", "Resolution", "Render scale", "Frame limit", "VSync", "Graphics"]

const ROW := 19
const DISPLAY_FROM := 9

const MUSIC_CREDITS := """Home Was You  /  Katabasis I
Scott Buckley    www.scottbuckley.com.au
CC BY 4.0    creativecommons.org/licenses/by/4.0/
Trimmed, faded and mixed for looping playback.

Moil    Ruskerdax
The Bard's Tale    RandomMind
Regret    Wolfgang_
CC0 1.0

Original score    Astra, Opus and Neon"""

var _open := false
var _root: Control
var _menu: MenuList
var _detail: Label
var _settings: Panel
var _rows: Array[Label] = []
var _values: Array[Label] = []
var _readout: Label
var _keys: Label
var _controls: String
var _roster := PartyRoster.new()
var _resting := preload("res://ui/resting_list.gd").new()
var _resting_note: Label
## Asking who makes room for the friend who just joined.
var _newcomer := false
var _sub := ""  # "", "party", "saved", "options"
var _opt_index := 0
var _opened_frame := -1


func _ready() -> void:
	layer = 25
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var panel := Panel.new()
	panel.position = Vector2(440, 16)
	panel.size = Vector2(184, 180)
	panel.add_theme_stylebox_override("panel", UiArt.frame("menu_frame"))
	_root.add_child(panel)
	_menu = MenuList.new()
	_menu.position = Vector2(15, 9)
	_menu.add_theme_constant_override("separation", 0)
	panel.add_child(_menu)
	_menu.chosen.connect(_on_chosen)
	var dpanel := Panel.new()
	dpanel.name = "Detail"
	dpanel.position = Vector2(16, 16)
	dpanel.size = Vector2(412, 252)
	dpanel.add_theme_stylebox_override("panel", UiArt.frame("menu_frame"))
	_root.add_child(dpanel)
	_detail = Label.new()
	_detail.position = Vector2(16, 12)
	_detail.size = dpanel.size - 2 * _detail.position
	_detail.modulate = Color(0.93, 0.9, 0.84)
	dpanel.add_child(_detail)
	_roster.position = _detail.position
	_roster.size = _detail.size
	dpanel.add_child(_roster)
	_build_resting()
	var controls := Panel.new()
	controls.name = "Controls"
	controls.position = Vector2(16, 302)
	controls.size = Vector2(608, 42)
	controls.add_theme_stylebox_override("panel", UiArt.frame("nameplate"))
	_root.add_child(controls)
	_keys = Label.new()
	_controls = "{move}   Move     {run}   Run     {confirm}   Interact     {case_file}   Case file     {log}   Log     {cancel}   Back"
	if Game.state.has_flag("prologue_pending"):
		_controls = "{move}   Move      {run}   Run      {confirm}   Interact      {log}   Log      {cancel}   Back"
	Controls.prompt(_keys, _controls)
	_keys.position = Vector2(12, 9)
	_keys.size = Vector2(584, 28)
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_keys.modulate = Color("#F3E5CC")
	controls.add_child(_keys)
	_build_settings()
	get_window().size_changed.connect(_update_readout, CONNECT_DEFERRED)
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
		_menu.set_items(["Conversation log", "Save", "Options", "Music credits", "Back"])
	else:
		_menu.set_items(["Party", "Case File", "Conversation log", "Save", "Options", "Music credits", "Back"])
	_menu.active = true
	_root.get_node("Detail").visible = false
	_settings.hide()
	_readout.get_parent().hide()
	_resting.get_parent().hide()
	_newcomer = false
	Controls.prompt(_keys, _controls)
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
		out.append("%s  Lv %d  HP %d/%d" % [c.own_name(), c.level, c.hp, c.max_hp()])
	return out


## After befriending someone with a full party: straight to who rests instead.
func open_newcomer() -> bool:
	if Game.state.resting.is_empty() or not open():
		return false
	_newcomer = true
	_on_chosen("Party")
	return true


## Straight to the party, from someone at Ada's.
func open_party() -> void:
	if not Game.state.resting.is_empty() and open():
		_on_chosen("Party")


func _first_to_rest() -> int:
	for i in Game.state.party.size():
		if Game.state.can_rest(i):
			return i
	return -1


## The party with the cursor on `member`, and the resting friends beside it
## with theirs on `rested`. -1 leaves a list without a cursor.
func _show_party(member: int, rested := -1) -> void:
	var s := Game.state
	if _newcomer:
		rested = s.resting.size() - 1
	_roster.selected = member
	_roster.refresh(s.party, party_lines())
	var swapping := member >= 0
	_resting.get_parent().visible = not s.resting.is_empty()
	if not swapping:
		_resting.refresh(s.resting, -1)
		_resting_note.text = "Trade places there, or anywhere Rook can rest."
		return
	_resting.refresh(s.resting, rested)
	if _newcomer:
		var friend: String = s.resting[-1].own_name()
		_resting_note.text = "Who goes home to Ada's so %s can come along?" % friend
		Controls.prompt(_keys, "{up_down}   Choose        {confirm}   Send home        {cancel}   Send %s home" % friend)
	else:
		_resting_note.text = "Wick always comes along." if rested < 0 else "Who takes %s's place?" % s.party[member].own_name()
		Controls.prompt(_keys, "{up_down}   Choose        {confirm}   Swap        {cancel}   Back")


## The party page while someone is resting: pick a member, then who replaces
## them. A newcomer is already picked.
func _run_party() -> void:
	var s := Game.state
	var choosing := _resting.selected >= 0 and not _newcomer
	var way := int(Input.is_action_just_pressed("move_down")) - int(Input.is_action_just_pressed("move_up"))
	if way and choosing:
		_resting.move(way)
	elif way:
		var i := _roster.selected
		for n in s.party.size():
			i = posmod(i + way, s.party.size())
			if s.can_rest(i):
				break
		_show_party(i)
	elif Input.is_action_just_pressed("confirm"):
		if choosing or _newcomer:
			s.swap(_roster.selected, _resting.selected)
			var done := _newcomer
			if done:
				close()
			else:
				_show_party(_roster.selected)
			party_changed.emit()
		else:
			_show_party(_roster.selected, 0)
	elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause"):
		if _newcomer:
			close()
		elif choosing:
			_show_party(_roster.selected)
		else:
			_leave_detail()


func _leave_detail() -> void:
	_sub = ""
	_menu.active = true
	_menu._built_frame = Engine.get_process_frames()
	_root.get_node("Detail").visible = false
	_resting.get_parent().hide()
	Controls.prompt(_keys, _controls)


func _build_resting() -> void:
	var panel := Panel.new()
	panel.position = Vector2(440, 16)
	panel.size = Vector2(184, 278)
	panel.add_theme_stylebox_override("panel", UiArt.frame("menu_frame"))
	_root.add_child(panel)
	var title := Label.new()
	title.text = "At Ada's"
	title.position = Vector2(12, 8)
	title.modulate = Color("#DBB795")
	panel.add_child(title)
	_resting.position = Vector2(10, 32)
	_resting.size = Vector2(164, 190)
	panel.add_child(_resting)
	_resting_note = Label.new()
	_resting_note.position = Vector2(12, 222)
	_resting_note.size = Vector2(160, 50)
	_resting_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_resting_note.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_resting_note.add_theme_font_size_override("font_size", 16)
	_resting_note.modulate = Color("#F3E5CC")
	panel.add_child(_resting_note)


func _on_chosen(item: String) -> void:
	_roster.visible = item == "Party"
	_detail.visible = not _roster.visible
	match item:
		"Party":
			_show_detail("party", "")
			_show_party(_first_to_rest() if not Game.state.resting.is_empty() and (_newcomer or Game.state.can_trade()) else -1)
		"Case File":
			close()
			open_case_file.emit()
		"Conversation log":
			close()
			open_log.emit()
		"Save":
			var err := Game.save_now()
			_show_detail("saved", _saved() if err == OK else "Couldn't save: %s" % error_string(err))
		"Options":
			_opt_index = 0
			_sub = "options"
			_menu.active = false
			_root.get_node("Detail").hide()
			_settings.show()
			_readout.get_parent().show()
			Controls.prompt(_keys, "{up_down}   Select        {left_right}   Change        {cancel}   Back")
			_draw_options()
		"Music credits":
			_show_detail("credits", MUSIC_CREDITS)
		"Back":
			close()


func _saved() -> String:
	var paths := SaveSlots.paths()
	return "Saved." if paths.size() == 1 else "Saved in slot %d." % (paths.find(Game.save_path) + 1)


func _show_detail(kind: String, text: String) -> void:
	_sub = kind
	_menu.active = false
	if kind == "credits":
		_detail.add_theme_font_size_override("font_size", 18)
	else:
		_detail.remove_theme_font_size_override("font_size")
	_detail.text = text
	_root.get_node("Detail").visible = true


func _build_settings() -> void:
	_settings = Panel.new()
	_settings.position = Vector2(16, 3)
	_settings.size = Vector2(412, 297)
	_settings.add_theme_stylebox_override("panel", UiArt.frame("menu_frame"))
	_root.add_child(_settings)
	for i in SETTINGS.size():
		var row := Label.new()
		row.text = TITLES[i]
		row.position = Vector2(16, 4 + i * ROW + (5 if i >= DISPLAY_FROM else 0))
		row.add_theme_font_size_override("font_size", 17)
		row.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_settings.add_child(row)
		row.size = Vector2(380, ROW)
		_rows.append(row)
		var value := Label.new()
		value.position = Vector2(177, 0)
		value.add_theme_font_size_override("font_size", 17)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(value)
		value.size = Vector2(200, ROW)
		_values.append(value)
	var rule := ColorRect.new()
	rule.position = Vector2(18, 6 + DISPLAY_FROM * ROW)
	rule.size = Vector2(376, 1)
	rule.color = Color("#57596D")
	_settings.add_child(rule)
	var info := Panel.new()
	info.position = Vector2(440, 200)
	info.size = Vector2(184, 94)
	info.add_theme_stylebox_override("panel", UiArt.frame("menu_frame"))
	_root.add_child(info)
	_readout = Label.new()
	_readout.position = Vector2(8, 3)
	_readout.size = Vector2(168, 88)
	_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_readout.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_readout.modulate = Color("#DBB795")
	info.add_child(_readout)


func _update_readout() -> void:
	if _sub != "options":
		return
	var win := get_window()
	var output := Options.output_size(win)
	var world := Vector2i((Vector2(output) * win.scaling_3d_scale).round())
	_readout.text = "3D render\n%d x %d\nOutput\n%d x %d" % [world.x, world.y, output.x, output.y]


func _draw_options() -> void:
	var o := Game.options
	for i in SETTINGS.size():
		var key: String = SETTINGS[i]
		var value = o.get(key)
		var caption: String
		match key:
			"volume", "music", "ambience", "effects": caption = "%d%%" % roundi(value * 100)
			"render_percent": caption = "%d%%" % value
			"fps_limit": caption = "%d fps" % value if value else "Unlimited"
			"vsync", "turn_zoom", "turn_arrow", "next_move", "exp_bar": caption = "On" if value else "Off"
			"resolution": caption = value
			_: caption = value.capitalize()
		var current := i == _opt_index
		UiArt.set_cursor(_rows[i], current)
		_rows[i].modulate = Color("#F8C786") if current else Color("#F3E5CC")
		_values[i].text = "<  %s  >" % caption if current else caption
	_update_readout()


func _change_option(d: int) -> void:
	var o := Game.options
	var key: String = SETTINGS[_opt_index]
	if key in LEVELS:
		o.set(key, clampf(snappedf(float(o.get(key)) + d * 0.1, 0.1), 0.0, 1.0))
		o.apply(null)
	else:
		var choices := Options.choices(key)
		o.set(key, choices[posmod(choices.find(o.get(key)) + d, choices.size())])
		match key:
			"window", "resolution": o.apply_display(get_window())
			"render_percent": o.sync_render_size(get_window())
			"fps_limit", "vsync": o.apply_pacing()
			"graphics": o.apply_graphics(get_parent())
	o.save()
	_draw_options()


func _process(_d: float) -> void:
	if not _open or Engine.get_process_frames() == _opened_frame:
		return
	if _sub == "options":
		if Input.is_action_just_pressed("move_up"):
			_opt_index = posmod(_opt_index - 1, SETTINGS.size())
			_draw_options()
		elif Input.is_action_just_pressed("move_down"):
			_opt_index = posmod(_opt_index + 1, SETTINGS.size())
			_draw_options()
		elif Input.is_action_just_pressed("move_left"):
			_change_option(-1)
		elif Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("confirm"):
			_change_option(1)
		elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause"):
			_settings.hide()
			_readout.get_parent().hide()
			Controls.prompt(_keys, _controls)
			_sub = ""
			_menu.active = true
			_root.get_node("Detail").visible = false
		return
	if _sub == "party" and _roster.selected >= 0:
		_run_party()
		return
	if _sub != "" and (Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("confirm") or Input.is_action_just_pressed("pause")):
		_leave_detail()
		return
	if Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause"):
		close()

