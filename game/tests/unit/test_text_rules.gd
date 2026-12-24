extends RefCounted

const REQUIRED := {
	"intro": ["set intro_done"],
	"wick_idle": ["pose wick"],
	"keeper": ["clue keepers_lamp", "set met_keeper"],
	"pier_end": ["pose wick uneasy", "clue new_boards"],
	"ada_door": ["clue changed_lock"],
	"bryony": ["set met_bryony", "clue inn_drink"],
	"lettie": ["set met_lettie", "clue city_alibi", "set lettie_truth"],
	"deduce_d_alibi": [],
	"bed_claimed": ["pose wick peek", "set bed_claimed"],
	"lad": ["battle lad_quay"],
	"lad_after_win": ["clue working_late", "set lad_gone"],
	"lad_after_lose": [],
	"gull": ["befriend gull 10", "set gull_befriended"],
	"quay_steps": ["clue sawn_planks"],
	"deduce_d_sabotage": ["set slice_complete"],
}


func _story_files() -> Array:
	var out := []
	for f in DirAccess.get_files_at("res://story"):
		if f.ends_with(".dlg"):
			out.append("res://story/" + f)
	return out


func _merged() -> Dictionary:
	var nodes := {}
	for p in _story_files():
		nodes.merge(DlgParser.parse(FileAccess.get_file_as_string(p)).nodes)
	return nodes


## Keep both versions of shared scenes, including the short opening for old saves.
func _all_versions() -> Dictionary:
	var nodes := _merged()
	var extra := DlgParser.parse(FileAccess.get_file_as_string(LongOpening.WORDS), nodes)
	T.eq(extra.errors, [])
	for label in extra.nodes:
		nodes["expanded/" + label] = extra.nodes[label]
	return nodes


## Every command in a node and the nodes it reaches by jumps and choices.
func _reachable_ops(nodes: Dictionary, start: String) -> Array:
	var seen := {}
	var queue := [start]
	var ops := []
	while not queue.is_empty():
		var l: String = queue.pop_back()
		if seen.has(l) or not nodes.has(l):
			continue
		seen[l] = true
		for c in nodes[l]:
			ops.append(c)
			if c.has("label"):
				queue.append(c.label)
			if c.op == "goto":
				queue.append(c.arg)
			if c.op == "choice":
				for o in c.options:
					queue.append(o.label)
	return ops


func _op_text(c: Dictionary) -> String:
	var s: String = c.op + " " + str(c.get("arg", ""))
	if c.has("value"):
		s += " " + c.value
	if c.has("level"):
		s += " " + str(c.level)
	return s.strip_edges()


func test_story_parses():
	T.ok(_story_files().size() > 0)
	for p in _story_files():
		var r := DlgParser.parse(FileAccess.get_file_as_string(p))
		T.eq(r.errors, [], p)


func test_stage_directions_never_appear_as_player_text():
	var nodes := _all_versions()
	for label in nodes:
		for c in nodes[label]:
			if c.op in ["narr", "line"]:
				T.ok(not c.text.strip_edges().begins_with("@"), "%s: %s" % [label, c.text])


func test_no_dashes():
	var files := _story_files()
	files.append(LongOpening.WORDS)
	for f in DirAccess.get_files_at("res://data"):
		if f.ends_with(".json"):
			files.append("res://data/" + f)
	for p in files:
		var t := FileAccess.get_file_as_string(p)
		T.ok(not t.contains(char(0x2014)) and not t.contains(char(0x2013)), p)


func test_line_fits_box():
	var box := DialogueBox.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(box)
	var nodes := _all_versions()
	for label in nodes:
		for c in nodes[label]:
			if c.op != "line" and c.op != "narr":
				continue
			var layout := DialogueLayout.narration() if c.op == "narr" else DialogueLayout.speech(true)
			var area: Rect2 = layout.text
			box._write(c.text, area, c.op == "narr")
			var rows := box._text.get_line_count()
			T.ok(area.position.y + rows * DialogueBox.ROW <= DialogueLayout.FLOOR, "%s: %d rows: %s" % [label, rows, c.text])
	box.free()


func test_required_labels_exist():
	var nodes := _merged()
	for label in REQUIRED:
		T.ok(nodes.has(label), label)
		var ops := _reachable_ops(nodes, label).map(_op_text)
		for need in REQUIRED[label]:
			var found := ops.any(func(o): return o == need or o.begins_with(need + " "))
			T.ok(found, "%s needs @%s" % [label, need])


func test_rook_gender_neutral():
	var re := RegEx.create_from_string("(?i)\\b(he|she|him|her|his|hers|himself|herself)\\b")
	var nodes := _merged()
	for label in nodes:
		for c in nodes[label]:
			if c.op != "line" and c.op != "narr":
				continue
			var t: String = c.text
			if (t.contains("detective") or t.contains("Rook") or t.contains("you")) and c.get("speaker", "") != "rook":
				T.ok(re.search(t) == null or _about_someone_else(t), "%s: %s" % [label, t])


## Lines can gender other people (Tobias, the lad, Ada) as long as they
## don't also address Rook. Ada is she; that is fine.
func _about_someone_else(t: String) -> bool:
	return t.contains("Ada") or t.contains("Tobias") or t.contains("Coyle") or t.contains("mayor") or t.contains("Mayor")


func test_every_choice_fits_beside_the_speaker():
	var box := DialogueBox.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(box)
	var nodes := _all_versions()
	for label in nodes:
		for command in nodes[label]:
			if command.op == "choice":
				box._show_choices(command.options)
				var width := box._choices.get_combined_minimum_size().x
				T.ok(width <= DialogueLayout.COLUMN, "%s: %d wide" % [label, width])
				T.ok(box._choices.position.y + box._choices.size.y <= DialogueLayout.FLOOR, label)
			elif command.op == "reward":
				var battle := GameData.battle(command.arg)
				T.ok(battle.has("enemies") and not battle.get("wild", false), label)
	box.free()


func test_scripted_expressions_have_matching_portraits():
	var nodes := _all_versions()
	for label in nodes:
		for c in nodes[label]:
			if c.op != "line" or c.mood == "neutral":
				continue
			var path := DialogueBox.BUSTS % [c.speaker, c.mood]
			T.ok(ResourceLoader.exists(path), "%s needs %s" % [label, path])
