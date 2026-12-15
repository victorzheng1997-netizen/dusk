class_name MenuList
extends VBoxContainer
## A keyboard list of text items with a cursor. Disabled items are greyed
## and skipped.

signal focused(item: String)
signal chosen(item: String)

var items: Array[String] = []
var disabled := {}
var index := 0
var active := true
var _built_frame := -1


func set_items(list: Array, disabled_items := [], start := "") -> void:
	items.assign(list)
	disabled = {}
	for d in disabled_items:
		disabled[d] = true
	index = maxi(items.find(start), 0)
	if is_disabled(index):
		move(1)
	_built_frame = Engine.get_process_frames()
	_redraw()
	focused.emit(selected())


func is_disabled(i: int) -> bool:
	return i >= 0 and i < items.size() and disabled.has(items[i])


func selected() -> String:
	return items[index] if index < items.size() else ""


func move(d: int) -> void:
	if items.is_empty():
		return
	for i in items.size():
		index = posmod(index + d, items.size())
		if not is_disabled(index):
			break
	_redraw()
	focused.emit(selected())


func _redraw() -> void:
	for c in get_children():
		c.free()
	for i in items.size():
		var l := Label.new()
		l.text = items[i]
		UiArt.set_cursor(l, i == index)
		if is_disabled(i):
			l.modulate = Color(0.45, 0.43, 0.42)
		elif i == index:
			l.modulate = Color(1, 0.85, 0.55)
		else:
			l.modulate = Color(0.85, 0.82, 0.78)
		add_child(l)


func _process(_d: float) -> void:
	if not active or not is_visible_in_tree() or Engine.get_process_frames() == _built_frame:
		return
	if Input.is_action_just_pressed("move_up"):
		Controls.click("move")
		move(-1)
	elif Input.is_action_just_pressed("move_down"):
		Controls.click("move")
		move(1)
	elif Input.is_action_just_pressed("confirm") and not is_disabled(index):
		Controls.click("choose")
		chosen.emit(selected())
