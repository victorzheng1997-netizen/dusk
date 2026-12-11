class_name CaseFileUI
extends CanvasLayer
## The case file: clue list, clue text, and deductions by pairing clues.
## Opens only when the game is idle and holds Game.busy while open.

signal deduction_dialogue(label: String)

const PAPER := Color("#d9ccb0")
const INK := Color("#2b241f")
const FADED := Color("#6d6152")
const MARK := Color("#8a3b22")
const NO_LINK := "That doesn't connect."

var _open := false
var _opened_frame := -1
var _index := 0
var _marked: Array[String] = []
var _message := ""
var _message_left := 0.0
var _pending_label := ""

var _root: Control
var _list: VBoxContainer
var _title: Label
var _body: Label
var _source: Label
var _hint: Label
var _msg: Label
var _card: Panel
var _card_title: Label
var _card_text: Label


func _ready() -> void:
	layer = 20
	_build()
	_root.visible = false


func is_open() -> bool:
	return _open


func open() -> bool:
	if _open or Game.busy:
		return false
	_open = true
	_opened_frame = Engine.get_process_frames()
	Game.busy = true
	_index = 0
	_marked.clear()
	_message = ""
	_card.visible = false
	_root.visible = true
	_refresh()
	return true


func close() -> void:
	if not _open:
		return
	_open = false
	_root.visible = false
	Game.busy = false


func clues() -> Array[String]:
	return Game.state.case_file.clues


func select(i: int) -> void:
	if clues().is_empty():
		return
	_index = clampi(i, 0, clues().size() - 1)
	_refresh()


## Marks or unmarks the selected clue. At most two are marked.
func mark() -> void:
	if clues().is_empty():
		return
	var id: String = clues()[_index]
	if _marked.has(id):
		_marked.erase(id)
	elif _marked.size() < 2:
		_marked.append(id)
	_refresh()


func marked() -> Array[String]:
	return _marked


func confirm_marked() -> String:
	if _marked.size() != 2:
		return ""
	var id := submit_pair(_marked[0], _marked[1])
	_marked.clear()
	_refresh()
	return id


## The deduction seam: try a pair, show the result, no penalty on a miss.
func submit_pair(a: String, b: String) -> String:
	var id := Game.make_deduction(a, b)
	if id == "":
		_set_message(NO_LINK)
		return ""
	for d in GameData.deductions():
		if d.id == id:
			_set_message(d.title)
			_card_title.text = d.title
			_card_text.text = d.text
			_card.visible = true
	var label := "deduce_" + id
	_pending_label = label if Game.story.has(label) else ""
	return id


func card_visible() -> bool:
	return _card.visible


## The player has read the deduction card: hand over to its dialogue.
func dismiss_card() -> void:
	_card.visible = false
	if _pending_label != "":
		var label := _pending_label
		_pending_label = ""
		deduction_dialogue.emit(label)


func message() -> String:
	return _message


func _set_message(m: String) -> void:
	_message = m
	_msg.text = m
	_message_left = 2.5


func _process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_msg.text = ""
	if not _open or Engine.get_process_frames() == _opened_frame:
		return
	if _card.visible:
		if Input.is_action_just_pressed("confirm") or Input.is_action_just_pressed("cancel"):
			dismiss_card()
		return
	if Input.is_action_just_pressed("cancel"):
		if _marked.is_empty():
			close()
		else:
			_marked.pop_back()
			_refresh()
	elif Input.is_action_just_pressed("case_file") or Input.is_action_just_pressed("pause"):
		close()
	elif Input.is_action_just_pressed("move_up"):
		select(_index - 1)
	elif Input.is_action_just_pressed("move_down"):
		select(_index + 1)
	elif Input.is_action_just_pressed("confirm"):
		if _marked.size() == 2:
			confirm_marked()
		else:
			mark()


func _refresh() -> void:
	for c in _list.get_children():
		c.free()
	var cs := clues()
	for i in cs.size():
		var info := GameData.clue(cs[i])
		var l := Label.new()
		var tag := "* " if _marked.has(cs[i]) else "  "
		l.text = ("> " if i == _index else "  ") + tag + info.get("title", cs[i])
		l.modulate = MARK if _marked.has(cs[i]) else (INK if i == _index else FADED)
		l.clip_text = true
		l.custom_minimum_size = Vector2(130, 0)
		_list.add_child(l)
	if cs.is_empty():
		_title.text = "No clues yet."
		_body.text = ""
		_source.text = ""
	else:
		var info := GameData.clue(cs[_index])
		_title.text = info.get("title", "")
		_body.text = info.get("text", "")
		_source.text = "Source: " + info.get("source", "")
	match _marked.size():
		0:
			_hint.text = "Z mark a clue   X close"
		1:
			_hint.text = "Mark a second clue to connect"
		2:
			_hint.text = "Z connect these two   X unmark"


func _label(parent: Node, pos: Vector2, size: Vector2, color: Color, wrap := false) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.modulate = color
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	var paper := Panel.new()
	paper.position = Vector2(12, 10)
	paper.size = Vector2(296, 160)
	var st := StyleBoxFlat.new()
	st.bg_color = PAPER
	st.border_color = Color("#8c7b62")
	st.set_border_width_all(1)
	paper.add_theme_stylebox_override("panel", st)
	_root.add_child(paper)
	var head := _label(paper, Vector2(8, 4), Vector2(200, 12), INK)
	head.text = "CASE FILE  -  Ada Morrow"
	var rule := ColorRect.new()
	rule.color = Color("#8c7b62")
	rule.position = Vector2(8, 17)
	rule.size = Vector2(280, 1)
	paper.add_child(rule)
	_list = VBoxContainer.new()
	_list.position = Vector2(6, 22)
	_list.add_theme_constant_override("separation", 1)
	paper.add_child(_list)
	var split := ColorRect.new()
	split.color = Color("#b3a284")
	split.position = Vector2(142, 22)
	split.size = Vector2(1, 116)
	paper.add_child(split)
	_title = _label(paper, Vector2(150, 22), Vector2(138, 12), INK)
	_body = _label(paper, Vector2(150, 36), Vector2(138, 80), INK, true)
	_source = _label(paper, Vector2(150, 124), Vector2(138, 12), FADED)
	_hint = _label(paper, Vector2(8, 144), Vector2(200, 12), FADED)
	_msg = _label(paper, Vector2(150, 144), Vector2(140, 12), MARK)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_card = Panel.new()
	_card.position = Vector2(48, 40)
	_card.size = Vector2(224, 96)
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color("#efe6d0")
	cs.border_color = MARK
	cs.set_border_width_all(2)
	_card.add_theme_stylebox_override("panel", cs)
	_card.visible = false
	_root.add_child(_card)
	var kicker := _label(_card, Vector2(10, 6), Vector2(200, 12), MARK)
	kicker.text = "DEDUCTION"
	_card_title = _label(_card, Vector2(10, 20), Vector2(204, 12), INK)
	_card_text = _label(_card, Vector2(10, 34), Vector2(204, 58), INK, true)
