extends RefCounted
## Chapter 3 extras: the West Road dry-stone wall skirmish (Bellfry and
## Cindermoor) and the Cairnram practice spar at Ada's bowl.

const Missing := preload("res://tests/integration/test_missing_opening.gd")
const Rig := Missing.Rig
const MP := preload("res://core/missing_progress.gd")
const BEFORE_OFFICE := Missing.END + [MP.STARTED, MP.LETTER_READ]
const AFTER_OFFICE := BEFORE_OFFICE + [MP.OFFICE_DONE, "missing_arrived"]


func _next_options(room: Harbour) -> Array:
	return Missing.new()._next_options(room)


func _pair(wick_level := 14, gull_level := 13) -> Array:
	return [Creature.create("wick", wick_level), Creature.create("gull", gull_level)]


func test_west_road_wall_data_and_single_round_survival():
	var b := GameData.battle("west_road_wall")
	T.ok(not b.get("spar", false) and not b.get("wild", false))
	T.ok(b.get("withdraw", false), "allows withdraw")
	T.eq(b.get("arena", ""), "west_road")
	T.ok(HarbourLayout.ARENAS.has(b.arena))
	T.eq(b.enemies.size(), 2)
	T.eq([b.enemies[0].species, int(b.enemies[0].level)], ["bellfry", 15])
	T.eq([b.enemies[1].species, int(b.enemies[1].level)], ["cindermoor", 15])
	T.ok(BattleRules.reward(b) > 0, "pays experience")
	var r := BattleRules.create(b, _pair(14, 13), 7)
	T.ok(r.can_leave(), "Withdraw is available")
	var rook_cmds: Array = r.commands("rook").map(func(c): return c.id)
	T.ok(not "befriend" in rook_cmds, "neither opponent can be befriended")
	# No single round should knock out a healthy Lv 14 Wick or Lv 13 Gull.
	for friend: BattleRules.Unit in r.friends():
		var worst := 0
		for e_id in ["e0", "e1"]:
			var best_hit := 0
			var foe: BattleRules.Unit = r.units[e_id]
			for m_id: String in foe.kit:
				var m := GameData.move(m_id)
				var move_to_check: String = m.get("then", m_id)
				if GameData.move(move_to_check).get("category", "status") != "status":
					best_hit = maxi(best_hit, r.hit(foe, move_to_check, friend).amount)
			worst += best_hit
		T.ok(worst < friend.top, "%s survives worst round (%d < %d)" % [friend.id, worst, friend.top])


func test_west_road_wall_availability_opt_out_retry_and_once_only_xp():
	# Not available before #4 The kennel office (missing_office).
	var rig := Rig.new()
	rig._start(BEFORE_OFFICE)
	var room := await rig._enter("west_road")
	T.ok(not rig._reach(room, "west_road_wall"), "hidden before missing_office")
	rig._done()

	# Available once missing_office is set, well clear of practice door and Grace.
	rig = Rig.new()
	rig._start(AFTER_OFFICE + [MP.GRACE_CALLED])
	room = await rig._enter("west_road")
	room.battle.text_time = 0.0
	var bellfry := room.get_node("Npcs/WallBellfry") as Npc
	var cindermoor := room.get_node("Npcs/WallCindermoor") as Npc
	var grace := room.find_npc("missing_grace")
	var door := room.get_node("Triggers/PracticeDoor") as Trigger
	T.ok(bellfry.visible and cindermoor.visible)
	T.ok(bellfry.global_position.distance_to(grace.global_position) > 2.5, "clear of Grace")
	T.ok(bellfry.global_position.distance_to(door.global_position) > 5.0, "clear of practice door")

	# Opt-out ("Leave them be") changes no XP or win flag and keeps them there.
	var xp_before: int = Game.state.party[0].xp
	T.ok(rig._use(room, "west_road_wall"))
	T.eq(_next_options(room), ["west_road_wall_fight", "missing_pause"])
	room.dialogue.choose(1)
	await rig._play(room, [])
	T.eq(Game.state.party[0].xp, xp_before)
	T.ok(not Game.state.has_flag("west_road_wall_won"))
	T.ok(bellfry.visible and cindermoor.visible)

	# Withdraw heals the party, pays no XP and lets the player retry.
	Game.state.party[0].hp = 4
	T.ok(rig._use(room, "west_road_wall"))
	T.eq(_next_options(room), ["west_road_wall_fight", "missing_pause"])
	room.dialogue.choose(0)
	for i in 1500:
		if room.battle.pending():
			break
		await rig.tree.process_frame
	T.ok(room.battle.pending())
	T.ok(room.battle.hud._tabs.any(func(l): return l.text == "Withdraw"))
	T.ok(room.battle.leave())
	await rig._play(room, ["pause"])
	T.eq(Game.state.party[0].hp, Game.state.party[0].max_hp(), "healed after withdraw")
	T.eq(Game.state.party[0].xp, xp_before, "no XP on withdraw")
	T.ok(not Game.state.has_flag("west_road_wall_won"))
	T.ok(bellfry.visible and cindermoor.visible)

	# Loss heals the party, pays no XP and leaves them available to retry.
	room.battle.autoplay = "lose"
	T.ok(rig._use(room, "west_road_wall"))
	T.eq(_next_options(room), ["west_road_wall_fight", "missing_pause"])
	room.dialogue.choose(0)
	T.eq(await rig._play(room, ["pause"]), 1)
	T.eq(Game.state.party[0].hp, Game.state.party[0].max_hp(), "healed after loss")
	T.eq(Game.state.party[0].xp, xp_before, "no XP on loss")
	T.ok(not Game.state.has_flag("west_road_wall_won"))
	T.ok(bellfry.visible and cindermoor.visible)

	# First win pays experience once, sets west_road_wall_won and clears both creatures.
	room.battle.autoplay = "win"
	T.ok(rig._use(room, "west_road_wall"))
	T.eq(_next_options(room), ["west_road_wall_fight", "missing_pause"])
	room.dialogue.choose(0)
	T.eq(await rig._play(room, []), 1)
	var expected_xp := BattleRules.reward(GameData.battle("west_road_wall"))
	T.eq(Game.state.party[0].xp, xp_before + expected_xp, "experience paid on first win")
	T.ok(Game.state.has_flag("west_road_wall_won"))
	T.ok(not bellfry.visible and not cindermoor.visible)

	# Gone on reload and direct dialogue call never pays a second time.
	T.ok(Game.continue_game())
	room = await rig._enter("west_road")
	T.ok(not rig._reach(room, "west_road_wall"), "cleared after win")
	room.play_scene("west_road_wall")
	await rig._play(room, [])
	T.eq(Game.state.party[0].xp, xp_before + expected_xp, "experience paid once only")
	rig._done()


func test_west_road_wall_stays_available_after_practice_until_won():
	var rig := Rig.new()
	rig._start(AFTER_OFFICE + [MP.COLLAR_CHECKED, MP.BILL_DATED, MP.TRANSFERS_REQUESTED, MP.PRACTICE_DONE])
	var room := await rig._enter("west_road")
	T.ok(rig._reach(room, "west_road_wall"), "still available after practice until won")
	T.ok(not room.find_npc("missing_kit").visible, "Kit left after practice")
	rig._done()


func test_spar_cairnram_unlocks_only_after_sparred_cairnram_and_lets_moss_fight():
	var rig := Rig.new()
	rig._start(["intro_done", "lad_gone", "saw_cairnram"])
	var room := await rig._enter("harbour")
	room.battle.text_time = 0.0
	var bowl := room.get_node("Triggers/AdaBowl") as Trigger
	room.rook.global_position = bowl.global_position + Vector3(0, 0, 0.9)
	room.rook.face_toward(bowl.global_position)
	T.ok(room.interact())
	var fill_opts := _next_options(room)
	T.ok("bowl_others" in fill_opts)
	room.dialogue.choose(fill_opts.find("bowl_others"))
	var locked_opts := _next_options(room)
	T.ok(not "spar_cairnram" in locked_opts, "locked before sparred_cairnram")
	room.dialogue.choose(locked_opts.find("bowl_fill"))
	fill_opts = _next_options(room)
	room.dialogue.choose(fill_opts.find("bowl_leave"))
	await rig._play(room, [])

	# Unlock via sparred_cairnram and bring Moss along to test it before Chapter 4.
	Game.state.set_flag("sparred_cairnram")
	var moss := Creature.create("cairnram", 14)
	Game.state.party.append(moss)
	var xp_before: int = moss.xp
	moss.hp = 5
	room.battle.autoplay = "win"
	T.ok(room.interact())
	fill_opts = _next_options(room)
	T.ok("bowl_others" in fill_opts)
	room.dialogue.choose(fill_opts.find("bowl_others"))
	var others := _next_options(room)
	T.ok("spar_cairnram" in others, "unlocked once sparred_cairnram is set")
	room.dialogue.choose(others.find("spar_cairnram"))
	for i in 4000:
		if room.dialogue.choice_pending():
			break
		room.dialogue.advance()
		await rig.tree.process_frame
	T.ok(room.dialogue.choice_pending(), "returns to Ada's bowl menu")
	T.eq([moss.hp, moss.xp], [moss.max_hp(), xp_before], "zero stakes and healed")
	T.ok(not Game.state.has_flag("spar_cairnram_won"), "sandbox spar sets no win flag")
	var again_opts := _next_options(room)
	room.dialogue.choose(again_opts.find("bowl_leave"))
	await rig._play(room, [])
	rig._done()
