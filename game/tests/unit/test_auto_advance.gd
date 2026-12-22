extends RefCounted
## Lines that move on by themselves (Options, Gameplay, Auto-advance).

const OPTS := "user://test_auto_advance.cfg"
const SCRIPT := """
=== talk
rook: One.
wick: This one is a good deal longer, so it stays on the screen for a while.
@beat 200
rook: Well?
* Yes -> after
* No -> after
=== after
rook: Fine.
=== card
@card The next morning
rook: Up.
=== fight
rook: Before.
@battle lad_quay
rook: After.
"""

var tree := Engine.get_main_loop() as SceneTree


func _box(pace := "normal") -> DialogueBox:
	Game.options = Options.new()
	Game.options.text_speed = "fast"
	Game.options.auto_advance = pace
	Game.new_game()
	Game.busy = false
	Game.story = DlgParser.parse(SCRIPT).nodes
	var b: DialogueBox = load("res://dialogue/dialogue_box.tscn").instantiate()
	tree.root.add_child(b)
	return b


func _done(b: DialogueBox) -> void:
	b.free()
	Game.options = Options.new()
	Game.load_story()
	Game.busy = false


## Plays `seconds` of game time, or until `done` says so. The time it took.
func _play(b: DialogueBox, seconds: float, done := func(): return false) -> float:
	var spent := 0.0
	while spent < seconds and not done.call():
		await tree.process_frame
		spent += b.get_process_delta_time()
	return spent


func test_off_by_default_and_kept():
	var o := Options.new()
	T.eq(o.auto_advance, "off")
	o.auto_advance = "slow"
	o.save(OPTS)
	T.eq(Options.load_from(OPTS).auto_advance, "slow")
	var f := FileAccess.open(OPTS, FileAccess.WRITE)
	f.store_string("[text]\nauto_advance=\"warp\"\n")
	f.close()
	T.eq(Options.load_from(OPTS).auto_advance, "off")
	DirAccess.remove_absolute(OPTS)


func test_lines_wait_for_confirm_when_off():
	var b := _box("off")
	b.begin("talk")
	await _play(b, 12.0)
	T.eq(b._plain, "One.")
	_done(b)


func test_lines_move_on_and_the_choice_waits():
	var b := _box()
	b.begin("talk")
	var short := await _play(b, 10.0, func(): return b._plain != "One.")
	T.ok(short > DialogueBox.AUTO_HOLD and short < 3.0, "a short line took %s" % short)
	var words := b._plain
	var long := await _play(b, 20.0, func(): return b._plain != words)
	T.ok(long > short * 2.0, "a longer line stays longer: %s" % long)
	await _play(b, 10.0, func(): return b.choice_pending())
	T.ok(b.choice_pending())
	await _play(b, 12.0)
	T.ok(b.choice_pending() and b.is_open(), "never picks for the player")
	b.choose(0)
	await _play(b, 10.0, func(): return not b.is_open())
	T.ok(not b.is_open(), "the last line closes the scene")
	_done(b)


func test_each_pace_is_quicker_and_confirm_still_works():
	var took := []
	for pace in ["slow", "normal", "fast"]:
		var b := _box(pace)
		b.begin("talk")
		b.advance()
		b.advance()
		var words := b._plain
		T.ok(words.begins_with("This one"), "confirm moves on early")
		took.append(await _play(b, 20.0, func(): return b._plain != words))
		_done(b)
	T.ok(took[0] > took[1] and took[1] > took[2], str(took))


## Slow typing must not eat the time to read the end of the line.
func test_a_line_holds_after_it_has_finished_typing():
	var b := _box("fast")
	Game.options.text_speed = "slow"
	b.begin("talk")
	await _play(b, 10.0, func(): return not b._typing())
	var held := await _play(b, 10.0, func(): return b._plain != "One.")
	T.ok(held >= DialogueBox.AUTO_HOLD - 0.05, str(held))
	_done(b)


func test_it_waits_while_the_player_is_away_or_reading_back():
	var b := _box("fast")
	b.begin("talk")
	b.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _play(b, 8.0)
	T.eq(b._plain, "One.", "another window is in front")
	b.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	b.open_log()
	await _play(b, 8.0)
	T.eq(b._plain, "One.", "the log is open")
	b.past.close()
	await _play(b, 8.0, func(): return b._plain != "One.")
	T.ok(b._plain != "One.")
	_done(b)


func test_cards_stay_long_enough_to_see_and_fights_wait():
	var b := _box("fast")
	b.begin("card")
	var card := await _play(b, 20.0, func(): return not b.ending.visible)
	T.ok(card >= DialogueBox.AUTO_CARD - 0.1 and card < 8.0, str(card))
	T.eq(b._plain, "Up.")
	await _play(b, 10.0, func(): return not b.is_open())
	b.begin("fight")
	await _play(b, 10.0, func(): return b.waiting_for_battle())
	await _play(b, 5.0)
	T.ok(b.waiting_for_battle(), "the fight decides when it's over")
	_done(b)
