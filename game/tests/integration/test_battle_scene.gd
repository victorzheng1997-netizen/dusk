extends RefCounted
## The fight's screen and its menus, on the real stage. The rules have their
## own tests.

var _h: Harbour
var _result := [""]


## Starts a fight on the quay and waits for the first menu.
func _open(id: String, extra := [], resting := []) -> BattleScene:
	Game.new_game()
	Game.busy = false
	Game.state.party.append_array(extra)
	Game.state.resting.append_array(resting)
	for flag in ["intro_done", "pair_lesson", "switch_hint_seen", "wild_lesson"]:
		Game.state.set_flag(flag)
	_h = load("res://maps/harbour.tscn").instantiate()
	T.tree().root.add_child(_h)
	var b := _h.battle
	b.battle_seed = 3
	b.text_time = 0.0
	_result = [""]
	T.ok(b.prepare(id))
	await _h.stage.enter("lad_quay", b.lineup(false), b.lineup(true))
	_run(b)
	await _until(func(): return b.pending())
	return b


func _run(b: BattleScene) -> void:
	_result[0] = await b.start(_h.stage)


func _until(done: Callable, frames := 2400) -> void:
	for i in frames:
		if done.call():
			return
		await T.tree().process_frame
	T.ok(false, "waited too long")


## Gives up on the fight in hand, if it's still going.
func _done(b: BattleScene) -> void:
	b.autoplay = "lose"
	b.end_turn()
	if b.replacing():
		b.send_in(b.rules.reserves()[0].id)
	await _until(func(): return _result[0] != "")
	await _h.stage.exit()
	T.ok(not b.visible_now())
	_h.free()
	Game.new_game()
	Game.busy = false


func _press(action: String) -> void:
	# A press in the very frame a menu opens is the one that opened it.
	await T.tree().process_frame
	await T.tree().process_frame
	Input.action_press(action)
	await T.tree().process_frame
	Input.action_release(action)
	await T.tree().process_frame


func test_the_whole_menu_works_from_the_keys():
	var b := await _open("lad_quay")
	var hud := b.hud
	T.eq(hud._tabs.map(func(l): return l.text), ["Rook", "Wick", "End turn", "", ""])
	T.eq(hud._rows[0].label.text, "Study")
	await _press("confirm")
	T.ok(hud._aiming and hud._targets == ["e0"], "who to read")
	await _press("cancel")
	T.ok(not hud._aiming)
	await _press("cancel")
	T.ok(hud._who == "rook" and "first" in hud._note.text, "nothing before this: " + hud._note.text)
	await _press("move_right")
	await _press("cancel")
	T.eq(hud._who, "rook", "back to whoever came before")
	await _press("move_right")
	T.eq(hud._who, "p0")
	T.eq(hud._rows.map(func(r): return r.label.text), ["Lunge", "Ember Flick", "Low Growl", "Black Flame", "", "", ""])
	T.eq(hud._type.text, "Nature")
	await _press("move_up")
	await _press("confirm")
	T.ok(b.pending() and "effort" in hud._note.text, "says why not: " + hud._note.text)
	await _press("move_down")
	await _press("confirm")
	T.ok(hud._result.visible and int(hud._result_damage.text) > 0, "what it would do")
	var hp: int = b.rules.units.e0.hp
	await _press("confirm")
	T.ok(b.rules.units.e0.hp < hp)
	await _until(func(): return b.pending())
	T.eq(hud._who, "rook", "moves on to whoever is left")
	await _press("move_left")
	T.eq(hud._who, "end")
	await _press("confirm")
	await _until(func(): return b.rules.round_no == 2 and b.pending())
	await _done(b)


func test_the_preview_is_what_lands():
	var b := await _open("pike", [Creature.create("gull", 10)])
	var before: int = b.rules.units.e1.hp
	b.hud.show_choice("p0", "lunge", "e1")
	var said: String = b.hud._result_damage.text
	var guard: String = b.hud._result_left.text
	T.ok(b.choose("p0", "lunge", "e1"))
	T.eq(said, str(before - b.rules.units.e1.hp))
	T.eq(guard, "%d left" % b.rules.units.e1.guard)
	await _until(func(): return b.pending())
	await _done(b)


func test_the_screen_waits_for_the_blow():
	var b := await _open("lad_quay")
	var top: int = b.rules.units.e0.hp
	var seen := []
	_h.stage.pose_reached.connect(func(pose):
		if pose in ["player_windup", "player_attack"]:
			seen.append(b.hud.now.units.e0.hp))
	T.ok(b.choose("p0", "lunge"))
	T.ok(b.rules.units.e0.hp < top, "already settled")
	await _until(func(): return b.pending())
	T.eq(seen, [top, top], "and not shown before it lands")
	T.eq(b.hud.now.units.e0.hp, b.rules.units.e0.hp)
	await _done(b)


func test_choices_that_make_no_sense_are_refused():
	var b := await _open("lad_quay")
	T.ok(not b.choose("p0", "black_flame"), "no effort")
	T.ok(not b.choose("p0", "lunge", "p0"))
	T.ok(not b.choose("p1", "lunge"))
	T.ok(not b.choose("rook", "confront"))
	T.ok(not b.leave(), "not a wild fight")
	T.ok(not b.send_in("p1"))
	T.ok(b.pending())
	T.ok(b.choose("p0", "lunge"))
	T.ok(not b.pending() and not b.choose("rook", "read"), "one thing at a time")
	await _until(func(): return b.pending())
	await _done(b)


func test_confront_says_why_and_uses_what_rook_knows():
	var b := await _open("pike", [Creature.create("gull", 10)])
	b.hud._cursor = 4
	b.hud._refuse(b.hud._why_not(b.hud._list[4]))
	T.eq(b.hud._note.text, GameData.battle("pike").confront.nothing)
	await _done(b)
	for flag in ["", "pike_shift_checked", "pike_page"]:
		Game.new_game()
		Game.state.set_flag(flag)
		b = BattleScene.new()
		b.prepare("pike")
		T.eq(b.rules.can_confront, flag != "", "with " + flag)
		b.free()


func test_someone_comes_in_after_a_faint():
	var b := await _open("pike", [Creature.create("gull", 10), Creature.create("tinclaw", 10)])
	T.ok("Switch" in b.rules.commands("p0").map(func(d): return d.name))
	b.rules.units.p0.hp = 1
	b.rules.units.p1.hp = 1
	for i in 6:
		if b.replacing():
			break
		b.end_turn()
		await _until(func(): return b.pending() or b.replacing())
	T.ok(b.replacing())
	T.eq(b.hud._rows[0].label.text, "Crumb")
	T.eq(b.hud._tabs[0].text, "", "nobody else can act yet")
	await _press("cancel")
	T.ok(b.replacing(), "no way out of it")
	await _press("confirm")
	await _until(func(): return b.pending())
	T.ok("p2" in b.rules.field and _h.stage.fighters.has("p2"))
	T.ok(b.hud._plates.p2.visible)
	await _done(b)


func test_switching_takes_the_turn():
	var b := await _open("pike", [Creature.create("gull", 10), Creature.create("tinclaw", 10)])
	b.hud.show_choice("p0", "switch", "p2")
	T.ok(b.hud._listed() and b.hud._rows[0].label.text == "Crumb", "picked from a list")
	T.ok(b.choose("p0", "switch", "p2"))
	await _until(func(): return b.pending())
	T.ok(not "p2" in b.rules.left_to_act())
	T.ok(_h.stage.fighters.has("p2") and not _h.stage.fighters.has("p0"))
	T.ok(b.hud._plates.p2.visible and not b.hud._plates.p0.visible)
	await _done(b)


func test_wild_fights_can_be_left_or_settled():
	var b := await _open("wild_tinclaw")
	T.eq(b.hud._tabs[3].text, "Leave")
	b.hud.show_choice("rook", "befriend", "offer")
	T.eq(b.hud._rows.slice(0, 3).map(func(r): return r.label.text), ["Offer food", "Sit still", "Show Wick"])
	T.ok(b.leave())
	await _until(func(): return _result[0] != "")
	T.eq(_result[0], "left")
	await _done(b)
	b = await _open("wild_tinclaw")
	b.rules.units.e0.hp = 1
	var xp: int = Game.state.party[0].xp
	T.ok(b.choose("rook", "befriend", "offer"))
	await _until(func(): return _result[0] != "")
	T.eq(_result[0], "befriended")
	T.ok(Game.state.party[0].xp > xp)
	await _done(b)


func test_everyone_travelling_earns_the_same():
	var b := await _open("pike", [Creature.create("gull", 10), Creature.create("tinclaw", 10)])
	var before := Game.state.party.map(func(c): return c.xp)
	var pieces := []
	b.settled.connect(func(piece): pieces.append(piece))
	for id in ["e0", "e1"]:
		b.rules.units[id].hp = 1
		b.rules.units[id].plans = []
	b.autoplay = "win"
	T.ok(b.choose("p1", "gust", "e0"))
	await _until(func(): return _result[0] != "")
	T.eq(_result[0], "won")
	for i in 3:
		T.eq(Game.state.party[i].xp - before[i], BattleRules.reward(GameData.battle("pike")))
	T.eq(pieces, ["win_big"])
	await _done(b)


func test_the_first_fight_teaches_one_thing_at_a_time():
	var b := await _open("lad_quay")
	T.eq(b._taught.keys(), ["plans"])
	T.eq(b.rules.commands("rook").map(func(d): return d.id), ["read"])
	b.choose("rook", "read")
	await _until(func(): return b.pending())
	b.choose("p0", "lunge")
	await _until(func(): return b.rules.round_no == 2 and b.pending())
	T.eq(b._taught.keys(), ["plans", "guard"])
	for i in 5:
		if b._taught.has("effort"):
			break
		b.choose("p0", "ember_flick")
		await _until(func(): return b.pending())
		b.end_turn()
		await _until(func(): return b.pending() or _result[0] != "")
	T.ok(b._taught.has("effort") and b.rules.effort >= 3)
	await _done(b)


func test_nobody_able_to_fight_is_a_loss():
	Game.new_game()
	var b: BattleScene = load("res://battle/battle_scene.tscn").instantiate()
	T.tree().root.add_child(b)
	Game.state.party[0].hp = 0
	T.ok(not b.prepare("lad_quay"))
	Game.state.party.clear()
	T.ok(not b.prepare("lad_quay") and not b.visible_now())
	Game.new_game()
	b.free()


## Each enemy's next move in pictures, with the words in the panel.
func test_a_plan_shows_its_damage_and_whoever_it_hits():
	var b := await _open("pike", [Creature.create("gull", 12)])
	var plan := func(move: String, charge := "") -> PlanBadge:
		b.rules.units.e0.charge = charge
		b.rules.units.e0.plans = [{"move": move, "place": 1, "stopped": ""}]
		b.hud.refresh(b.rules.now())
		return b.hud._plates.e0.plans[0]
	var badge: PlanBadge = plan.call("gust")
	var lands: Dictionary = b.rules.now().units.e0.threats[0][0]
	T.ok(badge.visible and badge.ring == 0.0)
	T.eq(badge.hits.map(func(h): return [h.amount, h.who]), [[lands.amount, b.rules.units[lands.target].c.species_id]])
	T.eq(b.hud.next_words("e0"), "Next: Gust, %d damage to %s" % [lands.amount, b.hud.name_of(lands.target)])
	T.ok(badge.wide() < 106, "leaves room for the enemy beside it: %d" % badge.wide())
	badge = plan.call("climb")
	T.eq([badge.ring, badge.hits], [0.5, []], "getting ready hits nobody yet")
	T.eq(b.hud.next_words("e0"), "Next: gets ready to use Dive")
	badge = plan.call("dive", "dive")
	T.ok(badge.ring == 1.0 and badge.hits.size() == 1 and badge.bad)
	badge = plan.call("shell_up")
	T.eq(badge.hits, [], "it looks after itself")
	T.eq(b.hud.next_words("e0"), "Next: Shell Up, takes half damage")
	badge = plan.call("low_growl")
	T.eq(badge.hits.map(func(h): return h.amount), [0, 0], "both faces, no damage")
	b.rules.units.e0.plans = [{"move": "gust", "place": 1, "stopped": "broken"}]
	b.hud.refresh(b.rules.now())
	T.ok(badge.visible and badge.stopped, "crossed out")
	T.eq(b.hud.next_words("e0"), "")
	b.rules.units.e0.plans = [{"move": "deep_breath", "place": 0, "stopped": ""}, {"move": "lunge", "place": 0, "stopped": ""}]
	b.hud.refresh(b.rules.now())
	T.eq(b.hud.next_words("e0"), "Next: gets ready to use Toll, then Lunge", "two are only named")
	await _done(b)


func test_two_next_moves_share_one_row_and_a_stopped_one_steps_aside():
	var b := await _open("ring", [Creature.create("gull", 12)])
	var u: BattleRules.Unit = b.rules.units.e0
	u.charge = "toll"
	u.plans = [{"move": "toll", "place": 0, "stopped": ""}, {"move": "lunge", "place": 0, "stopped": ""}]
	b.hud.refresh(b.rules.now())
	var two: Array = b.hud._plates.e0.plans
	T.ok(two[0].visible and two[1].visible and two[0].position.y == two[1].position.y)
	T.ok(two[0].scale.x == 1.0 and two[1].scale.x < 1.0)
	T.ok(two[0].position.x + two[0].wide() * 0.5 < two[1].position.x - two[1].wide() * two[1].scale.x * 0.5)
	u.plans[0].stopped = "broken"
	b.hud.refresh(b.rules.now())
	T.ok(not two[0].visible and two[1].visible and two[1].scale.x == 1.0, "what's left takes its place")
	u.plans[1].stopped = "broken"
	b.hud.refresh(b.rules.now())
	T.ok(two[0].visible and two[0].stopped and not two[1].visible)
	await _done(b)


func test_badges_only_show_while_choosing():
	var b := await _open("pike", [Creature.create("gull", 12)])
	b.hud._follow()
	T.ok(b.hud._choosing and b.hud._plates.e0.coming.visible and b.hud.next_words("e1") != "")
	Game.options.next_move = false
	b.hud._follow()
	T.ok(not b.hud._plates.e0.coming.visible and b.hud.next_words("e1") == "", "Options can turn it off")
	Game.options.next_move = true
	b.hud._choosing = false
	b.hud._follow()
	T.ok(not b.hud._plates.e0.coming.visible, "a move has the stage to itself")
	b.hud._choosing = true
	await _done(b)


func test_every_creature_has_a_face_for_the_badge():
	for id in GameData._table("species"):
		T.ok(PlanBadge.HEADS.has(id) and ResourceLoader.exists("res://art/world/battle/%s/idle.png" % id), id)


func test_moves_that_do_not_hit_have_their_own_picture():
	for pair in [["shell_up", "guard"], ["mourning_cry", "sleep"], ["low_growl", "weaken"]]:
		T.eq(UiArt.plan_icon(GameData.move(pair[0])).resource_path, "res://art/ui/plan_%s.png" % pair[1])
	T.eq(UiArt.plan_icon(GameData.move("climb")), UiArt.type_icon("Wind"))
	T.eq(UiArt.plan_icon(GameData.move("cinder_scatter")), UiArt.type_icon("Fire"), "a hit shows its type")


func test_the_panel_shows_what_the_target_is_weak_to():
	for id in ["lad_quay", "wild_tinclaw", "wild_haarmoth", "marsh_gate", "pike", "ring"]:
		var b := await _open(id, [Creature.create("gull", 12)])
		for foe in b.rules.foes():
			var hit := {"who": foe.id, "damage": 9, "mult": 1.0, "combo": "", "guard": foe.guard, "extra": PackedStringArray()}
			foe.known = false
			b.hud._show_result(hit)
			T.ok(b.hud._result_tag.text == "Weak ?" and b.hud._result_types.get_child_count() == 0, "not studied yet")
			foe.known = true
			b.hud._show_result(hit)
			T.ok("Ice" not in b.hud.weaknesses(foe.id) and "Electric" not in b.hud.weaknesses(foe.id), id)
			T.eq(b.hud._result_types.get_child_count(), b.hud.weaknesses(foe.id).size() + 1, id + ": and what it resists")
		await _done(b)


func test_study_introduces_electric_then_ice():
	var b := await _open("pike", [Creature.create("gull", 12)])
	Game.state.set_flag("fire_started")
	b.rules.units.e0.c = Creature.create("gull", 11)
	b.rules.units.e1.c = Creature.create("cairnram", 11)
	T.eq(b.hud.weaknesses("e0"), ["Rock", "Electric"])
	T.eq(b.hud.weaknesses("e1"), ["Nature"])
	T.eq(b.hud.resists("e1"), ["Rock"])
	Game.state.set_flag("trust_callback")
	T.eq(b.hud.weaknesses("e1"), ["Ice", "Nature"])
	for type in ["Ice", "Electric"]:
		T.ok(UiArt.type_icon(type) != null, type)
	await _done(b)


## Rook has seven things to do once somebody waits at Ada's and Two Taps opens.
func test_every_command_has_a_row_on_screen():
	var b := await _open("pike", [Creature.create("gull", 12)], [Creature.create("tinclaw", 12)])
	b.rules.round_no = 2
	for tv in [false, true]:
		Game.options.tv_mode = tv
		b.hud._turn_to("rook")
		T.eq(b.hud._list.size(), 7)
		var shown := b.hud._rows.filter(func(r): return r.label.text != "")
		T.eq(shown.size(), 7)
		T.ok(shown[-1].label.text.begins_with("Call") and shown[-1].bar.position.y + shown[-1].bar.size.y <= 360.0, "on screen")
	await _done(b)


func test_the_arrow_stays_on_whoever_picks_a_move_for_everyone():
	var b := await _open("lad_quay", [Creature.create("gull", 12)])
	b.hud._turn_to("p0")
	for move in ["low_growl", "lunge"]:
		b.hud.show_choice("p0", move, b.rules.targets("p0", move)[0])
		b.hud._marked = Vector2.INF
		b.hud._place_arrow()
		T.eq(b.hud._marked, b.hud._over_head("p0" if move == "low_growl" else "e0"), move)
	await _done(b)


func test_patching_a_friend_in_reserve_shows_over_rook():
	var b := await _open("lad_quay", [Creature.create("gull", 12), Creature.create("tinclaw", 12)])
	b.hud.text_time = 1.0
	var at := [Vector2.ZERO]
	b.hud.child_entered_tree.connect(func(n): if n is Label: at[0] = n)
	b._rook({"id": "patch", "target": "p2", "revived": false, "amount": 18, "now": b.rules.now()})
	T.ok(at[0] is Label and at[0].text == "+18", "the number")
	T.ok(absf(at[0].position.x + 80 - _h.stage.over("rook").x) < 1.0, "over Rook")
	b.hud.text_time = 0.0
	await _done(b)


func test_names_follow_where_everyone_stands():
	var b := await _open("pike", [Creature.create("gull", 12)])
	var names := b.hud._tabs.map(func(l): return l.text)
	T.eq(names, ["Rook", "Gull", "Wick", "End turn", ""])
	T.ok(_h.stage.over("p1").x < _h.stage.over("p0").x)
	for i in 3:
		T.ok(b.hud._tabs[i].position.x + b.hud._tabs[i].get_minimum_size().x < b.hud._tabs[i + 1].position.x)
	await _done(b)


func test_people_speak_up_once_without_stopping_the_fight():
	var b := await _open("pike", [Creature.create("gull", 12)])
	b.hud.text_time = 1.0
	var line := b.hud._remark
	b._remarks = GameData.battle("pike").remarks.duplicate()
	b._remark("broken", "tinclaw")
	T.eq(line.text, "Get up. Come on,\nget up.")
	b._remark("wick_hurt")
	T.eq(line.text, "Get up. Come on,\nget up.", "one at a time")
	T.ok(b.pending(), "the menu stays open")
	line.text = ""
	b._remark("broken", "tinclaw")
	T.eq(line.text, "", "never twice")
	b._remark("wick_hurt")
	T.eq(line.text.replace("\n", " "), "Take her home, Rook. Please.", "kept for when there's room")
	b.hud.text_time = 0.0
	await _done(b)


func test_every_remark_fits_over_its_speaker():
	var b := await _open("ring")
	var font := b.hud._remark.get_theme_font("font")
	for id: String in GameData._table("battles"):
		for r: Dictionary in GameData.battle(id).get("remarks", []):
			T.ok(r.when in ["start", "broken", "down", "wick_hurt", "losing"], id)
			for said: String in [r.say, r.get("reply", "")]:
				var rows := b.hud._in_two(said).split("\n")
				for row in rows:
					var wide := font.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
					T.ok(wide <= b.hud._remark_wide(), "%s: %s is %d wide" % [id, row, wide])


func test_rook_stands_and_acts_with_poses_of_their_own():
	var b := await _open("pike", [Creature.create("gull", 12)])
	T.ok(_h.rook.pose.begins_with("fight_"), _h.rook.pose)
	for id: String in BattleScene.ROOK_POSE:
		_h.stage.pose_rook(BattleScene.ROOK_POSE[id])
		var kind: String = BattleScene.ROOK_POSE[id]
		T.ok(_h.rook._has_frame("pose_" + _h.rook.pose), kind)
		# Kneeling is for winning over an animal, and Two Taps borrows the
		# knee tap from the quay. Everything else needs its own.
		T.ok(id in ["befriend", "taps"] or _h.rook._has_frame("pose_%s_1" % kind), kind)
	b.text_time = 1.0
	T.ok(b.choose("rook", "steady", "p0"))
	T.ok(_h.rook.pose.begins_with("encourage_"), _h.rook.pose)
	await _until(func(): return b.pending())
	T.ok(_h.rook.pose.begins_with("fight_"), "back to the stance: " + _h.rook.pose)
	b.text_time = 0.0
	await _done(b)
	T.ok(not BattleScene.ROOK_POSE.values().has("beckon"))


## Friends go by their own names and strangers by their kind, so two of a kind
## on opposite sides can't be mixed up.
func test_nobody_shares_a_name_across_the_field():
	var b := await _open("pike", [Creature.create("tinclaw", 12), Creature.create("gull", 12), Creature.create("haarmoth", 12)])
	var ours := ["p0", "p1", "p2", "p3"].map(b.hud.name_of)
	T.eq(ours, ["Wick", "Crumb", "Gull", "Brim"])
	for id in ["e0", "e1"]:
		T.ok(not b.hud.name_of(id) in ours)
	T.eq(b.hud.full_name("e1"), "Sergeant Pike's Tinclaw")
	await _done(b)


func test_an_unnamed_opponent_goes_by_what_rook_sees():
	var b := await _open("marsh_gate")
	T.eq(b.hud.full_name("e0"), "The night watchman's Haarmoth")
	Game.state.set_flag("knows_ferris")
	T.eq(b.hud.full_name("e0"), "Ferris's Haarmoth")
	await _done(b)


func test_story_fights_never_use_a_kind_everyone_travels_with():
	for id: String in ["lad_quay", "marsh_gate", "pike", "ring"]:
		for d: Dictionary in GameData.battle(id).enemies:
			T.ok(not d.species in ["wick", "gull"], id)


func test_a_move_that_hits_everyone_throws_them_back_together():
	var b := await _open("pike", [Creature.create("gull", 12)])
	b.rules.effort = 5
	var foes := [_h.stage.fighters.e0, _h.stage.fighters.e1]
	var seen := {"together": false, "times": [0, 0], "away": [false, false]}
	var sample := func():
		var now := foes.map(func(f): return f.position.distance_to(f.home) > 0.05)
		seen.together = seen.together or now == [true, true]
		for i in 2:
			seen.times[i] += int(now[i] and not seen.away[i])
		seen.away = now
	T.tree().physics_frame.connect(sample)
	await b._show(b.rules.act("p1", "squall", "all"))
	T.tree().physics_frame.disconnect(sample)
	T.ok(seen.together, "both at once")
	T.eq(seen.times, [1, 1], "and only once each")
	T.eq(b._caught, [])
	await _done(b)


## The name is on the left of the bar and the number on the right.
func test_no_name_runs_into_the_number_beside_it():
	var b := await _open("pike", [Creature.create("gull", 12)])
	for u: BattleRules.Unit in [b.rules.units.p1, b.rules.units.e0]:
		for id: String in GameData._table("species"):
			u.c = Creature.create(id, 28)
			u.hp = u.c.max_hp()
			u.top = u.hp
			var p: BattleHud.Plate = b.hud._plate(u)
			b.hud._show_plate(u.id, p, b.rules.now().units[u.id])
			var number: Label = p.level if u.foe else p.hp
			var name_ends := p.who.position.x + p.who.get_minimum_size().x
			var number_starts := number.position.x + number.size.x - number.get_minimum_size().x
			T.ok(name_ends + 3 <= number_starts, "%s %s: %d to %d" % [u.id, id, name_ends, number_starts])
			T.ok(number.position.x + number.size.x <= p.bar.position.x + p.bar.size.x + 0.5, id)
			p.free()
	await _done(b)


func test_health_never_covers_a_face_or_a_partner():
	for mate in ["gull", "tinclaw", "haarmoth", "roseshore", "maplebur"]:
		var b := await _open("pike", [Creature.create(mate, 12)])
		for i in 3:
			await T.tree().process_frame
		var rook := _h.stage.face_of("rook")
		T.ok(rook.has_area() and Rect2(0, 0, 640, 360).encloses(rook), "Rook's face is on screen: %s" % rook)
		var plates: Dictionary = b.hud._plates
		for id: String in plates:
			if not plates[id].visible:
				continue
			T.ok(not b.hud.plate_rect(id).intersects(rook), "%s %s clears Rook" % [mate, id])
			T.ok(Rect2(0, 0, 640, 360).encloses(b.hud.plate_rect(id)), "%s %s is on screen" % [mate, id])
			for other: String in plates:
				if other != id and plates[other].visible:
					T.ok(not b.hud.plate_rect(id).intersects(b.hud.plate_rect(other)), "%s: %s clears %s" % [mate, id, other])
		await _done(b)


func test_strong_and_weak_hits_read_differently():
	var b := await _open("lad_quay")
	b.text_time = 1.0
	var size := {}
	var burst := {}
	for mult in [0.5, 1.0, 2.0]:
		b.hud.pop_damage("e0", 9, mult)
		size[mult] = (b.hud.get_children().back() as Label).get_theme_font_size("font_size")
		b.hud.pop_damage("e0", 9, mult, "Word")
		b.hud.pop("e0", "Guard down")
		var verdict: Label = b.hud._verdicts.e0
		T.ok(b.hud._words.e0.position.y >= verdict.position.y + 14, "the next word goes under it")
		_h.stage._fx.verdict(_h.stage.fighters.e0, mult)
		var shown := _h.stage._fx.get_children().filter(func(c): return c is Sprite3D).map(func(c): return (c.material_override as ShaderMaterial).get_shader_parameter("f0").resource_path.get_file())
		burst[mult] = [shown.any(func(f): return f.begins_with("glance")), shown.any(func(f): return f.begins_with("strong"))]
		for i in 40:
			await T.tree().physics_frame
	T.ok(size[0.5] < size[1.0] and size[1.0] < size[2.0], str(size))
	T.eq(burst, {0.5: [true, false], 1.0: [false, false], 2.0: [false, true]})
	var clips := ["impact", "impact_strong", "impact_weak"].map(func(c): return BattleFoley.CLIPS[c].resource_path)
	T.ok(clips[0] != clips[1] and clips[1] != clips[2] and clips[0] != clips[2])
	await _done(b)


func test_whoever_decides_steps_forward_and_the_camera_leans_in():
	var b := await _open("pike", [Creature.create("gull", 12)])
	var cam := _h.get_node("CameraRig/Camera") as Camera3D
	var bodies := {"rook": _h.rook, "p0": _h.stage.fighters.p0, "p1": _h.stage.fighters.p1}
	b.hud._turn_to("end")
	for i in 30:
		await T.tree().physics_frame
	var still := bodies.values().map(func(n): return n.global_position.x)
	T.ok(is_equal_approx(cam.fov, CameraRig.BATTLE_FOV) and is_zero_approx(cam.h_offset), "End turn shows everybody")
	for i in 3:
		var who: String = bodies.keys()[i]
		b.hud._turn_to(who)
		for j in 30:
			await T.tree().physics_frame
		for j in 3:
			T.ok(is_equal_approx(bodies.values()[j].global_position.x - still[j], BattleStage.STEP if i == j else 0.0), "%s steps forward alone" % who)
		T.ok(cam.fov < CameraRig.BATTLE_FOV - 1.0 and cam.h_offset < 0.0, who)
		for foe in ["e0", "e1"]:
			T.ok(Rect2(0, 0, 640, 360).encloses(b.hud.plate_rect(foe)), "%s: %s's plan stays on screen" % [who, foe])
	b.hud._enter(true)
	for i in 30:
		await T.tree().physics_frame
	T.ok(is_equal_approx(cam.fov, CameraRig.BATTLE_FOV), "it stands back to aim")
	await _done(b)


func test_one_arrow_marks_whose_turn_it_is_then_who_they_aim_at():
	var b := await _open("lad_quay")
	var hud := b.hud
	var tip := func(): return hud._pointer.position + Vector2(7, hud._pointer.size.y + 2)
	T.ok(hud._pointer.visible)
	hud._pointer.hide()
	hud._place_arrow()
	hud._pointer.position = Vector2.ZERO
	hud._draw_menu()
	T.ok(absf(tip.call().x - b.stage.over("rook").x) < 3, "there from its first frame")
	await _until(func(): return absf(tip.call().x - b.stage.over("rook").x) < 3, 120)
	await _press("move_right")
	await _until(func(): return tip.call().distance_to(hud._over_head("p0")) < 4, 120)
	T.ok(hud._over_head("p0").y <= hud._plates.p0.position.y + hud._plates.p0.who.position.y, "clear of the name")
	await _press("confirm")
	await _until(func(): return absf(tip.call().x - hud._plates.e0.position.x) < 3, 120)
	T.ok(hud._pointer.visible, "even with one enemy")
	await _press("cancel")
	Game.options.turn_arrow = false
	hud._draw_menu()
	T.ok(not hud._pointer.visible)
	Game.options.turn_arrow = true
	await _press("move_right")
	T.ok(not hud._pointer.visible, "nobody to point at for End turn")
	await _done(b)


func test_the_experience_bar_shows_in_fights_unless_turned_off():
	for on in [true, false]:
		Game.options.exp_bar = on
		var b := await _open("lad_quay")
		var p: BattleHud.Plate = b.hud._plates.p0
		var wick: Creature = Game.state.party[0]
		T.eq(p.growth.visible, on)
		T.ok(b.hud._plates.e0.growth == null, "only friends have one")
		var before := [[wick.level, wick.progress()]]
		wick.gain_xp(13 * 13 * 13 - wick.xp + 100)
		b.hud.text_time = 1.0
		b.hud.grow(Game.state.party, before)
		T.ok(p.growth.visible, "a win always shows it")
		T.ok(p.level.position.y > p.growth.position.y, "the level moves down for it")
		await _until(func(): return p.level.text == "Lv 13", 240)
		T.eq(p.state.text, "Level up!")
		await _until(func(): return absf(p.growth.fill.size.x - p.growth.size.x * wick.progress()) < 0.1, 240)
		b.hud.text_time = 0.0
		await _done(b)
	Game.options.exp_bar = true


func test_field_guide_only_records_what_played():
	var b := await _open("pike", [Creature.create("gull", 10)])
	var entries: Dictionary = Game.state.guide.observations
	T.ok(entries.has("tinclaw") and entries.has("bellfry"))
	b.hud.show_choice("p0", "lunge", "e1")
	T.ok(not entries.has("wick"))
	T.ok(b.choose("rook", "read", "e1"))
	await _until(func(): return b.pending())
	T.ok(entries.tinclaw.studied and not entries.bellfry.studied)
	T.ok(b.choose("p0", "lunge", "e1"))
	await _until(func(): return b.pending())
	T.eq(entries.wick.moves, ["lunge"])
	b.rules.units.e0.plans = [{"move": "climb", "place": 0, "stopped": "broken"}]
	b.rules.units.e1.plans = [{"move": "shell_up", "place": 0, "stopped": ""}]
	b.end_turn()
	await _until(func(): return b.rules.round_no == 2 and b.pending())
	T.eq(entries.bellfry.moves, [])
	T.eq(entries.tinclaw.moves, ["shell_up"])
	await _done(b)


func test_rounds_play_faster_but_choosing_never_does():
	var old := Game.options
	Game.options = Options.new()
	Game.options.battle_speed = "fast"
	var b := await _open("pike", [Creature.create("gull", 10)])
	await T.tree().process_frame
	T.eq(Engine.time_scale, 1.0, "choosing runs at normal speed")
	var seen := {}
	_h.stage.pose_reached.connect(func(_pose): seen[Engine.time_scale] = true)
	T.ok(b.choose("p0", "lunge", "e1"))
	await _until(func(): return not b.pending())
	await _until(func(): return seen.has(1.5) or b.pending())
	T.ok(seen.has(1.5), "Fast plays the round at 1.5")
	Input.action_press("run")
	await T.tree().process_frame
	await T.tree().process_frame
	T.eq(Engine.time_scale, 3.0 if not b.pending() else 1.0, "holding Run")
	Game.options.hold_speed = false
	await T.tree().process_frame
	T.eq(Engine.time_scale, 1.5 if not b.pending() else 1.0, "Run does nothing once turned off")
	Input.action_release("run")
	await _until(func(): return b.pending())
	await T.tree().process_frame
	T.eq(Engine.time_scale, 1.0)
	b.autoplay = "lose"
	b.end_turn()
	await _until(func(): return _result[0] != "")
	T.eq(Engine.time_scale, 1.0, "back to normal once the fight is over")
	Game.options = old
	await _done(b)


func test_the_panel_has_room_in_tv_mode():
	Game.options.tv_mode = true
	for id in ["lad_quay", "pike", "ring"]:
		var b := await _open(id, [Creature.create("gull", 12)])
		var hud := b.hud
		T.ok(hud._rows[0].label.get_theme_font_size("font_size") > 15, "the moves are larger")
		var last := 0.0
		for tab in hud._tabs:
			if tab.text != "":
				last = tab.position.x + tab.get_minimum_size().x
		T.ok(last < hud._effort_word.position.x, "%s: names stop short of Effort" % id)
		for foe in b.rules.foes():
			for extra in [PackedStringArray(), PackedStringArray(["Knocks it out."])]:
				foe.known = true
				hud._show_result({"who": foe.id, "damage": 19, "mult": 1.0, "combo": "", "guard": 0, "extra": extra})
				for l: Label in hud._result.find_children("*", "Label", true, false):
					if l.is_visible_in_tree() and l.text != "":
						var end := l.position.y + l.get_minimum_size().y
						T.ok(end <= 336, "%s: %s ends at %d" % [id, l.text, end])
		T.ok(hud._keys.get_combined_minimum_size().x <= hud.KEYS, "the prompts fit")
		await _done(b)
	Game.options.tv_mode = false
