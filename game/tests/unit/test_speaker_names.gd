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
