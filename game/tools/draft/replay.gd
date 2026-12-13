extends CanvasLayer
## THROWAWAY. Lets someone who has seen the prologue go straight to the
## funeral. X opens it during the first scene, and nothing asks them to.

signal picked(goodbye: int)

const MEMORIES := ["miss_kettle", "miss_pups", "miss_ada"]
## The last finished rehearsal. Playing Part 1 again saves over the rehearsal
## slot, so this is what remembers that it was ever finished.
const FINISHED := "user://prologue_draft_finished.json"
const STAY := "Keep playing"

var draft: Node
## The answer given last time, or -1 if no save remembers one.
var last := -1

var _hint := Label.new()
var _root := Control.new()
var _menu := MenuList.new()
var _tag := Label.new()
var _open := false
var _was_busy := false
var _could := false
var _opened_frame := -1
var _auto_for := 0.0


## What the first finished prologue among these saves says: empty if there is
## none, else the goodbye in it. Only reads, so any save is safe to ask.
static func recall(paths: Array) -> Dictionary:
	for path: String in paths:
		var state := SaveSystem.load_state(path) if path != "" else null
		if state and state.has_flag("prologue_done"):
			return {"goodbye": goodbye_in(state)}
	return {}


static func goodbye_in(state: GameStateData, otherwise := -1) -> int:
	for i in MEMORIES.size():
		if state.has_flag(MEMORIES[i]):
			return i
	return otherwise


static func remember(path: String, goodbye: int) -> void:
	var state := GameStateData.new()
	state.party.append(Creature.create("wick", 12))
	state.set_flag("prologue_done")
	if goodbye >= 0:
		state.set_flag(MEMORIES[goodbye])
	if SaveSystem.save(state, path) != OK:
		push_warning("couldn't remember the finished rehearsal")


## The answers as Rook gives them at the bus stop.
static func answers() -> Array:
	for op: Dictionary in Game.story.get("morning_goodbye", []):
		if op.op == "choice":
			return op.options.map(func(o): return o.text)
	return []


func _ready() -> void:
	layer = 30
	DialogueBox.style_body(_hint)
	_hint.text = "X   Skip to the funeral"
	_hint.add_theme_font_size_override("font_size", 12)
	_hint.position = Vector2(400, 12)
	_hint.size = Vector2(224, 20)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.modulate = Color(DialogueBox.TAN, 0.0)
	add_child(_hint)
	_build()


func is_open() -> bool:
	return _open


## While a line is up or Rook can walk. Never during a beat or a move, under
## the curtain or over another menu.
func can_open() -> bool:
	if _open or draft.part != 1 or draft.shade.modulate.a > 0.01:
		return false
	var room: Harbour = draft.room
	if not is_instance_valid(room) or get_tree().root.has_node("MapPassage"):
		return false
	if draft.is_moving() or room.dialogue.in_beat():
		return false
	return room.dialogue.is_open() or not Game.busy


func open() -> bool:
	if not can_open():
		return false
	_open = true
	_opened_frame = Engine.get_process_frames()
	_was_busy = Game.busy
	Game.busy = true
	# The line on screen waits where it is.
	draft.room.dialogue.process_mode = Node.PROCESS_MODE_DISABLED
	var rows := answers()
	_menu.set_items(rows + [STAY], [], rows[last] if last >= 0 else "")
	_menu.active = true
	_tag.visible = last >= 0
	_hint.hide()
	draft.hint.hide()
	_root.show()
	return true


## Back to exactly where they were.
func close() -> void:
	if not _open:
		return
	_root.hide()
	_hint.show()
	draft.hint.show()
	_menu.active = false
	# The press that closed this must not also turn the page underneath.
	await get_tree().process_frame
	draft.room.dialogue.process_mode = Node.PROCESS_MODE_INHERIT
	Game.busy = _was_busy
	_open = false


func _chosen(item: String) -> void:
	if item == STAY:
		close()
		return
	_menu.active = false
	picked.emit(_menu.index)


func _process(delta: float) -> void:
	if _open:
		if _tag.visible:
			_tag.position.y = _menu.position.y + (_menu.get_child(last) as Control).position.y
		if not _menu.active or Engine.get_process_frames() == _opened_frame:
			return
		if Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause"):
			close()
		elif draft.auto:
			_auto_pick(delta)
		return
	# X also closes the pause menu, so it has to have been free a frame ago.
	var could := can_open()
	if could and _could and (Input.is_action_just_pressed("cancel") or draft.auto):
		open()
	_could = could
	# Long enough to notice, then out of the picture. X still works.
	var shown: bool = could and draft.ended == ""
	_hint.modulate.a = move_toward(_hint.modulate.a, 1.0 if shown else 0.0, delta * 4.0)


func _auto_pick(delta: float) -> void:
	_auto_for += delta
	if _auto_for > (0.1 if draft.fast else 1.5):
		_menu.index = draft.goodbye
		_chosen(_menu.selected())


func _build() -> void:
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.hide()
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color("#100F1AA6")
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	var panel := Panel.new()
	panel.position = Vector2(104, 80)
	panel.size = Vector2(432, 180)
	panel.add_theme_stylebox_override("panel", UiArt.frame("menu_frame"))
	_root.add_child(panel)
	for row: Array in [["Skip to the funeral", 14, DialogueBox.GOLD],
			["What did Rook tell Ada they'd miss most?", 38, DialogueBox.CREAM]]:
		var words := Label.new()
		words.text = row[0]
		words.position = Vector2(20, row[1])
		words.modulate = row[2]
		panel.add_child(words)
	_menu.position = Vector2(20, 72)
	_menu.add_theme_constant_override("separation", 0)
	_menu.active = false
	panel.add_child(_menu)
	_menu.chosen.connect(_chosen)
	_tag.text = "Last time"
	_tag.size = Vector2(100, 20)
	_tag.position.x = 312
	_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tag.modulate = DialogueBox.TAN
	panel.add_child(_tag)
	var controls := Panel.new()
	controls.position = Vector2(16, 302)
	controls.size = Vector2(608, 42)
	controls.add_theme_stylebox_override("panel", UiArt.frame("nameplate"))
	_root.add_child(controls)
	var keys := Label.new()
	keys.text = "W / S   Move       Z   Select       X   Back"
	keys.position = Vector2(12, 9)
	keys.size = Vector2(584, 28)
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keys.modulate = DialogueBox.CREAM
	controls.add_child(keys)
