extends RefCounted
## Chapter 2, The Paper Trail, on its walkable maps: every route through the
## story, the whole chapter played map by map, Marsh Road's fights, the
## people and hotspots on each map, the doors between them, old saves from
## the one-room chapter, and the case file pointing the way.

const SAVE := "user://test_paper_trail.json"
const CasePages := preload("res://case/case_pages.gd")
## The first half's flags, as if the office scene had been played.
const OFFICE := ["chapter1_complete", "ded_payoff", "ring_won", "report_first", "fund_request", "paper_walkable"]
## Waiting at the counter, as if the morning had been played.
const AT_RECORDS := OFFICE + ["paper_walk_home", "paper_slept", "paper_morning", "records_next", "at_records", "counter_ready"]
## Kit gone ahead to the kennels.
const AT_KENNELS := AT_RECORDS + ["paper_records", "ward_lead", "dispatch_heard", "dispatch_copy", "kennel_lead", "kennels_next"]
## Every flag the road needs.
const ROAD := AT_KENNELS + ["paper_kennel", "book_open", "sale_recorded", "sheet_open", "marsh_lead"]
var tree := Engine.get_main_loop() as SceneTree
var previous := Game.state
var busy := Game.busy
var path := Game.save_path


func _start(flags: Array) -> void:
	Game.new_game()
	Game.save_path = SAVE
	Game.busy = false
	Game.state.party.append(Creature.create("gull", 12))
	for f in ["lad_gone", "service_done", "gull_befriended", "gate_open", "marsh_arrived", "homecoming", "ada_key",
			"quay_steps_searched", "pike_won", "intro_done"] + flags:
		Game.state.set_flag(f)


func _done() -> void:
	if tree.current_scene:
		tree.current_scene.free()
	for n in tree.root.get_children():
		if n is MapPassage:
			n.free()
	Game.save_path = path
	Game.state = previous
	Game.busy = busy
	for p in [SAVE, SAVE + ".prev", SAVE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _enter(id: String, at := Vector3.INF, toward := Vector2.DOWN) -> Harbour:
	T.eq(Game.travel(id, at, toward), OK)
	await tree.scene_changed
	await tree.physics_frame
	await tree.process_frame
	return tree.current_scene as Harbour


## Takes the planned choices in order as they come up, otherwise the first.
func _take(options: Array, plan: Array) -> int:
	for p in plan:
		for i in options.size():
			if options[i].label in ["trust_" + p, "paper_" + p, "missing_" + p, "fire_" + p, "hearing_" + p]:
				plan.erase(p)
				return i
	return 0


## Plays the open dialogue to its end. Returns how many fights started.
func _play(h: Harbour, plan: Array) -> int:
	var fights := 0
	var was_fighting := false
	for i in 6000:
		var box := h.dialogue
		if not box.is_open() and not box.waiting_for_battle():
			break
		if box.waiting_for_battle():
			if not was_fighting:
				fights += 1
			was_fighting = true
			await tree.process_frame
			continue
		was_fighting = false
		if box.choice_pending():
			box.choose(_take(box._choice_options, plan))
		else:
			box.advance()
		if i % 12 == 0:
			await tree.process_frame
	for i in 3:
		await tree.process_frame
	return fights


# --- The story on its own --------------------------------------------------


## Plays one scene with the dialogue runner. A fight ends the way `fight`
## says and the story carries on from where the game would send it.
func _run(s: GameStateData, label: String, plan: Array, shown: Array, fight := "") -> void:
	var r := DlgRunner.new(Game.story, s)
	T.ok(r.start(label), label)
	for i in 2400:
		var e := r.next()
		if e.t == "end":
			break
		if e.t == "line" or e.t == "narr":
			shown.append(e.text)
		elif e.t == "pose" and e.actor == "paper":
			shown.append("@" + e.pose)
		elif e.t == "battle":
			T.eq(e.id, "marsh_driver")
			T.ok(fight != "", "no fight planned")
			var keep := Game.state
			Game.state = s
			var next := Game.handle_battle_end(e.id, fight)
			Game.state = keep
			r = DlgRunner.new(Game.story, s)
			T.ok(r.start(next), next)
		elif e.t == "choice":
			r.choose(_take(e.options, plan))
	T.ok(not r.is_active(), label)


## Walks the chapter the way a player would: each step's scene where the
## map would play it, the optional stops in `extra` on the way.
func _walk(s: GameStateData, plan: Array, fight := "", extra := []) -> Array:
	var shown := []
	if not s.has_flag("fund_request"):
		_run(s, "paper_start", plan, shown)
	for i in 40:
		var step := ChapterTwo.step(s)
		if step.is_empty():
			break
		var label: String = step.scene
		if step.map == "records" and not s.has_flag("counter_ready"):
			s.set_flag("at_records")
		if label == "paper_vet_phone" and "watch" in extra:
			label = "paper_watch"
		if label == "paper_dial_vet":
			for stop in extra:
				if stop in ["kitchen_again", "stair"]:
					_run(s, "paper_" + stop, plan, shown)
		_run(s, label, plan, shown, fight)
	T.ok(s.has_flag("chapter_two_done"), "the chapter ends")
	T.eq(plan, [], "every planned choice came up")
	return shown


func _state(flags: Array) -> GameStateData:
	var s := GameStateData.new()
	s.party.append(Creature.create("wick", 14))
	for f in flags:
		s.set_flag(f)
	return s


func test_old_van_saves_catch_up_once():
	for excluded in ["", "reward_marsh_driver", "battle_won", "marsh_driver_won"]:
		var s := _state(ROAD + ["followed_van", "pen_open"])
		if excluded != "":
			s.set_flag(excluded)
		s.resting.append(Creature.create("gull", 14))
		s.party.append(Creature.create("breakwater", 14))
		var expected := 2744 + (552 if excluded == "" else 0)
		for reload in 2:
			s = GameStateData.from_dict(s.to_dict())
			T.eq(s.party[0].xp, expected)
			T.eq(s.resting[0].xp, expected)
			T.eq(s.party[1].xp, 2744)


func test_driver_reward_on_every_peaceful_path():
	for result in ["", "lost", "left"]:
		for way in ["papers", "follow"]:
			var s := _state(ROAD)
			var before: int = s.party[0].xp
			var plan := [way] if result == "" else ["challenge", "road_fight", way]
			_run(s, "paper_road", plan, [], result)
			T.ok(s.has_flag("pen_open") and s.has_flag("reward_marsh_driver"))
			T.eq(s.party[0].xp - before, 552)
			s = GameStateData.from_dict(s.to_dict())
			_run(s, "paper_" + way, [], [])
			T.eq(s.party[0].xp - before, 552, "reload cannot pay twice")


func test_every_route_reaches_the_end_and_the_puzzles_retry():
	for route in [[], ["asked_kit"], ["kit_confided"], ["kit_confided", "asked_kit", "kit_tomorrow"]]:
		for early in [true, false]:
			var s := _state(["chapter1_complete"] + route)
			var tried := {}
			var shown := []
			_run(s, "paper_start", ["slip", "ask_sh"], shown)
			T.ok(s.has_flag("paper_walk_home") and s.case_file.has_clue("access_note"))
			# The puzzles get one wrong answer each, then the right one.
			var prefer := ["door_wound", "shoulder", "wire", "supported", "matched", "marsh_plan", "papers"]
			if early:
				prefer.push_front("compare_sam")
			else:
				prefer.append_array(["still_holding", "stub", "exit_records"])
			for i in 40:
				var step := ChapterTwo.step(s)
				if step.is_empty():
					break
				if step.map == "records" and not s.has_flag("counter_ready"):
					s.set_flag("at_records")
				var r := DlgRunner.new(Game.story, s)
				T.ok(r.start(step.scene), step.scene)
				for j in 2400:
					var e := r.next()
					if e.t == "end":
						break
					if e.t == "choice":
						var choice := _take(e.options, prefer.duplicate())
						for bad in ["bed_error", "knew", "wrong_run"]:
							var index := _take(e.options, [bad])
							if e.options[index].label == "paper_" + bad and not tried.has(bad):
								tried[bad] = true
								choice = index
						r.choose(choice)
				if step.scene == "paper_hold" and not early:
					# Late: back to the window for the initials after Kit leaves.
					T.ok(s.has_flag("kennels_next") and not s.has_flag("sam_approved"))
					_run(s, "paper_return_records", [], [])
			T.eq(tried.size(), 3)
			T.ok(s.has_flag("chapter_two_done"), str(route))
			T.ok(s.has_flag("payment_first") and s.has_flag("denied_initials"))
			T.eq(s.has_flag("kit_private_note"), "kit_confided" in route)
			T.ok(s.has_flag("told_kit_books"), "Kit hears about 906 on every route")
			T.ok(s.has_flag("sam_approved") and s.case_file.has_clue("signed_payment"), "the initials are always there to compare")


func test_second_half_routes():
	# Private route: papers, the phone, Wick waits back, the hall stops, Grace rung, Kit's mum.
	var s := _state(ROAD + ["kit_private_note", "sit_with_kit", "told_kit_morning", "told_kit_books", "spoke_grace", "sam_approved"])
	var shown := _walk(s, ["papers", "wait_back", "help_corner", "kit_opens", "miss", "feed_offer", "view_collar", "ring_grace"],
			"", ["kitchen_again", "kitchen_again", "stair", "stair"])
	for flag in ["papers_shown", "tag_checked", "vet_called", "bed_confirmed", "pickup_cancelled", "admitted", "walk_offer",
			"buyback_card", "rescue_done", "split_read", "first_order", "help_agreed", "checked_kitchen", "sat_stair",
			"placed_call", "council_collection", "grace_called", "kit_home_next", "mum_visit", "works_next", "walked_kit",
			"paper_evening", "chapter_two_done", "reward_marsh_driver"]:
		T.ok(s.has_flag(flag), flag)
	for flag in ["road_fought", "followed_van", "grace_pending", "when_read"]:
		T.ok(not s.has_flag(flag), flag)
	for id in ["observation_transfer", "buyback_card", "ada_will", "council_pickup"]:
		T.ok(s.case_file.has_clue(id), id)
	T.ok("The two cups are side by side. Rook leaves them there." in shown)
	T.ok("Wick makes room on the step." in shown)
	T.ok("Sam approved Pike's payment. Did he make this call?" in shown)
	T.ok("I keep wondering who 906 was for." in shown)
	T.ok("@departure" in shown and "@ward_light" in shown)
	T.eq(shown.count("@checkpoint"), 4)

	# Kit's limit kept, the fight won, W42 watched, 906 told only now, Grace later.
	s = _state(ROAD + ["kit_partial", "kit_limit_kept", "spoke_grace"])
	shown = _walk(s, ["challenge", "road_fight", "wick_down", "his_corner", "rook_opens", "speech",
			"rota_offer", "ada_request", "defer_grace"], "won", ["watch"])
	for flag in ["road_fought", "marsh_driver_won", "battle_won", "wick_waited", "told_kit_books", "early_feed", "grace_pending"]:
		T.ok(s.has_flag(flag), flag)
	for flag in ["papers_shown", "walk_offer", "grace_called", "walked_kit", "vet_called", "works_next"]:
		T.ok(not s.has_flag(flag), flag)
	T.ok("When did you see it?" in shown and "You did leave the pier alone." in shown)
	T.ok("I know. I used to come upstairs and turn it off for you." in shown)
	T.ok("Long way?" in shown)

	# Lost on the road: Wick recovers and Rook follows the van.
	s = _state(ROAD)
	s.party[0].hp = 0
	shown = _walk(s, ["challenge", "road_fight", "follow", "space_offer"], "lost")
	T.ok(s.has_flag("battle_lost") and s.has_flag("followed_van") and not s.has_flag("papers_shown"))
	T.eq(s.party[0].hp, s.party[0].max_hp())
	T.ok(s.has_flag("linen_space") and not s.has_flag("grace_pending"))
	T.ok("I can hear that loose bit on the back." in shown and "@follow" in shown)
	T.ok("Before you sign, dispatch says he went yesterday. He's on today's sheet as well." in shown)

	# Withdrawn mid-fight, then the paperwork. Backing off before the fight.
	s = _state(ROAD)
	_walk(s, ["challenge", "road_fight", "papers"], "left")
	T.ok(s.has_flag("withdrew") and s.has_flag("papers_shown") and not s.has_flag("battle_lost"))
	s = _state(ROAD)
	_walk(s, ["challenge", "papers"])
	T.ok(s.has_flag("papers_shown") and not s.has_flag("road_fought"))


## Every clue and fight the story names exists, and every way out of a
## fight leads somewhere.
func test_story_clues_and_fights_lead_somewhere():
	for label in Game.story:
		for c in Game.story[label]:
			if c.op == "clue":
				T.ok(not GameData.clue(c.arg).is_empty(), "%s: clue %s" % [label, c.arg])
			elif c.op == "battle":
				var b := GameData.battle(c.arg)
				T.ok(b.has("enemies"), "%s: battle %s" % [label, c.arg])
				for way in ["on_win", "on_lose", "on_leave", "on_friend"]:
					if b.has(way):
						T.ok(Game.story.has(b[way]), "%s %s -> %s" % [c.arg, way, b[way]])
				if b.get("withdraw", false):
					T.ok(b.has("on_leave"), "%s can be called off, so it needs on_leave" % c.arg)
	for scene in ["paper_kit_busy", "paper_kit_counter", "paper_kit_home", "paper_sam_after", "paper_worker_after",
			"paper_driver_pen", "paper_dog_path", "paper_path_blocked", "paper_w42_look", "paper_mum_day", "paper_mum_after",
			"paper_books_after", "paper_washhouse", "paper_kettle", "paper_runs", "paper_notices", "paper_courtyard",
			"paper_loading", "paper_phone_idle", "paper_pups", "paper_phone_quiet", "paper_seal", "paper_stair",
			"paper_kitchen_again", "paper_return_records", "paper_watch", "paper_vet_phone", "paper_dial_vet", "paper_night",
			"paper_morning", "paper_queue", "paper_counter", "paper_records", "paper_kennel", "paper_road", "paper_pen",
			"paper_confirmed", "paper_cottage_return", "paper_will", "paper_mum_stop", "paper_shift_gate"]:
		T.ok(Game.story.has(scene), scene)


# --- On the maps -----------------------------------------------------------


## Where Rook stands to reach somebody or something: the nearest free spot
## in front of it that the game itself would pick.
func _reach(h: Harbour, label: String) -> bool:
	if label == "wick_idle":
		h.rook.global_position = h.wick.global_position + Vector3(0, 0, 0.8)
		h.rook.face_toward(h.wick.global_position)
		h.rook.facing_vec = Vector2.UP
		return h._interaction_target().get("label", "") == label
	# Wick answers before anything behind her. Send her out of the way.
	h.wick.global_position = h.rook.global_position + Vector3(0, -40, 0)
	var target: Node3D = null
	for n in h.npcs():
		if n.visible and n.dlg_label == label:
			target = n
	for t in h.triggers():
		if t.dlg_label == label and t.is_active(Game.state):
			target = t
	if not target:
		return false
	var at := target.global_position
	if target is Trigger:
		at.y -= (target as Trigger).size.y / 2.0
	for dist in [0.75, 0.95, 1.1, 0.55]:
		for dir in [Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]:
			var spot := h.rook.footing(at + dir * dist)
			if not spot.is_finite():
				continue
			h.rook.global_position = spot
			h.rook.face_toward(at)
			h.rook.facing_vec = Vector2(-dir.x, -dir.z)
			var found := h._interaction_target()
			if found.get("label", "") == label:
				return true
	return false


## The curtain falls, the next map opens and the curtain lifts again.
func _through_door() -> Harbour:
	await tree.scene_changed
	for i in 2000:
		if not tree.root.get_children().any(func(n): return n is MapPassage):
			break
		await tree.process_frame
	await tree.process_frame
	return tree.current_scene as Harbour


## Somebody or something on the map, reached and spoken to.
func _use(h: Harbour, label: String) -> bool:
	if not _reach(h, label):
		return false
	return h.interact()


func test_every_person_and_hotspot_can_be_reached():
	var stages := {
		"records": AT_RECORDS + ["wage_dispute"],
		"kennels": AT_KENNELS,
		"marsh_road": ROAD,
		"marsh_pen": ROAD + ["pen_open", "at_pen"],
		"feed_room": ROAD + ["pen_open", "at_pen", "feed_call"],
		"kit_home": ROAD + ["kit_home_next"],
	}
	for id in stages:
		_start(stages[id])
		var h := await _enter(id)
		await _play(h, [])
		T.eq(h.place.get_script().resource_path, "res://world/places/paper_place.gd", id)
		T.ok(h.has_meta("paper_time"), id)
		for n in h.npcs():
			if n.visible and n.dlg_label != "":
				T.ok(_reach(h, n.dlg_label), "%s: reach %s" % [id, n.dlg_label])
		for t in h.triggers():
			if t.kind == "examine" and t.is_active(Game.state):
				T.ok(_reach(h, t.dlg_label), "%s: reach %s" % [id, t.dlg_label])
		_done()


## On foot from where Rook comes in, every person and hotspot answers, and
## the new ways off Chapter 1's maps can be walked to.
func test_everything_can_be_walked_to():
	var Nav := preload("res://tests/harbour_nav.gd")
	var stages := {
		"records": AT_RECORDS + ["wage_dispute"],
		"kennels": AT_KENNELS,
		"marsh_road": ROAD + ["pen_open"],
		"marsh_pen": ROAD + ["pen_open", "at_pen"],
		"feed_room": ROAD + ["pen_open", "at_pen", "feed_call"],
		"kit_home": ROAD + ["kit_home_next"],
		"harbour": ROAD,
		"marsh": ROAD,
		"cottage": ROAD + ["home_next", "paper_cottage", "paper_will", "help_agreed"],
	}
	var wanted := {"harbour": ["town_road", "kennel_drive", "kit_door"], "marsh": ["marsh_road"], "cottage": ["paper_phone", "paper_kit"]}
	for id in stages:
		_start(stages[id])
		var h := await _enter(id)
		await _play(h, [])
		var nav = Nav.new(h, h.rook.global_position)
		var targets: Array = []
		for n in h.npcs():
			if n.visible and n.dlg_label != "" and (not wanted.has(id) or n.dlg_label in wanted[id]):
				targets.append(n)
		for t in h.triggers():
			if t.is_active(Game.state) and (not wanted.has(id) or t.dlg_label in wanted[id]):
				targets.append(t)
		if wanted.has(id):
			T.eq(targets.size(), wanted[id].size(), id)
		for target in targets:
			T.ok(not nav.spots_for(target).is_empty(), "%s: walk to %s" % [id, target.dlg_label])
		_done()


## Each Chapter 2 door lands on solid ground facing back into the map,
## and the way back leads to the door Rook came through.
func test_doors_between_the_maps():
	var pairs := [["town_road", "records_out"], ["kennel_drive", "kennels_out"], ["kit_door", "kit_out"],
			["marsh_road", "road_marsh"], ["pen_path", "pen_out"], ["feed_door", "feed_out"]]
	for pair in pairs:
		for label in pair:
			var door: Array = MapPassage.DOORS[label]
			_start(ROAD + ["pen_open"])
			var h := await _enter(door[0], door[1], door[2])
			if door[1].is_finite():
				T.ok(h.rook.global_position.distance_to(door[1]) < 0.1, "%s lands at %s: %s" % [label, door[1], h.rook.global_position])
			var back: String = pair[1] if label == pair[0] else pair[0]
			T.ok(_reach(h, back), "%s: the way back (%s) is there" % [label, back])
			T.ok(MapPassage.available(back), back)
			_done()
	# The footpath stays shut until the driver lets Rook by.
	_start(ROAD)
	T.ok(not MapPassage.available("pen_path"))
	_done()


## The chapter, played map by map from the ledger to the end card.
func test_the_whole_chapter_on_its_maps():
	_start(["chapter1_complete", "ded_payoff", "ring_won", "kit_confided", "asked_kit", "kit_tomorrow"])
	var h := await _enter("office", Vector3(0, 0, 0.35), Vector2.UP)
	T.ok(h.interact())
	await _play(h, ["open_paper"])
	await tree.process_frame
	T.ok(h.dialogue.is_open(), "the chapter opens at the desk")
	await _play(h, ["report", "writing", "compare"])
	T.ok(Game.state.has_flag("paper_walk_home") and Game.state.has_flag("paper_walkable"))
	T.eq(ChapterTwo.time_of_day(Game.state), "night")
	T.ok(h.chapter_two.harrow == null and not h.has_node("PaperCutAway"))
	# Drownbell, on the way out.
	h = await _enter("cannery")
	T.ok(_use(h, "ring_rest"))
	await _play(h, [])
	T.ok(Game.state.has_flag("seal_checked"))
	# Home for the night; the morning reloads the kitchen in daylight.
	h = await _enter("cottage")
	T.ok(h.dialogue.is_open(), "the night scene plays on the way in")
	await _play(h, [])
	T.ok(Game.state.has_flag("paper_slept"))
	h = await _through_door()
	T.eq(h.get_meta("paper_time", ""), "day")
	T.ok(h.find_npc("paper_kit").visible, "Kit is at the kitchen table")
	T.ok(h.dialogue.is_open(), "the morning scene plays")
	await _play(h, ["record", "listen_kit", "morning_books"])
	T.ok(Game.state.has_flag("records_next") and not h.find_npc("paper_kit").visible)
	# The quay by day: Kit's gone from it and the new ways are open.
	h = await _enter("harbour", Vector3(0, 0, 1))
	T.ok(not h.find_npc("kit").visible)
	var water := h.get_node("World/Water").material_override as ShaderMaterial
	T.eq(water.get_shader_parameter("day_water"), true)
	T.eq(water.get_shader_parameter("day_quay"), true)
	T.eq(water.get_shader_parameter("reflect_count"), 0)
	var post := h.get_node("Props/LampWest") as Sprite3D
	T.eq(post.material_override.get_shader_parameter("day_lamp"), true)
	T.ok(not post.get_node("Glass").visible)
	for label in ["town_road", "kennel_drive", "kit_door"]:
		T.ok(_reach(h, label), label)
	T.ok(_use(h, "town_road"))
	h = await _through_door()
	T.eq(h.map_id, "records")
	T.ok(h.dialogue.is_open(), "Kit and Rook arrive together")
	await _play(h, [])
	T.ok(Game.state.has_flag("counter_ready"))
	T.ok(h.find_npc("paper_kit").global_position.distance_to(Vector3(1.2, 0, -2.0)) < 0.1, "Kit waits at the counter")
	# The counter comes in three visits: Sam, Sam again while Kit's on hold, then Kit.
	T.ok(_use(h, "paper_sam"))
	await _play(h, ["lunch", "matched"])
	T.ok(Game.state.has_flag("dispatch_hold") and not Game.state.has_flag("cards"), "on hold")
	T.ok(not h.dialogue.is_open(), "Rook can walk about while Kit holds")
	T.ok(h.find_npc("paper_kit").global_position.distance_to(Vector3(3.7, 0, -2.0)) < 0.1, "Kit waits by the telephone")
	T.ok(_use(h, "paper_kit"))
	await _play(h, [])
	T.ok(not Game.state.has_flag("cards"), "Kit sends Rook back to Sam")
	T.ok(_use(h, "paper_sam"))
	await _play(h, ["ada_index", "compare_sam", "pike_entry", "send_question"])
	T.ok(Game.state.has_flag("cards") and Game.state.has_flag("sam_approved") and not Game.state.has_flag("dispatch_copy"), "after Sam")
	T.eq(h.chapter_two.scene_for("paper_sam"), "paper_sam_waiting", "Sam has nothing more until the call")
	T.ok(_use(h, "paper_kit"))
	await _play(h, ["pipe", "tickets"])
	for f in ["paper_records", "sam_approved", "written_query", "ticket_request", "kennels_next"]:
		T.ok(Game.state.has_flag(f), f)
	T.ok(not h.find_npc("paper_kit").visible and h.find_npc("paper_worker").visible)
	T.ok(SaveSystem.load_state(SAVE).has_flag("paper_records"), "the counter saved")
	T.ok(_use(h, "paper_worker"))
	await _play(h, [])
	# The kennels: the book with Kit, then a rest.
	h = await _enter("kennels")
	T.ok(_use(h, "paper_kit"))
	await _play(h, ["foreleg", "other_wire", "wire", "door_wound", "friday", "stay_kit", "knew", "supported", "wick_pause", "marsh_plan"])
	T.ok(Game.state.has_flag("marsh_lead") and Game.state.has_flag("sat_with_kit"))
	T.ok(not h.find_npc("paper_kit").visible)
	T.ok(_use(h, "kennel_washhouse"))
	await _play(h, [])
	for c in Game.state.party:
		c.hp = 1
	T.ok(_use(h, "kennel_kettle"))
	await _play(h, ["kettle_rest"])
	for c in Game.state.party:
		T.eq(c.hp, c.max_hp(), "the kettle rests everyone")
	# Marsh Road: the lay-by stops Rook, the papers clear the path.
	h = await _enter("marsh", Vector3(-2.0, 0, -5.6))
	T.ok(_use(h, "marsh_road"))
	h = await _through_door()
	T.eq(h.map_id, "marsh_road")
	T.ok(h.find_npc("paper_dog").visible and h.find_npc("paper_driver").visible and h.find_npc("paper_kit").visible)
	T.ok(not MapPassage.available("pen_path"))
	h.rook.global_position = Vector3(5.2, 0, 0.5)
	for i in 4:
		await tree.physics_frame
	T.ok(h.dialogue.is_open(), "the lay-by starts the scene")
	await _play(h, ["papers"])
	T.ok(Game.state.has_flag("pen_open") and Game.state.has_flag("reward_marsh_driver"))
	T.ok(not h.find_npc("paper_dog").visible and not h.find_npc("paper_kit").visible)
	T.ok(_use(h, "pen_path"))
	h = await _through_door()
	T.eq(h.map_id, "marsh_pen")
	T.ok(h.dialogue.is_open(), "W42 on the way in")
	await _play(h, [])
	T.ok(Game.state.has_flag("feed_call") and not h.find_npc("paper_kit").visible)
	# The feed room phone, then back out to W42.
	T.ok(_use(h, "feed_door"))
	h = await _through_door()
	T.eq(h.map_id, "feed_room")
	await _play(h, [])
	T.ok(Game.state.has_flag("vet_called"))
	T.ok(_use(h, "feed_out"))
	h = await _through_door()
	T.ok(h.dialogue.is_open(), "the transfer on the way back out")
	await _play(h, ["wait_back", "help_corner"])
	T.ok(Game.state.has_flag("home_next") and not h.find_npc("paper_w42").visible)
	T.ok(not h.has_node("PaperCutAway") and h.get_viewport().get_camera_3d() == h.rig.get_node("Camera"))
	# Home: the return, the will, the hall.
	h = await _enter("cottage")
	await _play(h, ["kit_opens", "speech", "space_offer"])
	T.ok(Game.state.has_flag("help_agreed") and h.find_npc("paper_kit").visible)
	T.ok(_use(h, "paper_kit"))
	await _play(h, [])
	T.ok(Game.state.has_flag("checked_kitchen"))
	T.ok(_use(h, "wick_idle"))
	await _play(h, [])
	T.ok(Game.state.has_flag("sat_stair"))
	var handset := h.get_node("World/PaperScenery/DeskReceiver") as Sprite3D
	T.ok(_use(h, "paper_phone"))
	for i in 6:
		if h.rook.pose == "phone":
			break
		h.dialogue.advance()
	T.eq(h.rook.pose, "phone")
	T.ok(not handset.visible, "in the hand, not on the cradle")
	await _play(h, ["view_collar"])
	T.ok(handset.visible and h.rook.pose != "phone", "the receiver returns to its cradle")
	T.ok(Game.state.has_flag("kit_home_next") and Game.state.has_flag("paper_evening"))
	T.ok(not h.find_npc("paper_kit").visible)
	# Kit's mum, then the staff gate and the end card.
	h = await _enter("harbour", Vector3(12.8, 4, -17.3))
	T.ok(_use(h, "kit_door"))
	h = await _through_door()
	T.eq(h.map_id, "kit_home")
	T.eq(h.get_meta("paper_time", ""), "evening")
	await _play(h, [])
	T.ok(Game.state.has_flag("mum_visit") and Game.state.has_flag("works_next"))
	h = await _enter("cannery")
	T.ok(h.dialogue.is_open())
	await _play(h, [])
	T.ok(Game.state.has_flag("chapter_two_done") and Game.state.has_flag("walked_kit"))
	T.ok(ChapterTwo.step(Game.state).is_empty())
	T.ok(not Game.busy)
	var saved := SaveSystem.load_state(SAVE)
	T.ok(saved.has_flag("chapter_two_done") and saved.map == "cannery")
	for id in ["access_note", "signed_payment", "friday_sale", "collection", "observation_transfer", "buyback_card",
			"ada_will", "council_pickup"]:
		T.ok(saved.case_file.has_clue(id), id)
	_done()


## The driver's fight on the real road: lost, called off and won.
func test_marsh_road_fight():
	for way in ["lose", "leave", "win"]:
		_start(ROAD)
		if way == "win":
			Game.state.party = [Creature.create("wick", 40), Creature.create("gull", 40)]
		else:
			for c in Game.state.party:
				c.hp = 1
		var before: int = Game.state.party[0].xp
		var h := await _enter("marsh_road", Vector3(3.5, 0, 0.5), Vector2.RIGHT)
		h.battle.autoplay = way
		h.battle.text_time = 0
		h.battle.battle_seed = 4
		T.ok(_use(h, "paper_driver"))
		var plan := ["challenge", "road_fight"] + (["follow"] if way == "lose" else (["papers"] if way == "leave" else []))
		T.eq(await _play(h, plan), 1, way)
		var s := Game.state
		T.ok(s.has_flag("pen_open"), way)
		T.eq(s.has_flag("marsh_driver_won"), way == "win", way)
		T.eq(s.has_flag("battle_lost"), way == "lose", way)
		T.eq(s.has_flag("withdrew"), way == "leave", way)
		if way == "win":
			T.ok(s.party[0].xp > before or s.party[0].level > 40, "the fight's experience counts")
		else:
			for c in s.party:
				T.eq(c.hp, c.max_hp(), "%s: everyone rests" % way)
		T.ok(not Game.busy and h.rook.is_physics_processing())
		T.ok(h.get_viewport().get_camera_3d() == h.rig.get_node("Camera"))
		var saved := SaveSystem.load_state(SAVE)
		T.ok(saved.has_flag("pen_open") and saved.map == "marsh_road")
		_done()


## The road's wildlife: each one is its own species, and one beaten rests.
func test_marsh_road_wildlife():
	_start(ROAD)
	Game.state.party = [Creature.create("wick", 40), Creature.create("gull", 40)]
	var h := await _enter("marsh_road", Vector3(-14.8, 0, 0), Vector2.RIGHT)
	for id in ["reedveil", "roseshore", "maplebur"]:
		var npc := h.find_npc("wild_" + id)
		T.ok(npc and npc.visible, id)
		T.eq(npc._species(), id)
		T.ok(HarbourLayout.ARENAS.has("wild_" + id), id)
		T.eq(h.action_for({"label": "wild_" + id, "actor": npc}), "Approach")
		T.eq(h.name_for({"label": "wild_" + id, "actor": npc}), "", "%s isn't in the Field Guide yet" % id)
		Game.state.set_flag("saw_" + id)
		T.eq(h.name_for({"label": "wild_" + id, "actor": npc}), GameData.species(id).name, "then it goes by its kind")
		Game.state.set_flag("saw_" + id, false)
	h.battle.autoplay = "win"
	h.battle.text_time = 0
	h.battle.battle_seed = 2
	T.ok(_use(h, "wild_maplebur"))
	T.eq(await _play(h, ["maplebur_fight"]), 1)
	T.ok(not h.find_npc("wild_maplebur").visible, "a beaten one rests until the next visit")
	_done()


## Who is where as the story moves on.
func test_people_come_and_go():
	var cases := [
		["harbour", "kit", ["chapter1_complete"], true],
		["harbour", "kit", ROAD, false],
		["harbour", "kit", ROAD + ["chapter_two_done"], false],
		["records", "paper_kit", AT_RECORDS, true],
		["records", "paper_kit", AT_KENNELS, false],
		["records", "paper_worker", AT_RECORDS, false],
		["kennels", "paper_kit", AT_KENNELS, true],
		["kennels", "paper_kit", ROAD, false],
		["marsh_road", "paper_dog", AT_KENNELS, false],
		["marsh_road", "paper_dog", ROAD, true],
		["marsh_road", "paper_dog", ROAD + ["pen_open"], false],
		["marsh_pen", "paper_kit", ROAD + ["pen_open", "at_pen", "feed_call"], false],
		["marsh_pen", "paper_w42", ROAD + ["pen_open", "at_pen", "feed_call"], true],
		["marsh_pen", "paper_w42", ROAD + ["pen_open", "at_pen", "home_next"], false],
		["feed_room", "paper_kit", ROAD + ["pen_open", "at_pen", "feed_call", "vet_called"], false],
		["kit_home", "paper_mum", ROAD, true],
		["kit_home", "paper_kit", ROAD, false],
		["cannery", "paper_kit", ROAD + ["works_next"], true],
		["cottage", "paper_kit", ROAD + ["home_next", "paper_cottage", "paper_will", "help_agreed"], true],
		["cottage", "paper_kit", ROAD + ["home_next", "works_next"], false],
	]
	for c in cases:
		_start(c[2])
		var h := await _enter(c[0])
		var npc := h.find_npc(c[1])
		T.ok(npc != null, "%s has %s" % [c[0], c[1]])
		if npc:
			T.eq(npc.visible, c[3], "%s %s with %s" % [c[0], c[1], c[2].back()])
		await _play(h, [])
		_done()
	# The van is only solid while it waits in the lay-by.
	_start(ROAD + ["pen_open"])
	var h := await _enter("marsh_road")
	var van := h.get_node("World/SolidVan")
	T.ok(van.find_children("*", "CollisionShape3D", true, false).all(func(c): return c.disabled))
	_done()


## Chapter 1's maps keep their own look outside the chapter.
func test_scenery_only_while_the_chapter_runs():
	_start(["chapter1_complete"])
	var h := await _enter("harbour")
	T.ok(not h.has_meta("paper_time"))
	T.ok(not h.has_node("Triggers/TownRoad") or not h.get_node("Triggers/TownRoad").is_active(Game.state))
	_done()
	_start(ROAD)
	h = await _enter("harbour")
	T.eq(h.get_meta("paper_time", ""), "day")
	_done()


## A save from the one-room chapter, made at the office ledger, opens
## where its checkpoint now happens and plays on from there.
func test_old_saves_open_where_their_checkpoint_now_is():
	var cases := {
		"paper_morning": ["cottage", "paper_morning"],
		"paper_records": ["records", ""],
		"paper_kennel": ["kennels", ""],
		"paper_road": ["marsh_road", "paper_road"],
		"paper_cottage": ["cottage", "paper_cottage_return"],
		"paper_will": ["cottage", "paper_will"],
		"chapter_two_done": ["cottage", ""],
	}
	for flag in cases:
		_start(OFFICE.slice(0, 5) + ["kit_tomorrow"])
		Game.state.set_flag("paper_walkable", false)
		var order := ["paper_morning", "paper_records", "paper_kennel", "paper_road", "paper_cottage", "paper_will", "chapter_two_done"]
		for f in order.slice(0, order.find(flag) + 1):
			Game.state.set_flag(f)
		if order.find(flag) >= order.find("paper_road"):
			Game.state.set_flag("marsh_lead")
		Game.state.map = "office"
		Game.state.position = Vector3(0, 0, 0.35)
		T.eq(SaveSystem.save(Game.state, SAVE), OK)
		T.ok(Game.continue_game(), flag)
		T.eq(Game.state.map, cases[flag][0], flag)
		T.ok(Game.state.has_flag("paper_walkable"), flag)
		T.ok(not Game.state.has_position(), flag)
		var h := await _enter(Game.state.map, Vector3.INF)
		if cases[flag][1] != "":
			T.ok(h.dialogue.is_open(), "%s plays on arrival" % flag)
		var next := ChapterTwo.step(Game.state)
		if flag == "chapter_two_done":
			T.ok(next.is_empty())
		else:
			T.ok(not next.is_empty(), flag)
		await _play(h, [])
		_done()
	# A save that never reached the morning walks home.
	var s := GameStateData.new()
	s.set_flag("fund_request")
	s.map = "office"
	T.ok(ChapterTwo.migrate(s))
	T.ok(s.has_flag("paper_walk_home") and s.map == "office")
	T.ok(not ChapterTwo.migrate(s), "only once")
	# Chapter 1 saves are left alone.
	s = GameStateData.new()
	s.set_flag("chapter1_complete")
	T.ok(not ChapterTwo.migrate(s))


## The case file always says where the chapter goes next.
func test_case_file_points_the_way():
	var s := _state(["chapter1_complete", "ring_won", "ded_payoff", "gate_open", "homecoming"])
	var keep := Game.state
	Game.state = s
	var office: Array = CasePages.places(s).filter(func(p): return p.id == "office")
	T.ok("ledger" in office[0].text)
	_run(s, "paper_start", [], [])
	for i in 30:
		var step := ChapterTwo.step(s)
		if step.is_empty():
			break
		var where: String = {"feed_room": "marsh_pen"}.get(step.map, step.map)
		var notes: Array = CasePages.places(s).filter(func(p): return p.id == where)
		T.eq(notes.size(), 1, step.scene)
		if notes.size() == 1:
			T.eq(notes[0].text, step.goal, step.scene)
		T.ok(not step.goal.contains("—") and not step.goal.contains("–"), step.goal)
		if step.map == "records" and not s.has_flag("counter_ready"):
			s.set_flag("at_records")
		_run(s, step.scene, ["matched", "door_wound", "wire", "supported", "marsh_plan", "papers"], [])
	T.ok(s.has_flag("chapter_two_done"))
	CasePages.people(s)
	Game.state = keep


func test_chapter_two_clues_fit_the_case_file():
	Game.new_game()
	Game.busy = false
	var ids := ["access_note", "signed_payment", "friday_sale", "collection", "observation_transfer",
			"buyback_card", "ada_will", "council_pickup"]
	for id in ids:
		T.ok(Game.state.case_file.add_clue(id), id)
	var u: CaseFileUI = load("res://case/case_file_ui.tscn").instantiate()
	tree.root.add_child(u)
	u.open()
	for i in u.clues().size():
		u.select(i)
		await tree.process_frame
		var info := GameData.clue(u.clues()[i])
		var rows := u._list.get_children().filter(func(r): return r.has_node("Cursor"))
		T.eq(rows.size(), 1, info.title)
		T.eq(rows[0].text, info.title)
		T.ok(rows[0].get_combined_minimum_size().x <= 272, info.title)
		T.ok(u._title.get_rect().end.x <= u._paper.size.x - 12, info.title)
		T.eq(u._body.get_visible_line_count(), u._body.get_line_count(), info.title)
		T.ok(u._body.get_rect().end.y <= u._source.position.y, info.title)
	u.free()
	Game.state = previous
	Game.busy = busy


func test_kettle_requires_entering_the_office():
	_start(AT_KENNELS)
	var room := await _enter("kennels")
	room.rook.position = Vector3(2.26,0,-3.4)
	room.rook.facing_vec = Vector2.RIGHT
	T.ok(room._interaction_target().get("label", "") != "kennel_kettle")
	room.rook.position = Vector3(3.6,0,-2.62)
	room.rook.facing_vec = Vector2.UP
	T.eq(room._interaction_target().get("label", ""), "kennel_kettle")
	_done()


## Things in the room keep up with the story.
func test_books_and_ledger_fit_the_day():
	var books := func(flags): return DlgRunner.preview(Game.story, _state(flags), "kennel_books")
	T.ok("Kit has left a pencil" not in books.call(["chapter1_complete", "paper_morning"]), "Kit hasn't opened them yet")
	T.ok("stacked by year" in books.call(["chapter1_complete", "paper_morning"]))
	T.ok("Kit has left a pencil" in books.call(["chapter1_complete", "paper_morning", "kennels_next", "marsh_lead"]))
	var ledger := DlgRunner.preview(Game.story, _state(["chapter1_complete", "fund_request", "chapter_two_done", "missing_practice_done"]), "office_done")
	T.ok("tomorrow" not in ledger and "copy of the entry" in ledger, ledger)
