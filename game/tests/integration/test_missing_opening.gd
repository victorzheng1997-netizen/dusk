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
	T.ok(not MP.grace_outside(Game.state))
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
		var history := ["grace_called"] if bill_first else ["grace_pending", MP.GRACE_RANG]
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
		room = await rig._enter("kennels")
		T.ok(rig._use(room, "paper_kit"))
		await rig._play(room, ["light", "sale", "quiet_chair"] if bill_first else ["snip", "right", "room"])
		T.eq(MP.hem_method(Game.state), "light" if bill_first else "snip")
		T.eq(MP.step(Game.state), "trust")
		T.ok(Game.continue_game())
		T.ok(Game.state.has_flag("missing_address"))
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
		await rig._play(room, ["space", "pause"] if flags.has(MP.KIT_LIMIT_KEPT) else ["privacy", "pause"])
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
	for history in [[MP.GRACE_CALLED, MP.SHARED_LUNCH, MP.STAYED_AT_STAR], [MP.GRACE_RANG, MP.MARSH_STAR], []]:
		var rig := Rig.new()
		rig._start(RETURNED + history)
		Game.state.map_pin = "cottage"
		var room := await rig._enter("kennels")
		T.ok(rig._use(room, "missing_guide"))
		await rig._play(room, ["wore" if history.is_empty() else "long"])
		T.eq(MP.step(Game.state), "records")
		T.ok(_lead("records", "Sam"))
		room = await rig._enter("records")
		T.ok(rig._use(room, "paper_sam" if history.is_empty() else "missing_guide"))
		await rig._play(room, [])
		T.eq(MP.step(Game.state), "gauge")
		T.ok(_lead("marsh", "gauge"))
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
