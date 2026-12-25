extends RefCounted

const Rig := preload("res://tests/integration/test_paper_trail.gd")
const MP := preload("res://core/missing_progress.gd")
const Pages := preload("res://case/case_pages.gd")
const Slots := preload("res://core/save_slots.gd")
const END := Rig.ROAD + ["chapter_two_done", "home_next", "paper_evening", "placed_call", "paper_road"]


func _lead(id: String, phrase: String) -> bool:
	for note in Pages.places(Game.state):
		if note.id == id and phrase in note.text:
			return true
	return false


func _grace_note() -> String:
	for note in Pages.people(Game.state):
		if note.id == "grace":
			return note.text
	return ""


func _after_fade(rig: Rig) -> Harbour:
	for i in 300:
		if not rig.tree.root.has_node("MapPassage"):
			break
		await rig.tree.process_frame
	return rig.tree.current_scene as Harbour


func test_missing_gate_to_feed_and_back():
	var rig := Rig.new()
	rig._start(END + ["walked_kit", "mum_visit", "early_feed", "grace_pending"])
	var room := await rig._enter("cannery")
	T.ok(_lead("cottage", "Wick"))
	room.play_scene("wick_idle")
	await rig._play(room, ["wait"])
	T.ok(not Game.state.has_flag(MP.STARTED))
	room.play_scene("wick_idle")
	await rig._play(room, [])
	room = await _after_fade(rig)
	T.eq(room.map_id, "cottage")
	await rig._play(room, [])
	T.ok(_lead("kit_home", "pups"))
	T.eq(ChapterTwo.time_of_day(Game.state), "night")
	T.ok(Game.continue_game())
	T.eq(Slots.describe(Game.save_path).part, "Chapter 3")
	room = await rig._enter("cottage")
	T.ok(not room.dialogue.is_open())
	room = await rig._enter("kit_home")
	T.ok(rig._reach(room, "kit_pups"))
	room.play_scene("kit_pups")
	await rig._play(room, ["loud"])
	T.eq(MP.step(Game.state), "letter")
	T.ok(Game.continue_game())
	room = await rig._enter("cottage")
	await rig._play(room, ["fold"])
	T.ok(Game.state.has_flag("missing_folded"))
	T.ok(Game.state.has_flag(MP.GRACE_RANG))
	T.ok("another call" in _grace_note())
	T.eq(MP.grace_route(Game.state), "pending")
	T.ok(_lead("kennels", "Meet Kit"))
	room = await rig._enter("kennels")
	T.ok(rig._reach(room, "paper_kit"))
	room.play_scene("paper_kit")
	await rig._play(room, [])
	T.eq(MP.step(Game.state), "practice")
	T.ok(Game.continue_game())
	room = await rig._enter("kennels")
	T.ok(not rig._reach(room, "paper_kit"))
	T.ok(_lead("kennels", "ferry office"))
	rig._done()


func test_missing_cottage_routes():
	for flags in [["first_order", "grace_called", "spoke_grace"], ["first_order"], ["linen_space", "spoke_grace"], []]:
		var rig := Rig.new()
		rig._start(END + flags)
		var room := await rig._enter("cottage")
		room.play_scene("paper_phone")
		await rig._play(room, [])
		room = await _after_fade(rig)
		await rig._play(room, ["pay"] if flags.size() == 1 else [])
		T.eq(MP.step(Game.state), "office", str(flags))
		T.eq(Game.state.has_flag(MP.FETCHING), flags.has("grace_called"))
		T.eq(Game.state.has_flag(MP.GRACE_RANG), flags.has("linen_space"))
		T.eq(ChapterTwo.time_of_day(Game.state), "day")
		room = await rig._enter("kennels")
		room.play_scene("kennel_books")
		await rig._play(room, [])
		T.eq(MP.step(Game.state), "practice")
		rig._done()


func test_missing_practice_both_orders():
	for bill_first in [false, true]:
		var rig := Rig.new()
		var history := ["grace_called", MP.FETCHING] if bill_first else ["grace_pending", MP.GRACE_RANG]
		rig._start(END + history + [MP.STARTED, MP.LETTER_READ, MP.OFFICE_DONE])
		var room := await rig._enter("harbour")
		Game.state.map_pin = "cottage"
		T.ok(rig._use(room, "west_sign"))
		room = await rig._through_door()
		T.eq(room.map_id, "west_road")
		await rig._play(room, [])
		T.eq(room.find_npc("missing_grace").visible, bill_first)
		T.ok(rig._reach(room, "west_quay"))
		T.ok(rig._use(room, "practice_door"))
		room = await rig._through_door()
		T.eq(room.map_id, "practice")
		T.ok(not room.wick.visible)
		T.ok(rig._use(room, "missing_desk"))
		await rig._play(room, ["bill_check", "pause"] if bill_first else ["collar_check", "pause"])
		T.eq(Game.state.has_flag(MP.BILL_DATED), bill_first)
		T.eq(Game.state.has_flag(MP.COLLAR_CHECKED), not bill_first)
		T.ok(Game.continue_game())
		T.ok(_lead("practice", "collar" if bill_first else "906"))
		T.ok(rig._use(room, "practice_out"))
		room = await rig._through_door()
		T.eq(room.map_id, "west_road")
		T.ok(not room.dialogue.is_open())
		room = await rig._enter("practice")
		if bill_first:
			T.ok(rig._use(room, "missing_phone"))
			await rig._play(room, [])
			T.ok(Game.state.has_flag(MP.TRANSFERS_REQUESTED))
		T.ok(rig._use(room, "missing_desk"))
		await rig._play(room, [])
		if not bill_first:
			T.ok(_lead("practice", "phone"))
			T.ok(rig._use(room, "missing_phone"))
			await rig._play(room, [])
		T.ok(MP.can_depart(Game.state))
		T.ok(Game.state.has_flag("missing_visit_asked"))
		T.ok(rig._use(room, "practice_out"))
		room = await rig._through_door()
		await rig._play(room, [])
		T.eq(MP.step(Game.state), "cupboard")
		T.ok(_lead("kennels", "coat"))
		T.ok(("showed Grace" if bill_first else "ring back") in _grace_note())
		room = await rig._enter("kennels")
		T.ok(rig._use(room, "paper_kit"))
		await rig._play(room, ["light", "sale", "quiet_chair"] if bill_first else ["snip", "right", "room"])
		T.eq(MP.hem_method(Game.state), "light" if bill_first else "snip")
		T.eq(MP.step(Game.state), "trust")
		T.ok(Game.continue_game())
		T.ok(Game.state.has_flag("missing_address"))
		T.eq(Game.state.has_flag("missing_feed_collected"), bill_first)
		T.eq(Game.state.map_pin, "cottage")
		T.ok(_lead("kennels", "Barney"))
		rig._done()


const ADDRESS := END + [MP.STARTED, MP.LETTER_READ, MP.OFFICE_DONE, MP.COLLAR_CHECKED,
	MP.BILL_DATED, MP.TRANSFERS_REQUESTED, MP.PRACTICE_DONE, MP.HEM_OPEN, MP.IDENTIFIED, "missing_address"]


func test_missing_trust_and_visit():
	for flags in [[MP.KIT_PRIVATE_NOTE, MP.GRACE_CALLED], [MP.KIT_LIMIT_KEPT, MP.GRACE_RANG], []]:
		var rig := Rig.new()
		rig._start(ADDRESS + flags)
		Game.state.map_pin = "cottage"
		var room := await rig._enter("kennels")
		T.ok(rig._use(room, "paper_kit"))
		# Kit doesn't need asking again if Rook has already kept a secret.
		var plan := ["pause"] if flags.has(MP.KIT_PRIVATE_NOTE) else ["space", "pause"] if flags.has(MP.KIT_LIMIT_KEPT) else ["privacy", "pause"]
		await rig._play(room, plan)
		T.eq(MP.step(Game.state), "visit")
		T.eq(Game.state.has_flag(MP.PRIVATE_ACCOUNT), flags.has(MP.KIT_LIMIT_KEPT))
		T.eq(Game.state.has_flag(MP.KIT_PRIVATE_NOTE), flags.has(MP.KIT_PRIVATE_NOTE))
		T.ok(Game.continue_game())
		T.ok(rig._use(room, "kennel_books"))
		await rig._play(room, [])
		room = await _after_fade(rig)
		T.eq(room.map_id, "barney_home")
		await rig._play(room, ["rug"] if flags.is_empty() else ["stay"])
		T.eq(MP.step(Game.state), "fridge")
		T.eq(room.find_npc("missing_dog").pose, "rest")
		var bed := room.find_npc("missing_dog").position
		var dog := room.find_npc("missing_dog")
		dog.face_toward(bed + Vector3.LEFT)
		T.ok(not dog._sprite.flip_h)
		T.ok(rig._use(room, "missing_gate"))
		await rig._play(room, [])
		T.eq(MP.step(Game.state), "fridge")
		T.ok(Game.continue_game())
		room = await rig._enter(Game.state.map)
		T.ok(not room.dialogue.is_open())
		T.eq(room.find_npc("missing_dog").pose, "rest")
		T.ok(room.find_npc("missing_dog").position.distance_to(bed) < 0.05)
		T.ok(rig._use(room, "missing_fridge"))
		await rig._play(room, [])
		T.eq(MP.step(Game.state), "leave")
		T.ok(rig._use(room, "missing_gate"))
		await rig._play(room, [])
		room = await _after_fade(rig)
		T.eq(room.map_id, "kennels")
		await rig._play(room, [])
		T.ok(Game.continue_game())
		T.eq(MP.step(Game.state), "grace")
		T.ok(Game.state.has_flag("missing_returned"))
		T.eq(Game.state.map_pin, "cottage")
		rig._done()


const RETURNED := ADDRESS + [MP.TRUST_DONE, MP.RUG_DONE, MP.HOMES, MP.VISIT_DONE, "missing_returned"]


func _next_options(room: Harbour) -> Array:
	for i in 100:
		if not room.dialogue.is_open():
			break
		if room.dialogue.choice_pending():
			return room.dialogue._choice_options.map(func(option): return option.label)
		room.dialogue.advance()
	return []


func test_missing_search_routes():
	for history in [[MP.SPOKE_GRACE, MP.GRACE_CALLED, "shared_lunch", "stayed_at_star"], [MP.SPOKE_GRACE, MP.GRACE_RANG, "marsh_star"], []]:
		var rig := Rig.new()
		rig._start(RETURNED + history)
		Game.state.map_pin = "cottage"
		var room := await rig._enter("kennels")
		T.eq(Harbour.ChapterThree.scene_for("kennels", "wick_idle"), "missing_grace_hint")
		T.ok(rig._use(room, "missing_guide"))
		var questions := _next_options(room)
		T.eq(questions.has("missing_wore"), history.has(MP.SPOKE_GRACE))
		room.dialogue.choose(1 if history.has(MP.GRACE_CALLED) else 0)
		await rig._play(room, [])
		T.eq(Harbour.ChapterThree.scene_for("kennels", "paper_kit"), "missing_kit_records")
		T.eq(Harbour.ChapterThree.scene_for("kennels", "kennel_books"), "missing_picture")
		T.eq(MP.step(Game.state), "records")
		T.ok(_lead("records", "Sam"))
		room = await rig._enter("records")
		T.ok(rig._use(room, "paper_sam" if history.is_empty() else "missing_guide"))
		await rig._play(room, [])
		T.eq(MP.step(Game.state), "gauge")
		T.ok(_lead("marsh", "gauge"))
		T.eq(Harbour.ChapterThree.scene_for("kennels", "paper_kit"), "missing_kit_gauge")
		room = await rig._enter("marsh")
		T.ok(rig._use(room, "missing_guide" if history.is_empty() else "tide_staff"))
		T.eq(_next_options(room), ["missing_align", "missing_wrong_star"])
		room.dialogue.choose(1)
		T.eq(_next_options(room).size(), 2)
		T.ok(not Game.state.has_flag(MP.ALIGNED))
		room.dialogue.choose(0)
		T.eq(_next_options(room).size(), 3)
		room.dialogue.choose(2)
		T.eq(_next_options(room), ["missing_steps", "missing_gauge"])
		T.eq(MP.traces_left(SaveSystem.load_state(Game.save_path)), ["steps", "gauge"])
		T.ok(Game.continue_game())
		Game.busy = false
		room = await rig._enter("marsh")
		T.ok(rig._use(room, "tide_staff"))
		T.eq(_next_options(room), ["missing_steps", "missing_gauge"])
		room.dialogue.choose(1)
		T.eq(_next_options(room), ["missing_steps"])
		room.dialogue.choose(0)
		T.eq(_next_options(room), ["missing_across", "missing_short"])
		room.dialogue.choose(1)
		T.eq(_next_options(room).size(), 2)
		T.ok(not Game.state.has_flag(MP.ACROSS))
		room.dialogue.choose(0)
		for wrong in [0, 2]:
			T.eq(_next_options(room), ["missing_none", "missing_solve", "missing_intent"])
			room.dialogue.choose(wrong)
			T.ok(not Game.state.has_flag(MP.SOLVED))
		await rig._play(room, ["solve"])
		T.ok(Game.continue_game())
		T.eq(MP.step(Game.state), "homeward")
		T.eq(Game.state.map_pin, "cottage")
		T.ok(_lead("marsh", "search orders"))
		T.ok(rig._use(room, "tide_staff"))
		T.eq(_next_options(room), [])
		rig._done()


const HOMEWARD := RETURNED + [MP.STITCHES, MP.POSTER, MP.ALIGNED, "missing_trace_steps",
	"missing_trace_gauge", "missing_trace_mill", MP.ACROSS, MP.SOLVED]


func test_missing_go_home_without_spar():
	for history in [[], ["walked_kit"], ["walked_kit", "mum_visit"]]:
		var rig := Rig.new()
		rig._start(HOMEWARD + history)
		Game.state.map_pin = "records"
		var room := await rig._enter("marsh")
		T.ok(_lead("cottage", "copied map"))
		T.ok(rig._use(room, "spar_moss"))
		await rig._play(room, ["pause"])
		T.ok(not Game.state.has_flag("sparred_cairnram"))
		room = await rig._enter("cottage", Vector3(0, 0, 2.4), Vector2.UP)
		T.eq(_next_options(room), ["missing_alarm", "missing_bowl"])
		await rig._play(room, ["alarm"] if history.is_empty() else ["bowl"])
		T.eq(MP.step(Game.state), "done")
		T.eq(Slots.describe(Game.save_path).part, "Chapter 3 finished")
		T.ok(Game.continue_game())
		T.eq(Game.state.map_pin, "records")
		T.eq(Game.state.has_flag("missing_offered_wick_stay"), history.is_empty())
		T.eq(Game.state.has_flag("missing_invited_wick"), not history.is_empty())
		T.ok(_lead("barney_home", "Three marked full"))
		T.ok(_lead("ferry_office", "van driver"))
		T.ok(not Game.state.log.any(func(line): return line.text == "Check your pocket."))
		room = await rig._enter("cottage")
		T.ok(not room.dialogue.is_open())
		room = await rig._enter("marsh")
		T.ok(rig._reach(room, "spar_moss"))
		T.ok(_lead("marsh", "search orders"))
		rig._done()


func test_missing_moss_stop_loss_win_and_invite():
	var rig := Rig.new()
	rig._start(HOMEWARD)
	var room := await rig._enter("marsh")
	room.battle.text_time = 0.0
	T.ok(rig._use(room, "spar_moss"))
	T.eq(_next_options(room)[0], "missing_moss_meet")
	room.dialogue.choose(0)
	T.eq(_next_options(room)[0], "missing_moss_spar")
	room.dialogue.choose(0)
	for i in 1500:
		if room.battle.pending():
			break
		await rig.tree.process_frame
	T.ok(room.battle.leave())
	await rig._play(room, ["pause"])
	T.ok(room.find_npc("spar_moss").visible)
	T.ok(not Game.state.knows("cairnram"))
	T.eq(MP.step(Game.state), "homeward")
	for outcome in ["lose", "win"]:
		room.battle.autoplay = outcome
		T.ok(rig._use(room, "spar_moss"))
		T.eq(await rig._play(room, ["moss_spar", "pause"]), 1)
		T.eq(Game.state.has_flag("spar_moss_won"), outcome == "win")
		T.ok(not Game.state.knows("cairnram"))
		T.ok(room.find_npc("spar_moss").visible)
		T.eq(Game.state.party[0].hp, Game.state.party[0].max_hp())
		T.ok(Game.continue_game())
	Game.state.party.append(Creature.create("tinclaw", 12))
	Game.state.party.append(Creature.create("haarmoth", 12))
	T.ok(rig._use(room, "spar_moss"))
	T.eq(await rig._play(room, ["moss_join"]), 0)
	T.ok(not room.find_npc("spar_moss").visible)
	T.ok(room.pause_menu.is_open())
	room.pause_menu.close()
	T.ok(Game.continue_game())
	T.eq(Game.state.party.size(), 4)
	T.eq(Game.state.resting.size(), 1)
	T.eq(Game.state.resting[0].own_name(), "Moss")
	T.eq(Game.state.resting[0].level, 14)
	room = await rig._enter("marsh")
	T.ok(not rig._reach(room, "spar_moss"))
	room = await rig._enter("cottage")
	await rig._play(room, [])
	T.eq(MP.step(Game.state), "done")
	rig._done()


func test_missing_moss_invitation_after_ending():
	var rig := Rig.new()
	rig._start(HOMEWARD + [MP.DONE, "spar_moss_won", "saw_cairnram"])
	var room := await rig._enter("marsh")
	T.ok(rig._use(room, "spar_moss"))
	T.eq(_next_options(room), ["missing_moss_join", "missing_pause"])
	T.eq(await rig._play(room, ["moss_join"]), 0)
	T.ok(Game.continue_game())
	T.eq(Game.state.party.size(), 3)
	T.eq(Game.state.party[2].own_name(), "Moss")
	T.eq(Game.state.resting.size(), 0)
	T.eq(MP.step(Game.state), "done")
	var pages := Game.state.guide.pages(Game.state).filter(func(page): return page.id == "cairnram")
	T.eq(pages.size(), 1)
	T.ok(pages[0].friend)
	T.eq(pages[0].places, ["marsh"])
	rig._done()


## Keep one save from the Chapter 2 handoff through the return home.
## Strings use real exits. Arrays interact and play the resulting scene.
func test_missing_continuous_playthrough():
	var rig := Rig.new()
	rig._start(END + ["walked_kit", "mum_visit", "early_feed", "grace_pending",
			"spoke_grace", "shared_lunch", "kit_limit_kept", "stayed_at_star"])
	Game.state.case_file.add_clue("ada_note")
	var room := await rig._enter("cannery", Vector3(3, 0, 1))
	for action in [
		["wick_idle", "start"], "go_out", "kit_door", ["kit_pups", "loud"],
		"kit_out", "ada_door", "go_out", "kennel_drive", ["paper_kit"],
		"kennels_out", "west_sign", "practice_door",
		["missing_desk", "bill_check", "collar_check"], ["missing_phone"],
		"practice_out", "west_quay", "kennel_drive",
		["paper_kit", "light", "sale", "quiet_chair"], ["paper_kit", "space", "go"],
		["missing_fridge"], ["missing_gate"], ["missing_guide", "long"],
		"kennels_out", "town_road", ["paper_sam"], "records_out", "marsh_path",
		["tide_staff", "align", "mill", "gauge", "steps", "across", "solve"],
		["spar_moss", "moss_meet", "moss_spar", "moss_join"], "marsh_out", "ada_door",
	]:
		var label: String = action if action is String else action[0]
		if label == "spar_moss":
			room.battle.text_time = 0.0
			room.battle.autoplay = "win"
		if not rig._use(room, label):
			T.ok(false, "%s unavailable in %s during %s" % [label, room.map_id, MP.step(Game.state)])
			rig._done()
			return
		if action is String:
			room = await rig._through_door()
		else:
			var plan: Array = action.slice(1)
			await rig._play(room, plan)
			T.eq(plan, [], label)
			room = await _after_fade(rig)
		if room.dialogue.is_open():
			var arrival := room.dialogue._label
			var choices: Array = {
				"missing_letter": ["fold"],
				"missing_doorway": ["stay"],
				"missing_kitchen": ["bowl"],
			}.get(arrival, [])
			await rig._play(room, choices)
			T.eq(choices, [], arrival)
	T.eq(room.map_id, "cottage")
	T.ok(Game.continue_game())
	T.ok(Game.state.log.any(func(line): return line.text == "Check your pocket."))
	T.eq(MP.step(Game.state), "done")
	T.ok(Game.state.knows("cairnram"))
	rig._done()


func test_missing_barney_skips_mid_step_and_mid_crouch():
	var rig := Rig.new()
	rig._start(ADDRESS + [MP.TRUST_DONE])
	var room := await rig._enter("barney_home")
	var dog := room.find_npc("missing_dog")
	var rug := room.get_node("World/PaperScenery/BarneyRug") as MeshInstance3D
	for beat in 2:
		for i in 10:
			if room.dialogue.in_beat():
				break
			room.dialogue.advance()
		T.ok(room.dialogue.in_beat())
		var motion: Tween = room.place.get("motion")
		if beat == 0:
			for phase in ["stride", "passing", "reach"]:
				motion.custom_step(0.15)
				T.eq(dog.pose, phase)
				T.ok(dog._sprite.texture.resource_path.ends_with("pose_%s.png" % phase))
			T.ok(rug.scale.x < 1.0)
			room.dialogue.advance()
			T.eq(dog.pose, "")
			T.ok(is_equal_approx(rug.scale.x, 1.0))
		else:
			var end := dog.position
			motion.custom_step(0.82)
			T.eq(dog.pose, "lower")
			T.ok(dog._sprite.texture.resource_path.ends_with("pose_lower.png"))
			room.dialogue.advance()
			T.eq(dog.pose, "rest")
			T.eq(dog.position, end)
			T.ok(is_equal_approx(absf(rug.rotation.y), PI))
	await rig._play(room, ["stay"])
	rig._done()


func test_missing_height_marks_before_search():
	var rig := Rig.new()
	rig._start(END + [MP.STARTED, MP.MORNING_DONE])
	var room := await rig._enter("cottage", Vector3(0, 0, 2.4), Vector2.UP)
	var mark := room.get_node("World/PaperScenery/WickHeight") as Node3D
	T.ok(not mark.visible, "the cutaway keeps the cottage entrance clear")
	T.eq(_next_options(room), ["missing_open"])
	room.dialogue.choose(0)
	T.eq(_next_options(room), ["missing_marks", "missing_fold"])
	room.dialogue.choose(0)
	T.ok(mark.visible, "the height marks appear when Wick inspects them")
	T.ok(room.dialogue._cast[false].ends_with("wick_neutral.png"))
	for i in 8:
		if room.wick.pose == "sit":
			break
		room.dialogue.advance()
	T.eq(room.wick.pose, "sit")
	T.eq(room.wick.input_override, Vector2.ZERO)
	T.ok(room.wick.footing(room.wick.position).is_finite())
	await rig._play(room, [])
	T.ok(not mark.visible, "the door clears the view after the letter")
	T.ok(room.wick.input_override == null)
	T.ok(not Game.busy)
	rig._done()


func test_the_practice_phone_knows_the_treasurer_replied():
	var s := GameStateData.new()
	s.set_flag("missing_transfers")
	T.ok("No reply yet" in DlgRunner.preview(Game.story, s, "missing_phone"))
	s.set_flag("trust_signed")
	T.ok("No reply yet" not in DlgRunner.preview(Game.story, s, "missing_phone"))
