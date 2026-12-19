extends RefCounted
## Strangers go by a description until Rook learns their name.


func test_stranger_goes_by_description_until_named():
	var s := GameStateData.new()
	T.ok(GameData.is_stranger("ferris", s))
	T.eq(GameData.speaker_name("ferris", s), "Night watchman")
	T.eq(GameData.speaker_phrase("ferris", s), "the night watchman")
	s.set_flag("knows_ferris")
	T.ok(not GameData.is_stranger("ferris", s))
	T.eq(GameData.speaker_name("ferris", s), "Ferris")
	T.eq(GameData.speaker_phrase("ferris", s), "Ferris")


func test_known_flag_can_be_an_existing_story_flag():
	var s := GameStateData.new()
	T.eq(GameData.speaker_name("sam", s), "Clerk")
	s.set_flag("introduced_sam")
	T.eq(GameData.speaker_name("sam", s), "Sam Harrow")


func test_people_rook_already_knows_keep_their_names():
	var s := GameStateData.new()
	for id in ["lettie", "bryony", "kit", "pike", "keeper", "lane", "mrs_vale"]:
		T.ok(not GameData.is_stranger(id, s), id)
	T.eq(GameData.speaker_name("keeper", s), "Tobias")
	T.eq(GameData.speaker_name("worker", s), "Dock worker")


func test_sprites_find_their_speaker():
	T.eq(GameData.speaker_for_sprite("kit"), "kit")
	T.eq(GameData.speaker_for_sprite("tobias"), "keeper")
	T.eq(GameData.speaker_for_sprite("rook"), "")
	T.eq(GameData.speaker_for_sprite("barney"), "")
	T.eq(GameData.speaker_for_sprite(""), "")


## Every stranger needs a way to be named: somewhere the story sets the flag.
func test_every_stranger_can_learn_their_name():
	var story := ""
	for f in DirAccess.get_files_at("res://story"):
		if f.ends_with(".dlg"):
			story += FileAccess.get_file_as_string("res://story/" + f)
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/speakers.json"))
	for id: String in table:
		if table[id].has("stranger"):
			var flags: Array = ["knows_" + id] + table[id].get("known_flags", [])
			T.ok(flags.any(func(f): return story.contains("@set " + f)), "%s is named by @set %s" % [id, flags])


func test_older_saves_past_the_gate_know_ferris():
	var s := GameStateData.from_dict({"version": GameStateData.SAVE_VERSION, "flags": ["gate_open"]})
	T.eq(GameData.speaker_name("ferris", s), "Ferris")
	s = GameStateData.from_dict({"version": GameStateData.SAVE_VERSION, "flags": ["gate_tried"]})
	T.eq(GameData.speaker_name("ferris", s), "Night watchman")


## Every jump a command can make: menus, branches, gotos and a fight's outcomes.
static func _jumps(cmd: Dictionary) -> Array:
	match cmd.op:
		"choice":
			return cmd.options.map(func(o): return o.label)
		"goto":
			return [cmd.arg]
		"if", "ifnot":
			return [cmd.label]
		"battle":
			var b := GameData.battle(cmd.arg)
			return ["on_win", "on_lose", "on_leave"].filter(func(k): return b.has(k)).map(func(k): return b[k])
	return []


## Everyone on a map: the built maps, and the people chapter scripts add.
static func _people() -> Array:
	var out := []
	var label := RegEx.create_from_string("dlg_label = \"([a-z0-9_]*)\"")
	var frames := RegEx.create_from_string("frames_dir = \"[^\"]*/([a-z0-9_]*)\"")
	var meta := RegEx.create_from_string("set_meta\\(\"speaker\", *\"([a-z0-9_]*)\"\\)")
	for dir in ["res://maps", "res://prologue"]:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".tscn"):
				continue
			for node in FileAccess.get_file_as_string(dir + "/" + f).split("[node "):
				var l := label.search(node)
				var fr := frames.search(node)
				if l and fr:
					out.append({"label": l.get_string(1), "frames": fr.get_string(1), "speaker": ""})
	var added := RegEx.create_from_string("_add_person\\(\"\\w*\", *\"([a-z0-9_]*)\", *\"([a-z0-9_]*)\"[^\\n]*")
	for f in DirAccess.get_files_at("res://world"):
		if f.ends_with(".gd"):
			for m in added.search_all(FileAccess.get_file_as_string("res://world/" + f)):
				var tag := meta.search(m.get_string())
				out.append({"label": m.get_string(1), "frames": m.get_string(2), "speaker": tag.get_string(1) if tag else ""})
	return out


## Who each person on a map is, checked by hand. The name over their head
## comes from their sprite, so someone wearing another person's sprite would
## borrow that name. When this fails for somebody new, check who they are,
## add them here, and give them set_meta("speaker", id) if the sprite isn't theirs.
const WHO := {
	"ferris": "ferris", "grace_yard": "grace", "keeper": "keeper", "keeper_yard": "keeper",
	"kit": "kit", "kit_service": "kit", "lad": "lad", "mayor_yard": "harrow", "pike": "pike",
	"bryony": "bryony", "lettie": "lettie", "missing_carer": "carer", "missing_dog": "",
	"missing_grace": "grace", "missing_guest": "kit", "missing_guide": "grace", "missing_kit": "kit",
	"missing_vet": "vet", "paper_driver": "driver", "paper_kit": "kit", "paper_mum": "kit_mum",
	"paper_sam": "sam", "paper_worker": "worker", "trust_deckhand": "deckhand",
	"trust_ferry": "ferry_clerk", "trust_lad": "lad", "trust_lane_counter": "lane",
	"knew_grace": "grace", "knew_grace_kit": "kit", "knew_croft": "croft",
	"trust_lane_steps": "lane", "trust_vale": "mrs_vale", "trust_vale_kit": "kit",
}


func test_nobody_on_a_map_borrows_a_name_with_a_sprite():
	var people := _people()
	T.ok(people.size() > 30, "found the people on the maps")
	for p: Dictionary in people:
		var label: String = p.label
		if label == "" or label in Harbour.APPROACH or label.begins_with("wild_") or label.begins_with(Residents.LABEL):
			continue
		var id: String = p.speaker if p.speaker != "" else GameData.speaker_for_sprite(p.frames)
		T.ok(WHO.has(label), "%s wears the %s sprite and would be called %s. Check, then add to WHO" % [
			label, p.frames, GameData.speaker(id).get("name", "nothing")])
		if WHO.has(label):
			T.eq(id, WHO[label], "%s wears the %s sprite" % [label, p.frames])


## Nothing names a stranger before Rook learns it: not a line, narration, a
## menu option or a clue that arrives on the way.
func test_strangers_are_not_named_too_early():
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/speakers.json"))
	var targets := {}
	for at: String in Game.story:
		for cmd: Dictionary in Game.story[at]:
			for to in _jumps(cmd):
				targets[to] = true
	for id: String in table:
		if not table[id].has("stranger"):
			continue
		var known: Array = ["knows_" + id] + table[id].get("known_flags", [])
		# Strangers named by an older story flag (Sam) have their own scenes.
		if not _story_sets("knows_" + id):
			continue
		var full: String = table[id].name
		var words := [full] + ([full.split(" ")[0]] if " " in full else [])
		var said := RegEx.create_from_string("\\b(" + "|".join(words) + ")\\b")
		# Scenes the stranger opens: they speak there and nothing jumps in.
		var todo := []
		for at: String in Game.story:
			if not targets.has(at) and Game.story[at].any(func(c): return c.op == "line" and c.speaker == id):
				todo.append(at)
		var seen := {}
		while not todo.is_empty():
			var at: String = todo.pop_back()
			if seen.has(at) or not Game.story.has(at):
				continue
			seen[at] = true
			for cmd: Dictionary in Game.story[at]:
				if cmd.op in ["set"] and cmd.arg in known:
					break
				if cmd.op == "if" and cmd.arg in known:
					continue  # Only jumps once the name is known.
				var words_here := []
				match cmd.op:
					"line", "narr":
						words_here.append(cmd.text)
					"choice":
						words_here.append_array(cmd.options.map(func(o): return o.text))
					"clue":
						var c := GameData.clue(cmd.arg)
						words_here.append_array([c.get("title", ""), c.get("text", "")])
				for w: String in words_here:
					T.ok(said.search(w) == null, "%s: \"%s\" names %s before Rook knows it" % [at, w, full])
				if cmd.op == "ifnot" and cmd.arg in known:
					todo.append(cmd.label)
					break  # Falling through means the name is known.
				todo.append_array(_jumps(cmd))


static func _story_sets(flag: String) -> bool:
	for at: String in Game.story:
		if Game.story[at].any(func(c): return c.op == "set" and c.arg == flag):
			return true
	return false
