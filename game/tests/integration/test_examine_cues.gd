extends RefCounted
## The twinkle on things worth a look, and the prompt that floats over them.

const SAVE := "user://test_examine_cues.json"
var tree := Engine.get_main_loop() as SceneTree
var old_state := Game.state
var old_path := Game.save_path


func _open(id: String, flags := []) -> Harbour:
	Game.save_path = SAVE
	Game.busy = false
	Game.new_game()
	for f: String in ["intro_done", "homecoming", "marsh_arrived", "service_done"] + flags:
		Game.state.set_flag(f)
	return _map(id)


func _map(id: String) -> Harbour:
	Game.state.map = id
	var h := (load(Game.map_path(id)) as PackedScene).instantiate() as Harbour
	h.dev_args = PackedStringArray(["--dev-start"])
	tree.root.add_child(h)
	return h


func _done(h: Harbour) -> void:
	h.free()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	Game.state = old_state
	Game.save_path = old_path
	Game.busy = false


func _stand(h: Harbour, spot: Trigger, away: float) -> void:
	h.rook.global_position = Vector3(spot.global_position.x, 0, spot.global_position.z + spot.size.z * 0.5 + away)
	h.rook.face_toward(spot.global_position)


func _spot(h: Harbour, id: String) -> Trigger:
	for t: Trigger in h.triggers():
		if t.trigger_id == id:
			return t
	return null


func _look_at(h: Harbour, label: String) -> void:
	h.dialogue_requested.emit(label)
	for i in 60:
		if not h.dialogue.is_open():
			return
		if h.dialogue.choice_pending():
			h.dialogue.choose(0)
		else:
			h.dialogue.advance()


func test_every_spot_is_either_a_thing_or_a_way_out():
	var things := {}
	for id: String in Game.MAPS.keys() + Game.VISITS.keys():
		var h := _open(id)
		for t: Trigger in h.triggers():
			if t.kind != "examine":
				continue
			var plain: bool = t.trigger_id in ExamineCues.NO_TWINKLE or MapPassage.DOORS.has(t.trigger_id)
			T.ok(ExamineCues.POINTS.has(t.trigger_id) != plain, "%s %s" % [id, t.trigger_id])
			if ExamineCues.POINTS.has(t.trigger_id):
				things[t.trigger_id] = true
				var gap: float = t.distance_to_point(ExamineCues.POINTS[t.trigger_id])
				T.ok(gap < 1.0, "%s point is %.1f m off" % [t.trigger_id, gap])
		_done(h)
	T.eq(things.size(), ExamineCues.POINTS.size(), "no point is left over")


func test_twinkle_shows_nearby_stops_after_a_look_and_survives_a_save():
	var h := _open("cottage")
	var cues: ExamineCues = h.cues
	var spot := _spot(h, "ada_chair")
	_stand(h, spot, 4.5)
	T.eq(cues.strength(spot), 0.0, "nothing from across the room")
	_stand(h, spot, 1.8)
	T.ok(cues.strength(spot) > 0.9, "clear from a few steps away")
	_look_at(h, "ada_chair")
	T.eq(cues.strength(spot), 0.0, "quiet after a look")
	T.ok(cues.strength(_spot(h, "ada_coat")) > 0.0, "the coat still has its say")
	var saved := GameStateData.from_dict(JSON.parse_string(JSON.stringify(Game.state.to_dict())))
	h.free()
	Game.state = saved
	h = _map("cottage")
	_stand(h, _spot(h, "ada_chair"), 1.8)
	T.eq(h.cues.strength(_spot(h, "ada_chair")), 0.0, "still quiet after Continue")
	_done(h)


func test_twinkle_returns_when_the_story_changes_the_words():
	var h := _open("cottage")
	var coat := _spot(h, "ada_coat")
	_look_at(h, "ada_coat")
	_stand(h, coat, 1.8)
	T.eq(h.cues.strength(coat), 0.0)
	Game.state.set_flag("gull_befriended")
	h.cues.recheck()
	T.ok(h.cues.strength(coat) > 0.0, "Gull gives the coat something new")
	_done(h)


func test_reading_ahead_changes_nothing():
	Game.new_game()
	var before := JSON.stringify(Game.state.to_dict())
	for id: String in ExamineCues.POINTS:
		T.ok(DlgRunner.preview(Game.story, Game.state, id) != "", id)
	T.eq(JSON.stringify(Game.state.to_dict()), before)
	Game.state = old_state


func test_older_saves_load_with_nothing_looked_at():
	var d := GameStateData.new().to_dict()
	d.erase("looked")
	T.eq(GameStateData.from_dict(d).looked, {})
	d.looked = {"ada_tea": "nonsense", "ada_note": 12.0}
	T.eq(GameStateData.from_dict(d).looked, {"ada_note": 12})


func test_prompt_floats_over_the_target_while_walking_and_clear_of_rook():
	for id: String in Game.MAPS.keys() + Game.VISITS.keys():
		var h := _open(id, ["ada_key", "prologue_done"])
		for t: Trigger in h.triggers():
			if t.kind != "examine" or not t.is_active(Game.state):
				continue
			var front := -1.0 if t.global_position.z > h.rook.global_position.z + 1.0 and not ExamineCues.POINTS.has(t.trigger_id) else 1.0
			h.rook.global_position = t.global_position * Vector3(1, 0, 1) + Vector3(0, 0, front * (t.size.z * 0.5 + 0.6))
			if t.global_position.y > 2.0:
				h.rook.global_position.y = t.global_position.y - 0.75
			h.rook.face_toward(t.global_position)
			h.rook.velocity = Vector3(2, 0, 0)
			var rig := h.get_node("CameraRig") as CameraRig
			rig.global_position = rig._goal()
			rig.reset_physics_interpolation()
			h.rook.reset_physics_interpolation()
			h.cues.update(0.1)
			T.eq(h._interaction_target().get("label", ""), t.dlg_label, "%s %s can be used" % [id, t.trigger_id])
			var plate: Rect2 = h.cues.plate.get_rect()
			T.ok(h.cues.plate.visible, "%s has a prompt" % t.trigger_id)
			T.ok(Rect2(4, 4, 632, 352).encloses(plate), "%s on screen %s" % [t.trigger_id, plate])
			T.ok(not plate.intersects(h.cues.rook_rect()), "%s %s clear of Rook %s" % [t.trigger_id, plate, h.cues.rook_rect()])
		_done(h)


func test_action_prompt_replaces_the_marker_only_for_its_own_target():
	var h := _open("cottage")
	var spot := _spot(h, "ada_chair")
	_stand(h, spot, 0.6)
	spot.prompt_point = spot.global_position + Vector3.UP * 0.4
	spot.action_text = "Sit by the bed"
	h.cues.update(0.1)
	T.ok(h.cues.showing_for(spot))
	T.ok(not h.cues.showing_for(_spot(h, "ada_coat")))
	T.eq(h.cues.word.text, "Sit by the bed")
	T.ok(not h.cues.plate.get_rect().intersects(h.cues.rook_rect()))
	spot.action_text = "Sit back down"
	h.cues.update(0.1)
	T.eq(h.cues.word.text, "Sit back down")
	Game.busy = true
	h.cues.update(0.1)
	T.ok(not h.cues.showing_for(spot))
	_done(h)


func test_both_hide_while_the_game_is_busy():
	var h := _open("cottage")
	_stand(h, _spot(h, "ada_chair"), 0.6)
	h.cues.update(0.1)
	T.ok(h.cues.plate.visible)
	T.eq(h.cues.word.text, "Examine")
	Game.busy = true
	h.cues.update(0.1)
	T.ok(not h.cues.plate.visible and not h.cues.stars.visible)
	_done(h)


func test_adas_clock_stays_stopped_until_rook_winds_it():
	var h := _open("cottage")
	var sound := h.get_node("HarbourSound") as HarbourSound
	h.dialogue_requested.emit("ada_clock")
	while h.dialogue.is_open():
		if h.dialogue.choice_pending():
			h.dialogue.choose(1)
		else:
			h.dialogue.advance()
	T.ok(not Game.state.has_flag("clock_wound"), "leaving it alone changes nothing")
	sound._process(0.1)
	T.ok(not sound.clock.playing, "silent until wound")
	_look_at(h, "ada_clock")
	T.ok(Game.state.has_flag("clock_wound"))
	for player in sound.foley._players:
		player.stop()
	sound._process(0.1)
	T.ok(sound.clock.playing, "ticks in the kitchen")
	T.ok(DlgRunner.preview(Game.story, Game.state, "ada_clock").contains("still ticking"))
	T.eq(h.cues.strength(_spot(h, "ada_clock")), 0.0, "nothing new to say")
	_done(h)


func test_rook_can_stand_where_each_new_thing_is_used():
	for pair: Array in [["cottage", "ada_boots"], ["cottage", "ada_knitting"], ["cottage", "ada_clock"], ["office", "office_coat"]]:
		var h := _open(pair[0])
		var spot := _spot(h, pair[1])
		var side := -1.0 if pair[1] == "ada_boots" else 1.0
		h.rook.global_position = Vector3(spot.global_position.x, 0, spot.global_position.z + side * (spot.size.z * 0.5 + 0.65))
		h.rook.face_toward(spot.global_position)
		T.ok(not h.rook.test_move(h.rook.global_transform.translated(Vector3.UP * 0.05), Vector3.ZERO), "%s has floor in front" % pair[1])
		T.eq(h._interaction_target().get("label"), pair[1])
		_done(h)
