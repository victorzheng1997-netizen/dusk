class_name DlgParser
extends RefCounted
## Parses Dusk's plain-text .dlg story format into command lists.
##
##   # comment                      ignored, as are blank lines
##   === label                      starts a node
##   speaker(mood): text            spoken line, mood defaults to "neutral"
##   > text                         narration
##   In any text, *word* leans on a word and {word} marks one worth remembering.
##   @sound cue                  play a cue without a text advance
##   @beat 900                     hide dialogue for 900 ms, confirm skips
##   @card text                     full-screen ending narration
##   * option text -> label         choice option; consecutive * lines form one menu
##   * [flag] option text -> label  only offered while the flag holds, [!flag] for the opposite
##   @set f  @clear f  @clue id  @goto label  @if f -> label  @ifnot f -> label
##   @battle id  @reward id  @befriend species level  @pose actor pose  @icon actor icon  @end
##   @heal                         the whole party recovers
##   @listen actor mood            a silent listener faces Rook until someone else speaks
##   @learn species move            every friend of that kind learns the move
##
## Conditions also take party_full, lesson_available_<species> and seen_<species>, which DlgRunner reads from
## the party and the Field Guide.

const ID := "[a-z_][a-z0-9_]*"

static var _re_line: RegEx
static var _re_choice: RegEx
static var _re_id: RegEx


## An overlay can jump into the base story without redefining its scenes.
static func parse(text: String, base: Dictionary = {}) -> Dictionary:
	_compile()
	var nodes := {}
	var errors: Array[String] = []
	var jumps := []  # [line_no, label]
	var current: Array = []
	var has_node := false
	var prev_choice := false
	var line_no := 0
	for raw in text.split("\n"):
		line_no += 1
		var s := raw.strip_edges()
		if s == "" or s.begins_with("#"):
			continue
		var is_choice := s.begins_with("*")
		if s.begins_with("==="):
			var label := s.substr(3).strip_edges()
			if not _is_id(label):
				errors.append("line %d: bad node label '%s'" % [line_no, label])
				continue
			if nodes.has(label):
				errors.append("line %d: duplicate node '%s'" % [line_no, label])
			current = []
			nodes[label] = current
			has_node = true
			prev_choice = false
			continue
		if not has_node:
			errors.append("line %d: text outside a === node" % line_no)
			continue
		var cmd := {}
		if is_choice:
			var m := _re_choice.search(s)
			if m == null:
				errors.append("line %d: choice needs '* text -> label'" % line_no)
				prev_choice = false
				continue
			var opt := {"text": m.get_string(2).strip_edges(), "label": m.get_string(3)}
			if m.get_string(1) != "":
				opt.needs = m.get_string(1)
			jumps.append([line_no, opt.label])
			if prev_choice:
				current.back().options.append(opt)
			else:
				current.append({"op": "choice", "options": [opt]})
			prev_choice = true
			continue
		prev_choice = false
		if s.begins_with(">"):
			cmd = {"op": "narr", "text": s.substr(1).strip_edges()}
		elif s.begins_with("@"):
			cmd = _command(s.substr(1), line_no, errors, jumps)
		else:
			var m := _re_line.search(s)
			if m == null:
				errors.append("line %d: unrecognised line '%s'" % [line_no, s])
			else:
				var mood := m.get_string(2)
				cmd = {"op": "line", "speaker": m.get_string(1),
					"mood": mood if mood != "" else "neutral", "text": m.get_string(3).strip_edges()}
		if not cmd.is_empty():
			current.append(cmd)
	for j in jumps:
		if not nodes.has(j[1]) and not base.has(j[1]):
			errors.append("line %d: unknown label '%s'" % [j[0], j[1]])
	errors.sort_custom(func(a, b): return int(a.get_slice(":", 0).substr(5)) < int(b.get_slice(":", 0).substr(5)))
	return {"nodes": nodes, "errors": errors}


static func _command(body: String, line_no: int, errors: Array[String], jumps: Array) -> Dictionary:
	var parts := body.split(" ", false)
	var op := parts[0] if parts.size() > 0 else ""
	var args := parts.slice(1)
	match op:
		"beat":
			if args.size() != 1 or not args[0].is_valid_int() or int(args[0]) <= 0 or int(args[0]) > 10000:
				errors.append("line %d: @beat needs 1 to 10000 milliseconds" % line_no)
				return {}
			return {"op": "beat", "ms": int(args[0])}
		"card":
			if args.is_empty():
				errors.append("line %d: @card needs text" % line_no)
				return {}
			return {"op": "card", "text": body.trim_prefix("card").strip_edges()}
		"end":
			return {"op": "end"}
		"heal":
			if not args.is_empty():
				errors.append("line %d: @heal takes nothing after it" % line_no)
				return {}
			return {"op": "heal"}
		"set", "clear", "clue", "goto", "battle", "reward", "sound":
			if args.size() != 1 or not _is_id(args[0]):
				errors.append("line %d: @%s needs one id" % [line_no, op])
				return {}
			if op == "goto":
				jumps.append([line_no, args[0]])
			return {"op": op, "arg": args[0]}
		"if", "ifnot":
			if args.size() != 3 or args[1] != "->" or not _is_id(args[0]) or not _is_id(args[2]):
				errors.append("line %d: @%s needs 'flag -> label'" % [line_no, op])
				return {}
			jumps.append([line_no, args[2]])
			return {"op": op, "arg": args[0], "label": args[2]}
		"befriend":
			if args.size() != 2 or not _is_id(args[0]) or not args[1].is_valid_int():
				errors.append("line %d: @befriend needs 'species level'" % line_no)
				return {}
			return {"op": op, "arg": args[0], "level": int(args[1])}
		"learn":
			if args.size() != 2 or not _is_id(args[0]) or GameData.move(args[1]).is_empty():
				errors.append("line %d: @learn needs 'species move'" % line_no)
				return {}
			return {"op": op, "arg": args[0], "value": args[1]}
		"pose", "icon", "listen":
			if args.size() != 2 or not _is_id(args[0]) or not _is_id(args[1]):
				errors.append("line %d: @%s needs 'actor %s'" % [line_no, op, op])
				return {}
			return {"op": op, "arg": args[0], "value": args[1]}
	errors.append("line %d: unknown command '@%s'" % [line_no, op])
	return {}


static func _is_id(s: String) -> bool:
	_compile()
	return _re_id.search(s) != null


static func _compile() -> void:
	if _re_line == null:
		_re_line = RegEx.create_from_string("^(" + ID + ")(?:\\((" + ID + ")\\))?:\\s*(.*)$")
		_re_id = RegEx.create_from_string("^" + ID + "$")
		_re_choice = RegEx.create_from_string("^\\*\\s*(?:\\[(!?" + ID + ")\\]\\s*)?(.+?)\\s*->\\s*(" + ID + ")\\s*$")
