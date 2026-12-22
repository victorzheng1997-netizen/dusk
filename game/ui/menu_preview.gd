extends Control
## Read-only pause previews. Only show evidence and words already collected.

const Style := preload("res://ui/menu_style.gd")
const Journal := preload("res://ui/journal.gd")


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
			Style.label(self, "%d encountered       %d befriended" % [pages.size(), friends], Rect2(0, 0, 240, 22), 14, Journal.WINE)
			if updates.is_empty():
				_note("Rook's notes", "Look up habitats, battle observations and the moves you've seen.")
			else:
				_note("New observations", ", ".join(updates.map(func(e): return e.name)))
		"Case File":
			var file := s.case_file
			var clues := "1 clue" if file.clues.size() == 1 else "%d clues" % file.clues.size()
			var deductions := "1 deduction" if file.deductions.size() == 1 else "%d deductions" % file.deductions.size()
			Style.label(self, clues + "       " + deductions, Rect2(0, 0, 240, 22), 14, Journal.WINE)
			if file.clues.is_empty():
				_note("Evidence", "Clues you find will appear here. Open the case file to compare them.")
			else:
				var clue := GameData.clue(file.clues[-1])
				_note("Latest clue   /   " + clue.title, clue.text)
		"Map":
			_note("Greyhallow", "Find a route or mark a place to come back to.")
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
			var here: String = SaveSlots.PLACES.get(s.map, s.map.capitalize())
			var previous := "No previous save." if note.empty else "Last save     %s" % note.when
			if not note.empty and note.place != here:
				previous += "\n" + note.place
			_note("Save game" if _slot() == "" else "Save to" + _slot(), "%s\n%s" % [here, previous])
		"Options":
			_note("Gameplay, audio and display", "Change dialogue speed, battle cues, sound levels and graphics. Changes take effect immediately.")
		"Music credits":
			_note("Music", "View the composers, tracks and licenses.")
		"Quit game":
			_note("Quit game", "Save and close Dusk.")
		"Keep playing", "Save and quit":
			_note("Quit the game?", "It will be saved%s first." % (" in" + _slot() if _slot() != "" else ""))
		"Quit anyway":
			_note("Not saved", Game.SAVE_FAILED)
		"Back":
			_note("Resume play", "Return to " + str(SaveSlots.PLACES.get(s.map, s.map.capitalize())) + ".")


## " slot 2", or nothing for a game kept outside the three slots.
func _slot() -> String:
	var paths := SaveSlots.paths()
	return "" if paths.size() == 1 else " slot %d" % (paths.find(Game.save_path) + 1)


func _note(title: String, body: String) -> void:
	var y := 23 if get_child_count() else 0
	var heading := Style.label(self, "", Rect2(0, y, 240, 23), 14, Journal.WINE)
	Style.pause_heading(heading, 17)
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.text = title
	Style.rule(self, Rect2(0, y + 24, 266, 1), Color("#C79E84"))
	var words := Style.label(self, "", Rect2(0, y + 28, 266, 73 - y), 13, Journal.INK)
	words.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.max_lines_visible = 2 if y else 3
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.text = body


func _party(party: Array) -> void:
	var small := party.size() <= 2
	if small and not party.is_empty():
		var portrait := TextureRect.new()
		portrait.texture = Journal.bust(party[0].species_id, true)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture_filter = TEXTURE_FILTER_LINEAR
		portrait.size = Vector2(98, 98)
		add_child(portrait)
	for i in party.size():
		var c: Creature = party[i]
		var x := 106 if small else 137 * (i % 2)
		var y := 26 if party.size() == 1 else (i if small else floori(i / 2.0)) * 51
		var w := 137 if small else 116
		var name_label := Style.label(self, c.own_name(), Rect2(x, y, w - 40, 21), 14, Journal.INK)
		Style.pause_heading(name_label, 21 if party.size() == 1 else 17)
		Style.label(self, "Lv %d" % c.level, Rect2(x + w - 42, y, 42, 21), 13, Journal.WINE).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var ratio := float(c.hp) / c.max_hp()
		Style.rule(self, Rect2(x, y + 23, w, 4), Journal.DUST)
		Style.rule(self, Rect2(x, y + 23, roundf(w * ratio), 4), Color("#38605C") if ratio > 0.25 else Journal.WINE)
		Style.label(self, "Fainted" if c.fainted() else "HP   %d / %d" % [c.hp, c.max_hp()], Rect2(x, y + 28, w, 18), 13, Journal.WINE)
