extends RefCounted
## Read-only notes in Rook's voice. Rebuild from the current save on tab entry.
## A visit, a witness statement and a deduction can each happen separately.


static func _person(id: String, relation: String, fact: String, mood := "neutral", title := "") -> Dictionary:
	var speaker := GameData.speaker(id)
	var path := "%s/%s_%s.png" % [speaker.get("portrait_dir", "res://art/busts"), id, mood]
	return {
		"id": id, "title": title if title != "" else speaker.get("name", id.capitalize()),
		"relation": relation, "text": fact, "portrait": path,
	}


static func people(s: GameStateData) -> Array[Dictionary]:
	var notes: Array[Dictionary] = []
	var file := s.case_file
	var party := (s.party + s.resting).map(func(c): return c.species_id)
	var arrived := s.has_flag("bus_arrived") or s.has_flag("service_done") or s.has_flag("intro_done")
	if arrived:
		var me := "City detective, on leave. Home for Ada's funeral."
		if s.has_flag("fire_heard"):
			me = "City detective, on leave. The review will write to me here."
		if s.has_flag("home_open"):
			me = "City detective. Tuesday nights at the kennels."
		notes.append(_person("rook", "Me", me))
	if "wick" in party:
		var wick := "Leans against my leg when she wants me to stay still."
		if s.has_flag("photo_seen") or s.has_flag("wick_bus_ride"):
			wick = "Eight weeks old on the bus to the city. She fit in my lap then."
		elif s.has_flag("service_done"):
			wick = "She growled until the mayor took his hand away."
		notes.append(_person("wick", "My partner", wick))
	if arrived:
		var ada := "She raised me in the cottage above the quay."
		if s.has_flag("intro_done"):
			ada = "Pike says she went off the end of the pier and it was an accident. Who saw her fall?"
		if s.has_flag("ded_sabotage"):
			ada = "Somebody sawed through the boards at the end of the pier before she got there."
		if s.has_flag("ded_meeting"):
			ada = "She'd asked somebody to meet her at the end of the pier at midnight."
			if s.has_flag("ded_sabotage"):
				ada += " Somebody sawed through the boards first."
		if s.has_flag("cost_testimony"):
			ada = "Somebody heard Sam Harrow tell Coyle he wanted her dead."
		if s.has_flag("home_kit"):
			ada = "They've charged Sam Harrow."
		notes.append(_person("ada", "My aunt", ada, "neutral", "Ada Morrow"))
		var jean := "Lives downstairs from us in the city, with her dad."
		if s.has_flag("chapter_two_done"):
			jean = "Sent me the cinema listings. It's a comedy. She's circled the time."
		notes.append(_person("jean", "My neighbour in the city", jean))
	if s.has_flag("service_done") or s.has_flag("spoke_harrow"):
		var harrow := "Ada found work for him and his brother when the family went hungry."
		if s.has_flag("spoke_harrow"):
			harrow = "He remembers the chip in Ada's blue dish. I put it there."
		if s.has_flag("lettie_truth"):
			harrow = "Lettie owes him more than the cottage is worth."
		if s.has_flag("service_done"):
			harrow += " Wick growled at his cuff."
		if s.has_flag("chapter1_complete"):
			harrow = "Wick recognised the smoke. Whose initials are on the slip?"
		if s.has_flag("fund_request"):
			harrow = "Signed my request for the accounts. The signature alone proves nothing."
		if s.has_flag("sam_approved"):
			harrow = "His brother Sam approved Pike's payment. What did it buy?"
		if s.has_flag("knew_latch") and s.has_flag("knew_staff"):
			harrow = "His brother Sam approved a yard gate latch and two night ward posts. Croft was alone, and the gate was tied with washing line." \
					if s.has_flag("ded_latch") \
					else "His brother Sam approved a yard gate latch and two night ward posts. Croft was down there alone." \
					if s.has_flag("knew_account") \
					else "His brother Sam approved a new yard gate latch and two night ward posts. Only Croft was on the night sheet."
		elif s.has_flag("knew_latch"):
			harrow = "His brother Sam approved a replacement yard gate latch the week before Nell disappeared. No fitting date."
		elif s.has_flag("knew_staff"):
			harrow = "His brother Sam approved two night ward posts for that summer. Only Croft was on the night sheet."
		if s.has_flag("cost_finding"):
			harrow = "Admitted Sam ordered the boards. Left that out of the finding blaming Pike alone." \
					if s.has_flag("ded_omission") \
					else "Says Sam arranged the boards. Signed a finding that blames Pike alone."
		if s.has_flag("cost_beds"):
			harrow = "Sam signed for a latch and a second night worker. Croft never got either."
			if s.has_flag("ded_omission"):
				harrow = "Left Sam out of the finding. " + harrow
		if s.has_flag("light_vote"):
			harrow = "Silas admitted leaving Sam out. County police have the daybook and are investigating both brothers and Pike."
		if s.has_flag("home_kit"):
			harrow = "Silas admitted leaving Sam out. Sam has been charged. Silas and Pike are still under investigation."
		notes.append(_person("harrow", "Greyhallow's mayor", harrow))
	if s.has_flag("introduced_sam"):
		var sam := "Passed Kit his telephone so she could find W42."
		if s.has_flag("sam_approved"):
			sam = "Approved the payment to Pike. What was it for?"
		if s.has_flag("missing_stitches"):
			sam = "Grace told him Ada was asking about Nell's hair."
		if s.has_flag("trust_bill_paid"):
			sam = "Cleared both of Coyle's claims for bill 906."
		if s.has_flag("cost_testimony"):
			sam = "Told Coyle he wanted Ada dead. I can't say who heard him."
		if s.has_flag("cost_timber"):
			sam = "Took the order for the boards to dispatch himself, before midnight."
		if s.has_flag("light_vote"):
			sam = "Suspended. County police have the daybook."
		if s.has_flag("home_kit"):
			sam = "They've charged him."
		notes.append(_person("sam", "Town clerk", sam))
	if s.has_flag("spoke_grace") or s.has_flag("grace_called") or s.has_flag("missing_grace_rang") or s.has_flag("missing_trust_done"):
		var grace := "She kept my map. Last week Ada asked what Nell wore in her hair."
		if s.has_flag("grace_called"):
			grace = "She'll meet me outside the practice when it opens."
		elif s.has_flag("grace_pending"):
			grace = "I still owe her a call about the collar."
		if s.has_flag("missing_grace_rang"):
			grace = "I rang Grace this morning. She wants another call once I've seen the collar."
		if s.has_flag("missing_practice_done"):
			if s.has_flag("grace_called"):
				grace = "I showed Grace the photo. She said the thread could have come off anything."
			elif s.has_flag("missing_grace_rang"):
				grace = "I promised Grace I'd ring back about the thread from the collar."
		if s.has_flag("missing_trust_done"):
			grace = "Grace agreed to look at the stitches in Ada's coat at the kennels."
		if s.has_flag("missing_stitches"):
			grace = "Grace made the ribbon for Nell. She doesn't know when Nell last wore it."
		if s.has_flag("knew_called"):
			grace = "I gave Grace both names. She wants me to come round after I speak to Croft."
		if s.has_flag("knew_told"):
			grace = "She wants to see the yard gate for herself."
		if s.has_flag("chapter_six_done"):
			grace = "She marked the gate on the map she kept for ten years."
		if s.has_flag("home_memorial"):
			grace = "Grace chose the bench on the quay for Nell. She'll decide on the words later."
		notes.append(_person("grace", "From Nell's search", grace))
	if s.has_flag("spoke_keeper") or s.has_flag("met_keeper") or file.has_clue("keepers_lamp"):
		var keeper := "Brought flowers from his window box. Ada dug them up for him."
		if s.has_flag("met_keeper") or file.has_clue("keepers_lamp"):
			keeper = "Saw a lamp on the pier. Got his boots on, then went back to bed."
		notes.append(_person("keeper", "Lighthouse keeper", keeper))
	if s.has_flag("ada_key") or s.has_flag("asked_kit"):
		var kit := "Took the last two puppies home in a coat. Left the lamps on for me."
		if s.has_flag("asked_kit"):
			kit = "I asked who Ada was meeting. Kit said, \"I didn't go.\" Then looked at the cannery."
		if s.has_flag("kit_tomorrow"):
			kit = "Kit wants to come by tomorrow. Leave the kitchen door unlocked."
		if s.has_flag("ward_lead"):
			kit = "Works nights in the ward. She fed W42 after the book said he'd gone."
		if s.has_flag("kit_private_note"):
			kit = "Asked for time off. Told Coyle when and where Ada would be."
		if s.has_flag("pickup_cancelled"):
			kit = "Signed W42 into the practice herself. Coyle will see her name."
		if s.has_flag("split_read"):
			kit = "Ada left her the kennels. She wants somewhere they can get better."
		if s.has_flag("missing_trust_done") and preload("res://core/missing_progress.gd").pier_known(s):
			kit = "In private, Kit confirmed she told Coyle when and where Ada would be."
		if s.has_flag("knew_letter"):
			kit = "Kit showed me a photograph of K72. Ada found his family before she died."
		if s.has_flag("home_kit"):
			kit = "Kit's reopening for injured animals. I'm taking Tuesday nights." if s.has_flag("home_open") else "Kit's calling each family before passing the list to the independent pen."
		notes.append(_person("kit", "Helped at Ada's", kit))
	if s.has_flag("ada_key"):
		var pip := "Showed me one of Kit's buttons, then hid it under his chin."
		if s.has_flag("home_kit"):
			pip = "Asleep on Kit's phone book. I needed the number underneath."
		notes.append(_person("pip", "Kit's Brindlefin", pip))
	if s.has_flag("missing_greeted"):
		var vet := "Holding on to Ada's collar until somebody gives a name."
		if s.has_flag("missing_address"):
			vet = "Rang round and got us a visit to Barney."
		if s.has_flag("trust_nell_done"):
			vet = "Kept the old daybook with Croft's name in it."
		notes.append(_person("vet", "Greyhallow Practice", vet, "neutral", "The vet"))
	if file.has_clue("working_late"):
		notes.append(_person("lad", "Cannery crew",
				"I asked about the steps. He gave me an alibi for the whole shift.", "rattled"))
	if "gull" in party or s.has_flag("gull_befriended") or file.has_clue("sawn_planks"):
		var gull := "Wouldn't come to me. Hopped down off the boat for Wick."
		if file.has_clue("sawn_planks"):
			gull = "Pulled two plank ends out from under the steps. Both had saw marks."
		notes.append(_person("gull", "Ada's Greywing", gull, "trusting"))
	if s.has_flag("met_bryony") or file.has_clue("inn_drink"):
		var bryony := "Gave me the key to Room Three. Stairs on the right."
		if file.has_clue("inn_drink"):
			bryony = "Says Lettie drank at the Lantern the night Ada died."
		if s.has_flag("coyle_insurance"):
			bryony = "Pays Coyle for insurance. A missed payment cost her a window."
		if s.has_flag("window_confirmed"):
			bryony = "September third. The glass bill matches the gap in Coyle's books."
		notes.append(_person("bryony", "Innkeeper", bryony))
	if s.has_flag("met_lettie") or file.has_clue("city_alibi") or s.has_flag("lettie_truth"):
		var lettie := "I can find her at the Drowned Lantern."
		if s.has_flag("lettie_truth"):
			lettie = "She owes Harrow money. Saw a lamp from Ada's gate before the drink."
		elif s.has_flag("ded_alibi"):
			lettie = "Her story doesn't hold. Ask her at the Lantern why she lied."
		elif file.has_clue("city_alibi"):
			lettie = "Says she was in the city the night Ada died."
		notes.append(_person("lettie", "Ada's cousin", lettie))
	if "tinclaw" in party:
		notes.append(_person("tinclaw", "Tinclaw, Rock", "Keeps a biscuit in the tin. I can hear it rattle when we walk."))
	elif s.has_flag("saw_tinclaw"):
		notes.append(_person("tinclaw", "Rock", "By the old skiff. Interested in Wick's biscuits.", "neutral", "Tinclaw"))
	if "haarmoth" in party:
		notes.append(_person("haarmoth", "Haarmoth, Wind / Dark", "Feels like rain on the brim of my hat. I keep checking the sky."))
	elif s.has_flag("saw_haarmoth"):
		notes.append(_person("haarmoth", "Wind / Dark", "Flies off when I move.", "neutral", "Haarmoth"))
	if "breakwater" in party:
		notes.append(_person("breakwater", "Breakwater, Ice", "The crew still bring Tug a fish every Friday."))
	elif s.has_flag("saw_breakwater"):
		notes.append(_person("breakwater", "Ice", "By the water below the kennels.", "neutral", "Breakwater"))
	if "cairnram" in party:
		notes.append(_person("cairnram", "Cairnram, Nature / Rock", "Wick keeps looking back to see if Moss is still copying her."))
	elif s.has_flag("saw_cairnram"):
		notes.append(_person("cairnram", "Nature / Rock", "On the bank by the marsh gate. Took a step every time Wick did.", "neutral", "Cairnram"))
	if "thistlehop" in party:
		notes.append(_person("thistlehop", "Thistlehop, Nature / Wind", "Clover sleeps in my hat when I leave it on the chair."))
	elif s.has_flag("saw_thistlehop"):
		notes.append(_person("thistlehop", "Nature / Wind", "In the open row of Ada's vegetable patch.", "neutral", "Thistlehop"))
	if s.has_flag("cost_testimony"):
		notes.append(_person("worker", "Witness", "Gave the inspector their name and what they heard at the window. Sam has been charged.")
				if s.has_flag("home_kit") else
				_person("worker", "Private statement", "Heard Sam tell Coyle, “I want Ada dead. Do you understand me?” Keep their name private."))
	if s.has_flag("cost_timber"):
		notes.append(_person("dispatch_clerk", "Dispatch", "Sam brought ticket 318 in before midnight. The cart took the two boards out at 5:05."))
	if s.has_flag("cost_manifest"):
		var outcome := "W14 and W18 on the van. He claimed foster costs elsewhere for both."
		if s.has_flag("cost_escaped"):
			outcome += " All six settled. Coyle fled."
		elif s.has_flag("cost_caught"):
			outcome += " In custody with the books. Two at the practice."
		if s.has_flag("light_vote"):
			outcome += " Contract suspended."
		notes.append(_person("coyle", "Lower ward", outcome))
	if s.has_flag("knew_account"):
		notes.append(_person("croft", "Ward attendant",
				"Saw Nell at Barney's pen and Coyle carry her towards the marsh. Didn't see how she came in."))
	if s.has_flag("trust_nell_met_porter"):
		var lane := "Worked the cannery steps and quay the night Nell disappeared."
		if s.has_flag("trust_nell_steps_done") and s.has_flag("trust_nell_counter_done"):
			lane = "Marked the blind spot behind the wall and pulled the 14 August shift sheet with M. Croft."
		elif s.has_flag("trust_nell_steps_done"):
			lane = "Marked the blind spot behind the yard wall where the cannery steps vanish."
		elif s.has_flag("trust_nell_counter_done"):
			lane = "Worked the 14 August night shift on the quay while M. Croft worked the ward."
		notes.append(_person("lane", "Former night porter", lane))
	if s.has_flag("trust_vale_done"):
		notes.append(_person("mrs_vale", "Foster carer",
				"Her arrivals book is blank for the week Coyle claimed seven nights. She was in hospital."))
	if file.has_clue("punch_cards"):
		var note := "Punched every card at six. Last saw half the crew at supper."
		if s.has_flag("ded_shift"):
			note = "Ferris covered for his brother. The cards can't put the crew at the cannery."
		if s.has_flag("ferris_confided"):
			note = "Light at midnight, gone by 12:15. Coyle took the page. Ferris kept the torn edge."
		if s.has_flag("pike_page"):
			note = "Pike gave the midnight page back to Coyle. Ferris still has the torn edge."
		if s.has_flag("found_watch_page"):
			note = "His midnight watch page was in the ledger. Check if the torn edges match."
		notes.append(_person("ferris", "Marsh gate", note))
	if s.has_flag("met_pike") or file.has_clue("early_report"):
		var pike := "He says the wood was rotten. What can I prove?"
		if file.has_clue("sawn_planks") and file.has_clue("new_boards"):
			pike = "Compare the cut boards with the new ones in the case file."
		if s.has_flag("ded_sabotage"):
			pike = "Show him the saw marks. Ask for the original report."
		if file.has_clue("early_report"):
			pike = "Signed at 4:10, during our call."
		if s.has_flag("ded_payoff"):
			pike = "His report number is on the payment slip. Scared of Coyle."
		if s.has_flag("pike_cart"):
			pike += " Saw the cart leave."
		if s.has_flag("pike_lock_checked"):
			pike += " Council witness at Ada's."
		if s.has_flag("cost_pike"):
			pike = "Heard Silas say “Ada can't make that meeting.” Walked him downstairs. Joss heard Sam give the order after they left."
		notes.append(_person("pike", "Town police", pike, "afraid" if file.has_clue("early_report") else "neutral"))
	if s.has_flag("saw_drownbell"):
		var seal := "The bell starts a fight. The poor thing has no way to refuse."
		if s.has_flag("bell_tied"):
			seal = "Tied the rope off. The old seal can sleep now."
		if s.has_flag("wick_helped_seal"):
			seal = "Wick lay down beside the seal. For once nobody was ringing the bell."
		if s.has_flag("ring_spared"):
			seal = "My scarf muffled the bell. We got past without a fight."
		notes.append(_person("drownbell", "Water / Dark", seal))
	return notes


static func _place(id: String, title: String, lead: String) -> Dictionary:
	return {"id": id, "title": title, "text": lead}


## Names whoever is waiting for a proper match, so a new one is easy to spot.
static func _stall_note(s: GameStateData) -> String:
	var tobias := DlgRunner.holds(s, "match_open_tide") or DlgRunner.holds(s, "match_open_steam")
	var lettie := DlgRunner.holds(s, "match_open_hedge")
	if not tobias and not lettie:
		return "Free practice bouts by Ada's bowl. Trade lunch tickets for lessons at the stall by the inn."
	var who := "Tobias and Lettie both want" if tobias and lettie else "Tobias wants" if tobias else "Lettie wants"
	return who + " a proper match at the stall by the inn. The winner gets a lunch ticket. Trade tickets for lessons."


static func places(s: GameStateData) -> Array[Dictionary]:
	var notes: Array[Dictionary] = []
	var file := s.case_file
	if s.map in ["churchyard", "chapel"] or s.has_flag("bus_arrived") or s.has_flag("service_done"):
		var yard := "The chapel path is to the right of the bus stop."
		if s.has_flag("farewell"):
			yard = "Through the two lamps and down the hill to the quay."
		elif s.has_flag("service_done"):
			yard = "Ada's grave is east of the chapel. Look for the candles."
		notes.append(_place("churchyard", "Churchyard", yard))
		var chapel := "They're waiting inside for Ada's service."
		if s.has_flag("service_done"):
			chapel = "Harrow gave the eulogy. Wick growled when he offered me his hand."
		notes.append(_place("chapel", "Chapel", chapel))
	if s.map == "harbour" or s.has_flag("intro_done") or s.has_flag("farewell") or file.has_clue("sawn_planks"):
		var quay := "Walk out to the end of the pier. What did Ada see out there?"
		if s.has_flag("ded_sabotage"):
			quay = "Whoever laid the new boards had to get the cut ones off the pier. Who saw them?"
		elif file.has_clue("sawn_planks"):
			quay = "Gull found the old wood. I need to account for those saw marks."
		elif s.has_flag("gull_befriended"):
			quay = "Gull keeps looking back at the steps. Follow it down."
		elif file.has_clue("new_boards"):
			quay = "Fresh boards at the end of the pier. Where did the old ones go?"
		if file.has_clue("sawn_planks") and not file.has_clue("new_boards"):
			quay = "Where did those sawn planks come from? Check the end of the pier."
		elif s.has_flag("quay_steps_searched") and not s.has_flag("marsh_arrived"):
			if not file.has_clue("ada_note"):
				quay = "Check Ada's kitchen desk before crossing the marsh."
			else:
				quay += " East to the marsh."
		notes.append(_place("harbour", "Greyhallow quay", quay))
		if s.has_flag("paper_morning"):
			var job := "Take jobs from the board west of the inn. Trade lunch tickets for lessons at the stall."
			if s.has_flag("missing_started"):
				job = _stall_note(s)
			notes.append(_place("quay_stall", "Quay stall", job))
	var home := s.map in ["cottage", "bedroom"] or s.has_flag("homecoming") or file.has_clue("ada_note")
	if home or s.has_flag("ada_key") or file.has_clue("changed_lock"):
		var cottage := "My key won't turn. Kit was waiting by the corner of the cottage."
		if s.has_flag("ward_lead"):
			cottage = "Kit and I checked the ward number. She still has the scrap."
		elif s.has_flag("kit_tomorrow"):
			cottage = "Kit asked to come by tomorrow. We can talk in the kitchen."
		elif s.has_flag("asked_kit"):
			cottage = "Kit won't talk here. Why look towards the cannery?"
		elif s.has_flag("ded_meeting"):
			cottage = "Ask Kit who Ada was meeting on the pier."
		elif file.has_clue("ada_note"):
			cottage = "Ada had somewhere to be at midnight. Who else was awake?"
		elif home or s.has_flag("ada_key"):
			cottage = "I've got the key. See if Ada left anything behind downstairs."
		notes.append(_place("cottage", "Ada's cottage", cottage))
	if home or s.has_flag("photo_seen"):
		var bedroom := "My old room, up the stairs at Ada's. I wonder what she kept."
		if s.has_flag("photo_seen"):
			bedroom = "The photo of Wick and me the morning we left. Ada wrote on the back."
		notes.append(_place("bedroom", "My old room", bedroom))
	var key := s.has_flag("met_bryony")
	var room := s.map == "inn_room" or s.has_flag("room_visited")
	if room or key or s.map == "inn" or s.has_flag("inn_visited") or s.has_flag("met_lettie") \
			or file.has_clue("city_alibi") or file.has_clue("inn_drink"):
		var inn := "Ask who was here the night Ada died. The centre mat leads to the quay."
		if s.has_flag("ded_alibi") and not s.has_flag("lettie_truth"):
			inn = "Ask Lettie about the drink. Why say she was in the city?"
		elif key:
			inn = "Stairs on the right for Room Three. The centre mat leads back to the quay."
		notes.append(_place("inn", "The Drowned Lantern", inn))
	if key or room:
		notes.append(_place("inn_room", "Room Three",
				"Upstairs at the Lantern. A rest here will heal the whole party."))
	if s.map == "marsh" or s.has_flag("marsh_arrived") or s.has_flag("quay_steps_searched"):
		var marsh := "Follow the road east past Gull's steps. The path winds through the reeds."
		if not s.has_flag("marsh_arrived") and not s.has_flag("gate_open") and not file.has_clue("ada_note"):
			marsh = "Ada's desk first. Then the east road past the steps."
		elif s.has_flag("marsh_star"):
			marsh = "The search for Nell reached the tide gauge. There's a star in the wood."
		elif s.has_flag("gate_open"):
			marsh = "Past the gate there's an old tide gauge. I remember standing there."
		elif s.has_flag("marsh_arrived"):
			marsh = "Follow the lamps across the boards to the cannery gate."
		if s.has_flag("saw_mitten"):
			marsh = "A child's mitten muffled the bell. No name. I can't say it was Nell's."
		notes.append(_place("marsh", "Salt marsh", marsh))
	if s.has_flag("gate_open") or s.map in ["cannery","office"]:
		var yard := "Take the boards east of the tide gauge to reach the cannery."
		if s.has_flag("met_pike"):
			yard = "Pike is guarding the yard."
		if file.has_clue("early_report"):
			yard = "Past Pike, the office is on the right. Rest by the tea under the awning."
		notes.append(_place("cannery", "Coyle's cannery", yard))
	if s.map == "office" or s.has_flag("ring_won"):
		var office := "A light over the desk. The door out is by the mat."
		if file.has_clue("ledger"):
			office = "One vet bill entered twice. What was Pike paid for?"
		if s.has_flag("ded_payoff"):
			office = "Back to the ledger. Look closely at the slip itself."
		if s.has_flag("found_watch_page"):
			office = "Ferris's missing page was behind the payment slip. Will the torn edges match?"
		if s.has_flag("chapter1_complete"):
			office = "Open the ledger to begin The Paper Trail."
		if s.has_flag("fund_request"):
			office = "Harrow signed my request for the fund's accounts. I copied the entry."
		if s.has_flag("chapter_two_done"):
			office = "Be at the practice when it opens. Who from the council wants Ada's things?"
		notes.append(_place("office", "Weigh office", office))
	_chapter_two(s, notes)
	return notes


## The Paper Trail's places. Wherever the chapter goes next says how to get on.
static func _chapter_two(s: GameStateData, notes: Array[Dictionary]) -> void:
	if not ChapterTwo.active(s):
		return
	var next := ChapterTwo.step(s)
	if s.has_flag("chapter_two_done"):
		next = preload("res://world/chapter_three.gd").destination(s)
		if s.map in ["fire_city", "fire_room", "fire_flat"]:
			var city_note: String = next.get("goal", "Waiting for Kit to ring back.")
			if s.has_flag("chapter_four_done"):
				city_note = "Who else was on with you?" if s.has_flag("fire_rota") else "Where were you working that night?"
			notes.append(_place(s.map, PlaceNames.ALL[s.map], city_note))
		if s.has_flag("fire_heard") and s.map != "fire_room":
			notes.append(_place("fire_room", PlaceNames.ALL["fire_room"], "The review is over. They'll send the decision to Greyhallow."))
		for note in notes:
			if note.id == "marsh" and s.has_flag("missing_solved"):
				note.text = "Three routes, none inside the cannery. Find the search orders and the night shift."
			if note.id == "cottage":
				note.text = "Ada left me the cottage." if s.has_flag("missing_letter_read") else "My letter is in the dresser."
	# The feed room is part of the pen.
	var where: String = {"feed_room": "marsh_pen"}.get(next.get("map", ""), next.get("map", ""))
	var leads := {
		"records": ["County Records", "records_next",
			"Sam Harrow approved Pike's payment. W42 was booked out twice." if s.has_flag("sam_approved")
			else "W42 was booked out twice. Sam is still at his window."],
		"kennels": ["Ada's kennels", "kennels_next",
			"Same name on both reports. Kit will ask Mum for the old driver's number." if s.has_flag("sale_recorded")
			else "Ada's books are in the kennel office. A rest by her kettle heals the party."],
		"marsh_road": ["Marsh Road", "marsh_lead", "The driver didn't sign for W42. Wild animals forage along the road."],
		"marsh_pen": ["The holding pen", "pen_open", "W42 went to the vet's for observation. Kit signed the transfer."],
		"kit_home": ["Kit's house", "kit_home_next", "Kit's mum works nights too. The pups are in a basket by the stove."],
	}
	if s.has_flag("missing_homes"):
		leads.barney_home = ["Barney's home", "missing_homes", "Kit copied Ada's list of homes that can take an animal at short notice. Three marked full."]
	elif s.map == "barney_home":
		leads.barney_home = ["Barney's home", "missing_trust_done", "Barney has a permanent home here."]
	if s.has_flag("missing_office"):
		leads.kennels[2] = "Kit left a message for the van driver with the ferry office."
		if s.has_flag("missing_practice_done"):
			var ferry_note := "Kit left the kennel number for Coyle's old van driver. His name is on both reports."
			if s.has_flag("trust_cards_reports"):
				ferry_note = "The former driver denied signing 3 and 11 April. The vehicle log shows his van stayed on the island both days."
			elif s.has_flag("trust_cards_ear"):
				ferry_note = "The former driver rang back and denied signing either April report. Check his run sheets at the quay."
			notes.append(_place("ferry_office", "Island ferry office", ferry_note))
		leads.west_road = ["West Road", "missing_office", "Take the signpost by the water at the west end of the quay."]
		leads.practice = ["Veterinary practice", "missing_office", "The vet kept the collar. Bill 906 was paid once. County reply pending."]
		if s.has_flag("missing_barney"):
			leads.kennels[2] = "K03 was Barney. The vet rang with his new address."
		if s.has_flag("missing_practice_done"):
			leads.west_road[2] = "A yellow thread under the lining. The photograph shows where it caught."
	if s.has_flag("missing_stitches"):
		leads.kennels[2] = "Grace recognised her small stitches. Ada sewed the scrap into the coat."
	if s.has_flag("trust_signed"):
		leads.kennels[2] = "Kit signed her statement. Look through the May ledger and ward cards in her drawer here."
	elif s.has_flag("trust_callback"):
		leads.kennels[2] = "The dog is safe with Kit. The woman is bringing a ramp to collect him."
	elif s.has_flag("fire_waiting"):
		leads.kennels[2] = "The long-legged dog hasn't arrived. Kit will ring the gatehouse, then call the woman back."
	elif s.has_flag("fire_calls"):
		leads.kennels[2] = "Kit will ring the flat from work tonight."
		if s.has_flag("fire_helped"):
			leads.kennels[2] += " The tall gate is up. Ring twice."
	if s.has_flag("fire_photo") and leads.has("barney_home"):
		leads.barney_home[2] = "Barney's puppy picture is on the fridge."
	if s.has_flag("missing_poster"):
		leads.records[2] = "Nell's first poster lists a blue cardigan and grey socks. Nothing about her hair."
	if s.has_flag("trust_signed"):
		leads.records[2] = "Finish comparing the two vouchers for bill 906 at County Records." \
				if s.has_flag("trust_bill_opened") \
				else "Collect the county treasurer's reply on bill 906 at County Records."
		if leads.has("practice"):
			if s.has_flag("trust_nell_steps_done") and s.has_flag("trust_nell_counter_done"):
				leads.practice[2] = "Check the emergency treatment daybook at Greyhallow Practice for 14 August."
			elif s.has_flag("trust_bill_opened"):
				leads.practice[2] = "The vet kept the collar and confirmed bill 906 was paid once."
			else:
				leads.practice[2] = "The vet kept the collar and confirmed bill 906 was paid once. The county's reply is waiting at County Records."
	if s.has_flag("trust_bill_done"):
		leads.records[2] = "Bill 906 was reimbursed twice (transfers 2146 and 2381). Mrs Vale's week was blank. Kit copied blue ticket 318."
	elif s.has_flag("trust_vale_done"):
		leads.records[2] = "Bill 906 was reimbursed twice. Mrs Vale's arrivals book is blank for the week Coyle claimed. Check back at the works ledge."
	elif s.has_flag("trust_bill_paid"):
		leads.records[2] = "Bill 906 paid once to the practice, reimbursed twice to Coyle (2146 and 2381). Walk with Kit to Mrs Vale's house."
	if s.has_flag("trust_vale_done") or s.map == "vale_home":
		leads.vale_home = ["Mrs Vale's house", "trust_vale_done",
				"Arrivals book blank for the week Coyle claimed seven nights. She was in hospital."]
	if s.has_flag("trust_nell_done") and leads.has("practice"):
		leads.practice[2] = "14 August daybook: M. Croft treated K03 (Barney) in the lower ward. Nothing on the page mentions Nell."
	if s.has_flag("chapter_five_done"):
		var fam := "above the bakery" if s.has_flag("trust_family_blue") else "by the school"
		leads.kennels[2] = "Kit told me about the shift swap. We rang the family %s; Ada's green blanket is still with them." % fam
		if not s.has_flag("trust_other_family_rang"):
			var other := "by the school" if s.has_flag("trust_family_blue") else "above the bakery"
			leads.kennels[2] += " Kit still has the number for the family %s." % other
	elif s.has_flag("trust_signed") and preload("res://world/chapter_five.gd").ready_to_close(s):
		leads.kennels[2] = "Meet Kit at the kennels to make the call after tea."
	elif s.has_flag("trust_cards_done"):
		var fam := "above the bakery" if s.has_flag("trust_family_blue") else "by the school"
		leads.kennels[2] = "Torn ear disputed, April driver on the island both days, and cancelled orders matched. Ring the family %s after tea once the other leads are done." % fam
	elif s.has_flag("trust_cards_reports"):
		leads.kennels[2] = "Former driver denies signing 3 and 11 April; his van stayed on the island. Meet Kit at Ada's cottage with the timetable."
	elif s.has_flag("trust_cards_ear"):
		leads.kennels[2] = "Family surrendered their dog healthy on Tuesday, not Friday. Check the former driver's April run sheets on the quay."
	elif s.has_flag("trust_cards_family"):
		leads.kennels[2] = "The torn-ear dog's family say Coyle collected him healthy. Go back to Kit when she's off the phone."
	if s.has_flag("trust_signed"):
		# Chapter 5 pins every active lead simultaneously so the player chooses the order.
		for note in notes:
			match note.id:
				"harbour":
					if not s.has_flag("tug_done") and s.has_flag("trust_cards_ear") and not s.has_flag("trust_cards_reports"):
						note.text = "Meet the fishing crew and Tug below the kennels, and check the April run sheets with the ferry clerk."
					elif not s.has_flag("tug_done"):
						note.text = "Meet the fishing crew and Tug on the quay below the kennels."
					elif s.has_flag("trust_cards_ear") and not s.has_flag("trust_cards_reports"):
						note.text = "Check the April run sheets against the ferry clerk's vehicle log on the quay."
					else:
						note.text = "Tug walked up from the quay with us. The crew still bring his Friday fish."
				"cottage":
					if s.has_flag("trust_cards_reports") and not s.has_flag("trust_cards_done"):
						note.text = "Meet Kit at Ada's kitchen table to match the timetable against Barney's fridge list."
					elif s.has_flag("trust_cards_done"):
						note.text = "Ada's order book matched the cancelled calls to Barney's fridge list. She was giving up breeding."
					else:
						note.text = "Ada left me the cottage. Friends who aren't travelling rest here."
				"cannery":
					if s.has_flag("trust_nell_done"):
						note.text = "Lane and I found the bend where the yard wall hides the cannery steps. Lane never knew."
					elif s.has_flag("trust_nell_steps_done") and s.has_flag("trust_nell_counter_done"):
						note.text = "Blind spot marked and 14 August shift sheet copied. Check the daybook at Greyhallow Practice."
					elif s.has_flag("trust_nell_steps_done"):
						note.text = "Marked the blind spot behind the wall with Lane. Check the summer shift binder inside the weigh office."
					else:
						note.text = "Ask Lane by the cannery steps about the night Nell disappeared."
					if s.has_flag("trust_lad_card"):
						note.text += " Coyle's lad had a new ward card: \"van door\", initialled C."
				"office":
					if s.has_flag("trust_nell_done"):
						note.text = "The 14 August shift sheet puts Lane on the quay and M. Croft in the ward."
					elif s.has_flag("trust_nell_steps_done") and s.has_flag("trust_nell_counter_done"):
						note.text = "14 August shift sheet copied: Lane and M. Croft worked nights. Check the daybook at Greyhallow Practice."
					elif s.has_flag("trust_nell_counter_done"):
						note.text = "Copied the 14 August shift sheet (Lane and M. Croft). Meet Lane outside by the cannery steps."
					else:
						note.text = "Check the 14 August shift binder with Lane in the weigh office."
		where = "vale_home" if s.map == "vale_home" else ""
	if s.has_flag("knew_started"):
		where = next.get("map", "")
		if s.has_flag("chapter_six_done"):
			leads.kennels[2] = "Kit put Ada's letter in the drawer and K72's picture up by the phone."
		elif s.has_flag("knew_called"):
			leads.kennels[2] = "Kit showed me K72's photograph. I rang Grace from the desk with both names."
		elif s.has_flag("knew_letter"):
			leads.kennels[2] = "Ada found K72's family before she died. Ring Grace from the desk."
		else:
			leads.kennels[2] = "Kit still has Ada's letter sealed. Meet her at the washhouse door."
		if not s.has_flag("trust_other_family_rang"):
			var other := "by the school" if s.has_flag("trust_family_blue") else "above the bakery"
			leads.kennels[2] += " Kit still has the number for the family %s." % other
		if s.has_flag("home_kit"):
			leads.kennels[2] = "The washhouse stays free for emergencies." if s.has_flag("home_open") else "Kit is handing the list to the independent pen."
		if s.has_flag("knew_latch"):
			leads.records[2] = "Sam approved a new latch for the yard gate. No fitting date on the claim."
		elif s.has_flag("knew_called"):
			leads.records[2] = "Check the old repair claims for the yard gate."
		if s.has_flag("knew_account"):
			var grace_place := "Grace asked me to come round after I spoke to Croft."
			if s.has_flag("chapter_six_done"):
				grace_place = "She marked the gate on the map she kept for ten years."
			elif s.has_flag("knew_told"):
				grace_place = "Grace asked to see the yard gate."
			leads.grace_home = ["Grace's house", "knew_account", grace_place]
		for note in notes:
			if note.id == "office" and s.has_flag("knew_called"):
				note.text = "Compare the staffing agreement with the night shift sheet."
				if s.has_flag("knew_staff"):
					note.text = "Two ward staff approved. Only Croft on the ward sheet for 14 August."
			if note.id == "cannery" and s.has_flag("knew_account"):
				note.text = "Croft worked both floors alone. The gate was tied with washing line."
				if s.has_flag("trust_lad_card"):
					note.text += " Coyle's lad had a new ward card: \"van door\", initialled C."
			if note.id == "marsh":
				if s.has_flag("knew_account"):
					note.text = "Croft saw Coyle carry Nell out of the yard towards the marsh path. Where he went after is still open."
					if s.has_flag("home_memorial"):
						note.text = "County police are searching the marsh path for Nell. Meet Grace at the gate at seven."
				else:
					note.text = "Lane lost sight of the steps on the walk to the bridge."
	for id in leads:
		var lead: Array = leads[id]
		if s.has_flag(lead[1]) or where == id:
			notes.append(_place(id, lead[0], next.goal if where == id else lead[2]))
	# Chapter 1's places carry the next step when it happens there.
	for note in notes:
		if note.id == "harbour" and s.has_flag("light_vote"):
			note.text = "Grace chose the bench west of the pier for Nell." if s.has_flag("home_memorial") else "The independent pen and practice took over care."
		if note.id == "cottage" and s.has_flag("home_walk"):
			note.text = "I found Ada's note under the lining of the biscuit tin."
		if note.id == where and not leads.has(note.id):
			note.text = next.goal
