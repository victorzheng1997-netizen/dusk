extends RefCounted

const SCENE := "res://battle/battle_scene.tscn"


class RecordingStage extends Node:
	var actions: Array = []
	var first_foe_hurt_width := -1.0

	func act(side: String, kind: String, _move := "", _hit := false) -> void:
		actions.append([side, kind])
		if side == "foe" and kind == "hurt" and first_foe_hurt_width < 0.0:
			await get_tree().process_frame
			first_foe_hurt_width = (get_parent() as BattleScene)._enemy_plate.bar.size.x


## Logs every stage call in order, with the player's plate at each act.
class StagingStage extends Node:
	var calls: Array = []
	var plates: Array = []

	func set_condition(side: String, hp: int, maximum: int, status: String) -> void:
		calls.append(["condition", side, hp, maximum, status])

	func prepare_move(side: String, move: String, missed: bool) -> void:
		calls.append(["prepare", side, move, missed])

	func act(side: String, kind: String, move := "", hit := false) -> void:
		calls.append(["act", side, kind, move, hit])
		var plate: Dictionary = (get_parent() as BattleScene)._player_plate
		plates.append([plate.level.text, plate.hp.text])


func _scene() -> BattleScene:
	Game.new_game()
	var b: BattleScene = load(SCENE).instantiate()
	b.autoplay = true
	b.text_time = 0.0
	(Engine.get_main_loop() as SceneTree).root.add_child(b)
	return b


func test_autoplay_fight_finishes():
	var b := _scene()
	var result := await b.start("lad_quay")
	T.ok(result == "won" or result == "lost", result)
	T.ok(not b.visible_now())
	b.free()


func test_low_growl_only_can_lose_without_game_over():
	var b := _scene()
	var stage := RecordingStage.new()
	b.add_child(stage)
	b.autoplay_move = 2  # Low Growl: no damage
	var result := await b.start("lad_quay", stage)
	T.eq(result, "lost")
	T.ok(stage.actions.has(["foe", "attack"]))
	T.ok(stage.actions.has(["player", "hurt"]))
	T.eq(stage.actions.back(), ["player", "faint"])
	var label := Game.handle_battle_end("lad_quay", result)
	T.eq(label, "lad_after_lose")
	T.eq(Game.state.party[0].hp, Game.state.party[0].max_hp())
	b.free()


func test_battle_with_no_party_is_not_a_win():
	var b := _scene()
	Game.state.party.clear()
	T.eq(await b.start("lad_quay"), "lost")
	T.ok(not b.visible_now())
	Game.new_game()
	b.free()


func test_no_conscious_lead_is_a_loss():
	var b := _scene()
	Game.state.party[0].hp = 0
	T.eq(await b.start("lad_quay"), "lost")
	Game.new_game()
	b.free()


func test_plate_moves_only_when_hit_shown():
	var b := _scene()
	var foe := Creature.create("tinclaw", 8)
	b.engine = BattleEngine.new(Game.state.party[0], foe, 7)
	b._refresh_plates()
	foe.hp = 0  # The engine has already resolved a later hit.
	await b._play({"t": "damage", "side": "enemy", "hp": 10, "mult": 1.0})
	T.ok(is_equal_approx(b._enemy_plate.bar.size.x, 192.0 * 10 / foe.max_hp()))
	T.eq(b._player_plate.bar.size.x, 192.0)
	b.free()


func test_stage_plays_both_sides_and_faint():
	var b := _scene()
	var stage := RecordingStage.new()
	b.add_child(stage)
	b.autoplay_move = 1
	T.eq(await b.start("lad_quay", stage), "won")
	T.ok(stage.actions.has(["player", "attack"]))
	T.ok(stage.actions.has(["foe", "hurt"]))
	T.eq(stage.first_foe_hurt_width, 192.0)
	T.eq(b._enemy_plate.bar.size.x, 0.0)
	T.eq(stage.actions.back(), ["foe", "faint"])
	b.free()


func test_scripted_selection_uses_the_live_menu():
	var b := _scene()
	b.autoplay = false
	b.engine = BattleEngine.new(Game.state.party[0], Creature.create("tinclaw", 8), 7)
	T.ok(not b.choose_move(1))
	b._show_moves()
	T.ok(b.move_pending())
	T.ok(not b.select_move(4))
	T.ok(b.select_move(1))
	T.ok(b._move_labels[1].has_node("Cursor"))
	T.ok(not b._move_labels[0].has_node("Cursor"))
	T.ok(b.choose_move(1))
	T.ok(not b.move_pending())
	T.ok(not b.choose_move(1))
	b.free()


## A staged scene with a fresh Wick and Tinclaw, ready for handmade events.
func _staged() -> BattleScene:
	var b := _scene()
	b._stage = StagingStage.new()
	b.add_child(b._stage)
	b.engine = BattleEngine.new(Game.state.party[0], Creature.create("tinclaw", 8), 7)
	b._refresh_plates()
	return b


func test_condition_follows_events_not_the_resolved_turn():
	var b := _staged()
	var wick := b.engine.player
	var foe := b.engine.enemy
	var top := wick.max_hp()
	var foe_top := foe.max_hp()
	# The state take_turn leaves behind: Wick burned out, foe cured.
	wick.hp = 0
	wick.status = "Burned"
	foe.hp = 9
	await b._play_turn([
		{"t": "move", "side": "player", "move": "lunge"},
		{"t": "miss", "side": "player"},
		{"t": "move", "side": "enemy", "move": "pinch"},
		{"t": "damage", "side": "player", "hp": 1, "mult": 1.0},
		{"t": "status", "side": "player", "status": "Burned"},
		{"t": "damage", "side": "enemy", "hp": 9, "mult": 1.0, "source": "burn"},
		{"t": "status", "side": "enemy", "status": "Soaked"},
		{"t": "status", "side": "enemy", "status": ""},
		{"t": "damage", "side": "player", "hp": 0, "mult": 1.0, "source": "burn"},
		{"t": "faint", "side": "player"},
	])
	T.eq(b._stage.calls, [
		["condition", "enemy", foe_top, foe_top, ""],
		["condition", "player", top, top, ""],
		["prepare", "player", "lunge", true],
		["act", "player", "attack", "lunge", false],
		["prepare", "enemy", "pinch", false],
		["act", "foe", "attack", "pinch", true],
		["act", "player", "hurt", "", false],
		["condition", "player", 1, top, ""],
		["condition", "player", 1, top, "Burned"],
		["act", "foe", "hurt", "burn", false],
		["condition", "enemy", 9, foe_top, ""],
		["condition", "enemy", 9, foe_top, "Soaked"],
		["condition", "enemy", 9, foe_top, ""],
		["act", "player", "hurt", "burn", false],
		["condition", "player", 0, top, "Burned"],
		["act", "player", "faint", "", false],
	])
	b.free()


func test_xp_bar_fills_then_carries_progress_into_next_level():
	var b := _staged()
	var wick := b.engine.player
	T.eq(b._player_plate.xp.size.x, 0.0)
	wick.gain_xp(582)
	await b._play_turn([{"t": "xp", "amount": 582}])
	T.eq(b._player_plate.xp.size.x, 158.0)
	await b._play_turn([{"t": "level", "level": 13}])
	T.eq(b._player_plate.xp.size.x, 33.0)
	b.free()


func test_level_ups_stay_hidden_until_their_events():
	var b := _staged()
	var wick := b.engine.player
	var level := wick.level
	var top := wick.max_hp()
	var first := Creature.create("wick", level + 1).max_hp()
	var second := Creature.create("wick", level + 2).max_hp()
	wick.hp -= 5
	b.engine.enemy.hp = 0
	T.eq(wick.gain_xp(int(pow(level + 2, 3)) - wick.xp).size(), 2)
	b._stage.calls.clear()
	await b._play_turn([
		{"t": "damage", "side": "player", "hp": top - 5, "mult": 1.0},
		{"t": "damage", "side": "enemy", "hp": 0, "mult": 1.0},
		{"t": "faint", "side": "enemy"},
		{"t": "xp", "amount": 1},
		{"t": "level", "level": level + 1},
		{"t": "level", "level": level + 2},
	])
	var old := "Lv %d" % level
	T.eq(b._stage.plates, [
		[old, "%d/%d" % [top, top]],
		[old, "%d/%d" % [top - 5, top]],
		[old, "%d/%d" % [top - 5, top]],
	])
	T.eq(b._stage.calls.slice(-2), [
		["condition", "player", first - 5, first, ""],
		["condition", "player", second - 5, second, ""],
	])
	T.eq(b._player_plate.level.text, "Lv %d" % wick.level)
	T.eq(b._player_plate.hp.text, "%d/%d" % [wick.hp, wick.max_hp()])
	b.free()


func test_fight_starts_from_a_saved_condition():
	var b := _scene()
	var stage := StagingStage.new()
	b.add_child(stage)
	var wick: Creature = Game.state.party[0]
	wick.hp = 3
	wick.status = "Burned"
	var top := wick.max_hp()
	await b.start("lad_quay", stage)
	var foe_top := Creature.create("tinclaw", 8).max_hp()
	T.eq(stage.calls.slice(0, 2), [
		["condition", "enemy", foe_top, foe_top, ""],
		["condition", "player", 3, top, "Burned"],
	])
	Game.new_game()
	b.free()


## Run the bare engine beside the scene. Staging must not spend a random
## number, reorder an event or change a point of damage.
func test_staging_matches_the_bare_engine():
	var b := _scene()
	var seen := {}
	for move in 3:  # Ember Flick, Lunge, Low Growl
		for fight_seed in 30:
			Game.new_game()
			var wick: Creature = Game.state.party[0]
			var twin := Creature.from_dict(wick.to_dict())
			var bare := BattleEngine.new(twin, Creature.create("tinclaw", 8), fight_seed)
			var expected := _expected_log(bare, move, seen)
			var stage := StagingStage.new()
			b.add_child(stage)
			b.autoplay_move = move
			b.battle_seed = fight_seed
			var result := await b.start("lad_quay", stage)
			var label := "move %d seed %d" % [move, fight_seed]
			T.eq(result, bare.result, label)
			T.ok(stage.calls == expected, label + " stage calls")
			T.eq(wick.to_dict(), twin.to_dict(), label)
			T.eq(b.engine.enemy.to_dict(), bare.enemy.to_dict(), label)
			T.eq(b._player_plate.hp.text, "%d/%d" % [wick.hp, wick.max_hp()], label)
			stage.free()
	for kind in ["miss", "burn", "won", "lost"]:
		T.ok(seen.has(kind), "seeds cover " + kind)
	Game.new_game()
	b.free()


func _expected_log(bare: BattleEngine, move: int, seen: Dictionary) -> Array:
	var now := {}
	var out := []
	for side in ["enemy", "player"]:
		var c := bare.player if side == "player" else bare.enemy
		now[side] = [c.hp, c.max_hp(), c.status]
		out.append(["condition", side] + now[side])
	while bare.result == "":
		var events := bare.take_turn({"kind": "move", "index": move})
		for i in events.size():
			var e: Dictionary = events[i]
			var side: String = e.get("side", "player")
			var actor := "player" if side == "player" else "foe"
			match e.t:
				"move":
					var next: Dictionary = events[i + 1]
					if next.t == "miss":
						seen["miss"] = true
					out.append(["prepare", side, e.move, next.t == "miss"])
					out.append(["act", actor, "attack", e.move, next.t == "damage"])
				"damage":
					if e.has("source"):
						seen[e.source] = true
					now[side][0] = e.hp
					out.append(["act", actor, "hurt", e.get("source", ""), false])
					out.append(["condition", side] + now[side])
				"status":
					now[side][2] = e.status
					out.append(["condition", side] + now[side])
				"faint":
					out.append(["act", actor, "faint", "", false])
				"level":
					var top := Creature.create("wick", e.level).max_hp()
					now[side][0] += top - now[side][1]
					now[side][1] = top
					out.append(["condition", side] + now[side])
	seen[bare.result] = true
	return out


func test_status_badges_follow_visible_events_and_clear_on_faint():
	var b := _staged()
	T.ok(not b._player_plate.badge.visible)
	await b._play({"t": "status", "side": "player", "status": "Soaked"})
	T.ok(b._player_plate.badge.visible)
	T.eq(b._player_plate.status.text, "Soaked")
	T.ok(not b._enemy_plate.badge.visible)
	await b._play({"t": "status", "side": "player", "status": ""})
	T.ok(not b._player_plate.badge.visible)
	await b._play({"t": "status", "side": "enemy", "status": "Burned"})
	T.ok(b._enemy_plate.badge.visible)
	await b._play({"t": "damage", "side": "enemy", "hp": 0, "source": "burn"})
	T.ok(not b._enemy_plate.badge.visible)
	b.free()


class SwitchingStage extends StagingStage:
	func switch_player(species: String) -> void:
		calls.append(["switch", species])
		await get_tree().process_frame


## A wild Tinclaw with Wick and a Mourngull, waiting on the turn menu.
func _menu(wild := true, reserve := true) -> BattleScene:
	var b := _scene()
	b.autoplay = false
	if reserve:
		Game.state.party.append(Creature.create("gull", 10))
	b.engine = BattleEngine.new(Game.state.party[0], Creature.create("tinclaw", 8), 7, Game.state.party)
	b.engine.wild = wild
	b._refresh_plates()
	b._show_moves()
	return b


func _picks(b: BattleScene) -> Array:
	var out := []
	b._picked.connect(func(action): out.append(action))
	return out


func test_lone_wick_sees_no_extra_menus():
	var b := _menu(false, false)
	T.eq(b._tabs.size(), 0)
	T.ok(not b.open_page("party"))
	T.ok(not b.open_page("friend"))
	T.ok(not b.choose_switch(0))
	T.ok(not b.choose_friend(0))
	T.ok(not b.choose_leave())
	T.ok(b.move_pending())
	Game.new_game()
	b.free()


func test_wild_tabs_lead_to_pages_and_back():
	var b := _menu()
	var picks := _picks(b)
	T.eq(b._tabs, ["party", "friend", "leave"] as Array[String])
	b.select_move(1)
	b._focus_tab(1)
	b._confirm()
	T.eq(b._move_labels.slice(0, 3).map(func(l): return l.text), ["Offer food", "Sit still", "Show Wick"])
	T.ok(not b.move_pending())
	T.ok(not b.choose_move(0))
	T.ok(b.select_option(1))
	b._cancel()
	T.ok(b.move_pending())
	T.eq(b._cursor, 1, "back on the same move")
	T.eq(picks, [])
	T.ok(b.open_page("friend"))
	T.ok(b.choose_friend(1))
	T.eq(picks, [{"kind": "friend", "choice": "wait"}])
	T.ok(not b._moves_panel.visible and not b._tab_bar.visible)
	Game.new_game()
	b.free()


func test_party_page_refuses_the_active_creature():
	var b := _menu(false)
	var picks := _picks(b)
	T.eq(b._tabs, ["party"] as Array[String])
	T.ok(b.open_page("party"))
	T.eq(b._cursor, 1, "starts on the first able reserve")
	b.select_option(0)
	b._confirm()
	T.eq(picks, [])
	T.ok(b.choose_switch(1))
	T.eq(picks, [{"kind": "switch", "index": 1}])
	Game.new_game()
	b.free()


func test_replacement_after_a_faint_cannot_be_skipped():
	var b := _menu()
	b.engine.player.hp = 0
	b.engine.must_switch = true
	b._show_page("party")
	T.ok(b.switch_pending())
	T.ok(not b.move_pending())
	T.eq(b._tabs.size(), 0)
	b._cancel()
	T.ok(b.switch_pending())
	T.ok(not b.open_page("moves"))
	T.ok(not b.choose_leave())
	T.ok(not b.choose_friend(0))
	T.ok(b.choose_switch(1))
	T.ok(not b.switch_pending())
	Game.new_game()
	b.free()


## The newcomer's plate shows how it stepped in, not how the turn left it.
func test_switch_stages_the_newcomer_before_the_enemy_hits():
	var b := _staged()
	b._stage.free()
	b._stage = SwitchingStage.new()
	b.add_child(b._stage)
	var gull := Creature.create("gull", 10)
	gull.gain_xp(166)
	var top := gull.max_hp()
	b.engine.party = [b.engine.player, gull]
	b.engine.enemy.moves = ["pinch"] as Array[String]
	var events := b.engine.take_turn({"kind": "switch", "index": 1})
	T.ok(gull.hp < top)
	await b._play_turn(events)
	T.eq(b._stage.calls.slice(0, 2), [["switch", "gull"], ["condition", "player", top, top, ""]])
	T.eq(b._stage.plates[0][1], "%d/%d" % [top, top])
	T.eq(b._player_plate.name.text, gull.display_name())
	T.eq(b._player_plate.xp.size.x, 79.0)
	T.eq(b._player_plate.hp.text, "%d/%d" % [gull.hp, top])
	b.free()


func test_autoplay_sends_the_reserve_after_a_faint():
	var b := _scene()
	var stage := SwitchingStage.new()
	b.add_child(stage)
	var wick: Creature = Game.state.party[0]
	wick.hp = 1
	var gull := Creature.create("gull", 30)
	gull.stages.atk = 2  # Left over from an earlier win.
	Game.state.party.append(gull)
	b.autoplay_move = 0
	b.battle_seed = 7
	T.eq(await b.start("lad_quay", stage), "won")
	T.ok(stage.calls.has(["switch", "gull"]))
	T.eq(Game.state.party[0], wick)
	T.eq(gull.stages.atk, 0)
	Game.new_game()
	b.free()
