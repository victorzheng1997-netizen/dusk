extends RefCounted

var _h: Node3D
var _stage: Node


func _load() -> void:
	_h = load("res://maps/harbour.tscn").instantiate()
	_h.run_dialogue = false
	(Engine.get_main_loop() as SceneTree).root.add_child(_h)
	_stage = _h.get_node_or_null("BattleStage")


func test_arena_is_available():
	_load()
	T.ok(_stage != null, "harbour has a battle stage")
	_h.free()


func test_camera_and_actors_return_after_fight():
	_load()
	var rig := _h.get_node("CameraRig") as CameraRig
	var cam := rig.get_node("Camera") as Camera3D
	var rook := _h.get_node("Rook") as Walker
	var wick := _h.get_node("Wick") as Follower
	var start := rook.global_position
	var attrs := cam.attributes as CameraAttributesPractical
	var near_focus := attrs.dof_blur_near_distance
	await _stage.enter("lad_quay", "wick", "tinclaw")
	var a: Sprite3D = _stage.combatant("player")
	var b: Sprite3D = _stage.combatant("enemy")
	T.ok(rook.position.x < a.position.x and a.position.x < b.position.x, "Rook behind Wick")
	T.ok(absf(a.position.z - 1.4) < 0.05 and absf(b.position.z - 1.4) < 0.05)
	T.ok(not wick.visible and not wick.is_physics_processing(), "one Wick on screen")
	T.ok(absf(cam.rotation_degrees.x + 14.0) < 1.0)
	T.ok(near_focus > attrs.dof_blur_near_distance and attrs.dof_blur_near_distance < cam.position.length())
	T.ok(cam.is_position_in_frustum(a.global_position) and cam.is_position_in_frustum(b.global_position))
	await _stage.exit()
	T.eq(_stage.get_child_count(), 0)
	T.ok(wick.visible and wick.is_physics_processing() and rook.is_physics_processing())
	T.ok(rook.global_position.is_equal_approx(start))
	T.ok(wick.global_position.distance_to(rook.global_position) < 1.5)
	T.ok(absf(cam.rotation_degrees.x + 32.0) < 0.1)
	T.eq(attrs.dof_blur_near_distance, near_focus)
	T.eq(cam.fov, rig.fov)
	T.ok(rig.global_position.is_equal_approx(rig._goal()))
	_h.free()


func test_attack_lunges_and_returns():
	_load()
	await _stage.enter("lad_quay", "wick", "tinclaw")
	var wick: Sprite3D = _stage.combatant("player")
	var crab: Sprite3D = _stage.combatant("foe")
	var original := wick.position
	var rest := crab.texture
	var travel := [0.0]
	var sample := func(): travel[0] = maxf(travel[0], wick.position.x - original.x)
	var tree := Engine.get_main_loop() as SceneTree
	tree.physics_frame.connect(sample)
	await _stage.act("player", "attack")
	tree.physics_frame.disconnect(sample)
	T.ok(travel[0] >= 0.4, "a readable lunge")
	T.ok(wick.position.distance_to(original) < 0.01)
	await _stage.act("enemy", "hurt")
	T.eq(crab.texture, rest)
	await _stage.act("enemy", "faint")
	T.ok(not crab.visible and wick.visible)
	await _stage.exit()
	_h.free()


func test_missing_art_has_a_visible_fallback():
	_load()
	await _stage.enter("lad_quay", "wick", "missing")
	T.ok(_stage.combatant("enemy").texture != null)
	await _stage.exit()
	_h.free()


func test_lunge_connects_before_recovery_and_fill_returns():
	_load()
	var fill := _h.get_node("Rook/Fill") as OmniLight3D
	var strength := fill.light_energy
	await _stage.enter("lad_quay", "wick", "tinclaw")
	var a: Sprite3D = _stage.combatant("player")
	var b: Sprite3D = _stage.combatant("enemy")
	var home := a.position
	await _stage.act("player", "attack", "lunge", true)
	T.ok(absf(b.position.x - a.position.x) < 1.2, "recoil starts on contact")
	await _stage.act("enemy", "hurt")
	T.ok(a.position.is_equal_approx(home), "back home by end of hurt")
	for move in ["ember_flick", "brine_spray", "hold_fast", "shell_up", "low_growl", "pinch"]:
		var side := "player" if move in ["ember_flick", "hold_fast", "low_growl"] else "enemy"
		await _stage.act(side, "attack", move)
		T.ok(a.position.is_equal_approx(home))
	await _stage.exit()
	T.eq(fill.light_energy, strength)
	T.eq(_stage.get_child_count(), 0)
	_h.free()


func test_battle_frames_breathing_and_flame_anchors():
	_load()
	for pair in [["wick", "tinclaw"], ["gull", "wick"]]:
		await _stage.enter("lad_quay", pair[0], pair[1])
		for side in ["player", "enemy"]:
			var actor: BattleFighter = _stage.combatant(side)
			T.eq(actor.flip_h, side == "enemy")
			for pose in BattleFighter.POSES:
				actor.set_pose(pose)
				var path := BattleFighter.ART + actor.species + "/" + str(pose) + ".png"
				T.eq(actor.texture.resource_path, path)
				T.eq(actor.ink.get_shader_parameter("tex"), actor.texture)
				if actor.species == "wick":
					var texel: Vector2 = BattleFighter.FLAME_TEXELS[pose]
					var xy := Vector2((texel.x - 63.5) * actor.forward.x, 119.5 - texel.y)
					var wanted := Vector3(WorldScale.px(xy.x), WorldScale.px(xy.y), 0.05)
					T.ok(actor.flame.position.is_equal_approx(wanted), path)
					T.eq(actor.sparks.position, actor.flame.position)
			actor.set_pose("idle")
			actor._physics_process(0.9)
			T.eq(actor.pose, "breathe")
			T.eq(actor.position, actor.home)
			actor._physics_process(0.5)
			T.eq(actor.pose, "idle")
		await _stage.exit()
	_h.free()


func test_wick_flame_responds_to_condition_and_exertion():
	_load()
	await _stage.enter("lad_quay", "wick", "tinclaw")
	var wick: BattleFighter = _stage.combatant("player")
	var full := wick.flame.base_energy
	wick.set_pose("cast")
	T.ok(wick.flame.base_energy > full)
	wick.set_pose("idle")
	_stage.set_condition("player", 5, 35, "")
	var weak := wick.flame.base_energy
	T.ok(weak < full)
	_stage.set_condition("player", 5, 35, "Soaked")
	T.ok(wick.flame.base_energy < weak and wick.flame.base_energy > 0)
	_stage.set_condition("player", 35, 35, "")
	T.eq(wick.flame.base_energy, full)
	_stage.set_condition("player", 0, 35, "")
	T.eq(wick.pose, "hurt")
	T.ok(not wick.sparks.emitting)
	await _stage.act("player", "faint")
	T.ok(not wick.visible)
	await _stage.exit()
	_h.free()


func test_miss_falls_short_then_next_attack_connects():
	_load()
	await _stage.enter("lad_quay", "wick", "tinclaw")
	var wick: BattleFighter = _stage.combatant("player")
	var crab: BattleFighter = _stage.combatant("enemy")
	var cam := _h.get_node("CameraRig/Camera") as Camera3D
	var gaps := []
	var capture := func(pose: String):
		if pose == "player_attack":
			gaps.append(crab.position.x - wick.position.x)
	_stage.pose_reached.connect(capture)
	_stage.prepare_move("player", "lunge", true)
	await _stage.act("player", "attack", "lunge")
	T.eq(wick.position, wick.home)
	T.eq(crab.position, crab.home)
	await _stage.act("player", "attack", "lunge", true)
	T.eq(gaps.size(), 2)
	T.ok(gaps[0] > 1.6 and gaps[1] < 1.2)
	T.ok(cam.fov < CameraRig.BATTLE_FOV)
	await _stage.act("enemy", "hurt")
	await _stage.exit()
	T.eq(cam.h_offset, 0.0)
	_h.free()


func test_battle_audio_covers_learnsets_and_routes_to_effects():
	_load()
	await _stage.enter("lad_quay", "wick", "tinclaw")
	for voice in _stage._sounds.get_children():
		T.eq(voice.bus, &"Effects")
	var cues := ["faint", "impact", "miss"]
	for id in ["wick", "gull", "tinclaw"]:
		cues.append_array(Creature.create(id, 12).moves)
	for cue in cues:
		T.ok(BattleFoley.CLIPS.has(cue) and BattleFoley.CLIPS[cue].get_length() > 0.0, cue)
	await _stage.exit()
	_h.free()
