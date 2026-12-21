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
	await _stage.enter("lad_quay", {"p0": "wick"}, {"e0": "tinclaw"})
	var a: Sprite3D = _stage.fighters.p0
	var b: Sprite3D = _stage.fighters.e0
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
	await _stage.enter("lad_quay", {"p0": "wick"}, {"e0": "tinclaw"})
	var wick: Sprite3D = _stage.fighters.p0
	var crab: Sprite3D = _stage.fighters.e0
	var original := wick.position
	var rest := crab.texture
	var travel := [0.0]
	var sample := func(): travel[0] = maxf(travel[0], wick.position.x - original.x)
	var tree := Engine.get_main_loop() as SceneTree
	tree.physics_frame.connect(sample)
	await _stage.use("p0", "lunge", "e0")
	tree.physics_frame.disconnect(sample)
	T.ok(travel[0] >= 0.4, "a readable lunge")
	T.ok(wick.position.distance_to(original) < 0.01)
	await _stage.hurt("e0", "lunge")
	T.eq(crab.texture, rest)
	await _stage.faint("e0")
	T.ok(not crab.visible and wick.visible)
	await _stage.exit()
	_h.free()


func test_missing_art_has_a_visible_fallback():
	_load()
	await _stage.enter("lad_quay", {"p0": "wick"}, {"e0": "missing"})
	T.ok(_stage.fighters.e0.texture != null)
	await _stage.exit()
	_h.free()


func test_lunge_connects_before_recovery_and_fill_returns():
	_load()
	var fill := _h.get_node("Rook/Fill") as OmniLight3D
	var strength := fill.light_energy
	await _stage.enter("lad_quay", {"p0": "wick"}, {"e0": "tinclaw"})
	var a: Sprite3D = _stage.fighters.p0
	var b: Sprite3D = _stage.fighters.e0
	var home := a.position
	await _stage.use("p0", "lunge", "e0", true)
	T.ok(absf(b.position.x - a.position.x) < 1.2, "recoil starts on contact")
	await _stage.hurt("e0", "lunge")
	T.ok(a.position.is_equal_approx(home), "back home by end of hurt")
	for move in ["ember_flick", "brine_spray", "hold_fast", "shell_up", "low_growl", "pinch"]:
		var ours: bool = move in ["ember_flick", "hold_fast", "low_growl"]
		await _stage.use("p0" if ours else "e0", move, "e0" if ours else "p0")
		T.ok(a.position.is_equal_approx(home))
	await _stage.exit()
	T.eq(fill.light_energy, strength)
	T.eq(_stage.get_child_count(), 0)
	_h.free()


func test_battle_frames_breathing_and_flame_anchors():
	_load()
	for pair in [["wick", "tinclaw"], ["gull", "wick"]]:
		await _stage.enter("lad_quay", {"p0": pair[0]}, {"e0": pair[1]})
		for id in ["p0", "e0"]:
			var actor: BattleFighter = _stage.fighters[id]
			T.eq(actor.flip_h, id == "e0")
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
	await _stage.enter("lad_quay", {"p0": "wick"}, {"e0": "tinclaw"})
	var wick: BattleFighter = _stage.fighters.p0
	var full := wick.flame.base_energy
	wick.set_pose("cast")
	T.ok(wick.flame.base_energy > full)
	wick.set_pose("idle")
	_stage.set_condition("p0", 5, 35, "")
	var weak := wick.flame.base_energy
	T.ok(weak < full)
	_stage.set_condition("p0", 5, 35, "Soaked")
	T.ok(wick.flame.base_energy < weak and wick.flame.base_energy > 0)
	_stage.set_condition("p0", 35, 35, "")
	T.eq(wick.flame.base_energy, full)
	_stage.set_condition("p0", 0, 35, "")
	T.eq(wick.pose, "hurt")
	T.ok(not wick.sparks.emitting)
	await _stage.faint("p0")
	T.ok(not wick.visible)
	await _stage.exit()
	_h.free()


func test_four_fighters_have_room_and_reach_each_other():
	_load()
	var cam := _h.get_node("CameraRig/Camera") as Camera3D
	for battle: String in HarbourLayout.ARENAS:
		await _stage.enter(battle, {"p0": "wick", "p1": "gull"}, {"e0": "gull", "e1": "tinclaw"})
		var xs: Array = ["p1", "p0", "e1", "e0"].map(func(id): return _stage.fighters[id].position.x)
		for i in 3:
			T.ok(xs[i + 1] - xs[i] > 0.9, battle + " spreads them out")
		for f: BattleFighter in _stage.fighters.values():
			T.ok(cam.is_position_in_frustum(f.global_position), battle)
		await _stage.exit()
	await _stage.enter("lad_quay", {"p0": "wick", "p1": "gull"}, {"e0": "gull", "e1": "tinclaw"})
	var fighters: Dictionary = _stage.fighters
	for pair in [["p0", "e1"], ["p0", "e0"], ["p1", "e0"], ["e1", "p1"]]:
		var gap := [9.0]
		var measure := func(_pose):
			gap[0] = minf(gap[0], fighters[pair[0]].position.distance_to(fighters[pair[1]].position))
		_stage.pose_reached.connect(measure)
		await _stage.use(pair[0], "lunge", pair[1], true)
		_stage.pose_reached.disconnect(measure)
		await _stage.hurt(pair[1], "lunge")
		T.ok(gap[0] > 0.9 and gap[0] < 1.3, "%s connects: %.2f" % [pair, gap[0]])
		T.ok(fighters[pair[0]].position.is_equal_approx(fighters[pair[0]].home))
	await _stage.exit()
	_h.free()


func test_a_climb_stays_up_until_it_dives_or_is_stopped():
	_load()
	await _stage.enter("lad_quay", {"p0": "wick"}, {"e0": "gull"})
	var bird: BattleFighter = _stage.fighters.e0
	await _stage.use("e0", "climb")
	T.ok(bird.height() > 0.6)
	await _stage.use("e0", "dive", "p0", true)
	T.eq(bird.height(), 0.0)
	await _stage.hurt("p0", "dive")
	await _stage.use("e0", "climb")
	await _stage.crack("e0")
	T.eq(bird.height(), 0.0)
	await _stage.exit()
	_h.free()


func test_stepping_in_front_and_going_back():
	_load()
	await _stage.enter("lad_quay", {"p0": "wick", "p1": "gull"}, {"e0": "tinclaw"})
	var gull: BattleFighter = _stage.fighters.p1
	await _stage.cover("p1", "p0")
	T.ok(gull.position.x > _stage.fighters.p0.position.x)
	await _stage.hurt("p1", "pinch")
	T.ok(gull.position.x > _stage.fighters.p0.position.x, "holds its ground")
	await _stage.settle()
	T.ok(gull.position.is_equal_approx(gull.home))
	await _stage.exit()
	_h.free()


func test_battle_audio_covers_learnsets_and_routes_to_effects():
	_load()
	await _stage.enter("lad_quay", {"p0": "wick"}, {"e0": "tinclaw"})
	for voice in _stage._sounds.get_children():
		T.eq(voice.bus, &"Effects")
	var cues := ["faint", "impact"]
	for id in ["wick", "gull", "tinclaw"]:
		cues.append_array(Creature.create(id, 12).moves)
	for cue in cues:
		T.ok(BattleFoley.CLIPS.has(cue), cue)
	await _stage.exit()
	_h.free()


## Two moves with one sound blur together. Every move brings its own.
func test_every_move_has_its_own_sound():
	var used := {}
	for id: String in GameData._table("moves"):
		var clip: AudioStreamWAV = BattleFoley.CLIPS.get(id)
		T.ok(clip != null, id + " has a sound")
		if clip:
			T.ok(not used.has(clip.resource_path), "%s sounds like %s" % [id, used.get(clip.resource_path, "")])
			used[clip.resource_path] = id


## Enemies call as the fight opens and the first friend answers.
func test_creatures_call_out_in_their_own_voices():
	for id: String in GameData._table("species"):
		var clip: AudioStreamWAV = BattleFoley.CLIPS.get("call_" + id)
		T.ok(clip != null and clip.get_length() > 0.3 and clip.get_length() < 1.4, id)
	_load()
	await _stage.enter("lad_quay", {"p0": "wick", "p1": "gull"}, {"e0": "tinclaw", "e1": "bellfry"})
	var tree := Engine.get_main_loop() as SceneTree
	var heard := []
	var listen := func():
		for cue: String in _stage._sounds._cue.values():
			if cue.begins_with("call_") and not cue in heard:
				heard.append(cue)
	tree.process_frame.connect(listen)
	_stage.greet(["e0", "e1"], "p0")
	await tree.create_timer(1.6).timeout
	T.eq(heard, ["call_tinclaw", "call_bellfry", "call_wick"])
	await _stage.send_in("p1", "p2", "cairnram")
	await tree.process_frame
	T.ok("call_cairnram" in heard, "a friend calls as it comes in")
	await _stage.faint("e0")
	for voice: AudioStreamPlayer in _stage._sounds.get_children():
		voice.stop()
	_stage.call_out("e0")
	T.ok(not _stage._sounds.get_children().any(func(v): return v.playing), "nobody calls after going down")
	tree.process_frame.disconnect(listen)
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
	await _stage.enter("lad_quay", {"p0": "wick"}, {"e0": "tinclaw"})
	var crab: BattleFighter = _stage.fighters.e0
	var cam := _h.get_node("CameraRig/Camera") as Camera3D
	var tree := Engine.get_main_loop() as SceneTree
	var found := []
	for hit in [[0.04, 0.5], [0.5, 2.0]]:
		var most := [0.0, 0.0]
		var sample := func():
			most[0] = maxf(most[0], crab.position.distance_to(crab.home))
			most[1] = maxf(most[1], absf(cam.v_offset))
		tree.physics_frame.connect(sample)
		await _stage.hurt("e0", "lunge", hit[0], hit[1])
		for i in 20:
			await tree.physics_frame
		tree.physics_frame.disconnect(sample)
		T.ok(crab.position.is_equal_approx(crab.home))
		T.ok(is_zero_approx(cam.v_offset), "the camera settles")
		found.append(most)
	T.ok(found[1][0] > found[0][0] + 0.1, "recoil %s" % [found])
	T.ok(found[0][1] == 0.0 and found[1][1] > 0.0 and found[1][1] < 0.05, "camera %s" % [found])
	await _stage.exit()
	_h.free()


func test_light_travels_settles_and_honours_the_preset():
	_load()
	var preset: String = Game.options.graphics
	var fill := _h.get_node("Rook/Fill") as OmniLight3D
	var tree := Engine.get_main_loop() as SceneTree
	var strength := fill.light_energy
	var pieces := {}
	for tier in ["max", "high", "balanced", "low"]:
		Game.options.graphics = tier
		await _stage.enter("lad_quay", {"p0": "wick"}, {"e0": "tinclaw"})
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
		await _stage.use("p0", "ember_flick", "e0", true)
		_stage.hurt("e0", "lunge")
		pieces[tier] = _moving(["ember_"]).size()
		for i in 70:
			await tree.physics_frame
		tree.physics_frame.disconnect(sample)
		T.eq(seen.shadow, tier in ["high", "max"], tier)
		T.eq(light.omni_range > 4.0, tier == "max", tier)
		T.ok(seen.to - seen.from > 1.2, tier + ": it crosses the quay")
		T.ok(seen.peak < 3.0, tier + ": no flash, %.2f" % seen.peak)
		T.ok(seen.fill > 2.5 and seen.fill < 3.5, tier + ": both stay lit, %.2f" % seen.fill)
		T.ok(not light.visible and not fx._contact.visible, tier + ": both lights go out")
		T.ok(is_equal_approx(fill.light_energy, BattleStage.FILL), tier)
		T.eq(_moving([""]).size(), 0, tier + ": nothing left lying about")
		await _stage.exit()
		T.eq(fill.light_energy, strength)
	T.ok(pieces.max > pieces.high, str(pieces))
	T.ok(pieces.low < pieces.high and pieces.balanced == pieces.high, str(pieces))
	Game.options.graphics = preset
	_h.free()


func test_puddles_splash_and_pieces_stop_at_the_ground():
	_load()
	T.ok(_stage.wet(Vector3(14, 0, 1.4)) and not _stage.wet(Vector3(0, 0, -3.35)) and not _stage.wet(Vector3(4, 0, 6)))
	await _stage.enter("lad_quay", {"p0": "wick"}, {"e0": "tinclaw"})
	var tree := Engine.get_main_loop() as SceneTree
	var lowest := INF
	_stage.hurt("e0", "brine_spray", 0.6, 2.0)
	for i in 60:
		await tree.physics_frame
		for piece in _moving(["dust", "splash"]):
			lowest = minf(lowest, piece.position.y)
	T.ok(lowest > 0.0 and lowest < 0.1, "reaches the stone: %.3f" % lowest)
	# Leaving in the middle of everything takes it all away.
	_stage.use("p0", "ember_flick", "e0", true)
	for i in 14:
		await tree.physics_frame
	await _stage.exit()
	T.eq([_stage.get_child_count(), (_h.get_node("CameraRig/Camera") as Camera3D).v_offset], [0, 0.0])
	_h.free()


func test_early_creature_moves_recover_on_stage():
	_load()
	await _stage.enter("lad_quay", {"p0": "wick"}, {"e0": "kilnback"})
	for id in ["reedveil", "roseshore", "maplebur", "thistlehop", "bellfry", "briarhound", "rivetusk", "sootmouse", "cindermoor", "steamussel"]:
		await _stage.send_in("p0", "p0", id)
		var actor: BattleFighter = _stage.fighters.p0
		for pose in BattleFighter.POSES:
			actor.set_pose(pose)
			T.eq(actor.texture.resource_path, BattleFighter.ART + id + "/" + pose + ".png")
		actor.set_pose("idle")
		var move := Creature.create(id, 15).moves[2]
		var hit: bool = GameData.move(move).category != "status"
		await _stage.use("p0", move, "e0", hit)
		if hit:
			await _stage.hurt("e0", "lunge")
		T.ok(actor.position.is_equal_approx(actor.home), move)
	await _stage.exit()
	_h.free()


func test_bold_moves_have_their_own_art_and_clear_up_after_themselves():
	_load()
	var tree := Engine.get_main_loop() as SceneTree
	var own := {"black_flame": "black_flame_", "squall": "squall_", "dive": "dive_streak", "toll": "toll_", "shelter": "slab_", "thick_fog": "fog_bank_", "drowse": "fog_bank_"}
	T.eq(own.keys(), BoldMoves.PACE.keys())
	await _stage.enter("lad_quay", {"p0": "wick", "p1": "gull"}, {"e0": "bellfry", "e1": "tinclaw"})
	var wick: BattleFighter = _stage.fighters.p0
	for move: String in own:
		T.ok(BattleFoley.CLIPS[move].resource_path.ends_with(move + ".wav"), move)
		var most := [0, 1.0]
		var sample := func():
			most[0] = maxi(most[0], _moving([own[move]]).size())
			most[1] = minf(most[1], wick.banked)
		tree.physics_frame.connect(sample)
		await _stage.use("p0", move, "e1", GameData.move(move).power > 0)
		if GameData.move(move).power > 0:
			await _stage.hurt("e1", move)
		tree.physics_frame.disconnect(sample)
		T.ok(most[0] > 0, move + " uses its own art")
		T.eq(most[1] < 0.2, move == "black_flame", move + " takes her candle")
		for i in 80:
			await tree.physics_frame
		T.eq(_moving([""]).size(), 0, move + " leaves nothing lying about")
		T.eq([wick.banked, wick.height()], [1.0, 0.0], move)
		T.ok(wick.position.is_equal_approx(wick.home), move)
	await _stage.exit()
	T.eq(_stage.get_child_count(), 0)
	_h.free()


func test_new_moves_play_clear_up_and_end_where_they_started():
	_load()
	var tree := Engine.get_main_loop() as SceneTree
	await _stage.enter("lad_quay", {"p0": "wick", "p1": "gull"}, {"e0": "bellfry", "e1": "tinclaw"})
	var wick: BattleFighter = _stage.fighters.p0
	var gull: BattleFighter = _stage.fighters.p1
	for turn in [["p1", "tailwind", "p1", "wind"], ["p0", "behind_me", "p0", "ward"], ["p0", "kindle", "e1", "fire"], ["p1", "swoop", "e1", "dive_streak"]]:
		var most := [0, 0.0, 9.0]
		var sample := func():
			most[0] = maxi(most[0], _moving([turn[3]]).size())
			most[1] = maxf(most[1], gull.height())
			most[2] = minf(most[2], wick.position.distance_to(gull.home))
		tree.physics_frame.connect(sample)
		var hits: bool = GameData.move(turn[1]).power > 0
		await _stage.use(turn[0], turn[1], turn[2], hits)
		if hits:
			await _stage.hurt(turn[2], turn[1])
		tree.physics_frame.disconnect(sample)
		T.ok(most[0] > 0, turn[1] + " can be seen")
		T.eq(most[1] > 0.5, turn[1] == "swoop", turn[1] + " comes from above")
		T.eq(most[2] < 0.6, turn[1] == "behind_me", turn[1] + " steps in front of Gull")
		for i in 80:
			await tree.physics_frame
		T.eq(_moving([""]).size(), 0, turn[1] + " leaves nothing lying about")
		for f: BattleFighter in [wick, gull]:
			T.ok(f.position.is_equal_approx(f.home) and f.height() == 0.0 and not f.covering, turn[1])
	await _stage.exit()
	T.eq(_stage.get_child_count(), 0)
	_h.free()


func test_hits_shake_the_controller():
	_load()
	var felt := []
	var note := func(kind): felt.append(kind)
	Controls.use(Controls.PLAYSTATION)
	Controls.rumbled.connect(note)
	await _stage.enter("spar", {"p0": "wick"}, {"e0": "sootmouse"})
	await _stage.hurt("e0", "lunge", 0.1, 1.0)
	await _stage.hurt("e0", "lunge", 0.1, 1.5)
	await _stage.hurt("e0", "burn")
	await _stage.crack("e0")
	await _stage.faint("e0")
	T.eq(felt, ["tap", "strong", "heavy", "heavy"])
	Controls.rumbled.disconnect(note)
	Controls.use(Controls.KEYS)
	await _stage.exit()
	_h.free()


func test_things_in_front_of_a_fight_go_faint_and_come_back():
	_load()
	var post := _h.get_node("Props/BollardC") as Sprite3D
	var behind := _h.get_node("Props/Boat") as Sprite3D
	var keeper := _h.find_npc("keeper") as Npc
	var cut := post.alpha_cut
	var ink: ShaderMaterial = keeper._sprite.material_override
	var shader := ink.shader
	await _stage.enter("spar", {"p0": "wick", "p1": "gull"}, {"e0": "cindermoor", "e1": "sootmouse"})
	for who in [[post, _stage.fighters.p1], [keeper, _stage.fighters.p0]]:
		who[0].global_position = _stage.to_global(who[1].home) + Vector3(0, 0, 0.6)
	_stage._clear_the_view()
	for i in 30:
		await (Engine.get_main_loop() as SceneTree).physics_frame
	T.ok(post in _stage.see_through.hidden() and keeper._sprite in _stage.see_through.hidden())
	T.ok(post.modulate.a < 0.3 and keeper._sprite.modulate.a < 0.3)
	T.ok(not ink.shader.code.contains("ALPHA_SCISSOR_THRESHOLD = 0.5"), "able to blend")
	T.eq(behind.modulate.a, 1.0, "only what's in front")
	for f: BattleFighter in _stage.fighters.values():
		T.eq(f.modulate.a, 1.0)
	await _stage.exit()
	T.eq([post.modulate.a, keeper._sprite.modulate.a, post.alpha_cut], [1.0, 1.0, cut])
	T.eq(ink.shader, shader)
	T.eq(_stage.see_through.hidden(), [])
	_h.free()


func test_crumb_and_brims_moves_play_and_clear_up():
	_load()
	var tree := Engine.get_main_loop() as SceneTree
	await _stage.enter("lad_quay", {"p0": "tinclaw", "p1": "haarmoth"}, {"e0": "bellfry", "e1": "tinclaw"})
	for turn in [["p0", "shelter", "p0", "slab"], ["p0", "pry", "e1", "cut"], ["p1", "downdraft", "e1", "wind"], ["p1", "drowse", "e0", "fog_bank"]]:
		var most := [0]
		var sample := func(): most[0] = maxi(most[0], _moving([turn[3]]).size())
		tree.physics_frame.connect(sample)
		var hits: bool = GameData.move(turn[1]).power > 0
		await _stage.use(turn[0], turn[1], turn[2], hits)
		if hits:
			await _stage.hurt(turn[2], turn[1])
		tree.physics_frame.disconnect(sample)
		T.ok(most[0] > 0, turn[1] + " can be seen")
		for i in 120:
			await tree.physics_frame
		T.eq(_moving([""]).size(), 0, turn[1] + " leaves nothing lying about")
		for f: BattleFighter in _stage.fighters.values():
			T.ok(f.position.is_equal_approx(f.home), turn[1])
	await _stage.exit()
	_h.free()


func test_kindling_an_existing_burn_changes_the_burst_and_resets_the_quay():
	_load()
	var preset := Game.options.graphics
	Game.options.graphics = "max"
	Game.options.apply_graphics(_h)
	await _stage.enter("lad_quay", {"p0": "wick"}, {"e0": "tinclaw"})
	var sea := _h.get_node("World/Water") as MeshInstance3D
	var tree := Engine.get_main_loop() as SceneTree
	var sizes := []
	for status in ["", "Burned"]:
		_stage.set_condition("e0", 40, 50, status)
		await _stage.use("p0", "kindle", "e0", true)
		_stage.hurt("e0", "kindle")
		for i in 4:
			await tree.physics_frame
		sizes.append(_moving(["toll_"]).size())
		var wake: Vector4 = sea.get_instance_shader_parameter("battle_wake")
		T.eq(wake.w, 1.0)
		for i in 75:
			await tree.physics_frame
		T.eq(sea.get_instance_shader_parameter("battle_wake"), Vector4.ZERO)
	T.ok(sizes[1] > sizes[0], "Only a consumed burn sends out a shockwave")
	await _stage.use("p0", "black_flame", "e0", true)
	var grade := _h.get_node("Grade/Rect") as ColorRect
	T.ok(grade.get_instance_shader_parameter("eclipse") > 0.5)
	await _stage.hurt("e0", "black_flame")
	await _stage.exit()
	T.eq(sea.get_instance_shader_parameter("battle_wake"), Vector4.ZERO)
	T.eq(grade.get_instance_shader_parameter("eclipse"), 0.0)
	Game.options.graphics = preset
	Game.options.apply_graphics(_h)
	_h.free()


func test_signature_moves_recover_at_triple_speed():
	_load()
	var previous := Engine.time_scale
	var zoom := Game.options.turn_zoom
	Game.options.turn_zoom = false
	var tree := Engine.get_main_loop() as SceneTree
	await _stage.enter("lad_quay", {"p0": "breakwater", "p1": "thistlehop"}, {"e0": "briarhound", "e1": "fenlure"})
	Engine.time_scale = Options.HOLD_SPEED
	for turn in [["p0", "breaker_wall", "e0"], ["p1", "scatterseed", "e0"], ["e0", "thornbound", "p1"], ["e1", "undertow", "p0"], ["p1", "snatch", "e1"]]:
		await _stage.use(turn[0], turn[1], turn[2], true)
		await _stage.hurt(turn[2], turn[1])
		for i in 40:
			await tree.physics_frame
		T.eq(_moving([""]).size(), 0, turn[1] + " clears at high speed")
		for f: BattleFighter in _stage.fighters.values():
			T.ok(f.position.is_equal_approx(f.home) and f.height() == 0.0, turn[1])
	Engine.time_scale = previous
	Game.options.turn_zoom = zoom
	await _stage.exit()
	_h.free()
