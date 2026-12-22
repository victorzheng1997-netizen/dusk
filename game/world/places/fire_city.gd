extends Place
## Same street and flat as the opening, without the prologue's time jumps.

const Phone := preload("res://prologue/telephone.gd")
const Handset := preload("res://prologue/corded_handset.gd")
var body: Sprite3D
var receiver: Handset
var playback: Tween


func open() -> void:
	match room.map_id:
		"fire_city":
			var spots := room.chapter_two
			spots._add_spot("fire_bakery", Vector3(14.6, 0, -0.45), Vector3(3.2, 2, 0.9)).action_text = "Alder's Bread"
			spots._add_spot("fire_lane", Vector3(-7, 0, 4.4), Vector3(3.9, 2, 1.3)).action_text = "Station"
			spots._add_spot("fire_door", Vector3(0.5, 0, -0.52), Vector3(2.6, 2, 0.9)).action_text = "Number 6"
		"fire_room":
			room.get_node("Triggers/FireRecord").action_text = "Report"
		"fire_flat":
			room.chapter_two._add_spot("fire_notebook", Vector3(-0.3, 0, -1.22), Vector3(1.4, 2, 0.6)).action_text = "Notebook"


func tune(sound: HarbourSound) -> void:
	sound.terrain = room.map_id
	sound.city_street = room.map_id == "fire_city"
	sound.indoors = not sound.city_street
	sound.has_clock = room.map_id == "fire_room"


func furnish() -> void:
	if room.map_id == "fire_flat":
		room.get_node("Lights/KitchenLamp").light_energy = 1.55
		body = Handset.prop("flat_phone")
		body.position = Phone.BASE
		room.add_child(body)
		receiver = Handset.new("flat_handset", Phone.BASE + Vector3(-0.17, 0.05, 0.05), true)
		room.add_child(receiver)
		receiver.holder = room.rook
		_cradle()
	if room.map_id == "fire_flat" or (room.map_id == "fire_city" and Game.state.has_flag("fire_heard")):
		room.set_meta("paper_time", "evening")
	preload("res://world/paper_scenery.gd").dress(room)


func pose(actor: String, cue: String) -> bool:
	if actor == "fire" and room.map_id == "fire_flat":
		_flat(cue)
		return true
	if actor == "fire" and room.map_id == "fire_room" and cue == "settle":
		room.acting._frames(room.acting._track(room.wick), room.wick, ["lower", "sprawl"], 0.26)
		return true
	if actor != "fire" or room.map_id != "fire_room" or cue not in ["play", "stop", "seated"]:
		return false
	if playback:
		playback.kill()
	if cue == "seated":
		_seat_pair()
	_ensure_reviewer()
	room.get_node("World/PaperScenery/PlayKey").position.y = 1.02 if cue == "play" else 1.04
	if cue == "play":
		room.rig.frame_story(Vector3(-1.21, 0.84, -0.81), 74, 5.2)
		playback = room.create_tween().set_parallel().set_loops()
		for reel in room.get_tree().get_nodes_in_group("fire_reels"):
			playback.tween_property(reel, "rotation:y", -TAU, 1.65).as_relative()
	elif cue == "seated":
		room.rig.cut_story(Vector3(-0.85, 0.41, -0.48), 25, 15.5)
	else:
		room.rig.frame_story(Vector3(-0.85, 0.41, -0.48), 25, 15.5)
	return true


func _cradle() -> void:
	if playback:
		playback.kill()
	body.modulate = Color.WHITE
	receiver.rotation.z = 0
	receiver.move_socket(body.position + Vector3(-0.17, 0.05, 0.05))
	receiver.global_position = body.position + Phone.CRADLE
	receiver.hang(false)


func _flat(cue: String) -> void:
	var acting := room.acting
	acting.land_beat()
	_cradle()
	match cue:
		"drink":
			room.get_node("World/PaperScenery/WaterDish").show()
			_stage(Vector3(2.63, 0, -0.56), Vector3(1.03, 0, -0.56), "bend", "lower")
		"goodnight":
			_stage(Vector3(-1.84, 0, -0.71), Vector3(-2.97, 0.68, -1.32), "bend", "sprawl")
		"bed":
			_stage(Vector3(-1.84, 0, -0.71), Vector3(-2.97, 0.68, -1.32), "bend", "sit")
		"ring", "message":
			if cue == "message":
				_stage(Phone.STAND, Phone.BESIDE, "", "listen")
			acting._hold(room.wick, "listen")
			acting._hold(room.rook, "")
			room.rig.cut_story(Vector3(2.35, 0.62, -1.22), 24, 15)
			playback = room.create_tween().set_loops()
			playback.tween_property(body, "modulate", Phone.RED, 0.14)
			playback.tween_property(body, "modulate", Color.WHITE, 0.38)
		"hang":
			acting._hold(room.rook, "")
		"answer":
			_stage(Phone.STAND, Phone.BESIDE, "phone", "sit")
			receiver.global_position = Phone.STAND + Vector3(WorldScale.px(Phone.EAR[0].x), WorldScale.px(Phone.EAR[0].y), 0.1)
			receiver.rotation.z = deg_to_rad(Phone.EAR[1])
			receiver.hang(true)
		"callback", "listening":
			_stage(Vector3(-1.43, 0, -0.42), Vector3(-2.59, 0, -0.35), "phone_sit", "listen" if cue == "listening" else "sit")
			receiver.global_position = room.rook.position + Vector3(WorldScale.px(Phone.SAT_EAR[0].x), WorldScale.px(Phone.SAT_EAR[0].y), 0.1)
			receiver.rotation.z = deg_to_rad(Phone.SAT_EAR[1])
			receiver.hang(true)
		"stretch", "sit":
			var seated := cue == "sit"
			_stage(Vector3(-1.43, 0, -0.42), Vector3(-2.59, 0, -0.35), "sit" if seated else "reach", "sit" if seated else "listen")
			body.position = Vector3(-0.79, 0.02, -0.28) if seated else room.rook.position + Vector3(0.49, 0.74, 0.1)
			_cradle()


func _stage(at: Vector3, beside: Vector3, pose_name: String, wick_pose: String) -> void:
	var acting := room.acting
	room.rook.position = at
	room.wick.position = beside
	room.wick.input_override = Vector2.ZERO
	acting._face(room.rook, "left" if pose_name == "bend" else "right")
	acting._face(room.wick, "right")
	acting._hold(room.rook, pose_name)
	acting._hold(room.wick, wick_pose)
	room.rook.reset_physics_interpolation()
	room.wick.reset_physics_interpolation()
	room.rig.cut_story(at.lerp(beside, 0.34) + Vector3.UP * 0.32, 25, 14)


func _seat_pair() -> void:
	room.rook.show()
	room.wick.show()
	room.acting._face(room.rook, "right")
	room.rook.position = Vector3(-2.08, 0, -0.27)
	room.rook.reset_physics_interpolation()
	room.acting._hold(room.rook, "hearing")
	room.wick.position = Vector3(-1.17, 0, 0.04)
	room.wick.input_override = Vector2.ZERO
	room.acting._face(room.wick, "left")
	room.acting._hold(room.wick, "sit")
	room.wick.reset_physics_interpolation()


func _ensure_reviewer() -> void:
	if not room.has_node("Reviewer"):
		preload("res://world/knew_stage.gd")._person_prop(room, "Reviewer", "dispatch_clerk", Vector3(0.08, 0, -1.68), true)


func before_dialogue(label: String) -> void:
	if label == "fire_corridor":
		_ensure_reviewer()
		room.rook.position = Vector3(3.18, 0, -1.53)
		room.wick.position = Vector3(2.05, 0, -1.46)
		room.wick.input_override = Vector2.ZERO
		room.acting._face(room.rook, "left")
		room.acting._face(room.wick, "right")
		room.rook.reset_physics_interpolation()
		room.wick.reset_physics_interpolation()
	elif label in ["fire_hearing", "fire_after_tape"]:
		pose("fire", "seated")
	if label in ["fire_notebook", "fire_lane", "fire_door", "fire_bakery"]:
		room.dialogue.dismiss_toast()


func after_dialogue(label: String) -> void:
	if room.has_node("Reviewer"):
		room.get_node("Reviewer").free()
	if label in ["fire_notebook", "trust_offer"]:
		body.position = Phone.BASE
		_cradle()
