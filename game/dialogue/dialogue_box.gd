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

const FONT_SIZE := 17
const COMMA_PAUSE := 0.12
const STOP_PAUSE := 0.28
const GESTURE_BEAT := 0.3
const EASE_IN := 0.18
const EASE_OUT := 0.14
const SWAP := 0.12
const DROP := 12.0
const DIMMED := Color(0.42, 0.42, 0.5)
const ROOKS := ["rook", "young_rook"]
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
## Seconds until the next character. Holds the breaths and gesture beats.
var _until_next := 0.0
var _gestured := false
## Returns the screen rectangles of people a menu should leave in view.
var people := Callable()
var _portrait_path := ""
var _toast_left := 0.0
## Portrait last shown on each side of this conversation. Rook's side is true.
var _cast := {}
var _speaker := ""

var _root: Control
var _slots := {}
var _marker: TextureRect
var _marker_home := Vector2.ZERO
var _ease: Tween
var _swap: Tween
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
	_gestured = false
	_cast.clear()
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
					_hide_now()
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
				_ease_out()
				request_battle.emit(e.id)
				return
			"befriend":
				request_befriend.emit(e.species, e.level)
			"pose":
				_gestured = true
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
	var left := speaker in ROOKS
	if speaker != "":
		_cast[left] = _portrait_path
		if not left and _portrait_path != "" and not _cast.has(true):
			var rook := "young_rook" if Game.state.has_flag("prologue_pending") else "rook"
			_cast[true] = _find_portrait(GameData.speaker(rook).portrait_dir, rook, "neutral")
	_place(speaker, left)
	_text.text = text
	_text.visible_characters = 0
	_until_next = GESTURE_BEAT if _gestured else 0.0
	_gestured = false
	# Let the box settle, or the portraits change over, before the words.
	if not _root.visible or _root.modulate.a < 0.5:
		_until_next = maxf(_until_next, EASE_IN)
	elif speaker != _speaker:
		_until_next = maxf(_until_next, SWAP)
	_speaker = speaker
	_ease_in()


func _place(speaker: String, left: bool) -> void:
	var l := DialogueLayout.narration()
	if speaker != "":
		l = DialogueLayout.speech(_portrait_path != "")
	_text.position = l.text.position
	_text.size = l.text.size
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if speaker == "" else VERTICAL_ALIGNMENT_TOP
	_text.modulate = Color("#DBB795") if speaker == "" else Color("#F3E5CC")
	_name.visible = _name.text != ""
	_name.position = l.name.position
	_name.size = l.name.size
	_marker_home = l.marker
	if _swap:
		_swap.kill()
	var settled := _root.visible and _root.modulate.a > 0.5
	if settled:
		_swap = create_tween().set_parallel()
	for side: bool in _slots:
		var slot: Control = _slots[side]
		var path: String = _cast.get(side, "")
		var talking := side == left
		var shown := speaker != "" and path != ""
		if shown:
			slot.get_node("Face").texture = load(path)
		var tint := Color.WHITE if talking else DIMMED
		tint.a = 1.0 if shown else 0.0
		if settled:
			_swap.tween_property(slot, "modulate", tint, SWAP)
		else:
			slot.modulate = tint


func _ease_in() -> void:
	if not _root.visible:
		_root.modulate.a = 0.0
		_root.position.y = DROP
	_root.visible = true
	_move_root(1.0, 0.0, EASE_IN)


func _ease_out() -> void:
	_marker.hide()
	if not _root.visible:
		return
	_move_root(0.0, DROP, EASE_OUT)
	_ease.chain().tween_callback(_root.hide)


func _move_root(alpha: float, drop: float, time: float) -> void:
	if _ease:
		_ease.kill()
	_ease = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_ease.tween_property(_root, "modulate:a", alpha, time)
	_ease.tween_property(_root, "position:y", drop, time)


func _hide_now() -> void:
	if _ease:
		_ease.kill()
	_root.modulate.a = 0.0
	_root.hide()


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
	_highlight()  # Adds the cursor gutter, so measure after it.
	var size := _choices.get_combined_minimum_size() + Vector2(24, 18)
	_choice_panel.size = size
	_choice_panel.position = DialogueLayout.menu(size, people.call() if people.is_valid() else [])
	_choice_panel.visible = true
	_text.visible_characters = -1
	_ease_in()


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
	_ease_out()
	Game.busy = false
	closed.emit(_label)


func _typing() -> bool:
	return _text.visible_characters >= 0 and _text.visible_characters < _text.text.length()


## The breath after a character. Only where the sentence carries on.
static func pause_after(text: String, i: int) -> float:
	if i + 1 >= text.length() or text[i + 1] != " ":
		return 0.0
	var mark := text[i]
	if mark in ["\"", "'"] and i > 0:
		mark = text[i - 1]
	if mark in [".", "!", "?"]:
		return STOP_PAUSE
	return COMMA_PAUSE if mark in [",", ";", ":"] else 0.0


func _type(delta: float) -> void:
	var cps: float = Game.options.text_cps()
	_until_next -= delta
	while _until_next <= 0.0 and _typing():
		var i := _text.visible_characters
		_text.visible_characters += 1
		_until_next += 1.0 / cps + pause_after(_text.text, i) * minf(1.0, 45.0 / cps)


func _process(delta: float) -> void:
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_toast.visible = false
	if not _open or _waiting_battle:
		return
	if _typing():
		_type(delta)
	_marker.visible = not _typing() and not choice_pending() and not ending.visible
	if _marker.visible:
		_marker.position = _marker_home + Vector2(0, Time.get_ticks_msec() / 400 % 2)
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


func _portrait_slot(left: bool) -> Control:
	var slot := Control.new()
	var area := DialogueLayout.portrait(left)
	slot.position = area.position
	slot.size = area.size
	slot.modulate.a = 0.0
	var face := TextureRect.new()
	face.name = "Face"
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.flip_h = not left  # Every portrait is painted facing right.
	face.position = Vector2(3, 3)
	face.size = area.size - Vector2(6, 6)
	slot.add_child(face)
	var border := Panel.new()
	var style := UiArt.frame("menu_frame")
	style.draw_center = false
	border.add_theme_stylebox_override("panel", style)
	border.size = area.size
	slot.add_child(border)
	_root.add_child(slot)
	return slot


func _shade() -> TextureRect:
	var wash := GradientTexture2D.new()
	wash.gradient = Gradient.new()
	wash.gradient.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	wash.gradient.colors = PackedColorArray([Color("#14172500"), Color("#141725E6"), Color("#141725")])
	wash.fill_to = Vector2(0, 1)
	wash.width = 1
	wash.height = int(DialogueLayout.SHADE.size.y)
	var shade := TextureRect.new()
	shade.texture = wash
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.position = DialogueLayout.SHADE.position
	shade.size = DialogueLayout.SHADE.size
	return shade


static func style_body(label: Label) -> void:
	label.add_theme_font_override("font", ThemeDB.fallback_font)
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_constant_override("line_spacing", 0)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.add_child(_shade())
	for left: bool in [true, false]:
		_slots[left] = _portrait_slot(left)
	_text = Label.new()
	style_body(_text)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Lay the whole line out first, so a word never hops rows as it types.
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_root.add_child(_text)
	_name = Label.new()
	style_body(_name)
	var bold := FontVariation.new()
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.5
	_name.add_theme_font_override("font", bold)
	_name.add_theme_font_size_override("font_size", 15)
	_name.add_theme_color_override("font_color", Color("#F8C786"))
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_root.add_child(_name)
	_marker = TextureRect.new()
	_marker.texture = load(UiArt.DIR + "cursor.png")
	_marker.rotation = PI / 2
	_marker.scale = Vector2(1.5, 1.5)
	_marker.hide()
	_root.add_child(_marker)
	_choice_panel = Panel.new()
	_choice_panel.add_theme_stylebox_override("panel", UiArt.frame("menu_frame"))
	_choice_panel.visible = false
	_root.add_child(_choice_panel)
	_choices = VBoxContainer.new()
	_choices.position = Vector2(11, 9)
	_choices.add_theme_constant_override("separation", 1)
	_choice_panel.add_child(_choices)
	_toast = Label.new()
	style_body(_toast)
	_toast.position = Vector2(292, 12)
	_toast.size.x = 328
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_toast.modulate = Color(0.95, 0.8, 0.5)
	add_child(_toast)
