extends RefCounted
## Exercise the real conversation, stage, battle UI and return to the quay.

const HARBOUR := "res://maps/harbour.tscn"
const SAVE := "user://test_harbour_battle.json"
const LUNGE := 1
const LOW_GROWL := 2

var _old_save := ""
var _old_state: GameStateData
var _old_busy := false
var _asked: Array[String] = []


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _spawn(move: int, args := PackedStringArray()) -> Harbour:
	_old_save = Game.save_path
	_old_state = Game.state
	_old_busy = Game.busy
	Game.save_path = SAVE
	Game.new_game()
	Game.busy = false
	Game.state.set_flag("intro_done")
	var h: Harbour = load(HARBOUR).instantiate()
	h.dev_args = args
	h.dialogue_requested.connect(func(label): _asked.append(label))
	_tree().root.add_child(h)
	h.battle.autoplay = true
	h.battle.autoplay_move = move
	h.battle.text_time = 0.0
	if not args.is_empty():
		return h
	var lad := h.find_npc("lad")
	h.rook.global_position = lad.global_position + Vector3(-1.1, 0, 0)
	h.rook.face_toward(lad.global_position)
	h.wick.global_position = h.rook.global_position + Vector3.LEFT
	return h


func _done(h: Harbour) -> void:
	h.free()
	Game.save_path = _old_save
	Game.state = _old_state
	Game.busy = _old_busy
	for path in [SAVE, SAVE + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


## advance() has no effect during the fight. Bound the wait so a missing
## resume fails the test rather than hanging the suite.
func _finish(h: Harbour) -> void:
	for i in 2400:
		if not h.dialogue.is_open():
			break
		h.dialogue.advance()
		await _tree().process_frame
	T.ok(not h.dialogue.is_open(), "dialogue closed")
	T.ok(not Game.busy, "control returned to Rook")


func test_win_runs_follow_up_and_opens_the_gate():
	var h := _spawn(LUNGE)
	T.ok(h.interact())
	T.eq(_asked, ["lad"])
	await _finish(h)
	T.ok(Game.state.has_flag("lad_quay_won"))
	T.ok(Game.state.has_flag("lad_gone"))
	T.ok(Game.state.case_file.has_clue("working_late"))
	var lad := h.find_npc("lad")
	T.ok(not lad.visible)
	for shape in lad.find_children("*", "CollisionShape3D", true, false):
		T.ok(shape.disabled, "gate open")
	T.ok(h.wick.visible)
	_done(h)


func test_dev_battle_skips_opening_but_runs_follow_up():
	if not OS.is_debug_build():
		return
	var h := _spawn(LUNGE, PackedStringArray(["--dev-battle=lad_quay"]))
	T.ok(Game.busy and not h.dialogue.is_open())
	for i in 2400:
		if h.dialogue.is_open() or not Game.busy:
			break
		await _tree().process_frame
	T.ok(Game.state.has_flag("lad_quay_won"))
	T.ok(h.dialogue.is_open())
	await _finish(h)
	T.ok(Game.state.has_flag("lad_gone"))
	_done(h)


func test_loss_puts_rook_in_front_of_lad():
	var h := _spawn(LOW_GROWL)
	var reserve := Creature.create("gull", 8)
	reserve.hp = 1
	Game.state.party.append(reserve)
	T.ok(h.interact())
	await _finish(h)
	T.ok(not Game.state.has_flag("lad_quay_won"))
	for c in Game.state.party:
		T.eq(c.hp, c.max_hp())
	var lad := h.find_npc("lad")
	T.ok(lad.visible)
	T.ok(h.rook.global_position.distance_to(lad.global_position) <= Harbour.REACH)
	T.ok(h.wick.visible and h.wick.global_position.distance_to(h.rook.global_position) <= 1.5)
	h.battle.autoplay_move = LUNGE
	T.ok(h.interact(), "retry without moving")
	T.eq(_asked, ["lad", "lad"])
	await _finish(h)
	T.ok(Game.state.has_flag("lad_gone"), "retry won")
	_done(h)


func test_win_saves_only_after_follow_up():
	var h := _spawn(LUNGE)
	T.eq(DirAccess.remove_absolute(SAVE), OK, "remove map entry save")
	T.ok(h.interact())
	for i in 2400:
		if Game.state.has_flag("lad_quay_won") or not h.dialogue.is_open():
			break
		h.dialogue.advance()
		await _tree().process_frame
	T.ok(Game.state.has_flag("lad_quay_won"))
	T.ok(h.dialogue.is_open() and Game.busy, "follow-up in progress")
	T.ok(not Game.state.has_flag("lad_gone"))
	for i in 20:
		if not h.dialogue.is_open():
			break
		T.ok(not FileAccess.file_exists(SAVE), "no save during the follow-up")
		h.dialogue.advance()
	var saved := SaveSystem.load_state(SAVE)
	T.ok(saved != null, "autosaved on close")
	if saved:
		T.ok(saved.has_flag("lad_quay_won") and saved.has_flag("lad_gone"))
		T.ok(saved.case_file.has_clue("working_late"))
	_done(h)
