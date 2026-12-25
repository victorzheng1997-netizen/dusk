extends RefCounted
## Rook and Wick noticing each other: the grave, the quay and Pike's gate.

const SAVE := "user://test_companion_acting.json"
var tree := Engine.get_main_loop() as SceneTree
var previous := Game.state
var path := Game.save_path
var busy := Game.busy


func _enter(map: String, at: Vector3, toward: Vector2, flags := []) -> Harbour:
	Game.new_game()
	Game.save_path = SAVE
	Game.busy = false
	for flag in ["service_done", "bus_arrived"] + flags:
		Game.state.set_flag(flag)
	T.eq(Game.travel(map, at, toward), OK)
	await tree.scene_changed
	await _ticks(2)
	return tree.current_scene as Harbour


func _grave(flags := []) -> Harbour:
	return await _enter("churchyard", Vector3(6.55, 0, -0.36), Vector2.UP, ["intro_done", "funeral_pending"] + flags)


func _done() -> void:
	tree.current_scene.free()
	Game.save_path = path
	Game.state = previous
	Game.busy = busy
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)


func _ticks(count: int) -> void:
	for i in count:
		await tree.physics_frame


## Skip ahead to a line without giving any gesture time to play.
func _to(h: Harbour, words: String) -> void:
	for i in 60:
		if h.dialogue._plain.begins_with(words) and not h.dialogue.in_beat():
			return
		if not h.dialogue.is_open() or h.dialogue.choice_pending():
			break
		h.dialogue.advance()
	T.ok(h.dialogue._plain.begins_with(words), "never reached: " + words)


func _to_choice(h: Harbour) -> void:
	for i in 60:
		if h.dialogue.choice_pending() or not h.dialogue.is_open():
			break
		h.dialogue.advance()
	T.ok(h.dialogue.choice_pending())


## Each pose an actor passes through, checking the painted frame is there.
func _watch(actor: Walker, count: int) -> Array:
	var seen := [actor.pose]
	for i in count:
		await tree.physics_frame
		if actor.pose != seen[-1]:
			seen.append(actor.pose)
		if actor.pose != "":
			T.eq(actor._sprite.texture.resource_path, "%s/pose_%s.png" % [actor.frames_dir, actor.pose])
	return seen


## Nothing staged may outlive the conversation.
func _released(h: Harbour, rook_at: Vector3) -> void:
	T.ok(not h.dialogue.is_open() and not Game.busy)
	T.eq(h.wick.pose, "")
	T.eq(h.wick.input_override, null)
	T.ok(h.acting._tracks.is_empty())
	T.eq(h.acting._approach, null)
	for i in 70:
		await tree.physics_frame
		T.eq(h.wick.pose, "", "no late gesture")
	T.eq(h.rook.pose, "")
	T.eq(h.rook.pose_facing, "")
	T.ok(not h.acting._low and h.acting._rise == null)
	T.ok(h.rook.position.distance_to(rook_at) < 0.005, "Rook stays put")
	T.ok(absf(h.wick.position.y - rook_at.y) < 0.11, "Wick stands on the same ground")
	T.ok(Vector2(h.wick._sprite.position.x, h.wick._sprite.position.z).is_zero_approx())


func test_wick_comes_to_rook_after_the_hand_falters():
	var h := await _grave()
	var at := h.rook.position
	h.dialogue_requested.emit("ada_grave")
	_to_choice(h)
	await _ticks(45)
	T.eq([h.rook.pose, h.wick.pose], ["kneel", "sit"])
	h.dialogue.choose(0)
	_to(h, "I had to sit down on the mat")
	await _ticks(5)
	T.eq(h.wick.pose, "listen")
	_to(h, "You were still on the phone")
	var gap := h.wick.position - at
	await _ticks(24)
	T.ok(h.rook.pose in ["lift", "kneel"], "Rook still has the hand up")
	T.eq(h.wick.pose, "listen", "Wick watches before she moves")
	await _ticks(50)
	T.eq([h.rook.pose, h.wick.pose], ["crouch", "chin"])
	T.ok((h.wick.position - at).is_equal_approx(gap), "contact needs no slide")
	_to(h, "The candles flicker")
	var wick: Array = await _watch(h.wick, 30)
	T.eq(wick, ["chin"], "her head stays down under Rook's hand")
	T.eq(h.rook.pose, "offer")
	_to(h, "I want to see where she fell")
	var rook: Array = await _watch(h.rook, 45)
	T.eq(rook, ["offer", "crouch", "lower", "bend", "ready", ""])
	T.eq(h.wick.pose, "alert")
	T.ok(not h.acting._low)
	h.dialogue.advance()
	h.dialogue.advance()
	T.ok(Game.state.has_flag("farewell") and Game.state.has_flag("told_ada"))
	await _released(h, at)
	_done()


func test_sitting_quietly_and_coming_back_reach_the_same_comfort():
	var h := await _grave()
	var at := h.rook.position
	h.dialogue_requested.emit("ada_grave")
	_to_choice(h)
	h.dialogue.choose(1)
	_to(h, "I know it's you")
	await _ticks(90)
	T.eq([h.rook.pose, h.wick.pose], ["crouch", "sit"])
	_to(h, "The candles flicker")
	await _ticks(70)
	T.eq([h.rook.pose, h.wick.pose], ["offer", "chin"])
	_to(h, "I want to see where she fell")
	h.dialogue.advance()
	h.dialogue.advance()
	T.ok(Game.state.has_flag("sat_with_wick"))
	await _released(h, at)
	h.dialogue_requested.emit("ada_grave")
	_to(h, "Hello, Ada.")
	await _ticks(70)
	T.eq([h.rook.pose, h.wick.pose], ["kneel", "chin"])
	h.dialogue.advance()
	h.dialogue.advance()
	await _released(h, at)
	_done()


func test_racing_through_any_scene_leaves_nothing_behind():
	for gap in [0, 1, 7, 23]:
		for choice in 2:
			var h := await _grave()
			var at := h.rook.position
			h.dialogue_requested.emit("ada_grave")
			await _race(h, gap, choice)
			T.ok(Game.state.has_flag("farewell"))
			await _released(h, at)
			_done()
		var quay := await _enter("harbour", HarbourLayout.SPAWN, Vector2.DOWN, ["intro_done"])
		var from := quay.rook.position
		quay.dialogue_requested.emit("intro")
		await _race(quay, gap)
		await _released(quay, from)
		_done()
		var yard := await _enter("cannery", Vector3(-1.66, 0, 1), Vector2.RIGHT, ["intro_done"])
		from = yard.rook.position
		yard.dialogue_requested.emit("pike_exit")
		await _race(yard, gap)
		await _released(yard, from)
		_done()


func _race(h: Harbour, gap: int, choice := 0) -> void:
	for i in 80:
		if not h.dialogue.is_open():
			return
		if h.dialogue.choice_pending():
			h.dialogue.choose(choice)
		else:
			h.dialogue.advance()
		if h.dialogue.is_open():
			await _ticks(gap)


func test_quay_memory_goes_down_together_and_stands_for_the_question():
	var h := await _enter("harbour", HarbourLayout.SPAWN, Vector2.DOWN, ["intro_done"])
	var at := h.rook.position
	h.dialogue_requested.emit("intro")
	_to(h, "Wick leans against")
	await _ticks(40)
	T.eq(h.wick.pose, "chin")
	T.ok(absf(absf(h.wick.position.x - at.x) - WorldScale.px(54)) < 0.01, "her muzzle meets the coat")
	var left := h.wick.position.x < at.x
	T.eq(h.rook.pose_facing, "left" if left else "right")
	T.eq(h.wick.facing, "right" if left else "left")
	_to(h, "Glad you didn't")
	var stroke: Array = await _watch(h.rook, 95)
	T.eq(stroke.slice(1), ["reach", "pet", "reach", "pet", "reach", "ready"])
	T.eq(h.wick.pose, "chin")
	_to(h, "I can still hear his pen")
	await _ticks(40)
	T.eq(h.rook.pose, "kneel")
	_to(h, "You kept asking him")
	await _ticks(65)
	T.eq(h.wick.pose, "chin")
	_to(h, "When he rang back")
	await _ticks(25)
	T.eq([h.rook.pose, h.wick.pose], ["offer", "chin"])
	_to(h, "So who saw her fall?")
	await _ticks(45)
	T.eq([h.rook.pose, h.wick.pose], ["", "alert"])
	for i in 8:
		h.dialogue.advance()
	await _released(h, at)
	_done()


func test_wick_sees_rooks_head_drop_once_pike_is_gone():
	var h := await _enter("cannery", Vector3(-1.66, 0, 1), Vector2.RIGHT, ["intro_done"])
	var at := h.rook.position
	h.dialogue_requested.emit("pike_exit")
	h.dialogue.advance()
	h.dialogue.advance()
	T.ok(h.dialogue.in_beat() and not h.find_npc("pike").visible)
	await _ticks(20)
	T.eq([h.rook.pose, h.rook.pose_facing, h.wick.pose], ["", "up", "alert"])
	await _ticks(24)
	T.eq([h.rook.pose, h.wick.pose], ["bow", "listen"])
	h.dialogue.advance()
	T.ok(h.dialogue.in_beat(), "both silent beats remain")
	await _ticks(30)
	T.eq([h.rook.pose, h.wick.pose], ["", "chin"])
	T.ok(h.rook.pose_facing in ["left", "right"], "Rook turns to her")
	_to(h, "What's wrong, love?")
	await _ticks(45)
	T.eq(h.rook.pose, "offer")
	_to(h, "Yours first.")
	await _ticks(50)
	T.eq([h.rook.pose, h.wick.pose], ["lift", "paws"])
	_to(h, "Rook opens a fist.")
	var palm: Array = await _watch(h.rook, 50)
	T.eq(palm, ["lift", "kneel", "tap", "lift", "offer"])
	T.eq(h.wick.pose, "paw_one")
	h.dialogue.advance()
	h.dialogue.advance()
	await _released(h, at)
	_done()


func test_a_new_gesture_replaces_the_one_before_it():
	var h := await _grave()
	h.acting.begin("ada_grave")
	h.dialogue_pose("rook", "kneel")
	await _ticks(45)
	# Kneeling again must not bounce through a standing frame.
	for action in ["hold", "falter", "open", "kneel"]:
		h.dialogue_pose("rook", action)
		for pose in await _watch(h.rook, 60):
			T.ok(pose in ["kneel", "lift", "tap", "offer", "crouch"], "%s: %s" % [action, pose])
	# Wick was about to come in. Looking up cancels that for good.
	h.dialogue_pose("wick", "sit")
	h.dialogue_pose("wick", "comfort")
	await _ticks(20)
	h.dialogue_pose("wick", "look_up")
	T.ok("chin" not in await _watch(h.wick, 80))
	T.eq(h.wick.pose, "alert")
	# End the scene partway up. Rook finishes standing instead of snapping.
	h.dialogue_pose("rook", "rise")
	await _ticks(3)
	h.acting.finish()
	var rest: Array = await _watch(h.rook, 45)
	T.ok("bend" in rest and rest[-1] == "", str(rest))
	T.eq(h.wick.pose, "")
	T.eq(h.wick.input_override, null)
	_done()


## The lamp post by Tobias stands nearer the camera than Rook and Wick. In a
## close-up of the two it fades, with its light shaft, until the scene ends.
func test_close_up_fades_the_lamp_post_in_front():
	var h := await _enter("harbour", Vector3(HarbourLayout.EAST_LAMP_X + 0.6, 0, 1.0), Vector2.RIGHT, ["intro_done"])
	var post := h.get_node("Props/LampEast") as Sprite3D
	var far := h.get_node("Props/LampWest") as Sprite3D
	var air = h.get_node("Lights/LampEastLight/LightAir")
	h.wick.global_position = Vector3(HarbourLayout.EAST_LAMP_X - 0.3, 0, 1.0)
	h.acting._pair()
	await _ticks(30)
	T.ok(post.modulate.a < 0.5, "post faded: %.2f" % post.modulate.a)
	T.ok(air.dim < 0.5, "shaft faded: %.2f" % air.dim)
	T.eq(far.modulate.a, 1.0)
	h.acting.finish()
	T.eq(post.modulate.a, 1.0)
	T.eq(post.alpha_cut, SpriteBase3D.ALPHA_CUT_DISCARD)
	T.eq(air.dim, 1.0)
	_done()


## Two quick taps can end a talk before the lamp post has finished fading.
func test_a_very_short_talk_leaves_the_lamp_post_alone():
	var h := await _enter("harbour", Vector3(HarbourLayout.EAST_LAMP_X + 0.6, 0, 1.0), Vector2.RIGHT, ["intro_done"])
	var post := h.get_node("Props/LampEast") as Sprite3D
	var air = h.get_node("Lights/LampEastLight/LightAir")
	h.wick.global_position = Vector3(HarbourLayout.EAST_LAMP_X - 0.3, 0, 1.0)
	h.acting._pair()
	await _ticks(4)
	h.acting.finish()
	await _ticks(30)
	T.eq(post.modulate.a, 1.0)
	T.eq(air.dim, 1.0)
	_done()
