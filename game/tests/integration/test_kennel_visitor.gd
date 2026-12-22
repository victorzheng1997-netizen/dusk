extends RefCounted
## The Sootmouse that comes back to the kennels in Chapter 4.

const Previous := preload("res://tests/integration/test_missing_opening.gd")
const Rig := Previous.Rig
const Visitor := preload("res://world/kennel_visitor.gd")
const CHAPTER := Previous.HOMEWARD + ["chapter_three_done", "fire_started", "fire_notice"]


func _room(rig: Rig, flags := []) -> Harbour:
	rig._start(CHAPTER + flags)
	var room := await rig._enter("kennels")
	room.battle.text_time = 0.0
	return room


## The menu the scene is waiting on.
func _options(room: Harbour) -> Array:
	for i in 60:
		if room.dialogue.choice_pending():
			return room.dialogue._choice_options.map(func(o): return o.label)
		room.dialogue.advance()
	return []


func test_kit_follows_rook_out_and_goes_back_to_the_phone():
	var rig := Rig.new()
	var room := await _room(rig)
	var kit := room.get_node("Npcs/Kit") as Walker
	T.ok(not room.find_npc("fire_mouse").visible, "nobody there before the noise")
	T.ok(not room.get_node("World/Jumper").visible)
	T.ok(rig._use(room, "paper_kit"))
	await rig._play(room, ["later"])
	T.ok(Game.state.has_flag("fire_noise") and not Game.state.has_flag("fire_calls"))
	T.ok(room.find_npc("fire_mouse").visible and room.get_node("World/Jumper").visible)
	T.ok(kit.has_meta("walk"), "on the way over")
	for i in 12:
		await rig.tree.physics_frame
	T.ok(kit._sprite.texture.resource_path.get_file().begins_with("walk_right_"), "a proper walk")
	T.ok(kit._sprite.flip_h, "facing the way Kit is going")
	# Talking to the mouse before Kit arrives.
	T.ok(rig._use(room, "fire_mouse"))
	T.ok(kit.has_meta("walk"), "still on the way, not there at once")
	for i in 150:
		await rig.tree.physics_frame
	T.ok(not kit.has_meta("walk"), "there before long")
	T.ok(kit.position.is_equal_approx(Visitor.KIT))
	T.eq(kit.collision_layer, 1)
	T.eq(_options(room), ["fire_mouse_fight", "fire_mouse_wait"])
	room.battle.autoplay = "win"
	room.dialogue.choose(0)
	T.eq(await rig._play(room, []), 1)
	T.ok(Game.state.has_flag("fire_calls") and Game.state.has_flag("fire_kit_called"))
	T.ok(kit.has_meta("walk"), "back to the phone")
	Visitor.land_kit(room)
	T.ok(kit.position.is_equal_approx(Visitor.KIT_DESK))
	T.eq(kit.pose, "")
	# Asleep until the bus, and talking to her sends nobody anywhere.
	T.eq(room.find_npc("fire_mouse").pose, "curl")
	T.ok(rig._use(room, "fire_mouse"))
	T.eq(await rig._play(room, []), 0, "no second fight")
	T.ok(not kit.has_meta("walk"))
	T.ok(Game.continue_game())
	room = await rig._enter("kennels")
	T.eq(room.find_npc("fire_mouse").pose, "curl", "still asleep after Continue")
	Game.state.set_flag("fire_bus")
	room = await rig._enter("kennels")
	T.ok(room.find_npc("fire_mouse") == null, "Kit has taken her home")
	rig._done()


func test_waiting_losing_and_withdrawing_all_come_back_to_the_mouse():
	var rig := Rig.new()
	var room := await _room(rig, ["fire_noise", "fire_helped"])
	var kit := room.get_node("Npcs/Kit") as Walker
	T.ok(kit.position.is_equal_approx(Visitor.KIT), "Kit is already out there")
	T.ok(rig._use(room, "fire_mouse"))
	T.eq(_options(room), ["fire_mouse_fight", "fire_mouse_wait"])
	room.dialogue.choose(1)
	await rig._play(room, [])
	T.ok(not Game.busy and not Game.state.has_flag("fire_calls"))
	var wick: Creature = Game.state.party[0]
	var xp := wick.xp
	for c: Creature in Game.state.party:
		c.hp = 1
	room.battle.autoplay = "lose"
	T.ok(rig._use(room, "fire_mouse"))
	T.eq(_options(room), ["fire_mouse_fight", "fire_mouse_wait"])
	room.dialogue.choose(0)
	T.eq(await rig._play(room, ["mouse_wait"]), 1)
	T.eq(wick.hp, wick.max_hp(), "everyone has a rest")
	T.eq(wick.xp, xp)
	T.ok(room.find_npc("fire_mouse").visible, "back on the jumper")
	T.eq(room.find_npc("fire_mouse").pose, "")
	T.ok(not Game.state.has_flag("fire_mouse_won"))
	room.battle.autoplay = ""
	T.ok(rig._use(room, "fire_mouse"))
	T.eq(_options(room), ["fire_mouse_fight", "fire_mouse_wait"])
	room.dialogue.choose(0)
	for i in 1500:
		if room.battle.pending():
			break
		await rig.tree.process_frame
	T.ok(room.battle.leave(), "Rook can withdraw")
	wick.hp = 1
	await rig._play(room, ["mouse_wait"])
	T.eq(wick.hp, wick.max_hp(), "a rest after withdrawing too")
	# Wick waits beside the mouse, but Confirm still finds the mouse first.
	room.wick.global_position = room.find_npc("fire_mouse").global_position + Vector3(0.4, 0, 0)
	room.rook.global_position = room.wick.global_position + Vector3(0.7, 0, 0)
	room.rook.face_toward(room.wick.global_position)
	T.eq(room._interaction_target().get("label", ""), "fire_mouse")
	T.ok(room.find_npc("fire_mouse").visible and not Game.state.has_flag("fire_calls"))
	rig._done()


func test_calming_it_settles_the_fight_without_it_joining():
	var s := Game.state
	Game.new_game()
	var friends: int = Game.state.party.size() + Game.state.resting.size()
	T.eq(Game.handle_battle_end("fire_mouse", "befriended"), "fire_mouse_calm")
	T.ok(Game.state.has_flag("fire_mouse_won"))
	T.ok(not Game.state.has_flag("sootmouse_befriended"))
	T.eq(Game.state.party.size() + Game.state.resting.size(), friends)
	Game.state = s


func test_it_lashes_out_when_hit_and_eases_when_left():
	for seed in 12:
		var r := BattleRules.create(GameData.battle("fire_mouse"), [Creature.create("wick", 15), Creature.create("gull", 14)], seed)
		T.ok(r.units.e0.plans[0].move != "hold_fast", "frightened to begin with")
		r.end_round()
		T.eq(r.units.e0.plans[0].move, "hold_fast", "left alone")
		var waiting := r.copy()
		waiting.end_round()
		T.ok(waiting.units.e0.plans[0].move != "hold_fast", "never twice running, or the fight could last for ever")
		r.act("p1", "peck", "e0")
		r.end_round()
		T.ok(r.units.e0.plans[0].move != "hold_fast", "hit again")
		# Only Wick settles it, and only if she can get there.
		r.units.e0.hp = 1
		var again := r.copy()
		again.units.p0.hp = 0
		again.act("rook", "befriend", "wick")
		T.eq(again.result, "")
		r.act("rook", "befriend", "wick")
		T.eq(r.result, "befriended")
