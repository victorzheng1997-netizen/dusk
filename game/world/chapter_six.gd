extends RefCounted
## What Ada Knew. The two records are independent. The account and Grace's
## visit are separate checkpoints so neither conversation needs to replay.

static func destination(s: GameStateData) -> Dictionary:
	if not s.has_flag("chapter_five_done") or s.has_flag("chapter_six_done"):
		return {}
	if not s.has_flag("knew_started"):
		return {"map": "kennels", "scene": "kennel_books", "goal": "At the kennels, talk to Wick or check the books to start Chapter 6."}
	if not s.has_flag("knew_letter"):
		return {"map": "kennels", "scene": "kennel_washhouse", "goal": "Read Ada's letter with Kit at the washhouse door."}
	if not s.has_flag("knew_called"):
		return {"map": "kennels", "scene": "kennel_books", "goal": "Ring Grace from the kennel desk."}
	if not s.has_flag("knew_latch"):
		return {"map": "records", "scene": "paper_sam", "goal": "Ask at County Records about repairs to the yard gate."}
	if not s.has_flag("knew_staff"):
		return {"map": "office", "scene": "ledger", "goal": "Check the staffing agreement at the weigh office desk."}
	if not s.has_flag("knew_account"):
		return {"map": "cannery", "scene": "knew_croft", "goal": "Meet Kit and the ward worker by the cannery steps."}
	if s.map == "grace_home":
		if s.has_flag("knew_told"):
			return {"map": "grace_home", "scene": "grace_out", "goal": "Take Grace back to the works through the front door."}
		return {"map": "grace_home", "scene": "knew_grace", "goal": "Tell Grace what Croft saw."}
	if not s.has_flag("knew_told"):
		return {"map": "cannery", "scene": "knew_croft", "goal": "Meet at the cannery steps to go to Grace's house."}
	return {"map": "cannery", "scene": "knew_croft", "goal": "Walk with Grace to the gate by the cannery steps."}


static func scene_for(map: String, label: String) -> String:
	var s := Game.state
	if label == "wick_idle":
		if not s.has_flag("knew_started"):
			return "knew_offer" if map == "kennels" else "knew_hint"
		return "knew_hint"
	if map == "kennels" and label == "kennel_washhouse" and s.has_flag("knew_started") and not s.has_flag("knew_letter"):
		return "knew_letter"
	if map == "kennels" and label in ["paper_kit", "kennel_books"]:
		if not s.has_flag("knew_started"):
			return "knew_offer" if label == "kennel_books" else "trust_close_done"
		if not s.has_flag("knew_letter"):
			return "knew_letter"
		if label == "paper_kit" and s.has_flag("chapter_six_done"):
			return "knew_done"
		return "knew_phone"
	if map == "grace_home" and label in ["knew_grace", "knew_grace_kit"]:
		return "knew_grace"
	if map == "cannery" and label == "knew_croft":
		if s.has_flag("chapter_six_done"):
			return "knew_hint"
		if s.has_flag("knew_told"):
			return "knew_walk"
		return "knew_croft" if s.has_flag("knew_latch") and s.has_flag("knew_staff") else "knew_hint"
	if s.has_flag("knew_called"):
		if map == "records" and label == "paper_sam":
			return "knew_latch"
		if map == "office" and label == "ledger":
			return "knew_staff"
	return ""


static func after_dialogue(room: Harbour, label: String) -> void:
	var s := Game.state
	if label == "knew_croft" and s.has_flag("knew_account") and not s.has_flag("knew_told"):
		_leave(room, ["grace_home", Vector3.INF, Vector2.UP, ""])
	elif label == "knew_grace" and s.has_flag("knew_told") and not s.has_flag("chapter_six_done"):
		# Rook has already opened the door or given Grace an arm. Go straight
		# out to the works. The front door stays for a save made inside.
		_leave(room, MapPassage.DOORS.grace_out)
	elif label.begins_with("knew_"):
		var next := destination(Game.state)
		if not next.is_empty():
			Game.post_notice(next.goal)


static func _leave(room: Harbour, door: Array) -> void:
	var curtain := MapPassage.new()
	curtain.name = "MapPassage"
	room.get_tree().root.add_child(curtain)
	curtain._change(room, door)
