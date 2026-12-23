class_name ConversationLog
extends CanvasLayer
## Everything said lately, to scroll back through. The scene underneath keeps
## its place. DialogueBox owns this and opens it.

signal closed

const PANEL := Rect2(84, 16, 472, 278)
const WORDS := Rect2(20, 10, 436, 258)
const ROW := 20.0
const KEYS := "{up_down}   Scroll        {left_right}   Page        {cancel}   Back"
const PAGE := 220.0
## Pixels a second while a direction is held, and how long before that starts.
const SPEED := 340.0
const HOLD := 0.28
const DIRECTIONS := {"move_up": -1.0, "move_down": 1.0}

var keys := Label.new()

var _root := Control.new()
var _text := RichTextLabel.new()
var _opened_frame := -1
var _held := 0.0


func _ready() -> void:
	layer = 26  # Above the words, the case file and the pause menu.
	_build()
	_root.hide()


func is_open() -> bool:
	return _root.visible


func open(entries: Array) -> void:
	_opened_frame = Engine.get_process_frames()
	_held = 0.0
	_root.show()
	for style in ["normal", "italics"]:
		_text.add_theme_font_size_override(style + "_font_size", Tv.pt(DialogueBox.FONT_SIZE - 1))
	Controls.prompt(keys, KEYS)
	_text.text = page(entries)
	# Start on the newest line.
	_text.scroll_to_line(maxi(_text.get_line_count() - 1, 0))


func close() -> void:
	if not is_open():
		return
	_root.hide()
	_text.text = ""
	closed.emit()


func bar() -> VScrollBar:
	return _text.get_v_scroll_bar()


## What is written on the page, without its markup.
func words() -> String:
	return _text.get_parsed_text()


static func page(entries: Array) -> String:
	var out := PackedStringArray()
	var who := ""
	for e: Dictionary in entries:
		var said := DialogueBox.markup(e.text)
		match e.kind:
			"break":
				who = ""
				if not out.is_empty():
					out.append("[center][color=#8A7A70]·  ·  ·[/color][/center]")
				continue
			"line":
				# One name for a run of lines from the same person.
				if e.who != who:
					out.append("[color=#%s][font_size=%d]%s[/font_size][/color]\n%s" % [
						DialogueBox.GOLD.to_html(false), Tv.pt(11), e.who.to_upper(), said])
				else:
					out.append(said)
				who = e.who
				continue
			"choice":
				out.append("[indent][color=#%s]›  %s[/color][/indent]" % [DialogueBox.GOLD.to_html(false), said])
			_:
				out.append("[color=#%s][i]%s[/i][/color]" % [DialogueBox.TAN.to_html(false), said])
		who = ""
	if out.is_empty():
		return "[color=#%s][i]Nobody has said anything yet.[/i][/color]" % DialogueBox.TAN.to_html(false)
	return "\n[font_size=5]\n[/font_size]".join(out)


func _process(delta: float) -> void:
	if not is_open() or Engine.get_process_frames() == _opened_frame:
		return
	for action in ["log", "cancel", "pause"]:
		if Input.is_action_just_pressed(action):
			close()
			return
	if Input.is_action_just_pressed("move_left"):
		bar().value -= PAGE
	elif Input.is_action_just_pressed("move_right"):
		bar().value += PAGE
	var way := 0.0
	for action in DIRECTIONS:
		if Input.is_action_just_pressed(action):
			bar().value += ROW * DIRECTIONS[action]
			_held = 0.0
		if Input.is_action_pressed(action):
			way += DIRECTIONS[action]
	_held = _held + delta if way != 0.0 else 0.0
	if _held > HOLD:
		bar().value += way * SPEED * delta


func _build() -> void:
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color("#100F1AA6")
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	var panel := Panel.new()
	panel.position = PANEL.position
	panel.size = PANEL.size
	panel.add_theme_stylebox_override("panel", UiArt.frame("menu_frame"))
	_root.add_child(panel)
	_text.position = WORDS.position
	_text.size = WORDS.size
	_text.bbcode_enabled = true
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_override("normal_font", DialogueBox.type_face(DialogueBox.FONT))
	_text.add_theme_font_override("italics_font", DialogueBox.type_face(DialogueBox.ITALIC))
	_text.add_theme_color_override("default_color", DialogueBox.CREAM)
	panel.add_child(_text)
	for part in ["scroll", "scroll_focus", "grabber", "grabber_highlight", "grabber_pressed"]:
		var slim := StyleBoxFlat.new()
		slim.bg_color = Color("#57596D66") if part.begins_with("scroll") else DialogueBox.TAN
		slim.content_margin_left = 1.5
		slim.content_margin_right = 1.5
		bar().add_theme_stylebox_override(part, slim)
	var controls := Panel.new()
	controls.position = Vector2(16, 302)
	controls.size = Vector2(608, 42)
	controls.add_theme_stylebox_override("panel", UiArt.frame("nameplate"))
	_root.add_child(controls)
	keys.position = Vector2(12, 9)
	keys.size = Vector2(584, 28)
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keys.modulate = DialogueBox.CREAM
	controls.add_child(keys)
	Controls.prompt(keys, KEYS)
