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
