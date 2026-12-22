extends RefCounted
## The Fire. Chapter 3 owns the evening walk until the player accepts.
## Hearing checkpoints resume at the last question. Travel requests stay on the departing room.

const Eight := preload("res://world/chapter_eight.gd")
const Seven := preload("res://world/chapter_seven.gd")
const Six := preload("res://world/chapter_six.gd")
const Five := preload("res://world/chapter_five.gd")


static func destination(s: GameStateData) -> Dictionary:
	if not s.has_flag("chapter_three_done"):
		return {}
	if s.has_flag("chapter_six_done"):
		return Eight.destination(s) if s.has_flag("chapter_seven_done") else Seven.destination(s)
	if s.has_flag("chapter_five_done"):
		return Six.destination(s)
	if s.has_flag("trust_signed"):
		return Five.destination(s)
	if s.has_flag("trust_friday"):
		return {"map": "kennels", "scene": "trust_morning", "goal": "Meet Kit by the kennel gate."}
	if s.has_flag("trust_callback"):
		return {"map": "fire_flat", "scene": "trust_goodnight", "goal": "Talk to Wick to take the first bus home."}
	if not s.has_flag("fire_started"):
		return {"map": "cottage", "scene": "fire_offer", "goal": "Talk to Wick to start Chapter 4."}
	if not s.has_flag("fire_notice"):
		return {"map": "cottage", "scene": "fire_morning", "goal": "Check the hearing notice at Ada's cottage."}
	if s.has_flag("fire_noise") and not s.has_flag("fire_calls"):
		return {"map": "kennels", "scene": "fire_mouse", "goal": "See who's in the washing by the kennel washhouse."}
	if not s.has_flag("fire_calls"):
		return {"map": "kennels", "scene": "fire_kennels", "goal": "Meet Kit in the kennel office beside Ada's cottage."}
	if s.map == "fire_city":
		if s.has_flag("fire_heard"):
			return {"map": s.map, "scene": "fire_door", "goal": "Go home to number 6, just east of the lane."}
		return {"map": s.map, "scene": "fire_lane", "goal": "Take the lane left of number 6 to the station."}
	if s.map == "fire_room":
		return {"map": s.map, "scene": "fire_hearing", "goal": "Compare the report with the witness interview."}
	if s.map == "fire_flat":
		if s.has_flag("chapter_four_done"):
			return {}
		return {"map": s.map, "scene": "fire_notebook", "goal": "Check the notebook by the window."}
	if s.map == "barney_home":
		return {"map": "barney_home", "scene": "fire_leave", "goal": "Leave by the front door for the bus."}
	if s.has_flag("fire_bus"):
		return {"map": "west_road", "scene": "fire_wait", "goal": "Waiting for the city bus. Talk to Wick on West Road to board."}
	return {"map": "west_road", "scene": "fire_fork", "goal": "Take the signpost at the west end of the quay for the bus."}


static func arrive(room: Harbour) -> bool:
	var s := Game.state
	if not s.has_flag("fire_started"):
		return false
	if s.has_flag("trust_signed"):
		return Five.arrive(room)
	if s.has_flag("trust_friday"):
		if room.map_id == "fire_flat":
			_travel(room, "kennels")
			return true
		if room.map_id == "kennels" and not s.has_flag("trust_signed"):
			room.play_scene("trust_morning")
			return true
		return false
	match room.map_id:
		"fire_city":
			if s.has_flag("fire_heard"):
				if not s.has_flag("fire_outside"):
					room.play_scene("fire_steps")
					return true
			elif not s.has_flag("fire_arrived"):
				room.play_scene("fire_street")
				return true
		"fire_room":
			if s.has_flag("fire_heard"):
				_travel(room, "fire_city")
			else:
				room.play_scene("fire_after_tape" if s.has_flag("fire_played") or s.has_flag("hearing_marked") else "fire_corridor")
			return true
		"fire_flat":
			if not s.has_flag("fire_waiting") and not s.has_flag("chapter_four_done"):
				room.play_scene("fire_evening")
				return true
		"cottage":
			if not s.has_flag("fire_notice"):
				room.play_scene("fire_morning")
				return true
		"west_road":
			if s.has_flag("fire_calls") and not s.has_flag("fire_bus"):
				room.play_scene("fire_fork")
				return true
		"barney_home":
			if not s.has_flag("fire_photo"):
				room.play_scene("fire_photo")
				return true
	return false


static func scene_for(map: String, label: String) -> String:
	var s := Game.state
	if s.has_flag("chapter_seven_done"):
		return Eight.scene_for(map, label)
	var wick := label == "wick_idle" or (map == "cottage" and label == "paper_phone")
	if not s.has_flag("fire_started"):
		return "fire_offer" if wick else ""
	if s.has_flag("trust_signed"):
		if s.has_flag("chapter_five_done"):
			if s.has_flag("chapter_six_done"):
				var seven := Seven.scene_for(map, label)
				if seven != "":
					return seven
			var scene := Six.scene_for(map, label)
			if scene != "":
				return scene
		return Five.scene_for(map, label)
	if map == "fire_city" and wick:
		return "fire_home_hint" if s.has_flag("fire_heard") else "fire_directions"
	if map == "fire_room" and (wick or label == "fire_record"):
		return "fire_after_tape" if s.has_flag("fire_played") else "fire_hearing"
	if map == "fire_flat" and (wick or label == "fire_notebook"):
		if s.has_flag("chapter_four_done"):
			return "trust_goodnight" if s.has_flag("trust_callback") else "trust_offer"
		return "fire_page_hint" if wick else "fire_notebook"
	if map == "barney_home":
		match label:
			"missing_gate": return "fire_leave"
			"missing_fridge": return "fire_look" if not s.has_flag("fire_shoe") else "fire_fridge"
			"missing_carer": return "fire_carer"
			"missing_dog", "wick_idle": return "fire_dog"
	if map == "kennels" and label == "paper_kit":
		if s.has_flag("fire_noise") and not s.has_flag("fire_calls"):
			return "fire_kit_yard"
		return "fire_kennels" if not s.has_flag("fire_calls") else "fire_goodbye"
	if wick:
		if not s.has_flag("fire_notice"):
			return "fire_morning" if map == "cottage" else "fire_home"
		if not s.has_flag("fire_calls"):
			return "fire_yard" if s.has_flag("fire_noise") else "fire_office"
		if map == "west_road":
			return "fire_wait" if s.has_flag("fire_bus") else "fire_fork"
		return "fire_west"
	return ""


static func after_dialogue(room: Harbour, label: String) -> Array:
	if label.begins_with("light_") or (label.begins_with("cost_") and Game.state.has_flag("chapter_seven_done")):
		if label in ["light_hint", "light_visit", "light_books", "light_sam", "light_keys", "light_counter", "light_gauge", "light_copy", "light_records"] or (label == "light_offer" and not Game.state.has_flag("light_started")):
			return []
		var goal := Eight.destination(Game.state)
		if not goal.is_empty():
			Game.post_notice(goal.goal)
		return []
	if label.begins_with("cost_") or label == "knew_walk":
		var next := Seven.destination(Game.state)
		if not next.is_empty():
			Game.post_notice(next.goal)
		return []
	if label.begins_with("knew_"):
		return Six.after_dialogue(room, label)
	if Game.state.has_flag("trust_signed") and label != "trust_morning":
		return Five.after_dialogue(room, label)
	if label == "fire_fork" and Game.state.has_flag("fire_bus"):
		Game.post_notice("Talk to Wick when you're ready to board.")
	elif label == "fire_kennels" and Game.state.has_flag("fire_noise"):
		ChapterTwo.Visitor.walk_kit(room, true)
		Game.post_notice("See who's in the washing by the washhouse.")
	elif label == "fire_mouse" and Game.state.has_flag("fire_calls"):
		ChapterTwo.Visitor.walk_kit(room, false)
	elif label == "fire_steps":
		Game.state.set_flag("fire_outside")
		Game.post_notice("Number 6 is just east of the lane.")
	elif label == "fire_evening":
		Game.post_notice("Check the notebook on the table by the window.")
	elif label == "fire_street":
		Game.post_notice("Left for the station. Right for Alder's Bread.")
	var to := ""
	if label == "trust_goodnight" and Game.state.has_flag("trust_friday"):
		to = "kennels"
	elif label == "trust_morning":
		Game.post_notice("Meet the crew on the quay below the kennels.")
	elif label == "fire_offer" and Game.state.has_flag("fire_started"):
		to = "cottage"
	elif room.has_meta("fire_trip"):
		to = room.get_meta("fire_trip")
		room.remove_meta("fire_trip")
	elif room.map_id == "fire_room" and Game.state.has_flag("fire_heard"):
		to = "fire_city"
	if not to.is_empty():
		return _door(to)
	return []


static func _travel(room: Harbour, to: String) -> void:
	var curtain := MapPassage.new()
	curtain.name = "MapPassage"
	room.get_tree().root.add_child(curtain)
	curtain._change(room, _door(to))


static func _door(to: String) -> Array:
	var at := Vector3.INF
	var face := Vector2.LEFT if to == "west_road" else Vector2.DOWN
	if to == "fire_city" and Game.state.has_flag("fire_heard"):
		at = Vector3(-7, 0, 3.2)
		face = Vector2.RIGHT
	return [to, at, face, ""]
