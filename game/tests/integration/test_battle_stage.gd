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


func _moving(kinds: Array) -> Array:
	var seen := []
	for child in _stage._fx.get_children():
		if child is Sprite3D and kinds.any(func(k): return k in (child.material_override as ShaderMaterial).get_shader_parameter("f0").resource_path):
			seen.append(child)
	return seen


func test_a_heavier_hit_throws_them_further_and_moves_the_camera():
	_load()
	await _stage.enter("lad_quay", "wick", "tinclaw")
	var crab: BattleFighter = _stage.combatant("enemy")
	var cam := _h.get_node("CameraRig/Camera") as Camera3D
	var tree := Engine.get_main_loop() as SceneTree
	var found := []
	for hit in [[0.04, 0.5], [0.5, 2.0]]:
		var most := [0.0, 0.0]
		var sample := func():
			most[0] = maxf(most[0], crab.position.distance_to(crab.home))
			most[1] = maxf(most[1], absf(cam.v_offset))
		tree.physics_frame.connect(sample)
		_stage.prepare_hit(hit[0], hit[1])
		await _stage.act("enemy", "hurt", "lunge")
		for i in 20:
			await tree.physics_frame
		tree.physics_frame.disconnect(sample)
		T.ok(crab.position.is_equal_approx(crab.home))
		T.ok(is_zero_approx(cam.v_offset), "the camera settles")
		found.append(most)
	T.ok(found[1][0] > found[0][0] + 0.1, "recoil %s" % [found])
	T.ok(found[0][1] == 0.0 and found[1][1] > 0.0 and found[1][1] < 0.05, "camera %s" % [found])
	T.eq(_stage._force, BattleStage.MIDDLING, "one hit each")
	await _stage.exit()
	_h.free()


func test_light_travels_settles_and_honours_the_preset():
	_load()
	var preset: String = Game.options.graphics
	var fill := _h.get_node("Rook/Fill") as OmniLight3D
	var tree := Engine.get_main_loop() as SceneTree
	var strength := fill.light_energy
	var pieces := {}
	for tier in ["high", "balanced", "low"]:
		Game.options.graphics = tier
		await _stage.enter("lad_quay", "wick", "tinclaw")
		var fx: BattleEffects = _stage._fx
		var light := fx._light
		var seen := {"shadow": false, "from": INF, "to": -INF, "fill": INF, "peak": 0.0}
		var sample := func():
			if light.visible:
				seen.shadow = seen.shadow or light.shadow_enabled
				seen.from = minf(seen.from, light.position.x)
				seen.to = maxf(seen.to, light.position.x)
			seen.peak = maxf(seen.peak, light.light_energy + fx._contact.light_energy)
			seen.fill = minf(seen.fill, fill.light_energy)
		tree.physics_frame.connect(sample)
		await _stage.act("player", "attack", "ember_flick", true)
		_stage.act("enemy", "hurt")
		pieces[tier] = _moving(["ember_"]).size()
		for i in 70:
			await tree.physics_frame
		tree.physics_frame.disconnect(sample)
		T.eq(seen.shadow, tier == "high", tier)
		T.ok(seen.to - seen.from > 1.2, tier + ": it crosses the quay")
		T.ok(seen.peak < 3.0, tier + ": no flash, %.2f" % seen.peak)
		T.ok(seen.fill > 2.5 and seen.fill < 3.5, tier + ": both stay lit, %.2f" % seen.fill)
		T.ok(not light.visible and not fx._contact.visible, tier + ": both lights go out")
		T.ok(is_equal_approx(fill.light_energy, BattleStage.FILL), tier)
		T.eq(_moving([""]).size(), 0, tier + ": nothing left lying about")
		await _stage.exit()
		T.eq(fill.light_energy, strength)
	T.ok(pieces.low < pieces.high and pieces.balanced == pieces.high, str(pieces))
	Game.options.graphics = preset
	_h.free()


func test_puddles_splash_and_pieces_stop_at_the_ground():
	_load()
	T.ok(_stage.wet(Vector3(14, 0, 1.4)) and not _stage.wet(Vector3(0, 0, -3.35)) and not _stage.wet(Vector3(4, 0, 6)))
	await _stage.enter("lad_quay", "wick", "tinclaw")
	var tree := Engine.get_main_loop() as SceneTree
	var lowest := INF
	_stage.prepare_hit(0.6, 2.0)
	_stage.act("enemy", "hurt", "brine_spray")
	for i in 60:
		await tree.physics_frame
		for piece in _moving(["dust", "splash"]):
			lowest = minf(lowest, piece.position.y)
	T.ok(lowest > 0.0 and lowest < 0.1, "reaches the stone: %.3f" % lowest)
	# Leaving in the middle of everything takes it all away.
	_stage.act("player", "attack", "ember_flick", true)
	for i in 14:
		await tree.physics_frame
	await _stage.exit()
	T.eq([_stage.get_child_count(), (_h.get_node("CameraRig/Camera") as Camera3D).v_offset], [0, 0.0])
	_h.free()


func test_early_creature_moves_recover_on_stage():
	_load()
	await _stage.enter("lad_quay", "wick", "kilnback")
	for id in ["thistlehop", "bellfry", "briarhound", "sootmouse", "cindermoor", "steamussel"]:
		await _stage.switch_player(id)
		var actor: BattleFighter = _stage.combatant("player")
		for pose in BattleFighter.POSES:
			actor.set_pose(pose)
			T.eq(actor.texture.resource_path, BattleFighter.ART + id + "/" + pose + ".png")
		actor.set_pose("idle")
		var move := Creature.create(id, 15).moves[2]
		var hit: bool = GameData.move(move).category != "status"
		await _stage.act("player", "attack", move, hit)
		if hit:
			await _stage.act("enemy", "hurt")
		T.ok(actor.position.is_equal_approx(actor.home), move)
	await _stage.exit()
	_h.free()
