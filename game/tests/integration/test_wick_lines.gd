extends RefCounted
## Wick talks during fights: a few short lines over her, at most two a fight.

var _h: Harbour
var _result := [""]


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _until(done: Callable, frames := 6000) -> void:
	for i in frames:
		if done.call():
			return
		await _tree().process_frame
	T.ok(false, "waited too long")


func _run(b: BattleScene) -> void:
	_result[0] = await b.start(_h.stage)


## A fight on the quay with Wick and Gull, waiting at the first menu.
func _open(id: String, text_time := 0.05) -> BattleScene:
	Game.new_game()
	Game.busy = false
	Game.state.party.append(Creature.create("gull", 12))
	for flag in ["intro_done", "pair_lesson", "switch_hint_seen", "wild_lesson"]:
		Game.state.set_flag(flag)
	_h = load("res://maps/harbour.tscn").instantiate()
	_tree().root.add_child(_h)
	var b := _h.battle
	b.battle_seed = 3
	b.text_time = text_time
	_result = [""]
	T.ok(b.prepare(id))
	await _h.stage.enter("lad_quay", b.lineup(false), b.lineup(true))
	_run(b)
	await _until(func(): return b.pending())
	return b


func _done(b: BattleScene) -> void:
	if _result[0] == "":
		b.autoplay = "lose"
		b.end_turn()
		await _until(func(): return _result[0] != "")
	await _h.stage.exit()
	_h.free()
	Game.new_game()
	Game.busy = false


## Lets whatever is showing fade, so the next line has the bubble.
func _quiet(b: BattleScene) -> void:
	await _until(func(): return b.hud._remark.text == "")


func test_at_most_two_a_fight():
	var b := await _open("pike")
	b.autoplay = "win"
	b.end_turn()
	await _until(func(): return _result[0] != "")
	T.ok(b.wick_said.size() <= BattleScene.WICK_MOST, str(b.wick_said))
	T.ok(not b.wick_said.is_empty(), "she said something")
	await _done(b)


func test_windup_is_noticed():
	var b := await _open("ring")
	await _quiet(b)
	b.rules.units.e0.plans = [{"move": "deep_breath", "place": -1, "stopped": ""}]
	b._on_round()
	T.ok(b.hud._remark.text.replace("\n", " ") in GameData.wick_lines("windup"), b.hud._remark.text)
	T.eq(b.hud._remark_by, b.rules.wick())
	var p: Control = b.hud._plates[b.rules.wick()]
	T.ok(b.hud._remark.position.y + b.hud._remark.get_line_count() * 17.0 <= p.position.y - 35.0, "clear of her plate")
	await _done(b)


func test_silent_when_she_is_away():
	var b := await _open("ring")
	await _quiet(b)
	var said := b.wick_said.duplicate()
	b.rules.units[b.rules.wick()].hp = 0
	b._wick("won")
	T.eq(b.hud._remark.text, "")
	T.eq(b.wick_said, said)
	await _done(b)


func test_a_fight_can_give_her_its_own_line():
	var b := await _open("ring")
	await _quiet(b)
	b.wick_said.clear()
	b._remarks.append({"when": "test", "by": "wick", "say": "That smell again."})
	b._remark("test")
	T.eq(b.hud._remark.text, "That smell again.")
	T.eq(b.hud._remark_by, "p0")
	T.eq(b.wick_said, ["That smell again."], "counts toward her two")
	await _done(b)


func test_every_line_fits():
	var b := await _open("ring")
	for moment in ["start", "windup", "broken", "weak", "friend_low", "won"]:
		var lines := GameData.wick_lines(moment)
		T.ok(not lines.is_empty(), moment)
		for line: String in lines:
			for row in b.hud._in_two(line.replace("{name}", "Gull")).split("\n"):
				var wide := b.hud._remark.get_theme_font("font").get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
				T.ok(wide <= 128.0, "%s: %s" % [moment, row])
	await _done(b)


## Her bubble never covers the arrow that shows whose turn it is.
func test_clear_of_the_turn_arrow():
	var b := await _open("ring")
	await _quiet(b)
	b.hud._turn_to(b.rules.wick())
	for t in ["I'm here.", "It's breathing in. Here it comes."]:
		await _quiet(b)
		T.ok(b._wick_says(t))
		for i in 10:
			await _tree().process_frame
		T.ok(b.hud._pointer.visible, "the arrow is up")
		var tall := b.hud._remark.get_line_count() * 17.0
		var words := Rect2(b.hud._remark.position + Vector2(64 - 60, 0), Vector2(120, tall))
		var arrow := Rect2(b.hud._pointer.position - Vector2(0, 4), b.hud._pointer.size + Vector2(0, 4))
		T.ok(not words.intersects(arrow), "%s: %s over %s" % [t, words, arrow])
	await _done(b)
