class_name DlgRunner
extends RefCounted
## Steps through parsed .dlg nodes against the game state.
## next() handles the silent ops itself and returns the next event the
## game or UI must show or act on.

const MAX_SILENT_STEPS := 1000

var _nodes: Dictionary
var _state: GameStateData
var _cmds: Array = []
var _pc := 0
var _active := false
var _pending_choice := {}


func _init(nodes: Dictionary, state: GameStateData) -> void:
	_nodes = nodes
	_state = state


func start(label: String) -> bool:
	if _active or not _nodes.has(label):
		return false
	_jump(label)
	_active = true
	_pending_choice = {}
	return true


func is_active() -> bool:
	return _active


func has_label(label: String) -> bool:
	return _nodes.has(label)


func next() -> Dictionary:
	if not _active:
		return {"t": "end"}
	if not _pending_choice.is_empty():
		return {"t": "choice", "options": _pending_choice.options}
	for i in MAX_SILENT_STEPS:
		if _pc >= _cmds.size():
			return _finish()
		var c: Dictionary = _cmds[_pc]
		_pc += 1
		match c.op:
			"line":
				return {"t": "line", "speaker": c.speaker, "mood": c.mood, "text": c.text}
			"narr":
				return {"t": "narr", "text": c.text}
			"choice":
				_pending_choice = c
				return {"t": "choice", "options": c.options}
			"set":
				_state.set_flag(c.arg)
			"clear":
				_state.set_flag(c.arg, false)
			"clue":
				if _state.case_file.add_clue(c.arg):
					return {"t": "clue", "id": c.arg}
			"goto":
				_jump(c.arg)
			"if":
				if _state.has_flag(c.arg):
					_jump(c.label)
			"ifnot":
				if not _state.has_flag(c.arg):
					_jump(c.label)
			"battle":
				return {"t": "battle", "id": c.arg}
			"befriend":
				return {"t": "befriend", "species": c.arg, "level": c.level}
			"pose":
				return {"t": "pose", "actor": c.arg, "pose": c.value}
			"icon":
				return {"t": "icon", "actor": c.arg, "icon": c.value}
			"end":
				return _finish()
	push_error("DlgRunner: too many silent steps, possible @goto loop")
	return _finish()


## Picks an option of the pending choice. Ignored when nothing is pending
## or the index is out of range.
func choose(i: int) -> void:
	if _pending_choice.is_empty():
		return
	var opts: Array = _pending_choice.options
	if i < 0 or i >= opts.size():
		return
	_pending_choice = {}
	_jump(opts[i].label)


func _jump(label: String) -> void:
	_cmds = _nodes.get(label, [])
	_pc = 0


func _finish() -> Dictionary:
	_active = false
	_pending_choice = {}
	_cmds = []
	return {"t": "end"}
