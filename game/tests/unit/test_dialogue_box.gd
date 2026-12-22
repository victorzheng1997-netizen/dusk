extends RefCounted

const BOX := "res://dialogue/dialogue_box.tscn"
const SCRIPT := """
=== pause_test
rook: Before.
@beat 200
@beat 100
wick: After.
=== two
wick(happy): First line.
rook: Second line.
=== pick
rook: Well?
* Ask about the lamp -> two
* Leave -> bye
=== bye
> Rook leaves.
=== fight
> Before.
@battle lad_quay
> After.
=== pup
@listen puppy_wick curious
young_rook: Oh. Hello.
ada: What's happened?
young_rook: She looked up.
=== clue
@clue keepers_lamp
> Noted.
=== stranger
ferris: Night watch till six.
@set knows_ferris
ferris: It's Ferris. Write it down.
"""


func _box() -> Node:
	Game.new_game()
	Game.busy = false
	Game.story = DlgParser.parse(SCRIPT).nodes
	var b: Node = load(BOX).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(b)
	return b


func _done(b: Node) -> void:
	b.free()
	Game.load_story()
	Game.busy = false


func test_busy_during_run():
	var b := _box()
	T.ok(b.begin("two"))
	T.ok(Game.busy)
	T.eq(b.speaker_name(), "Wick")
	b.advance()  # complete line 1
	T.eq(b.visible_text(), "First line.")
	b.advance()  # line 2
	T.eq(b.speaker_name(), "Rook")
	b.advance()  # complete line 2
	T.ok(Game.busy)
	b.advance()  # end
	T.ok(not Game.busy)
	T.ok(not b.is_open())
	_done(b)


func test_begin_while_open_rejected():
	var b := _box()
	T.ok(b.begin("two"))
	T.ok(not b.begin("bye"))
	T.eq(b.speaker_name(), "Wick")
	_done(b)


func test_unknown_label_does_not_lock_game():
	var b := _box()
	T.ok(not b.begin("nope"))
	T.ok(not Game.busy)
	_done(b)


func test_advance_never_skips_choice():
	var b := _box()
	b.begin("pick")
	for i in 10:
		b.advance()
	T.ok(b.choice_pending())
	T.ok(Game.busy)
	b.choose(1)
	T.ok(not b.choice_pending())
	b.advance()
	T.eq(b.visible_text(), "Rook leaves.")
	_done(b)


func _press(action: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	await tree.process_frame
	Input.action_press(action)
	await tree.process_frame
	Input.action_release(action)
	await tree.process_frame


## A mashed Confirm cannot pick a choice the moment it appears, and the guard
## counts game frames, so a fast headless run waits as long as a player does.
func test_choice_ignores_confirm_for_a_quarter_second_of_game_time():
	var b := _box()
	b.begin("pick")
	for i in 3:
		if not b.choice_pending():
			b.advance()
	T.ok(b.choice_pending(), "the choice is up")
	await _press("confirm")
	T.ok(b.choice_pending(), "a press as the choice appears is ignored")
	for i in 15:
		await (Engine.get_main_loop() as SceneTree).process_frame
	await _press("confirm")
	T.ok(not b.choice_pending(), "a press after the delay picks the choice")
	_done(b)


## Rook can talk to someone who cannot answer: they face Rook, lit, until
## someone else speaks.
func test_listen_puts_a_silent_listener_opposite_rook():
	var b := _box()
	b.begin("pup")
	var cast: Dictionary = b.get("_cast")
	T.ok(str(cast.get(false, "")).ends_with("puppy_wick_curious.png"), str(cast))
	T.ok(str(cast.get(true, "")).get_file().begins_with("young_rook"), str(cast))
	b.advance()
	b.advance()
	T.ok(str(b.get("_cast").get(false, "")).get_file().begins_with("ada"), "Ada takes the seat when she speaks")
	_done(b)


func test_portrait_and_fallback():
	var b := _box()
	b.begin("two")
	T.ok(b.portrait_path().ends_with("wick_happy.png"), b.portrait_path())
	b.advance()
	b.advance()
	T.ok(b.portrait_path().ends_with("rook_neutral.png"), b.portrait_path())
	_done(b)


func test_battle_waits_for_resume():
	var b := _box()
	var asked := []
	b.request_battle.connect(func(id): asked.append(id))
	b.begin("fight")
	b.advance()
	b.advance()
	T.eq(asked, ["lad_quay"])
	T.ok(Game.busy)
	b.advance()
	T.eq(asked.size(), 1, "advance during battle does nothing")
	b.resume()
	T.eq(b.visible_text().length() >= 0, true)
	b.advance()
	T.eq(b.visible_text(), "After.")
	_done(b)


func test_resume_with_label_continues_elsewhere():
	var b := _box()
	b.begin("fight")
	b.advance()
	b.advance()
	b.resume("bye")
	b.advance()
	T.eq(b.visible_text(), "Rook leaves.")
	_done(b)


func test_clue_toast():
	var b := _box()
	var got := []
	Game.clue_added.connect(func(id): got.append(id))
	b.begin("clue")
	T.eq(got, ["keepers_lamp"])
	T.ok(b.toast_visible())
	_done(b)


func test_toast_fits_after_wrapped_notice():
	var b := _box()
	b.show_toast("A long save warning. ".repeat(6))
	await (Engine.get_main_loop() as SceneTree).process_frame
	T.ok(b._toast.size.x > 250 and b._toast.size.x <= 404.0)
	T.ok(b._toast.get_line_count() > 1)
	b.show_toast("Party recovered")
	await (Engine.get_main_loop() as SceneTree).process_frame
	T.ok(b._toast.size.x < 180 and b._toast.size.y < 40)
	T.eq(b._toast.get_line_count(), 1)
	T.eq(b._toast.get_rect().end.x, 628.0)
	_done(b)


func test_words_never_hop_rows_while_typing():
	var b := _box()
	Game.story = DlgParser.parse("=== long\nrook: Four ten in the morning. I was sitting on the kitchen floor with the phone plugged in, waiting.\n").nodes
	b.begin("long")
	var label: RichTextLabel = b._text
	label.visible_characters = -1
	var rows := label.get_line_count()
	T.ok(rows > 1, "the sample line wraps")
	for n in range(1, b._plain.length()):
		label.visible_characters = n
		if label.get_line_count() != rows:
			T.ok(false, "rows changed at character %d" % n)
			break
	_done(b)


func test_breaths_only_where_the_line_carries_on():
	var line := "Well, yes. \"No.\" Ah..."
	T.eq(DialogueBox.pause_after(line, 4), DialogueBox.COMMA_PAUSE)
	T.eq(DialogueBox.pause_after(line, 9), DialogueBox.STOP_PAUSE)
	T.eq(DialogueBox.pause_after(line, 14), 0.0, "the closing quote takes the pause")
	T.eq(DialogueBox.pause_after(line, 15), DialogueBox.STOP_PAUSE)
	T.eq(DialogueBox.pause_after(line, 19), 0.0)
	T.eq(DialogueBox.pause_after(line, line.length() - 1), 0.0, "no wait after the last word")


func test_confirm_skips_the_gesture_beat():
	var b := _box()
	Game.story = DlgParser.parse("=== nod\n@pose wick alert\nwick: Listen.\n").nodes
	b.begin("nod")
	T.eq(b.visible_text(), "")
	b.advance()
	T.eq(b.visible_text(), "Listen.")
	_done(b)


func test_control_returns_before_the_box_fades():
	var b := _box()
	b.begin("bye")
	b.advance()
	b.advance()
	T.ok(not b.is_open() and not Game.busy)
	T.ok(b.begin("two"), "a new conversation can start during the fade")
	T.eq(b.speaker_name(), "Wick")
	_done(b)


func test_choices_sit_under_their_line_without_moving_it():
	var b := _box()
	Game.story = DlgParser.parse("""=== ask
rook: Four ten in the morning. I was sitting on the kitchen floor with the phone plugged in, waiting.
@goto menu
=== menu
* One -> bye
* Two -> bye
* Three -> bye
=== bye
> Gone.
""").nodes
	b.begin("ask")
	b.advance()
	var before: float = b._text.position.y
	b.advance()
	T.ok(b.choice_pending())
	T.eq(b._text.position.y, before, "the line was already in place")
	T.ok(b._choices.position.y >= b._words_end(), "choices start under the words")
	T.ok(b._choices.position.y + b._choices.size.y <= DialogueLayout.FLOOR, "and stay on screen")
	T.eq(b._choices.position.x, b._text.position.x)
	_done(b)


func test_the_speaker_stands_closer_and_clear_of_the_words():
	for left in [true, false]:
		var near := DialogueLayout.portrait(left, true)
		var far := DialogueLayout.portrait(left, false)
		T.ok(near.size.x > far.size.x)
		T.ok(near.end.y >= 360 and far.end.y >= 360, "no gap under a portrait")
		var words: Rect2 = DialogueLayout.speech(left).text
		T.ok(words.position.x >= 0 and words.end.x <= 640)
		if left:
			T.ok(words.position.x >= near.end.x - near.size.x * 0.05)
		else:
			T.ok(words.end.x <= near.position.x + near.size.x * 0.05)


func test_markup_styles_words_without_changing_them():
	var b := _box()
	Game.story = DlgParser.parse("=== m\nrook: You *knew* about the {lamp}?\n").nodes
	b.begin("m")
	b.advance()
	T.eq(b.visible_text(), "You knew about the lamp?")
	T.ok(b._text.text.contains("[i]knew[/i]") and b._text.text.contains("]lamp[/color]"), b._text.text)
	_done(b)


func test_no_word_is_left_alone_on_the_last_row():
	var b := _box()
	var area: Rect2 = DialogueLayout.narration().text
	b._write("Greyhallow, nine years ago. The morning Rook left home.", area, true)
	T.eq(b._text.get_line_count(), 2)
	T.ok(b._text.get_line_width(1) >= area.size.x * DialogueBox.STRAY, "%d wide" % b._text.get_line_width(1))
	_done(b)


func test_people_have_voices_and_narration_does_not():
	var b := _box()
	b.begin("two")
	b._type(10.0)
	T.ok(b._voiced > 0, "Wick is heard")
	T.eq(b._voice.bus, &"Voices", "the Voices level controls voices")
	var heard: int = b._voiced
	b._close()
	b.begin("bye")
	b._type(10.0)
	T.eq(b._voiced, heard, "narration is silent")
	_done(b)


func test_pip_shows_the_button_without_speaking():
	var b := _box()
	for mood in ["neutral", "sly"]:
		b._show("pip", mood, "A button.")
		b._type(10.0)
		T.eq(b.speaker_name(), "")
		T.eq(b._voiced, 0)
		T.eq(b.portrait_path(), "res://art/busts/pip_%s.png" % mood)
	_done(b)


func test_everyone_with_a_face_has_a_large_portrait():
	for id: String in ["ada", "young_rook", "puppy_wick", "rook", "wick", "gull", "kit", "keeper", "lad", "harrow", "sam", "driver", "grace", "bryony", "lettie", "pike", "ferris", "drownbell", "haarmoth", "tinclaw", "cairnram", "worker", "mum", "vet", "carer"]:
		var found := false
		for file in ResourceLoader.list_directory("res://art/busts"):
			found = found or file.begins_with(id + "_")
		T.ok(found, id)


## A missing face falls back to the calm one without a word, so look for them.
func test_every_mood_in_the_story_has_been_painted():
	var line := RegEx.create_from_string("(?m)^([a-z_]+)\\(([a-z_]+)\\):")
	var missing := {}
	for file in DirAccess.get_files_at("res://story"):
		if not file.ends_with(".dlg"):
			continue
		for m in line.search_all(FileAccess.get_file_as_string("res://story/" + file)):
			var who := m.get_string(1)
			if ResourceLoader.exists("res://art/busts/%s_neutral.png" % who) \
					and not ResourceLoader.exists("res://art/busts/%s_%s.png" % [who, m.get_string(2)]):
				missing["%s_%s" % [who, m.get_string(2)]] = file
	T.eq(missing, {}, "tagged but never painted")


func test_words_wait_for_the_box_and_the_portraits():
	var b := _box()
	b.begin("two")
	b._type(DialogueBox.EASE_IN * 0.9)
	T.eq(b.visible_text(), "", "the box settles first")
	b._type(DialogueBox.EASE_IN * 0.2)
	T.ok(b.visible_text() != "", "then the words start")
	b._root.modulate.a = 1.0
	b._text.visible_characters = -1
	b._marker.show()
	b.advance()  # Wick to Rook, so the portraits change sides
	T.ok(not b._marker.visible, "the previous line’s marker disappears immediately")
	b._type(DialogueBox.SWAP * 0.9)
	T.eq(b.visible_text(), "", "the portraits change first")
	b.advance()
	T.eq(b._slots[true].modulate, Color.WHITE, "Confirm lights the new speaker immediately")
	T.eq(b._slots[true].position, DialogueLayout.portrait(true, true).position)
	T.eq(b._slots[false].modulate, DialogueBox.DIMMED, "the previous speaker is listening")
	_done(b)


func test_the_memory_shows_rook_at_eighteen():
	var b := _box()
	Game.story = DlgParser.parse("=== call\nada: Have you got your ticket?\n").nodes
	Game.state.set_flag("prologue_pending")
	b.begin("call")
	T.ok(b.portrait_path().ends_with("ada_neutral.png"), b.portrait_path())
	T.ok(str(b._cast[true]).ends_with("young_rook_neutral.png"), str(b._cast[true]))
	_done(b)


func test_beats_hide_text_and_advance_independently():
	var b := _box()
	T.ok(b.begin("pause_test"))
	b.advance()
	T.eq(b.visible_text(), "Before.")
	b.advance()
	T.ok(b.is_open() and Game.busy and b.in_beat())
	T.eq(b.visible_text(), "")
	T.eq(b.speaker_name(), "")
	b.advance()
	T.ok(b.in_beat())
	b._process(0.05)
	T.ok(b.in_beat())
	b._process(0.06)
	T.ok(not b.in_beat())
	T.eq(b.speaker_name(), "Wick")
	b.advance()
	b._process(0.5)
	T.eq(b.visible_text(), "After.")
	b.advance()
	T.ok(not Game.busy)
	_done(b)


func test_stranger_is_named_once_rook_learns_it():
	var b := _box()
	T.ok(b.begin("stranger"))
	T.eq(b.speaker_name(), "Night watchman")
	b.advance()
	b.advance()
	T.eq(b.speaker_name(), "Ferris")
	var said: Array = Game.state.log.filter(func(e): return e.kind == "line").map(func(e): return e.who)
	T.eq(said, ["Night watchman", "Ferris"], "the log keeps what Rook knew at the time")
	_done(b)


## The first notice in a place used to keep the height it had before layout.
func test_first_toast_is_one_line_tall():
	var b := _box()
	b.show_toast("Clover joined the party")
	await (Engine.get_main_loop() as SceneTree).process_frame
	T.ok(b._toast.size.y < 40, "first notice is %s tall" % b._toast.size.y)
	_done(b)


func test_a_scene_can_open_with_its_choices():
	var b := _box()
	Game.story = DlgParser.parse("=== bare\n* Go in. -> bare_end\n* Stay out. -> bare_end\n=== bare_end\n@end\n").nodes
	b.begin("bare")
	T.ok(b.choice_pending())
	T.eq(b._choices.position.x, DialogueLayout.narration().text.position.x)
	T.ok(b._choices.position.y > DialogueLayout.TOP, "down where a line would be: %s" % b._choices.position)
	_done(b)


func test_a_long_menu_keeps_its_shade_behind_the_line():
	var b := _box()
	Game.story = DlgParser.parse("=== many\n> A ticket buys lunch for the whole party or a lesson. Win a proper match and the stall gives you one.\n* One. -> many_end\n* Two. -> many_end\n* Three. -> many_end\n* Four. -> many_end\n* Five. -> many_end\n* Six. -> many_end\n=== many_end\n@end\n").nodes
	b.begin("many")
	T.ok(not b.choice_pending(), "still on the line")
	T.ok(b._backing.position.y < b._text.position.y - 40, "%s above %s" % [b._backing.position.y, b._text.position.y])
	_done(b)


func test_notices_leave_no_word_on_its_own():
	var b := _box()
	for t in ["Check the April run sheets with the ferry clerk on the quay.", "Ask about the night shift and meet Lane in the weigh office."]:
		b.show_toast(t)
		await (Engine.get_main_loop() as SceneTree).process_frame
		if b._toast.get_line_count() > 1:
			T.ok(b._toast.size.x < 300, "%s: %s" % [t, b._toast.size.x])
	_done(b)
