extends RefCounted
## The Cost of Truth. The first unfinished visit drives both the map and the case file.
const VISITS := [
	["cost_started", "kennels", "kennel_books", "cost_offer", "Check the kennel books to start Chapter 7."],
	["cost_testimony", "harbour", "cost_joss", "cost_joss", "Meet the dock worker by the pier steps at first light."],
	["cost_timber", "records", "paper_sam", "cost_dispatch", "Ask for ticket 318 at the County Records counter."],
	["cost_told", "kennels", "kennel_books", "cost_tell", "Talk to Kit in private at the kennel desk."],
	["cost_manifest", "office", "ledger", "cost_manifest", "Check the driver's list at the weigh office desk."],
	["cost_finding", "records", "cost_silas", "cost_silas", "Show the timber order to Mayor Harrow at County Records."],
	["cost_pike", "harbour", "cost_pike", "cost_pike", "Take the signed finding and the manifest to Pike on the quay."],
	["cost_decided", "kennels", "kennel_books", "cost_choice", "Go back to Kit at the kennel desk to arrange the rescue."],
]


static func destination(s: GameStateData) -> Dictionary:
	if not s.has_flag("chapter_six_done") or s.has_flag("chapter_seven_done"):
		return {}
	for visit: Array in VISITS:
		if not s.has_flag(visit[0]):
			return {"map": visit[1], "scene": visit[2], "label": visit[3], "goal": visit[4]}
	var van := s.has_flag("cost_van")
	var clear := s.has_flag("cost_clear")
	var goal := "Meet Kit at the ferry slip on the quay." if van else "Help the crew at the cannery steps."
	if clear:
		goal = "Confront Coyle at the ferry slip." if van else "Get the last carrier past the foreman at the cannery."
	return {"map": "harbour" if van else "cannery", "scene": "cost_ramp",
			"label": "cost_finale" if clear else "cost_ramp", "goal": goal}


static func scene_for(map: String, label: String) -> String:
	var next := destination(Game.state)
	if label == "wick_idle":
		if next.is_empty():
			return "cost_home"
		if next.label == "cost_offer" and map == "kennels":
			return "cost_offer"
		return "cost_hint"
	if map == "records" and label == "cost_clerk":
		label = "paper_sam"
	elif map == "office" and label == "cost_office_kit":
		label = "ledger"
	elif label in ["cost_ramp_kit", "cost_crew"]:
		label = "cost_ramp"
	if not next.is_empty() and next.map == map and (label == next.scene or
			(map == "kennels" and label == "paper_kit")):
		return next.label
	if label.begins_with("cost_"):
		return "cost_home" if next.is_empty() else "cost_hint"
	if Game.state.has_flag("cost_started"):
		if map == "kennels" and label == "paper_kit":
			return "cost_kit"
		if map == "records" and label == "paper_sam" or map == "office" and label == "ledger":
			return "cost_home" if next.is_empty() else "cost_hint"
	return ""
