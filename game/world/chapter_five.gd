extends RefCounted
## Chapter 5, The People We Trust, after Kit signs her statement on Friday
## morning. Tug and the three investigations can be completed in any order;
## destination() suggests a clear next step for the case file and bots while
## keeping every lead open.


static func ready_to_close(s: GameStateData) -> bool:
	return s.has_flag("tug_done") and s.has_flag("trust_bill_done") \
		and s.has_flag("trust_cards_done") and s.has_flag("trust_nell_done")


static func destination(s: GameStateData) -> Dictionary:
	if not s.has_flag("trust_signed") or s.has_flag("chapter_five_done"):
		return {}
	if s.map == "vale_home":
		if not s.has_flag("trust_vale_done"):
			return {"map": "vale_home", "scene": "trust_vale", "goal": "Ask Mrs Vale about the week Coyle claimed."}
		return {"map": "vale_home", "scene": "vale_out", "goal": "Head back to County Records."}
	if not s.has_flag("tug_done"):
		return {"map": "harbour", "scene": "spar_tug", "goal": "Meet the fishing crew on the quay below the kennels."}
	if not s.has_flag("trust_nell_done"):
		if s.has_flag("trust_nell_steps_done") and s.has_flag("trust_nell_counter_done"):
			return {"map": "practice", "scene": "missing_desk", "goal": "Check the emergency treatment book at Greyhallow Practice for 14 August."}
		if s.has_flag("fire_rota") and not s.has_flag("trust_nell_counter_done"):
			return {"map": "office", "scene": "trust_lane_counter", "goal": "Check the old shift sheets with Lane in Coyle's weigh office."}
		if not s.has_flag("trust_nell_steps_done"):
			return {"map": "cannery", "scene": "trust_lane_steps", "goal": "Meet Lane at the cannery steps with Grace's search map."}
		return {"map": "office", "scene": "trust_lane_counter", "goal": "Check the old shift sheets with Lane in Coyle's weigh office."}
	if not s.has_flag("trust_bill_done"):
		if s.has_flag("trust_vale_done"):
			return {"map": "records", "scene": "paper_worker", "goal": "Talk to the dock worker by the works ledge at County Records."}
		if s.has_flag("trust_bill_paid"):
			return {"map": "records", "scene": "paper_sam", "goal": "Walk with Kit from County Records to Mrs Vale's house."}
		return {"map": "records", "scene": "paper_sam", "goal": "Collect the treasurer's reply on bill 906 at County Records."}
	if not s.has_flag("trust_cards_done"):
		if s.has_flag("trust_cards_reports"):
			return {"map": "cottage", "scene": "paper_kit", "goal": "Check the timetable with Kit at Ada's cottage."}
		if s.has_flag("trust_cards_ear"):
			return {"map": "harbour", "scene": "trust_ferry", "goal": "Check the April run sheets against the ferry vehicle log on the quay."}
		return {"map": "kennels", "scene": "paper_kit", "goal": "Look through the May ledger and ward cards with Kit at the kennels."}
	return {"map": "kennels", "scene": "paper_kit", "goal": "Meet Kit at the kennels to make the call after tea."}


static func arrive(_room: Harbour) -> bool:
	return false


static func scene_for(map: String, label: String) -> String:
	var s := Game.state
	if not s.has_flag("trust_signed"):
		return ""
	if label == "trust_deckhand":
		return "spar_tug"
	if map == "records":
		if label == "paper_sam":
			return "trust_bill_counter" if not s.has_flag("trust_bill_done") else "trust_bill_counter_done"
		if label == "paper_worker":
			if s.has_flag("trust_vale_done") and not s.has_flag("trust_bill_done"):
				return "trust_worker_ticket"
			if s.has_flag("trust_bill_done"):
				return "trust_worker_done"
		if label == "paper_kit" and not s.has_flag("trust_bill_done"):
			return "trust_bill_counter"
	elif map == "vale_home":
		if label == "trust_vale":
			return "trust_vale_visit"
		if label == "trust_vale_kit":
			return "trust_vale_kit"
	elif map == "kennels" and label in ["paper_kit", "kennel_books"]:
		if s.has_flag("chapter_five_done"):
			return "trust_close_done"
		if ready_to_close(s):
			return "trust_close"
		if not s.has_flag("trust_cards_done"):
			return "trust_cards_kennels"
		return "trust_kit_waiting"
	elif map == "harbour" and label == "trust_ferry":
		return "trust_ferry_office"
	elif map == "cottage" and label == "paper_kit":
		return "trust_kitchen_table"
	elif map == "cannery" and label == "trust_lane_steps":
		return "trust_nell_steps"
	elif map == "office" and label in ["trust_lane_counter", "ledger"]:
		return "trust_nell_counter" if not s.has_flag("trust_nell_done") else "trust_nell_binder_closed"
	elif map == "practice" and label in ["missing_vet", "missing_desk"]:
		if s.has_flag("trust_nell_steps_done") and s.has_flag("trust_nell_counter_done"):
			return "trust_nell_practice"
		return "trust_nell_practice_early"
	if label == "wick_idle" or (map == "cottage" and label == "paper_phone"):
		return "trust_after_tug" if s.has_flag("tug_done") else "trust_quay_hint"
	return ""


static func after_dialogue(room: Harbour, label: String) -> Array:
	var s := Game.state
	if not s.has_flag("trust_signed"):
		return []
	if label == "trust_vale_visit" and s.has_flag("trust_vale_done"):
		Game.post_notice("Head back to County Records.")
	elif label == "trust_cards_kennels" and s.has_flag("trust_cards_family") and not s.has_flag("trust_cards_ear"):
		Game.post_notice("Go back to Kit when she's off the phone.")
	elif label in ["trust_cards_kennels", "trust_ferry_office"] and s.has_flag("trust_cards_reports") and not s.has_flag("trust_cards_done"):
		Game.post_notice("Take the timetable to Kit at Ada's cottage.")
	elif label == "trust_cards_kennels" and s.has_flag("trust_cards_ear") and not s.has_flag("trust_cards_reports"):
		Game.post_notice("Check the April run sheets with the ferry clerk on the quay.")
	elif label in ["trust_nell_steps", "trust_nell_counter"] \
			and s.has_flag("trust_nell_steps_done") and s.has_flag("trust_nell_counter_done") \
			and not s.has_flag("trust_nell_done"):
		Game.post_notice("Check the emergency daybook at Greyhallow Practice.")
	elif label == "trust_nell_steps" and s.has_flag("trust_nell_steps_done") and not s.has_flag("trust_nell_counter_done"):
		Game.post_notice("Check the old shift sheets with Lane in the weigh office.")
	elif label == "trust_nell_counter" and s.has_flag("trust_nell_counter_done") and not s.has_flag("trust_nell_steps_done"):
		Game.post_notice("Meet Lane outside by the cannery steps.")
	elif ready_to_close(s) and not s.has_flag("chapter_five_done") and label != "trust_close":
		Game.post_notice("Meet Kit back at the kennels.")
	if room.has_meta("trust_trip"):
		var to: String = room.get_meta("trust_trip")
		room.remove_meta("trust_trip")
		return [to, Vector3.INF, Vector2.UP, ""] if not to.is_empty() else []
	return []
