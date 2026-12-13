extends RefCounted

const SAVE := "user://test_pike_staging.json"
const NAV := preload("res://tests/harbour_nav.gd")

var tree := Engine.get_main_loop() as SceneTree
var previous := Game.state
var busy := Game.busy
var path := Game.save_path


func _start() -> void:
	Game.new_game()
	Game.save_path = SAVE
	Game.busy = false
	Game.state.party.append(Creature.create("gull", 10))
	for f in ["lad_gone", "service_done", "gull_befriended", "quay_steps_searched", "gate_open", "marsh_arrived"]:
		Game.state.set_flag(f)
	for id in ["sawn_planks", "new_boards"]:
		Game.state.case_file.add_clue(id)
	T.eq(Game.make_deduction("sawn_planks", "new_boards"), "d_sabotage")


func _done() -> void:
	if tree.current_scene:
		tree.current_scene.free()
	Game.save_path = path
	Game.state = previous
	Game.busy = busy
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)


func _enter(at := Vector3(-1.66, 0, 1), toward := Vector2.RIGHT) -> Harbour:
	T.eq(Game.travel("cannery", at, toward), OK)
	await tree.scene_changed
	await tree.physics_frame
	return tree.current_scene as Harbour


func _step_physics(frames: int) -> void:
	for i in frames:
		await tree.physics_frame


func _advance_until(h: Harbour, pred: Callable, choice := 0, limit := 1200) -> bool:
	for i in limit:
		if pred.call():
			return true
		if not h.dialogue.is_open():
			return pred.call()
		if h.dialogue.waiting_for_battle():
			await tree.process_frame
			continue
		if h.dialogue.choice_pending():
			h.dialogue.choose(choice)
		else:
			h.dialogue.advance()
		await tree.process_frame
	return pred.call()


func test_pike_gives_ground_and_looks_at_window():
	_start()
	# Full evidence route tests progressive retreat while staying anchored at the gate.
	for clue in ["changed_lock", "ada_note"]:
		Game.state.case_file.add_clue(clue)
	T.eq(Game.make_deduction("ada_note", "changed_lock"), "d_search")
	Game.state.set_flag("ferris_confided")
	var h := await _enter()
	var pike := h.find_npc("pike")
	var gate := pike.get_node("Gate") as CollisionShape3D
	var home := pike.position
	var gate_world_x := gate.global_position.x
	var cues: Array[String] = []
	h.dialogue.request_pose.connect(func(actor: String, pose: String):
		cues.append("%s:%s" % [actor, pose])
	)

	h.battle.autoplay = true
	h.battle.autoplay_move = 2
	h.battle.text_time = 0
	h.battle.battle_seed = 4
	for c in Game.state.party:
		c.hp = 1

	T.ok(h.interact())
	# Wait for the first press cue ("pike:back") after choosing option 0.
	T.ok(await _advance_until(h, func(): return cues.has("pike:back"), 0), "first retreat cue")
	await _step_physics(22)
	var first_x := pike.position.x
	T.ok(first_x > home.x + 0.14, "Pike gives half a step on first press (%s vs %s)" % [first_x, home.x])
	T.ok(first_x < -0.1, "Pike stays west of the latch")
	T.ok(absf(gate.global_position.x - gate_world_x) < 0.01, "Gate collider stays fixed in world space")
	T.eq(pike.facing, "left")

	# Further evidence presses him back another notch.
	T.ok(await _advance_until(h, func(): return cues.count("pike:back") >= 2, 0), "second retreat cue")
	await _step_physics(22)
	T.ok(pike.position.x > first_x + 0.04, "Pike yields more ground on follow-up press")
	T.ok(pike.position.x <= home.x + HarbourActing.PIKE_MAX_BACK + 0.01, "Retreat stays clamped")
	T.ok(absf(gate.global_position.x - gate_world_x) < 0.01, "Gate collider still fixed")

	# Give the glance a silent moment before Pike speaks.
	T.ok(await _advance_until(h, func(): return cues.has("pike:window"), 0), "window cue")
	T.eq(pike.facing, "up", "Pike looks up toward the office window")
	T.ok(h.dialogue.in_beat() and Game.busy)
	T.eq(h.dialogue.visible_text(), "")
	h.dialogue.advance()
	T.eq(h.dialogue.speaker_name(), "Sergeant Pike")

	T.ok(await _advance_until(h, func(): return cues.has("pike:face"), 0), "face cue")
	T.eq(pike.facing, "left", "Pike turns back to face Rook")

	# Finish through the forced loss; Pike and his gate return cleanly to home.
	T.ok(await _advance_until(h, func(): return not h.dialogue.is_open(), 0, 2600), "loss dialogue ends")
	T.ok(not Game.busy and pike.visible and not gate.disabled)
	T.ok(pike.position.distance_to(home) < 0.005, "Pike resets to home after battle loss")
	T.ok(absf(gate.global_position.x - gate_world_x) < 0.01, "Gate restored at home")
	_done()


func test_pike_leaves_before_private_wick_exchange():
	_start()
	var h := await _enter()
	var pike := h.find_npc("pike")
	var gate := pike.get_node("Gate") as CollisionShape3D
	var latch := h.get_node("World/Latch") as Node3D
	var cam := h.get_node("CameraRig/Camera") as Camera3D
	var cues: Array[String] = []
	h.dialogue.request_pose.connect(func(actor: String, pose: String):
		cues.append("%s:%s" % [actor, pose])
	)

	h.battle.autoplay = true
	h.battle.autoplay_move = 0
	h.battle.text_time = 0
	h.battle.battle_seed = 4
	# Ensure a clean victory.
	for c in Game.state.party:
		c.level = 20
		c.hp = c.max_hp()

	T.ok(h.interact())
	# Advance into pike_after -> pike_release until Pike opens the latch.
	T.ok(await _advance_until(h, func(): return cues.has("pike:open"), 0, 2600), "latch open cue")
	T.ok(pike.visible, "Pike is still present when releasing the latch")
	h.dialogue.advance()
	T.eq(pike.facing, "left")
	T.ok(not latch.visible, "Latch drops out of sight on @pose pike open")
	T.ok(pike.visible, "Pike stays through warning and tea offer")

	# Advance until Pike leaves before the private Wick exchange.
	T.ok(await _advance_until(h, func(): return cues.has("pike:leave"), 0, 600), "pike leave cue")
	T.ok(not pike.visible, "Pike hides immediately on @pose pike leave")
	T.ok(gate.disabled, "Gate opens when Pike leaves")
	T.ok(h.get_node_or_null("PikeWalkOff") != null, "Walk-off actor spawned on leave")
	T.ok(not cues.has("wick:chin"), "Pike leaves before Wick chin exchange")
	await _step_physics(60)
	T.ok(cam.fov > 18.0, "Frame widens for Rook and Wick alone (fov=%s)" % cam.fov)

	# Private Wick exchange pairs Rook and Wick face-to-face without Pike.
	T.ok(await _advance_until(h, func(): return cues.has("wick:chin"), 0, 300), "wick chin cue")
	h.dialogue.advance()
	T.eq(h.dialogue.speaker_name(), "Rook")
	T.ok(not h.dialogue._cast.has(false), "Pike stays out of the private exchange")
	T.eq(h.rook.pose_facing, "left", "Rook turns to face Wick")
	T.eq(h.wick.facing, "right", "Wick faces Rook")
	T.ok(not pike.visible, "Pike remains absent during private exchange")

	T.ok(await _advance_until(h, func(): return not h.dialogue.is_open(), 0, 600), "aftermath finishes")
	await _step_physics(5)
	T.ok(not Game.busy and Game.state.has_flag("pike_won"))
	T.ok(Game.state.case_file.has_clue("early_report"))
	T.ok(not pike.visible and gate.disabled and not latch.visible)
	T.ok(h.wick.input_override == null, "Wick returns to follower mode")

	# Gate is genuinely navigable after the aftermath.
	var nav := NAV.new(h, h.rook.position)
	T.ok(not nav.spots_for(h.find_npc("ring")).is_empty(), "Rook can reach Drownbell past the open gap")
	_done()


func test_pike_staging_retries_fast_skips_and_saved_state():
	_start()
	var h := await _enter()
	var pike := h.find_npc("pike")
	var gate := pike.get_node("Gate") as CollisionShape3D
	var latch := h.get_node("World/Latch") as Node3D
	var home := pike.position
	var latch_y := latch.position.y

	# 1. Leave early from pike_offer: Pike and latch stay untouched.
	T.ok(h.interact())
	T.ok(await _advance_until(h, func(): return not h.dialogue.is_open(), 2, 600), "leave early")
	T.ok(pike.visible and not gate.disabled and latch.visible)
	T.ok(pike.position.distance_to(home) < 0.005)

	# 2. Fast-skip through confrontation + loss, then retry and walk away.
	for c in Game.state.party:
		c.hp = 1
	h.battle.autoplay = true
	h.battle.autoplay_move = 2
	h.battle.text_time = 0
	h.battle.battle_seed = 4
	T.ok(h.interact())
	T.ok(await _advance_until(h, func(): return not h.dialogue.is_open(), 1, 2600), "loss via crew branch")
	T.ok(Game.state.has_flag("pike_tried") and not Game.state.has_flag("pike_won"))
	T.ok(pike.visible and not gate.disabled and latch.visible)
	T.ok(pike.position.distance_to(home) < 0.005)
	T.ok(absf(latch.position.y - latch_y) < 0.005)

	# Retry and walk away.
	T.ok(h.interact())
	T.ok(await _advance_until(h, func(): return not h.dialogue.is_open(), 1, 600), "retry walk away")
	T.ok(pike.visible and not gate.disabled and latch.visible)
	T.ok(pike.position.distance_to(home) < 0.005)

	# 3. Retry and win with instant frame-by-frame skipping through the aftermath.
	for c in Game.state.party:
		c.level = 20
		c.hp = c.max_hp()
	h.battle.autoplay_move = 0
	T.ok(h.interact())
	T.ok(await _advance_until(h, func(): return not h.dialogue.is_open(), 0, 2600), "fast-skip win aftermath")
	await _step_physics(40)
	T.ok(not Game.busy and Game.state.has_flag("pike_won"))
	T.ok(Game.state.case_file.has_clue("early_report"))
	T.ok(not pike.visible and gate.disabled and not latch.visible)
	T.ok(absf(latch.position.y - latch_y) < 0.005, "Latch height restored cleanly even on instant skip")
	T.ok(h.wick.input_override == null and h.rook.pose_facing == "")

	# 4. Reload from autosave: Pike absent, gate open, latch hidden.
	T.ok(Game.continue_game(), "autosave loads")
	T.ok(Game.state.has_flag("pike_won") and Game.state.case_file.has_clue("early_report"))
	h = await _enter(Game.state.position, Game.state.facing)
	pike = h.find_npc("pike")
	gate = pike.get_node("Gate") as CollisionShape3D
	latch = h.get_node("World/Latch") as Node3D
	T.ok(not pike.visible and gate.disabled and not latch.visible)
	_done()
