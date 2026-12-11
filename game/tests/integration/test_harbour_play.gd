extends RefCounted
## Talking, examining and step triggers in the 3D harbour (ported from the
## 2D test_overworld.gd).

const HARBOUR := "res://maps/harbour.tscn"
const SAVE := "user://test_harbour_play_save.json"

var _asked: Array[String] = []
var _old_save := ""


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _ticks(n: int) -> void:
	for i in n:
		await _tree().physics_frame


func _spawn(story := false, args := PackedStringArray(), intro_done := true) -> Harbour:
	_old_save = Game.save_path
	Game.save_path = SAVE
	Game.new_game()
	Game.busy = false
	if intro_done:
		Game.state.set_flag("intro_done")
	var h: Harbour = load(HARBOUR).instantiate()
	h.run_dialogue = story
	h.dev_args = args
	_asked = []
	h.dialogue_requested.connect(func(l): _asked.append(l))
	_tree().root.add_child(h)
	return h


func _done(h: Harbour) -> void:
	h.free()
	Game.busy = false
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	Game.save_path = _old_save


## Puts Rook at p looking toward `look`, without ticking physics.
func _put(h: Harbour, p: Vector3, look: Vector3) -> Walker:
	var r: Walker = h.get_node("Rook")
	r.global_position = p
	r.reset_physics_interpolation()
	r.face_toward(look)
	return r


func test_ignores_confirm_when_busy():
	var h := _spawn()
	_put(h, Vector3(6.2, 0, 1.0), Vector3(7.2, 0, 1.0))
	Game.busy = true
	T.ok(not h.interact(), "confirm while busy")
	T.eq(_asked, [])
	_done(h)


func test_talks_to_npc_in_front():
	var h := _spawn()
	_put(h, Vector3(6.2, 0, 1.0), Vector3(7.2, 0, 1.0))
	T.ok(h.interact())
	T.eq(_asked, ["keeper"])
	T.eq(h.find_npc("keeper").facing, "left")
	_done(h)


# Review Focus 2.
func test_diagonal_counts_behind_does_not():
	var h := _spawn()
	_put(h, Vector3(6.4, 0, 1.8), Vector3(7.2, 0, 1.0))
	T.ok(h.interact(), "diagonal, facing him")
	T.eq(_asked, ["keeper"])
	_put(h, Vector3(6.4, 0, 1.8), Vector3(5.6, 0, 2.6))
	T.ok(not h.interact(), "same spot, facing away")
	T.eq(_asked.size(), 1)
	_done(h)


func test_wick_beats_door():
	var h := _spawn()
	_put(h, Vector3(8.5, 0, -3.3), Vector3(8.5, 0, -5))
	var w: Walker = h.get_node("Wick")
	w.global_position = Vector3(8.0, 0, -3.8)
	T.ok(h.interact())
	T.eq(_asked, ["wick_idle"])
	_done(h)


func test_door_when_wick_is_away():
	var h := _spawn()
	_put(h, Vector3(8.5, 0, -3.3), Vector3(8.5, 0, -5))
	(h.get_node("Wick") as Walker).global_position = Vector3(2, 0, 1)
	T.ok(h.interact())
	T.eq(_asked, ["ada_door"])
	_done(h)


func test_examine_trigger():
	var h := _spawn()
	_put(h, Vector3(4.0, 0, 12.2), Vector3(4.0, 0, 14))
	T.ok(h.interact())
	T.eq(_asked, ["pier_end"])
	_done(h)


func test_nothing_in_reach():
	var h := _spawn()
	_put(h, Vector3(-4, 0, 0), Vector3(-4, 0, 2))
	(h.get_node("Wick") as Walker).global_position = Vector3(-8, 0, 0)
	T.ok(not h.interact())
	_done(h)


func test_hidden_npc_neither_blocks_nor_talks():
	var h := _spawn()
	Game.state.set_flag("lad_gone")
	h.refresh()
	var lad := h.find_npc("lad")
	T.ok(not lad.visible, "hidden")
	for c in lad.find_children("*", "CollisionShape3D", true, false):
		T.ok(c.disabled, "%s disabled" % c.name)
	_put(h, Vector3(16.0, 0, 1.7), Vector3(17.0, 0, 1.7))
	T.ok(not h.interact(), "can't talk to a hidden lad")
	_done(h)


# Review Focus 4.
func test_step_trigger_once_per_entry():
	var h := _spawn()
	Game.state.set_flag("gull_befriended")
	h.refresh()
	var r := _put(h, Vector3(22.5, 0.05, 0.4), Vector3(22.5, 0, 2))
	(h.get_node("Wick") as Walker).global_position = Vector3(10, 0, 0)
	await _ticks(2)
	r.input_override = Vector2(0, 1)
	await _ticks(60)
	r.input_override = Vector2.ZERO
	await _ticks(60)
	T.eq(_asked, ["quay_steps"], "once while standing in it")
	r.input_override = Vector2(0, -1)
	await _ticks(50)
	r.input_override = Vector2(0, 1)
	await _ticks(50)
	r.input_override = Vector2.ZERO
	T.eq(_asked, ["quay_steps", "quay_steps"], "again after stepping off and on")
	_done(h)


func test_step_trigger_needs_its_flag():
	var h := _spawn()
	var r := _put(h, Vector3(22.5, 0.05, 0.4), Vector3(22.5, 0, 2))
	await _ticks(2)
	r.input_override = Vector2(0, 1)
	await _ticks(60)
	T.eq(_asked, [])
	_done(h)


func test_pose_reaches_wick():
	var h := _spawn()
	h.dialogue_pose("wick", "alert")
	T.eq((h.get_node("Wick") as Walker).pose, "alert")
	_done(h)


func test_new_game_plays_intro_once():
	var h := _spawn(true, PackedStringArray(), false)
	T.ok(h.dialogue.is_open(), "intro opens on a new game")
	T.ok(Game.busy)
	h.free()
	Game.busy = false
	Game.state.set_flag("intro_done")
	var again: Harbour = load(HARBOUR).instantiate()
	_tree().root.add_child(again)
	T.ok(not again.dialogue.is_open(), "not again once intro_done")
	_done(again)


func test_dev_flag_skips_intro():
	var h := _spawn(true, PackedStringArray(["--dev-flags=lad_gone"]), false)
	T.ok(not h.dialogue.is_open(), "dev start skips the intro")
	T.ok(Game.state.has_flag("lad_gone"))
	T.ok(not h.find_npc("lad").visible, "refreshed after dev flags")
	_done(h)


func test_dev_keys_parse():
	T.eq(Harbour.parse_keys("120:confirm,180:case_file"), [[120, "confirm"], [180, "case_file"]])
	T.eq(Harbour.parse_keys("12:confirm,oops"), [])
	T.eq(Harbour.parse_keys("x:confirm"), [])


func test_dev_keys_press_confirm():
	var h := _spawn(false, PackedStringArray(["--dev-keys=3:confirm"]))
	_put(h, Vector3(6.2, 0, 1.0), Vector3(7.2, 0, 1.0))
	h.run_dialogue = true  # read input, but no dialogue box: catch the request
	h.set_process(true)
	await _ticks(8)
	# After a load the engine catches up several physics ticks in one frame;
	# the press is read on the next process frames.
	for i in 3:
		await _tree().process_frame
	h.run_dialogue = false
	T.eq(_asked, ["keeper"], "one press, one request")
	_done(h)


# Review (important): standing against a door, the door must not answer
# when Rook faces away from it.
func test_door_behind_does_not_answer():
	var h := _spawn()
	var w: Walker = h.get_node("Wick")
	w.global_position = Vector3(8.5, 0, -3.3)
	_put(h, Vector3(8.5, 0, -4.2), Vector3(8.5, 0, -3.3))
	T.ok(h.interact())
	T.eq(_asked, ["wick_idle"], "facing Wick, back to the door")
	w.global_position = Vector3(2, 0, 1)
	_put(h, Vector3(8.5, 0, -4.2), Vector3(10, 0, -4.2))
	T.ok(not h.interact(), "facing along the wall, nothing there")
	_put(h, Vector3(8.5, 0, -4.2), Vector3(8.5, 0, -6))
	T.ok(h.interact(), "facing the door")
	T.eq(_asked, ["wick_idle", "ada_door"])
	_done(h)
