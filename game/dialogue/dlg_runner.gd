class_name DlgRunner
extends RefCounted
## Steps through parsed .dlg nodes against the game state.
## next() handles the silent ops itself and returns the next event the
## game or UI must show or act on.

const MAX_SILENT_STEPS := 1000
const PARTY_MAX := 4
## Built-in condition for @if and @ifnot: true while the party has no room.
## Read live from the party, never stored as a flag.
const PARTY_FULL := "party_full"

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
			"card":
				return {"t": "narr", "text": c.text, "card": true}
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
				if _holds(c.arg):
					_jump(c.label)
			"ifnot":
				if not _holds(c.arg):
					_jump(c.label)
			"sound":
				return {"t": "sound", "id": c.arg}
			"reward":
				# A peaceful solution earns the same progress as the fight it replaces.
				var flag := "reward_" + str(c.arg)
				if _state.has_flag(flag):
					continue
				var foe: Dictionary = GameData.battle(c.arg).enemy
				var amount := BattleEngine.xp_reward(foe.species, int(foe.level), false)
				for member: Creature in _state.party:
					if member.fainted():
						continue
					_state.set_flag(flag)
					var levels := member.gain_xp(amount)
					var line := "%s gains %d experience." % [member.display_name(), amount]
					if not levels.is_empty():
						line += " Level %d reached." % member.level
					return {"t": "narr", "text": line}
			"heal":
				for member: Creature in _state.party:
					member.heal_full()
				return {"t": "heal"}
			"battle":
				return {"t": "battle", "id": c.arg}
			"befriend":
				return {"t": "befriend", "species": c.arg, "level": c.level}
			"beat":
				return {"t": "beat", "ms": c.ms}
			"pose":
				return {"t": "pose", "actor": c.arg, "pose": c.value}
			"icon":
				return {"t": "icon", "actor": c.arg, "icon": c.value}
			"end":
				return _finish()
	push_error("DlgRunner: too many silent steps, possible @goto loop")
	return _finish()


## The choices that follow the line just shown, or none. Looks past silent
## commands without running them.
func choices_ahead() -> Array:
	var cmds := _cmds
	var pc := _pc
	for i in MAX_SILENT_STEPS:
		if pc >= cmds.size():
			return []
		var c: Dictionary = cmds[pc]
		pc += 1
		match c.op:
			"choice":
				return c.options
			"line", "narr", "card", "beat", "battle", "reward", "end":
				return []
			"goto", "if", "ifnot":
				if c.op == "goto" or _holds(c.arg) == (c.op == "if"):
					cmds = _nodes.get(c.arg if c.op == "goto" else c.label, [])
					pc = 0
	return []


## The words a scene would show now, up to its first choice or battle.
## Runs on a copy, so nothing in the game changes.
static func preview(nodes: Dictionary, state: GameStateData, label: String) -> String:
	var copy := state.to_dict()
	copy.erase("log")
	var ahead := DlgRunner.new(nodes, GameStateData.from_dict(copy))
	var words := PackedStringArray()
	if not ahead.start(label):
		return ""
	for i in MAX_SILENT_STEPS:
		var e := ahead.next()
		match e.t:
			"line", "narr":
				words.append(e.text)
			"choice":
				for o in e.options:
					words.append(o.text)
				break
			"battle", "end":
				break
	return "\n".join(words)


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


func _holds(condition: String) -> bool:
	if condition.begins_with("clue_"):
		return _state.case_file.has_clue(condition.trim_prefix("clue_"))
	if condition == PARTY_FULL:
		return _state.party.size() >= PARTY_MAX
	return _state.has_flag(condition)


func _jump(label: String) -> void:
	_cmds = _nodes.get(label, [])
	_pc = 0


func _finish() -> Dictionary:
	_active = false
	_pending_choice = {}
	_cmds = []
	return {"t": "end"}
