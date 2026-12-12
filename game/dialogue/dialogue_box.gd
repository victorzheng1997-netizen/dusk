class_name DialogueBox
extends CanvasLayer
## Shows .dlg dialogue: painted portrait, name, typed text, choices and the
## "Case file updated" toast. Holds Game.busy for the whole run.

signal closed(label: String)
signal request_battle(id: String)
signal request_befriend(species: String, level: int)
signal request_pose(actor: String, pose: String)
signal request_sound(cue: String)
signal request_icon(actor: String, icon: String)

const BOX_RECT := Rect2(8, 232, 624, 120)
const PORTRAIT_SIZE := 112
const CHOICE_DELAY := 0.25
const TOAST_TIME := 2.5

var _runner: DlgRunner
var _label := ""
var _open := false
var _waiting_battle := false
var _choice_options: Array = []
var _choice_index := 0
var _choice_shown_at := 0.0
var _opened_frame := -1
var _typed := 0.0
var _portrait_path := ""
var _toast_left := 0.0

var _root: Control
var _frame: Panel
var _portrait: TextureRect
var _name: Label
var _text: Label
var _choices: VBoxContainer
var _choice_panel: Panel
var _toast: Label
var ending: EndingCard


func _ready() -> void:
	layer = 10
	_build()
	ending = EndingCard.new()
	add_child(ending)
	_root.visible = false
	_toast.visible = false


func is_open() -> bool:
	return _open


func waiting_for_battle() -> bool:
	return _waiting_battle


func begin(label: String) -> bool:
	if _open or not Game.story.has(label):
		return false
	_runner = DlgRunner.new(Game.story, Game.state)
	if not _runner.start(label):
		return false
	_label = label
	_open = true
	_opened_frame = Engine.get_process_frames()
	Game.busy = true
	_root.visible = true
	_next()
	return true


## Awaitable: runs a whole dialogue.
func run(label: String) -> void:
	if begin(label) and _open:
		await closed


## The confirm seam: finish typing, else move on. Never picks a choice.
func advance() -> void:
	if not _open or _waiting_battle or choice_pending():
		return
	if _typing():
		_text.visible_characters = -1
		return
	_next()


func choose(i: int) -> void:
	if not choice_pending() or i < 0 or i >= _choice_options.size():
		return
	_runner.choose(i)
	_choice_options = []
	_choice_panel.visible = false
	_next()


## Called by the battle flow. An optional label replaces the rest of the
## current dialogue.
func resume(label := "") -> void:
	if not _waiting_battle:
		return
	_waiting_battle = false
	_root.visible = true
	if label != "":
		_runner = DlgRunner.new(Game.story, Game.state)
		if not _runner.start(label):
			_close()
			return
	_next()


func choice_pending() -> bool:
	return not _choice_options.is_empty()


func speaker_name() -> String:
	return _name.text


func visible_text() -> String:
	if _text.visible_characters < 0:
		return _text.text
	return _text.text.substr(0, _text.visible_characters)


func portrait_path() -> String:
	return _portrait_path


func toast_visible() -> bool:
	return _toast.visible


func _next() -> void:
	if ending.visible:
		ending.dismiss()
		_root.show()
	while true:
		var e := _runner.next()
		match e.t:
			"line":
				_show(e.speaker, e.mood, e.text)
				return
			"narr":
				_show("", "", e.text)
				if e.get("card", false):
					_text.visible_characters = -1
					_root.hide()
					_toast.hide()
					ending.present(e.text)
				return
			"choice":
				_show_choices(e.options)
				return
			"clue":
				Game.clue_added.emit(e.id)
				show_toast("C   Case file updated")
			"battle":
				_waiting_battle = true
				_root.visible = false
				request_battle.emit(e.id)
				return
			"befriend":
				request_befriend.emit(e.species, e.level)
			"pose":
				request_pose.emit(e.actor, e.pose)
			"sound":
				request_sound.emit(e.id)
			"icon":
				request_icon.emit(e.actor, e.icon)
			"end":
				_close()
				return


func _show(speaker: String, mood: String, text: String) -> void:
	var info := GameData.speaker(speaker) if speaker != "" else {}
	_name.text = info.get("name", speaker.capitalize()) if speaker != "" else ""
	if speaker != "wick" and not GameData.species(speaker).is_empty():
		_name.text = ""  # Behaviour under a portrait, with no spoken attribution.
	_portrait_path = _find_portrait(info.get("portrait_dir", ""), speaker, mood)
	_portrait.texture = load(_portrait_path) if _portrait_path != "" else null
	_portrait.visible = _portrait_path != ""
	var left := 16 + PORTRAIT_SIZE + 12 if _portrait.visible else 20
	_name.position.x = BOX_RECT.position.x + left
	_text.position.x = BOX_RECT.position.x + left
	_text.size.x = BOX_RECT.size.x - left - 16
	_text.position.y = BOX_RECT.position.y + (32 if _name.text != "" else 12)
	_text.size.y = 80 if _name.text != "" else 100
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if _name.text == "" else VERTICAL_ALIGNMENT_TOP
	_text.text = text
	_text.visible_characters = 0
	_typed = 0.0


func _find_portrait(dir: String, speaker: String, mood: String) -> String:
	if dir == "":
		return ""
	for m in [mood, "neutral"]:
		var p := "%s/%s_%s.png" % [dir, speaker, m]
		if ResourceLoader.exists(p):
			return p
	return ""


func _show_choices(options: Array) -> void:
	_choice_options = options
	_choice_index = 0
	_choice_shown_at = Time.get_ticks_msec() / 1000.0
	for c in _choices.get_children():
		c.free()
	for o in options:
		var l := Label.new()
		style_body(l)
		l.text = o.text
		_choices.add_child(l)
	var content := _choices.get_combined_minimum_size()
	var h := content.y + 20
	var w := maxf(360, content.x + 44)
	_choice_panel.size = Vector2(w, h)
	_choice_panel.position = Vector2(BOX_RECT.end.x - w, BOX_RECT.position.y - h - 4)
	_choice_panel.visible = true
	_text.visible_characters = -1
	_highlight()


func _highlight() -> void:
	for i in _choices.get_child_count():
		var l: Label = _choices.get_child(i)
		var t: String = _choice_options[i].text
		l.text = t
		UiArt.set_cursor(l, i == _choice_index)
		l.modulate = Color(1, 0.85, 0.55) if i == _choice_index else Color(0.8, 0.78, 0.74)


func show_toast(message: String) -> void:
	_toast.text = message
	_toast.visible = true
	_toast_left = TOAST_TIME


func _close() -> void:
	ending.dismiss()
	_open = false
	_waiting_battle = false
	_choice_options = []
	_choice_panel.visible = false
	_root.visible = false
	Game.busy = false
	closed.emit(_label)


func _typing() -> bool:
	return _text.visible_characters >= 0 and _text.visible_characters < _text.text.length()


func _process(delta: float) -> void:
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_toast.visible = false
	if not _open or _waiting_battle:
		return
	if _typing():
		_typed += delta * Game.options.text_cps()
		_text.visible_characters = mini(int(_typed), _text.text.length())
	if Engine.get_process_frames() == _opened_frame:
		return
	if choice_pending():
		if Input.is_action_just_pressed("move_up"):
			_choice_index = posmod(_choice_index - 1, _choice_options.size())
			_highlight()
		elif Input.is_action_just_pressed("move_down"):
			_choice_index = posmod(_choice_index + 1, _choice_options.size())
			_highlight()
		elif Input.is_action_just_pressed("confirm") and Time.get_ticks_msec() / 1000.0 - _choice_shown_at >= CHOICE_DELAY:
			choose(_choice_index)
	elif Input.is_action_just_pressed("confirm"):
		advance()


static func style_body(label: Label) -> void:
	label.add_theme_font_override("font", ThemeDB.fallback_font)
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_constant_override("line_spacing", 0)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_frame = Panel.new()
	_frame.position = BOX_RECT.position
	_frame.size = BOX_RECT.size
	_frame.add_theme_stylebox_override("panel", UiArt.frame("dialogue_frame"))
	_root.add_child(_frame)
	_portrait = TextureRect.new()
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.position = BOX_RECT.position + Vector2(12, 4)
	_portrait.size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	_root.add_child(_portrait)
	_name = Label.new()
	_name.position = BOX_RECT.position + Vector2(140, 6)
	_name.add_theme_font_size_override("font_size", 22)
	_name.modulate = Color(0.95, 0.75, 0.45)
	_root.add_child(_name)
	_text = Label.new()
	style_body(_text)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.position = BOX_RECT.position + Vector2(140, 32)
	_text.size = Vector2(464, 80)
	_text.modulate = Color(0.93, 0.9, 0.84)
	_root.add_child(_text)
	_choice_panel = Panel.new()
	_choice_panel.add_theme_stylebox_override("panel", UiArt.frame("menu_frame"))
	_choice_panel.visible = false
	_root.add_child(_choice_panel)
	_choices = VBoxContainer.new()
	_choices.position = Vector2(14, 9)
	_choices.add_theme_constant_override("separation", 0)
	_choice_panel.add_child(_choices)
	_toast = Label.new()
	_toast.position = Vector2(292, 12)
	_toast.size.x = 328
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_toast.modulate = Color(0.95, 0.8, 0.5)
	add_child(_toast)
