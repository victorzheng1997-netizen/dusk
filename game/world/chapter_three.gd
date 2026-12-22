extends RefCounted
## The Missing. The cottage and West Road start scenes on entry.
## The player can revisit the other rooms without repeating a conversation.

const Fire := preload("res://world/chapter_four.gd")
const MP := preload("res://core/missing_progress.gd")


static func destination(s: GameStateData) -> Dictionary:
	if s.has_flag(MP.DONE):
		return Fire.destination(s)
	if not MP.active(s):
		return {}
	if not s.has_flag(MP.STARTED):
		return {"map": "cottage", "scene": "missing_offer", "goal": "Talk to Wick to start Chapter 3."}
	match MP.step(s):
		"morning":
			var job := MP.morning_job(s)
			if job == "feed" and s.has_flag("missing_awake"):
				return {"map": "kit_home", "scene": "missing_pups", "goal": "Help Mum feed the pups at Kit's house on the top terrace."}
			return {"map": "cottage", "scene": "missing_wake" if job == "feed" else "missing_" + job,
				"goal": "Back to Ada's cottage before the vet opens."}
		"letter":
			return {"map": "cottage", "scene": "missing_letter", "goal": "Back to the cottage. My letter's still in the dresser."}
		"ring_grace":
			return {"map": "cottage", "scene": "missing_call", "goal": "Ring Grace from the cottage."}
		"office":
			return {"map": "kennels", "scene": "missing_office", "goal": "Meet Kit in the kennel office. The gate's beside Ada's cottage."}
		"practice":
			var pending := []
			if not s.has_flag(MP.COLLAR_CHECKED):
				pending.append("Check the collar.")
			if not s.has_flag(MP.BILL_DATED):
				pending.append("Ask about bill 906.")
			elif not s.has_flag(MP.TRANSFERS_REQUESTED):
				pending.append("Use the practice phone to ring the county treasurer.")
			return {"map": "practice", "scene": "missing_vet", "goal": " ".join(pending)}
		"depart":
			return {"map": "west_road", "scene": "missing_outside", "goal": "Show Kit the photograph outside the practice."}
		"cupboard":
			return {"map": "kennels", "scene": "missing_cupboard", "goal": "Meet Kit in the kennel office to look at Ada's coat."}
		"trust":
			return {"map": "kennels", "scene": "missing_trust", "goal": "We've got Barney's address. Talk to Kit in the office."}
		"visit":
			return {"map": "kennels", "scene": "missing_trip", "goal": "Talk to Kit to visit Barney outside Greyhallow."}
		"fridge":
			return {"map": "barney_home", "scene": "missing_fridge", "goal": "Check the list on the fridge with Kit."}
		"leave":
			return {"map": "barney_home", "scene": "missing_gate", "goal": "Use the front door to head back with Kit."}
		"grace":
			return {"map": "kennels", "scene": "missing_sewing", "goal": "Show Grace the stitching at the kennel office."}
		"records":
			return {"map": "records", "scene": "missing_window", "goal": "Meet Grace at Sam's window at County Records, west of the quay."}
		"gauge":
			return {"map": "marsh", "scene": "missing_search", "goal": "Meet Grace by the tide gauge just before the works."}
		"homeward":
			return {"map": "cottage", "scene": "missing_kitchen", "goal": "Take the copied map home to Ada's cottage."}
	return {}


## Wick stays outside with Kit through the consultation. Called before the
## curtain lifts, so she's already there when Rook comes out.
static func setup(room: Harbour) -> void:
	if room.map_id == "west_road" and Game.state.has_flag(MP.OFFICE_DONE) and MP.can_depart(Game.state):
		wick_waits(room)


static func wick_waits(room: Harbour) -> void:
	var wick := room.wick
	wick.global_position = Vector3(-3.04, 0, -0.52)
	wick.story_mark = wick.global_position
	wick.reset_physics_interpolation()
	wick.face_toward(Vector3(-3.1, 0, -0.84))


static func arrive(room: Harbour) -> bool:
	var s := Game.state
	if s.has_flag(MP.DONE):
		return Fire.arrive(room)
	if room.map_id == "barney_home":
		if s.has_flag(MP.VISIT_DONE):
			_travel(room, "kennels")
			return true
		if MP.step(s) == "visit":
			room.play_scene("missing_doorway")
			return true
	if room.map_id == "kennels" and s.has_flag(MP.VISIT_DONE) and not s.has_flag("missing_returned"):
		room.play_scene("missing_return")
		return true
	if room.map_id == "west_road" and s.has_flag(MP.OFFICE_DONE):
		if MP.can_depart(s):
			room.play_scene("missing_outside")
			return true
		if not s.has_flag("missing_arrived"):
			room.play_scene("missing_front")
			return true
	if room.map_id != "cottage" or not s.has_flag(MP.STARTED):
		return false
	var next := destination(s)
	if next.get("map") != "cottage":
		return false
	room.play_scene(next.scene)
	return true


static func scene_for(map: String, label: String) -> String:
	var s := Game.state
	if s.has_flag(MP.DONE):
		var scene := Fire.scene_for(map, label)
		if scene != "":
			return scene
	if not MP.active(s):
		return ""
	var next := destination(s)
	if not s.has_flag(MP.STARTED):
		return "missing_offer" if label in ["wick_idle", "paper_phone"] else ""
	if s.has_flag(MP.SOLVED):
		if map == "marsh" and label == "tide_staff":
			return "missing_copy"
		if label == "wick_idle":
			return "missing_walk" if s.has_flag(MP.DONE) else "missing_homeward"
	if label == "missing_guide" and next.get("map") == map:
		return next.scene
	if map == "records" and label == "paper_sam" and next.get("map") == map:
		return next.scene
	if map == "marsh" and label == "tide_staff" and next.get("map") == map:
		return next.scene
	if map == "kennels" and label in ["paper_kit", "kennel_books"]:
		if s.has_flag(MP.VISIT_DONE) and label == "paper_kit":
			match next.get("map"):
				"records": return "missing_kit_records"
				"marsh": return "missing_kit_gauge"
		if next.get("map") == map:
			return next.scene
		if s.has_flag(MP.IDENTIFIED):
			return "missing_picture"
		if s.has_flag(MP.OFFICE_DONE):
			return "missing_reports"
	if map == "barney_home":
		return ""
	if label == "wick_idle" and s.has_flag(MP.IDENTIFIED):
		match next.get("map"):
			"records": return "missing_records_hint"
			"marsh": return "missing_gauge_hint"
		if next.get("scene") == "missing_sewing":
			return "missing_grace_hint"
		return "missing_away"
	if map == "kit_home" and label in ["kit_pups", "paper_mum"]:
		if next.get("map") == map:
			return next.scene
		if s.has_flag(MP.EARLY_FEED) and s.has_flag(MP.MORNING_DONE):
			return "missing_sleeping"
	if label == "wick_idle" or (map == "cottage" and label == "paper_phone"):
		match next.get("map"):
			"kit_home": return "missing_to_pups"
			"kennels": return "missing_back" if s.has_flag(MP.PRACTICE_DONE) else "missing_to_office"
			"practice": return "missing_kit" if map == "west_road" else "missing_west"
			"cottage": return next.scene if map == "cottage" else "missing_home"
	return ""


static func pose(room: Harbour, cue: String) -> void:
	var s := Game.state
	match cue:
		"start": MP.start(s)
		"fed", "pay", "fetch", "shelves": MP.finish_morning(s, cue)
		"letter": MP.read_letter(s)
		"call": MP.ring_grace(s)
		"office": MP.finish_office(s)
		"collar", "bill", "transfers": MP.do_task(s, cue)
		"depart": MP.depart(s)
		"snip", "light": MP.open_hem(s, cue)
		"identify": MP.identify(s, "K03")
		"trust": MP.finish_trust(s)
		"travel": room.set_meta("visit_barney", true)
		"rug": MP.finish_rug(s)
		"homes": MP.copy_list(s)
		"leave": MP.finish_visit(s)
		"stitches": MP.finish_grace(s)
		"poster": MP.finish_records(s)
		"align": MP.align(s)
		"steps", "gauge", "mill": MP.trace(s, cue)
		"across": MP.cross_bridge(s)
		"solve": MP.solve(s)
		"finish": MP.finish(s)


static func after_dialogue(room: Harbour, label: String) -> Array:
	if Game.state.has_flag(MP.DONE):
		return Fire.after_dialogue(room, label)
	if label == "missing_offer" and Game.state.has_flag(MP.STARTED):
		return _door("cottage")
	elif room.has_meta("visit_barney"):
		room.remove_meta("visit_barney")
		return _door("barney_home")
	elif room.map_id == "barney_home" and Game.state.has_flag(MP.VISIT_DONE):
		return _door("kennels")
	return []


static func _travel(room: Harbour, to: String) -> void:
	var curtain := MapPassage.new()
	curtain.name = "MapPassage"
	room.get_tree().root.add_child(curtain)
	curtain._change(room, _door(to))


static func _door(to: String) -> Array:
	var at := Vector3(6, 0, -0.92) if to == "kennels" else Vector3.INF
	return [to, at, Vector2.DOWN if to == "cottage" else Vector2.UP, ""]
