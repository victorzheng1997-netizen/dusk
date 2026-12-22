extends RefCounted
## Rook's full page on somebody, rebuilt from the save each time it opens.
## It all lives in data/profiles.json. "when" lists what earns a line and
## "struck" what crosses it out. Either is met by any one rule in its list. A
## rule is flags that must all be set, "clue:<id>" for a record held, or ""
## for always. "who" is somebody talking over Rook's shoulder. A note with a
## "title" is a story. A later fact replaces an earlier one with its label,
## and one with no label sits under the fact before it.


static func has(id: String) -> bool:
	return GameData._table("profiles").has(id)


static func known(rules: Array, s: GameStateData) -> bool:
	return rules.any(func(rule: String): return Array(rule.split(" ", false)).all(func(t: String):
		return s.case_file.has_clue(t.trim_prefix("clue:")) if t.begins_with("clue:") else s.has_flag(t)))


## The sections with something in them. A crossed-out note gets a key of its
## own, so crossing it out counts as news.
static func page(id: String, s: GameStateData) -> Dictionary:
	var data: Dictionary = GameData._table("profiles").get(id, {})
	if data.is_empty():
		return {}
	var sections := []
	for part in data.sections:
		var notes: Array[Dictionary] = []
		for n in _earned(part.notes, s):
			var struck := known(n.get("struck", []), s)
			var key: String = "%s/%s%s" % [id, n.id, "~" if struck else ""]
			notes.append({"key": key, "text": n.text, "who": n.get("who", "rook"), "title": n.get("title", ""),
					"prop": n.get("prop", ""), "struck": struck, "fresh": not s.notes_read.has(key)})
		if not notes.is_empty():
			sections.append({"title": part.title, "notes": notes})
	return {"id": id, "title": data.get("title", GameData.speaker(id).get("name", "")),
			"relation": data.relation, "bust": data.bust, "tone": Color(data.tone),
			"facts": _facts(data.facts, s), "knows": _earned(data.knows, s),
			"props": _earned(data.props, s).map(func(p): return p.id), "sections": sections}


static func _earned(lines: Array, s: GameStateData) -> Array:
	return lines.filter(func(l): return known(l.get("when", [""]), s))


static func _facts(lines: Array, s: GameStateData) -> Array:
	var out := []
	for f in _earned(lines, s):
		var fact := {"label": f.label, "text": f.text, "struck": known(f.get("struck", []), s)}
		var old := -1 if f.label == "" else out.find_custom(func(o): return o.label == f.label)
		if old < 0:
			out.append(fact)
		else:
			out[old] = fact
	return out


static func unread(id: String, s: GameStateData) -> bool:
	return page(id, s).get("sections", []).any(func(part): return part.notes.any(func(n): return n.fresh))


static func mark_read(notes: Array, s: GameStateData) -> void:
	for n in notes:
		s.notes_read[n.key] = true
