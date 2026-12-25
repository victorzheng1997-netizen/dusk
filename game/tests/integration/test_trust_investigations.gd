extends RefCounted
## Chapter 5, after Kit signs: the three investigations and the close at the
## kennels, played on their real maps. Every menu must offer the option the
## test plans to take, so a missing or renamed choice fails instead of
## quietly falling back to the first one.

const Fire := preload("res://tests/integration/test_fire_opening.gd")
const Five := preload("res://world/chapter_five.gd")
const Pages := preload("res://case/case_pages.gd")

## Chapter 4 finished and Kit's statement signed.
const BASE := ["fire_started", "fire_notice", "fire_calls", "fire_bus", "fire_heard", "fire_waiting",
	"chapter_four_done", "trust_callback", "trust_counter", "trust_returned", "trust_signed"]

## Lines that tell the scenes apart. Keep them in step with the script.
const VALE_BLANK := "The whole week is blank."
const VALE_AWAY := "Nobody came here that week."
const WORKER_ASKED := "You asked for the white one"
const WORKER_UNASKED := "Did you ever get your night rate?"
const SWAP := "Someone offered to do that shift for me."
const GREEN_CALL := "Tell her I've still got the green one."
const BLUE_CALL := "With the little boats on? She's curled up on it now."
const K03_RESULT := "Barney was in M. Croft's care the night Nell disappeared."
const NO_NELL := "Nothing on the page mentions Nell."
const KIT_WAITING := "Meet me back here once we've checked the rest of those leads."
## The only ways the practice scenes may mention Nell: what the page lacks,
## and the night itself.
const NELL_ALLOWED := ["Nothing on the page mentions Nell", "Not a word about Nell", "the night Nell disappeared"]

## Every flag the three leads and the quay leave behind.
const LEADS_DONE := ["tug_done",
	"trust_bill_opened", "trust_bill_first", "trust_bill_second", "trust_bill_paid", "trust_vale_done", "trust_bill_done",
	"trust_cards_ear", "trust_ferry_third", "trust_ferry_eleven", "trust_cards_reports", "trust_cards_done",
	"fire_route", "trust_nell_met_porter", "trust_nell_steps_done", "trust_nell_counter_done",
	"trust_nell_practice_open", "trust_nell_page_found", "trust_nell_done"]


func _said(text: String) -> bool:
	return Game.state.log.any(func(line): return text in line.text)


func _lines_with(text: String) -> Array:
	return Game.state.log.filter(func(line): return text in line.text).map(func(line): return line.text)


## Waits for the map to become `id` and for the curtain to lift.
func _arrive(rig, id: String) -> Harbour:
	for i in 900:
		var room := rig.tree.current_scene as Harbour
		if room and room.map_id == id and not rig.tree.root.get_children().any(func(n): return n is MapPassage):
			break
		await rig.tree.process_frame
	for i in 4:
		await rig.tree.process_frame
	var here := rig.tree.current_scene as Harbour
	T.eq(here.map_id if here else "", id, "arrived at %s" % id)
	return here


## Plays the open dialogue to its end, taking exactly the planned options in
## order. Returns each menu's option labels.
func _follow(rig, room: Harbour, plan: Array) -> Array:
	var menus := []
	var box := room.dialogue
	for i in 6000:
		if not box.is_open():
			break
		if box.choice_pending():
			var labels: Array = box._choice_options.map(func(o): return o.label)
			menus.append(labels)
			if plan.is_empty():
				T.ok(false, "unplanned menu %s" % [labels])
				break
			var want: String = plan.pop_front()
			var at := labels.find(want)
			T.ok(at >= 0, "%s offered in %s" % [want, labels])
			if at < 0:
				break
			box.choose(at)
		else:
			box.advance()
		if i % 12 == 0:
			await rig.tree.process_frame
	T.eq(plan, [], "every planned choice came up")
	for i in 4:
		await rig.tree.process_frame
	return menus


## Walks up to `label`, starts its scene and plays it out.
func _talk(rig, room: Harbour, label: String, plan: Array) -> Array:
	T.ok(rig._use(room, label), "%s on %s" % [label, room.map_id])
	return await _follow(rig, room, plan)


## Continues from the save and returns the map it opens on, after checking
## nothing replays by itself.
func _continue(rig, why: String) -> Harbour:
	var flags := Game.state.flags.duplicate()
	T.ok(Game.continue_game(), why)
	T.eq(Game.state.flags, flags, "%s: the save holds every flag" % why)
	var room: Harbour = await rig._enter(Game.state.map)
	for i in 10:
		await rig.tree.process_frame
	T.ok(not room.dialogue.is_open(), "%s: nothing replays after Continue" % why)
	return room


# --- Lead A: bill 906 (records, Mrs Vale, the dock worker) -----------------


func test_lead_a_bill_vale_and_worker():
	for asked in [true, false]:
		var rig := Fire.Rig.new()
		rig._start(Fire.END + BASE + ["fire_route"] + (["ticket_request"] if asked else []))
		var room: Harbour = await rig._enter("records")
		T.eq(Five.scene_for("records", "paper_worker"), "", "the worker waits for Mrs Vale's book")

		# Wrong answers and an early "twice" send Rook back to the vouchers.
		var menus := await _talk(rig, room, "paper_sam", ["trust_bill_one", "trust_bill_two",
				"trust_bill_original", "trust_bill_two", "trust_step_away"])
		T.eq(menus.size(), 5, "every retry comes back to the vouchers")
		T.ok(Game.state.has_flag("trust_bill_first") and not Game.state.has_flag("trust_bill_second"))
		T.ok(not Game.state.has_flag("trust_bill_paid"), "twice needs both backs read")

		# Stepping away mid-comparison keeps the back already read.
		room = await _continue(rig, "bill half read")
		T.eq(room.map_id, "records")
		T.ok(Game.state.has_flag("trust_bill_first"), "Continue keeps the original's back")
		menus = await _talk(rig, room, "paper_sam", ["trust_bill_copy", "trust_bill_two", "trust_bill_visit_vale"])
		T.ok(menus[0].has("trust_bill_original"), "the comparison reopens where it was")
		T.ok(Game.state.has_flag("trust_bill_paid"))

		# No half-completed trip on disk during the fade.
		T.ok(not SaveSystem.load_state(Game.save_path).has_flag("trust_bill_paid"))
		room = await _arrive(rig, "vale_home")
		T.ok(not room.dialogue.is_open(), "Mrs Vale's house opens quiet")
		Game.state.log.clear()
		await _talk(rig, room, "trust_vale", ["trust_vale_page"])
		T.ok(_said(VALE_BLANK) and _said(VALE_AWAY), "the arrivals week is blank")
		T.ok(Game.state.has_flag("trust_vale_done"))
		T.ok(Pages.people(Game.state).any(func(n): return n.id == "mrs_vale"), "Mrs Vale in the case file")
		T.eq(Five.destination(Game.state).get("scene", ""), "vale_out", "the case file points back out")

		# Back to the records office, where the dock worker is waiting.
		T.ok(rig._use(room, "vale_out"), "the door out")
		room = await _arrive(rig, "records")
		T.ok(room.find_npc("paper_worker") != null, "the dock worker is at the works ledge")
		Game.state.log.clear()
		await _talk(rig, room, "paper_worker", ["trust_worker_ask" if asked else "trust_worker_leave"])
		T.eq(_said(WORKER_ASKED), asked, "asked %s: the worker remembers the white ticket" % asked)
		T.eq(_said(WORKER_UNASKED), not asked, "asked %s: Rook asks about the night rate" % asked)
		T.ok(_said("blue ticket 318"))
		T.ok(Game.state.has_flag("trust_bill_done"))
		T.ok(Fire.Previous.new()._lead("records", "Kit copied blue ticket 318"), "records lead updated")

		room = await _continue(rig, "bill done")
		var worker := room.find_npc("paper_worker")
		T.ok(worker == null or not worker.visible, "the worker has gone once the slip is copied")
		# A player who heard the wage dispute in Chapter 2 still finds them here.
		Game.state.set_flag("wage_dispute")
		room.refresh()
		Game.state.log.clear()
		await _talk(rig, room, "paper_worker", [])
		T.ok(_said("Somewhere quieter later"), "the worker has nothing more to say here")
		T.ok(not _said("blue ticket 318"), "the slip is not copied twice")
		rig._done()


# --- Lead B: the ward cards, the ferry log and Ada's order book ------------


func test_lead_b_cards_ferry_and_kitchen():
	for family in ["green", "blue"]:
		var rig := Fire.Rig.new()
		rig._start(Fire.END + BASE + ["fire_rota"])
		var room: Harbour = await rig._enter("kennels")
		await _talk(rig, room, "paper_kit", ["trust_cards_may", "trust_cards_later", "trust_cards_ring"])
		T.ok(Game.state.has_flag("trust_cards_family"), "%s: the family's call" % family)
		T.ok(not Game.state.has_flag("trust_cards_ear"), "%s: control comes back before the driver rings" % family)
		room = await _continue(rig, "%s after the family's call" % family)
		T.eq(room.map_id, "kennels")
		Game.state.log.clear()
		await _talk(rig, room, "paper_kit", [])
		T.ok(_said("the phone rings again"), "%s: the driver rings next" % family)
		T.ok(not _said("What happened to his ear?"), "%s: the family's call doesn't replay" % family)
		T.ok(Game.state.has_flag("trust_cards_ear"), "%s: the driver's call" % family)

		# The clerk's dates: "both" before both are checked is a retry.
		room = await rig._enter("harbour")
		T.ok(room.find_npc("trust_ferry") != null, "%s: the ferry clerk is on the quay" % family)
		var menus := await _talk(rig, room, "trust_ferry", ["trust_ferry_both", "trust_ferry_third_check",
				"trust_ferry_both", "trust_step_away"])
		T.eq(menus.size(), 4)
		T.ok(not menus[2].has("trust_ferry_third_check"), "%s: a checked date leaves the menu" % family)
		T.ok(Game.state.has_flag("trust_ferry_third") and not Game.state.has_flag("trust_ferry_eleven"))

		room = await _continue(rig, "%s ferry half checked" % family)
		T.eq(room.map_id, "harbour")
		T.ok(Game.state.has_flag("trust_ferry_third"), "%s: Continue keeps 3 April" % family)
		menus = await _talk(rig, room, "trust_ferry", ["trust_ferry_eleven_check", "trust_ferry_both",
				"trust_ferry_over", "trust_ferry_support", "trust_ferry_turn"])
		T.ok(not menus[0].has("trust_ferry_third_check"), "%s: 3 April stays checked" % family)
		T.ok(menus.count(menus[2]) == 2, "%s: the overreach sends Rook back to the signature" % family)
		T.ok(Game.state.has_flag("trust_cards_reports"))

		# Ada's order book at the cottage.
		room = await rig._enter("cottage")
		T.ok(room.find_npc("paper_kit") != null, "%s: Kit is at Ada's cottage" % family)
		await _talk(rig, room, "paper_kit", ["trust_kitchen_orders", "trust_kitchen_" + family])
		T.ok(Game.state.has_flag("trust_cards_done"))
		T.eq(Game.state.has_flag("trust_family_green"), family == "green")
		T.eq(Game.state.has_flag("trust_family_blue"), family == "blue")
		var where := "above the bakery" if family == "blue" else "by the school"
		T.ok(Fire.Previous.new()._lead("kennels", where), "%s: the kennels lead names the family" % family)

		room = await _continue(rig, "%s cards done" % family)
		T.eq(room.map_id, "cottage")
		rig._done()


# --- Lead C: Lane, the shift sheet and the practice daybook ----------------


func test_lead_c_both_orders_and_routes():
	for order in [["steps", "counter"], ["counter", "steps"]]:
		for how in ["fire_route", "fire_rota", ""]:
			var why := "%s first, %s" % [order[0], how if how else "no Chapter 4 choice"]
			var rig := Fire.Rig.new()
			rig._start(Fire.END + BASE + ([how] if how else []))
			for visit in order.size():
				var stop: String = order[visit]
				var plan := []
				if stop == "steps":
					plan += ["trust_nell_blind_top", "trust_nell_blind_bridge", "trust_nell_blind_right"]
				else:
					plan += ["trust_nell_sheet_day", "trust_nell_sheet_morning", "trust_nell_sheet_right"]
				var room: Harbour = await rig._enter("cannery" if stop == "steps" else "office")
				var who := "trust_lane_" + ("steps" if stop == "steps" else "counter")
				T.ok(room.find_npc(who) != null, "%s: Lane is there" % why)
				var menus := await _talk(rig, room, who, plan)
				T.eq(menus.size(), 3, "%s: %s retries" % [why, stop])
				T.ok(Game.state.has_flag("trust_nell_met_porter"))
				T.ok(Game.state.has_flag("trust_nell_%s_done" % stop), "%s: %s done" % [why, stop])
				if visit == 0:
					T.eq(Five.scene_for("practice", "missing_desk"), "trust_nell_practice_early", "%s: the daybook waits for both" % why)
			# Rook asks whichever question the notebook held after Chapter 4.
			T.eq(_said("Who else was on with you?"), how == "fire_rota", "%s: the names question" % why)
			T.eq(_said("Where were you working that night?"), how == "fire_route" and order[0] == "steps",
					"%s: the place question" % why)
			T.ok(_said("I can't say it for certain now"), "%s: Lane isn't sure any more" % why)
			T.eq(Five.scene_for("practice", "missing_desk"), "trust_nell_practice")
			T.ok(Pages.people(Game.state).any(func(n): return n.id == "lane" and "blind spot" in n.text and "M. Croft" in n.text),
					"%s: Lane's note has both finds" % why)

			# The daybook: straight to 14 August, then step away.
			var room: Harbour = await rig._enter("practice")
			Game.state.log.clear()
			var menus := await _talk(rig, room, "missing_desk",
					["trust_step_away"])
			T.eq(menus.size(), 1, "%s: skip redundant date selection" % why)
			T.ok(menus[0].has("trust_nell_k03"), "%s: 14 August opens the comparison" % why)
			T.ok(Game.state.has_flag("trust_nell_page_found") and not Game.state.has_flag("trust_nell_done"))
			T.ok(_said(NO_NELL), "%s: the page is silent about Nell" % why)

			room = await _continue(rig, "%s page found" % why)
			T.eq(room.map_id, "practice")
			menus = await _talk(rig, room, "missing_desk", ["trust_nell_k72", "trust_nell_w42", "trust_nell_k03"])
			T.ok(not menus[0].has("trust_nell_july"), "%s: Continue resumes at the comparison" % why)
			T.eq(menus.size(), 3, "%s: K72 and W42 come back to the comparison" % why)
			var k72: Array = _lines_with("K72")
			var w42: Array = _lines_with("W42")
			T.ok(k72.any(func(t): return "K03" in t), "%s: K72 shown beside K03" % why)
			T.ok(w42.any(func(t): return "K03" in t), "%s: W42 shown beside K03" % why)
			T.ok(_said(K03_RESULT), "%s: K03 is Barney" % why)
			for line in _lines_with("Nell"):
				T.ok(NELL_ALLOWED.any(func(ok): return ok in line), "%s: nothing puts Nell on the page: %s" % [why, line])
			T.ok(Game.state.has_flag("trust_nell_done"))
			T.ok(Fire.Previous.new()._lead("practice", "Nothing on the page mentions Nell"), "%s: practice lead" % why)
			T.eq(Five.scene_for("office", "ledger"), "trust_nell_binder_closed", "%s: the office binder stays closed" % why)
			rig._done()


# --- Close: the swap and the call (kennels) --------------------------------


func test_close_waits_for_every_lead():
	var rig := Fire.Rig.new()
	rig._start(Fire.END + BASE + LEADS_DONE + ["trust_family_green"])
	for missing in ["tug_done", "trust_bill_done", "trust_cards_done", "trust_nell_done"]:
		Game.state.flags.erase(missing)
		T.ok(not Five.ready_to_close(Game.state), "not ready without %s" % missing)
		T.ok(Five.scene_for("kennels", "paper_kit") != "trust_close", "no close without %s" % missing)
		Game.state.set_flag(missing)
	Game.state.flags.erase("tug_done")
	var room: Harbour = await rig._enter("kennels")
	Game.state.log.clear()
	await _talk(rig, room, "paper_kit", [])
	T.ok(_said(KIT_WAITING), "Kit waits for the rest")
	T.ok(not _said(SWAP) and not Game.state.has_flag("chapter_five_done"), "no close yet")
	rig._done()


func test_close_plays_the_swap_and_the_call():
	for family in ["green", "blue"]:
		var rig := Fire.Rig.new()
		rig._start(Fire.END + BASE + LEADS_DONE + ["trust_family_" + family])
		T.ok(Five.ready_to_close(Game.state))
		var room: Harbour = await rig._enter("kennels")
		T.ok(not room.dialogue.is_open(), "%s: the kennels open quiet" % family)
		Game.state.log.clear()
		await _talk(rig, room, "paper_kit", ["trust_close_hang"])
		T.ok(_said(SWAP), "%s: Kit tells Rook about the swap" % family)
		T.eq(_said(GREEN_CALL), family == "green", "%s: the family by the school" % family)
		T.eq(_said(BLUE_CALL), family == "blue", "%s: the family above the bakery" % family)
		T.ok(Game.state.has_flag("chapter_five_done"))
		T.eq(Five.destination(Game.state), {}, "%s: nothing left to point at" % family)
		T.eq(Fire.Slots.describe(Game.save_path).part, "Chapter 5 finished")

		var people := Pages.people(Game.state).map(func(n): return n.id)
		T.ok(people.has("lane") and people.has("mrs_vale"), "%s: Lane and Mrs Vale in the case file" % family)
		var lead := Fire.Previous.new()
		T.ok(lead._lead("records", "Bill 906 was reimbursed twice"), "%s: bill finding" % family)
		T.ok(lead._lead("vale_home", "blank for the week Coyle claimed"), "%s: Mrs Vale's finding" % family)
		T.ok(lead._lead("practice", "M. Croft treated K03"), "%s: daybook finding" % family)
		var where := "above the bakery" if family == "blue" else "by the school"
		T.ok(lead._lead("kennels", "shift swap") and lead._lead("kennels", where), "%s: the close finding" % family)

		room = await _continue(rig, "%s chapter finished" % family)
		T.eq(room.map_id, "kennels")
		var other := "by the school" if family == "blue" else "above the bakery"
		T.ok(lead._lead("kennels", "Kit still has the number for the family " + other), "%s: the other family waits" % family)

		# The other family stays a phone call away, and the close never replays.
		Game.state.log.clear()
		var later := "trust_close_later"
		var menus := await _talk(rig, room, "paper_kit", [later])
		var ring := "trust_other_school" if family == "blue" else "trust_other_bakery"
		T.eq(menus, [[ring, later]], "%s: only the other family is offered" % family)
		T.ok(not _said(SWAP), "%s: the close never replays" % family)
		T.ok(not Game.state.has_flag("trust_other_family_rang"), "%s: not now rings nobody" % family)

		Game.state.log.clear()
		await _talk(rig, room, "paper_kit", [ring])
		T.ok(Game.state.has_flag("trust_other_family_rang"))
		T.ok(_said("That sounds about right"), "%s: the other family's call plays" % family)
		T.ok(not _said(GREEN_CALL) and not _said(BLUE_CALL), "%s: only one family has the green blanket" % family)
		T.ok(not lead._lead("kennels", "Kit still has the number"), "%s: case file drops the other number" % family)

		Game.state.log.clear()
		menus = await _talk(rig, room, "paper_kit", [])
		T.eq(menus, [], "%s: nothing more to ring" % family)
		T.ok(_said("The green blanket. Of all things."))
		T.ok(Game.state.has_flag("chapter_five_done"))
		rig._done()


func test_kit_asks_for_the_timetable_once_rook_has_it():
	var old := Game.state
	Game.state = GameStateData.new()
	for flag in ["trust_signed", "trust_cards_family", "trust_cards_ear"]:
		Game.state.set_flag(flag)
	var room := Harbour.new()
	Game.take_notice()
	Five.after_dialogue(room, "trust_cards_kennels")
	T.ok("ferry clerk" in Game.take_notice())
	Game.state.set_flag("trust_cards_reports")
	Five.after_dialogue(room, "trust_cards_kennels")
	T.eq(Game.take_notice(), "Take the timetable to Kit at Ada's cottage.")
	Game.state.set_flag("trust_cards_done")
	Five.after_dialogue(room, "trust_cards_kennels")
	T.ok("ferry clerk" not in Game.take_notice())
	room.free()
	Game.state = old
