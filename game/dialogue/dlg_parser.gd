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
##   * <clue> -> label              an answer given by showing that clue from the case file
##   * <> -> label                  the same, for any clue the menu does not list
##   @shortlist                     the next menu's case file holds only the clues it lists
##   @deduce id                     the story has just proved a deduction
##   @set f  @clear f  @clue id  @goto label  @if f -> label  @ifnot f -> label
##   @battle id  @reward id  @befriend species level  @pose actor pose  @icon actor icon  @end
##   @heal                         the whole party recovers
##   @listen actor mood            a silent listener faces Rook until someone else speaks
##   @learn species move            every friend of that kind learns the move
##
## Conditions also take party_full, lesson_available_<species>, match_open_<id> and seen_<species>, which DlgRunner reads from
## the party and the Field Guide.

const ID := "[a-z_][a-z0-9_]*"
static var _id_ok := {}
static var _re_id: RegEx


## An overlay can jump into the base story without redefining its scenes.
static func parse(text: String, base: Dictionary = {}) -> Dictionary:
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
		var c0 := s.unicode_at(0)
		if c0 == 61 and s.begins_with("==="): # '='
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
		if c0 == 42: # '*'
			var opt := _parse_choice(s)
			if opt.is_empty():
				errors.append("line %d: choice needs '* text -> label'" % line_no)
				prev_choice = false
				continue
			jumps.append([line_no, opt.label])
			if prev_choice:
				current.back().options.append(opt)
			else:
				current.append({"op": "choice", "options": [opt]})
			prev_choice = true
			continue
		prev_choice = false
		if c0 == 62: # '>'
			current.append({"op": "narr", "text": s.substr(1).strip_edges()})
		elif c0 == 64: # '@'
			var cmd := _command(s.substr(1), line_no, errors, jumps)
			if not cmd.is_empty():
				current.append(cmd)
		else:
			var cmd := _parse_line(s)
			if cmd.is_empty():
				errors.append("line %d: unrecognised line '%s'" % [line_no, s])
			else:
				current.append(cmd)
	for j in jumps:
		if not nodes.has(j[1]) and not base.has(j[1]):
			errors.append("line %d: unknown label '%s'" % [j[0], j[1]])
	if errors.size() > 1:
		errors.sort_custom(func(a, b): return int(a.get_slice(":", 0).substr(5)) < int(b.get_slice(":", 0).substr(5)))
	return {"nodes": nodes, "errors": errors}


static func _parse_line(s: String) -> Dictionary:
	var colon := s.find(":")
	if colon <= 0:
		return {}
	var head := s.substr(0, colon)
	var lp := head.find("(")
	var speaker: String
	var mood := "neutral"
	if lp == -1:
		speaker = head
		if not _is_id(speaker):
			return {}
	else:
		if not head.ends_with(")"):
			return {}
		speaker = head.substr(0, lp)
		mood = head.substr(lp + 1, head.length() - lp - 2)
		if not _is_id(speaker) or not _is_id(mood):
			return {}
	return {"op": "line", "speaker": speaker, "mood": mood, "text": s.substr(colon + 1).strip_edges()}


static func _parse_choice(s: String) -> Dictionary:
	var rest := s.substr(1).strip_edges()
	var needs := ""
	if rest.begins_with("["):
		var rb := rest.find("]")
		if rb <= 1:
			return {}
		var cond := rest.substr(1, rb - 1)
		var check := cond.substr(1) if cond.begins_with("!") else cond
		if not _is_id(check):
			return {}
		needs = cond
		rest = rest.substr(rb + 1).strip_edges()
	var arrow := rest.rfind("->")
	if arrow <= 0:
		return {}
	var label := rest.substr(arrow + 2).strip_edges()
	if not _is_id(label):
		return {}
	var text := rest.substr(0, arrow).strip_edges()
	if text == "":
		return {}
	var opt := {"text": text, "label": label}
	if text.begins_with("<") and text.ends_with(">"):
		opt.clue = text.substr(1, text.length() - 2)
		opt.text = "Another record" if opt.clue == "" else GameData.clue(opt.clue).get("title", "")
		if opt.text == "":
			return {}
	if needs != "":
		opt.needs = needs
	return opt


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
		"heal", "shortlist":
			if not args.is_empty():
				errors.append("line %d: @%s takes nothing after it" % [line_no, op])
				return {}
			return {"op": op}
		"set", "clear", "clue", "deduce", "goto", "battle", "reward", "sound":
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
	if _id_ok.has(s):
		return true
	if _re_id == null:
		_re_id = RegEx.create_from_string("^" + ID + "$")
	if _re_id.search(s) != null:
		_id_ok[s] = true
		return true
	return false
