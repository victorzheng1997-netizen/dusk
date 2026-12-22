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
## The scene being played.
var label := ""
var _cmds: Array = []
var _pc := 0
var _active := false
var _pending_choice := {}
var _shortlist := false


func _init(nodes: Dictionary, state: GameStateData) -> void:
	_nodes = nodes
	_state = state


func start(at: String) -> bool:
	if _active or not _nodes.has(at):
		return false
	_jump(at)
	_active = true
	_pending_choice = {}
	return true


## Names the command just run.
func where() -> String:
	return "%s:%d" % [label, _pc]


func is_active() -> bool:
	return _active


func next() -> Dictionary:
	if not _active:
		return {"t": "end"}
	if not _pending_choice.is_empty():
		return _pending_choice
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
				var open := _open_options(c)
				if open.is_empty():
					continue
				_pending_choice = {"t": "choice", "options": open, "short": _shortlist}
				_shortlist = false
				return _pending_choice
			"shortlist":
				_shortlist = true
			"set":
				_state.set_flag(c.arg)
			"clear":
				_state.set_flag(c.arg, false)
			"clue":
				if _state.case_file.add_clue(c.arg):
					return {"t": "clue", "id": c.arg}
			"deduce":
				if _state.award(c.arg):
					return {"t": "deduction", "id": c.arg}
			"goto":
				_jump(c.arg)
			"if":
				if holds(_state, c.arg):
					_jump(c.label)
			"ifnot":
				if not holds(_state, c.arg):
					_jump(c.label)
			"sound":
				return {"t": "sound", "id": c.arg}
			"reward":
				# A peaceful solution earns the same progress as the fight it replaces.
				var flag := "reward_" + str(c.arg)
				if _state.has_flag(flag):
					continue
				_state.set_flag(flag)
				return {"t": "narr", "text": " ".join(_state.reward(BattleRules.reward(GameData.battle(c.arg))))}
			"heal":
				_state.heal_everyone()
				return {"t": "heal"}
			"battle":
				return {"t": "battle", "id": c.arg}
			"learn":
				var learned := _state.teach(c.arg, c.value)
				if not learned.is_empty():
					return {"t": "narr", "text": " ".join(learned)}
			"befriend":
				return {"t": "befriend", "species": c.arg, "level": c.level}
			"beat":
				return {"t": "beat", "ms": c.ms}
			"pose":
				return {"t": "pose", "actor": c.arg, "pose": c.value}
			"icon":
				return {"t": "icon", "actor": c.arg, "icon": c.value}
			"listen":
				return {"t": "listen", "actor": c.arg, "mood": c.value}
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
				return _open_options(c)
			"line", "narr", "card", "beat", "battle", "reward", "end":
				return []
			"goto", "if", "ifnot":
				if c.op == "goto" or holds(_state, c.arg) == (c.op == "if"):
					cmds = _nodes.get(c.arg if c.op == "goto" else c.label, [])
					pc = 0
	return []


## The words a scene would show now, up to its first choice or battle.
## Runs on a copy, so nothing in the game changes.
static func preview(nodes: Dictionary, state: GameStateData, at: String) -> String:
	var copy := state.to_dict()
	copy.erase("log")
	var ahead := DlgRunner.new(nodes, GameStateData.from_dict(copy))
	var words := PackedStringArray()
	if not ahead.start(at):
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


## The options on offer as things stand.
func _open_options(c: Dictionary) -> Array:
	return c.options.filter(func(o): return not o.has("needs") or holds(_state, o.needs))


## The proper matches at the quay stall, and the flag that opens each.
const MATCHES := {"tide": "missing_started", "hedge": "fire_started", "steam": "knew_started"}


## True for a flag, "clue_<id>" for a clue, "seen_<species>" for a creature in
## the Field Guide, "match_open_<id>" for a stall match nobody has won yet, or
## "party_full".
static func holds(state: GameStateData, condition: String) -> bool:
	if condition.begins_with("!"):
		return not holds(state, condition.substr(1))
	if condition.begins_with("clue_"):
		return state.case_file.has_clue(condition.trim_prefix("clue_"))
	if condition.begins_with("lesson_available_"):
		var species := condition.trim_prefix("lesson_available_")
		return state.knows(species) and not state.has_flag("lesson_" + species)
	if condition.begins_with("match_open_"):
		var id := condition.trim_prefix("match_open_")
		return state.has_flag(MATCHES[id]) and not state.has_flag("quay_match_%s_won" % id)
	if condition.begins_with("seen_"):
		return state.guide.pages(state).any(func(e): return e.id == condition.trim_prefix("seen_"))
	if condition == PARTY_FULL:
		return state.party.size() >= PARTY_MAX
	return state.has_flag(condition)


func _jump(to: String) -> void:
	label = to
	_cmds = _nodes.get(to, [])
	_pc = 0


func _finish() -> Dictionary:
	_active = false
	_pending_choice = {}
	_cmds = []
	return {"t": "end"}
