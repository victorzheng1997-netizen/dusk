extends RefCounted
## Two Taps on the real stage: Rook's knee, the sound, Wick's flame, and her
## second turn.

var _h: Harbour
var _result := [""]


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _until(done: Callable, frames := 2400) -> void:
	for i in frames:
		if done.call():
			return
		await _tree().process_frame
	T.ok(false, "waited too long")


func _run(b: BattleScene) -> void:
	_result[0] = await b.start(_h.stage)


func test_two_taps_plays_out():
	Game.new_game()
	Game.busy = false
	for flag in ["intro_done", "pair_lesson", "switch_hint_seen", "wild_lesson"]:
		Game.state.set_flag(flag)
	_h = load("res://maps/harbour.tscn").instantiate()
	_tree().root.add_child(_h)
	var b := _h.battle
	b.battle_seed = 3
	b.text_time = 0.0
	_result = [""]
	T.ok(b.prepare("ring"))
	await _h.stage.enter("lad_quay", b.lineup(false), b.lineup(true))
	_run(b)
	await _until(func(): return b.pending())
	b.end_turn()
	await _until(func(): return b.rules.round_no == 2 and b.pending())
	var cues := []
	b.cue.connect(func(id): cues.append(id))
	b.text_time = 1.0  # long enough to look at
	T.ok(b.choose("rook", "taps"))
	await _until(func(): return b.hud._text.text == "Rook taps their knee twice.")
	T.ok(_h.stage.fighters.p0.boost > 1.0, "her flame flares")
	T.eq(_h.stage._rook_does, "tap")
	var seen := [_h.stage._rook.pose]
	for i in 120:
		await _tree().process_frame
		if _h.stage._rook.pose != seen[-1]:
			seen.append(_h.stage._rook.pose)
	var at := seen.find("kneel")
	T.ok(at > 0 and seen.slice(at, at + 6) == ["kneel", "lift", "tap", "lift", "tap", "kneel"], str(seen))
	T.ok(seen.slice(1, at).all(func(p): return p in ["ready", "bend", "lower", "crouch"]), "straight down, no stand in between: %s" % [seen])
	T.eq(cues, ["two_taps"])
	b.text_time = 0.0
	await _until(func(): return b.pending())
	T.ok("p0" in b.hud.ready_to_act(), "her turn again")
	var taps := {"id": "taps"}
	T.eq(b.hud._why_not(taps), "Rook has already done that this fight.")
	b.rules.tapped = false
	b.rules.units.p0.hp = 0
	T.eq(b.hud._why_not(taps), "Wick has to be up and fighting.")
	b.rules.units.p0.hp = 1
	b.autoplay = "lose"
	b.end_turn()
	await _until(func(): return _result[0] != "")
	await _h.stage.exit()
	_h.free()
	Game.new_game()
	Game.busy = false
