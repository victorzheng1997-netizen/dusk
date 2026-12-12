extends RefCounted

const BOX := "res://dialogue/dialogue_box.tscn"
const SCRIPT := """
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
=== clue
@clue keepers_lamp
> Noted.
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


func test_words_never_hop_rows_while_typing():
	var b := _box()
	Game.story = DlgParser.parse("=== long\nrook: Four ten in the morning. I was sitting on the kitchen floor with the phone plugged in, waiting.\n").nodes
	b.begin("long")
	var label: Label = b._text
	label.visible_characters = -1
	var rows := label.get_line_count()
	T.ok(rows > 1, "the sample line wraps")
	for n in range(1, label.text.length()):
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


func test_menu_keeps_clear_of_people():
	var size := Vector2(240, 90)
	T.ok(DialogueLayout.menu(size, []).x > 320, "right by default")
	var on_right := [Rect2(450, 120, 60, 110)]
	T.ok(DialogueLayout.menu(size, on_right).x < 320, "left when people stand on the right")


func test_words_wait_for_the_box_and_the_portraits():
	var b := _box()
	b.begin("two")
	b._type(DialogueBox.EASE_IN * 0.9)
	T.eq(b.visible_text(), "", "the box settles first")
	b._type(DialogueBox.EASE_IN * 0.2)
	T.ok(b.visible_text() != "", "then the words start")
	b._root.modulate.a = 1.0
	b._text.visible_characters = -1
	b.advance()  # Wick to Rook, so the portraits change sides
	b._type(DialogueBox.SWAP * 0.9)
	T.eq(b.visible_text(), "", "the portraits change first")
	_done(b)


func test_the_memory_shows_rook_at_eighteen():
	var b := _box()
	Game.story = DlgParser.parse("=== call\nada: Have you got your ticket?\n").nodes
	Game.state.set_flag("prologue_pending")
	b.begin("call")
	T.ok(b.portrait_path().ends_with("ada_neutral.png"), b.portrait_path())
	T.ok(str(b._cast[true]).ends_with("young_rook_neutral.png"), str(b._cast[true]))
	_done(b)
