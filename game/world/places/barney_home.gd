extends Place
## A visit outside Greyhallow. Finish each movement on a skipped beat so
## Barney and the rug land in the same places as on a resumed save.

const REST := Vector3(1.03, 0, -0.12)
var dog: Walker
var rug: MeshInstance3D
var motion: Tween
var print_on_rug: MeshInstance3D
var paw: Sprite3D


func open() -> void:
	room.get_node("Triggers/MissingGate").action_text = "Leave"
	room.get_node("Triggers/MissingFridge").action_text = "Photograph" if Game.state.has_flag("fire_started") else "Read list"
	wick_chat = "missing_dog"


func tune(sound: HarbourSound) -> void:
	sound.indoors = true


func furnish() -> void:
	preload("res://world/paper_scenery.gd").dress(room)
	dog = room.find_npc("missing_dog")
	rug = room.get_node("World/PaperScenery/BarneyRug")
	if Game.state.has_flag("missing_rug"):
		_settle()
	else:
		rug.scale.x = 0.44
		rug.position.x = -0.31


func begin() -> void:
	room.dialogue.beat_finished.connect(_land)
	if not Game.state.has_flag("missing_rug"):
		room.rook.face_toward(dog.position)


func _land() -> void:
	if motion and motion.is_valid():
		motion.custom_step(5.0)


func _settle() -> void:
	rug.position.x = 0.48
	rug.scale.x = 1.0
	rug.rotation.y = PI
	dog.position = REST
	dog.reset_physics_interpolation()
	# Examining him from the left must not flip him away from his corner.
	dog.pose_facing = "right"
	dog.set_pose("rest")


func pose(actor: String, cue: String) -> bool:
	if actor != "visit":
		return false
	_land()
	if cue == "pin":
		_photograph(cue)
		return true
	motion = room.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if cue in ["print", "catch", "paw", "listen"]:
		_photograph(cue)
	elif cue == "walk":
		# He knows which end he wants before the rug is even open.
		motion.tween_property(dog, "position", REST, 0.66).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		motion.parallel().tween_property(rug, "scale:x", 1.0, 0.43).set_delay(0.48)
		motion.parallel().tween_property(rug, "position:x", 0.48, 0.43).set_delay(0.48)
		var steps := ["stride", "passing", "reach", ""]
		for i in steps.size():
			motion.parallel().tween_callback(dog.set_pose.bind(steps[i])).set_delay(0.06 + i * 0.17)
	else:
		motion.tween_property(rug, "rotation:y", PI, 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		motion.tween_callback(dog.set_pose.bind("lower"))
		motion.tween_interval(0.23)
		motion.tween_callback(_settle)
	return true


func _photograph(cue: String) -> void:
	var set_dressing := room.get_node("World/PaperScenery")
	match cue:
		"print":
			print_on_rug = set_dressing._floor_art("props/barney_photo", 1.9, 0.66, Vector2(0.72, 0.48))
			print_on_rug.position.y = 0.029
			print_on_rug.rotation.y = -0.21
			room.rig.frame_story(Vector3(1.06, 0.18, 0.3), 31, 12)
			dog.set_pose("lower")
			motion.tween_property(print_on_rug, "position", Vector3(1.6, 0.029, 0.15), 0.36)
			motion.tween_callback(dog.set_pose.bind("rest"))
		"catch", "paw":
			paw = WorldScale.sprite(preload("res://art/world/props/barney_paw.png"))
			paw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			room.add_child(paw)
			paw.position = REST + Vector3(0.16, 0.03, 0.18)
			paw.reset_physics_interpolation()
			if cue == "catch":
				motion.tween_property(print_on_rug, "position:z", 0.41, 0.22)
				motion.tween_property(paw, "position", Vector3(1.43, 0.19, 0.38), 0.19)
				motion.tween_property(paw, "position:y", 0.01, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			else:
				dog.set_pose("lower")
				paw.rotation.z = 0.32
				motion.tween_property(paw, "position", Vector3(1.48, 0.32, 0.23), 0.33).set_trans(Tween.TRANS_SINE)
		"listen":
			motion.tween_property(paw, "position", REST + Vector3(0.16, 0.03, 0.18), 0.17)
			motion.tween_callback(paw.queue_free)
			motion.tween_callback(dog.set_pose.bind("lower"))
		"pin":
			print_on_rug.queue_free()
			_settle()
			set_dressing.get_node("ShoppingList").hide()
			set_dressing.get_node("PuppyPhoto").show()
			set_dressing.get_node("Pear").show()
