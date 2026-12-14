extends Control
## Read-only pause previews. Only show evidence and words already collected.

const Style := preload("res://ui/menu_style.gd")


func show_item(item: String) -> void:
	for child in get_children():
		child.free()
	var s := Game.state
	match item:
		"Party":
			_party(s.party)
		"Field Guide":
			var pages := s.guide.pages(s)
			var friends := pages.filter(func(e): return e.friend).size()
			var updates := pages.filter(func(e): return e.unread)
			Style.label(self, "%d encountered       %d befriended" % [pages.size(), friends], Rect2(0, 0, 380, 36), 23)
			if updates.is_empty():
				_note("Rook's notes", "Look up habitats, battle observations and the moves you've seen.")
			else:
				_note("New observations", ", ".join(updates.map(func(e): return e.name)))
		"Case File":
			var file := s.case_file
			var clues := "1 clue" if file.clues.size() == 1 else "%d clues" % file.clues.size()
			var deductions := "1 deduction" if file.deductions.size() == 1 else "%d deductions" % file.deductions.size()
			Style.label(self, clues + "       " + deductions, Rect2(0, 0, 380, 36), 24)
			if file.clues.is_empty():
				_note("Evidence", "Clues you find will appear here. Open the case file to compare them.")
			else:
				var clue := GameData.clue(file.clues[-1])
				_note("Latest clue   /   " + clue.title, clue.text)
		"Conversation log":
			for i in range(s.log.size() - 1, -1, -1):
				var entry := s.log[i]
				if entry.kind == "break":
					continue
				var speaker: String = "Rook" if entry.kind == "choice" else entry.who
				_note(speaker if speaker != "" else "Most recent", entry.text.replace("*", "").replace("{", "").replace("}", ""))
				return
			_note("No conversations yet", "You can read back what was said here.")
		"Save":
			var note := SaveSlots.describe(Game.save_path)
			var previous := "No previous save." if note.empty else "Last save     %s\n%s" % [note.when, note.place]
			var paths := SaveSlots.paths()
			var slot := "Save game" if paths.size() == 1 else "Save to slot %d" % (paths.find(Game.save_path) + 1)
			_note(slot, "%s\n\n%s" % [SaveSlots.PLACES.get(s.map, s.map.capitalize()), previous])
		"Options":
			_note("Gameplay, audio and display", "Change dialogue speed, battle cues, sound levels and graphics. Changes take effect immediately.")
		"Music credits":
			_note("Music", "View the composers, tracks and licenses.")
		"Back":
			_note("Resume play", "Return to " + str(SaveSlots.PLACES.get(s.map, s.map.capitalize())) + ".")


func _note(title: String, body: String) -> void:
	var heading := Style.label(self, "", Rect2(0, 46, 380, 30), 22, Style.GOLD)
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.text = title
	var words := Style.label(self, "", Rect2(0, 84, 374, 138), 21)
	words.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.max_lines_visible = 6
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.text = body


func _party(party: Array) -> void:
	if party.is_empty():
		return
	var portrait := TextureRect.new()
	portrait.texture = PartyRoster.portrait_of(party[0])
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = TEXTURE_FILTER_LINEAR
	portrait.position = Vector2(0, 20)
	portrait.size = Vector2(170, 188)
	add_child(portrait)
	for i in party.size():
		var c: Creature = party[i]
		var y := 6 + (4 - party.size()) * 27 + i * 54
		Style.label(self, c.own_name(), Rect2(184, y, 126, 24), 23)
		Style.label(self, "Lv %d" % c.level, Rect2(310, y, 68, 24), 19, Style.GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var ratio := float(c.hp) / c.max_hp()
		Style.rule(self, Rect2(184, y + 26, 194, 4))
		Style.rule(self, Rect2(184, y + 26, roundf(194 * ratio), 4), Style.GOLD if ratio > 0.25 else Color("#BC7279"))
		Style.label(self, "Fainted" if c.fainted() else "HP   %d / %d" % [c.hp, c.max_hp()], Rect2(184, y + 30, 194, 18), 17, Style.MUTED)
